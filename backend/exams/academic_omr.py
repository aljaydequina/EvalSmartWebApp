import math
from io import BytesIO

import cv2
import numpy as np
import qrcode
from reportlab.lib.colors import HexColor, black
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader

from .omr import (
    OMR_ITEMS_PER_PAGE,
    OMR_CANONICAL_WIDTH,
    OMR_CANONICAL_HEIGHT,
    PAGE_WIDTH_PT,
    PAGE_HEIGHT_PT,
    REG_MARK_SIZE_PT,
    REG_LEFT_X_PT,
    REG_RIGHT_X_PT,
    REG_BOTTOM_Y_PT,
    REG_TOP_Y_PT,
    ANSWER_START_Y_PT,
    ANSWER_LABELS,
    ANSWER_BUBBLE_OFFSETS_PT,
    _answer_page_layout,
    _answer_separator_positions,
    _draw_answer_block_headers,
    _draw_question_answer_row,
    _read_answer,
    _pt_to_px,
    total_omr_pages,
)


ACADEMIC_QR_PREFIX = 'EVS-A'
ACADEMIC_QR_SIZE_PT = 78
ACADEMIC_QR_RIGHT_PT = 50
ACADEMIC_QR_TOP_PT = 54


class AcademicOMRScanError(Exception):
    def __init__(self, message, code='ACADEMIC_SCAN_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


def _student_name(student):
    full_name = (
        f'{(student.first_name or "").strip()} '
        f'{(student.last_name or "").strip()}'
    ).strip()
    return full_name or student.username




def _short_text(value, limit):
    text = ' '.join(str(value or '').split())
    if len(text) <= limit:
        return text
    return text[: max(0, limit - 3)].rstrip() + '...'


def _section_summaries(questions):
    """Return scanner-safe display metadata for the exam sections.

    Section labels are drawn only in the header area. The answer bubble geometry
    is never moved, so printing section information cannot break OMR scanning.
    """
    grouped = {}
    unassigned = []

    for question in questions:
        section = getattr(question, 'section', None)
        if section is None:
            unassigned.append(question)
            continue

        key = getattr(section, 'id', None) or id(section)
        row = grouped.setdefault(
            key,
            {
                'id': getattr(section, 'id', None),
                'title': (getattr(section, 'title', '') or 'Untitled Section').strip(),
                'instructions': (getattr(section, 'instructions', '') or '').strip(),
                'order': int(getattr(section, 'order', 0) or 0),
                'question_orders': [],
            },
        )
        row['question_orders'].append(int(getattr(question, 'order', 0) or 0))

    summaries = []
    for row in grouped.values():
        orders = sorted(value for value in row['question_orders'] if value > 0)
        if not orders:
            continue
        summaries.append({
            **row,
            'start_item': orders[0],
            'end_item': orders[-1],
            'question_count': len(orders),
        })

    summaries.sort(key=lambda row: (row['order'], row['start_item'], row['title'].lower()))

    if unassigned:
        orders = sorted(
            int(getattr(question, 'order', 0) or 0)
            for question in unassigned
            if int(getattr(question, 'order', 0) or 0) > 0
        )
        if orders:
            summaries.append({
                'id': None,
                'title': 'Unassigned',
                'instructions': '',
                'order': 999999,
                'question_orders': orders,
                'start_item': orders[0],
                'end_item': orders[-1],
                'question_count': len(orders),
            })

    return summaries


def _section_identity(question):
    section = getattr(question, 'section', None)
    if section is None:
        return None
    return getattr(section, 'id', None) or id(section)


def _section_title(question):
    section = getattr(question, 'section', None)
    if section is None:
        return 'Unassigned'
    return (getattr(section, 'title', '') or 'Untitled Section').strip()


def _draw_inline_section_breaks(
    pdf,
    *,
    all_questions,
    page_questions,
    page_start,
    accent,
):
    """Draw each section name exactly where that section begins.

    The OMR bubbles are NOT moved.  A small section label is placed in the
    whitespace immediately above the first question of a section, matching
    the old OSAS-style visual break while preserving scanner coordinates.
    """
    base_positions, rows_per_column, row_spacing = _answer_page_layout(
        len(page_questions)
    )
    if not base_positions or rows_per_column <= 0:
        return

    for local_index, question in enumerate(page_questions):
        global_index = page_start + local_index
        current_key = _section_identity(question)

        # A label is printed only when this question is the actual first item
        # of a section in the complete exam, not merely the first row of a
        # new physical answer column/page.
        previous_key = None
        if global_index > 0:
            previous_key = _section_identity(all_questions[global_index - 1])

        if global_index > 0 and current_key == previous_key:
            continue

        column = local_index // rows_per_column
        row = local_index % rows_per_column
        if column >= len(base_positions):
            continue

        base_x = base_positions[column]
        question_y = ANSWER_START_Y_PT - (row * row_spacing)

        # Keep the first-row label above the A/B/C/D header. For all other
        # rows, put it in the gap directly above the question where the
        # section starts. This is display-only; scanner geometry is unchanged.
        if row == 0:
            label_y = ANSWER_START_Y_PT + 25.0
        else:
            label_y = question_y + min(8.0, max(5.5, row_spacing * 0.38))

        title = _short_text(_section_title(question).upper(), 22)

        # Section title only: black text, no divider line.
        pdf.setFillColor(black)
        left_x = base_x + 23
        pdf.setFont('Helvetica-Bold', 5.8)
        pdf.drawString(left_x, label_y + 1.0, title)

    pdf.setFillColor(black)
    pdf.setStrokeColor(black)


def _draw_registration_marks(pdf):
    pdf.setFillColor(black)
    for x, y in (
        (REG_LEFT_X_PT, REG_TOP_Y_PT),
        (REG_RIGHT_X_PT, REG_TOP_Y_PT),
        (REG_LEFT_X_PT, REG_BOTTOM_Y_PT),
        (REG_RIGHT_X_PT, REG_BOTTOM_Y_PT),
    ):
        pdf.rect(
            x,
            y,
            REG_MARK_SIZE_PT,
            REG_MARK_SIZE_PT,
            stroke=0,
            fill=1,
        )


def _qr_payload(paper_token, page_number, total_pages):
    return (
        f'{ACADEMIC_QR_PREFIX}|'
        f'{paper_token}|'
        f'{int(page_number)}|'
        f'{int(total_pages)}'
    )


def _draw_qr(pdf, payload, width, height):
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=8,
        border=2,
    )
    qr.add_data(payload)
    qr.make(fit=True)
    image = qr.make_image(fill_color='black', back_color='white')

    buffer = BytesIO()
    image.save(buffer, format='PNG')
    buffer.seek(0)

    x = width - ACADEMIC_QR_RIGHT_PT - ACADEMIC_QR_SIZE_PT
    y = height - ACADEMIC_QR_TOP_PT - ACADEMIC_QR_SIZE_PT

    pdf.drawImage(
        ImageReader(buffer),
        x,
        y,
        width=ACADEMIC_QR_SIZE_PT,
        height=ACADEMIC_QR_SIZE_PT,
        preserveAspectRatio=True,
        mask='auto',
    )

    pdf.setFont('Helvetica-Bold', 5.6)
    pdf.drawCentredString(
        x + (ACADEMIC_QR_SIZE_PT / 2),
        y - 8,
        'EVALSMART OMR',
    )


def _draw_academic_page(
    pdf,
    *,
    paper,
    questions,
    page_number,
    total_pages,
    school_name='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    campus_name='Lucena City',
    accent_hex='#7A0019',
):
    width, height = A4
    test = paper.test
    subject = test.subject
    student = paper.student

    _draw_registration_marks(pdf)

    accent = HexColor(accent_hex or '#7A0019')

    # Header intentionally leaves the upper-right corner clear for the QR.
    pdf.setFillColor(accent)
    pdf.setFont('Helvetica-Bold', 13)
    pdf.drawString(50, height - 48, str(school_name))

    pdf.setFillColor(black)
    pdf.setFont('Helvetica', 8)
    if campus_name:
        pdf.drawString(50, height - 62, str(campus_name))

    exam_heading = (
        'BOARD EXAM PRACTICE ANSWER SHEET'
        if test.exam_mode == test.ExamMode.BOARD_PRACTICE
        else 'ACADEMIC EXAMINATION ANSWER SHEET'
    )

    pdf.setFont('Helvetica-Bold', 10.5)
    pdf.drawString(50, height - 83, exam_heading)

    pdf.setFont('Helvetica', 8.5)
    pdf.drawString(
        50,
        height - 101,
        f'Subject: {subject.code} - {subject.name}',
    )
    pdf.drawString(
        50,
        height - 116,
        f'Exam: {test.title}',
    )

    # Personalized student details. Username is currently the system's
    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(50, height - 143, 'Name:')
    pdf.setFont('Helvetica', 8.5)
    pdf.drawString(87, height - 143, _student_name(student))

    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(50, height - 160, 'Student No.:')
    pdf.setFont('Helvetica', 8.5)
    student_number = (student.student_number or student.username).strip()
    pdf.drawString(108, height - 160, student_number)

    # Section names are printed inline at the exact question where each
    # section begins, so there is no separate section summary in the header.
    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(50, height - 177, 'Date:')
    pdf.line(78, height - 179, 205, height - 179)

    _draw_qr(
        pdf,
        _qr_payload(paper.paper_token, page_number, total_pages),
        width,
        height,
    )

    pdf.setFillColor(accent)
    pdf.setLineWidth(1.0)
    pdf.line(50, height - 196, width - 50, height - 196)

    pdf.setFillColor(black)
    pdf.setFont('Helvetica-Bold', 7.2)
    pdf.drawString(50, height - 211, 'Instructions:')
    pdf.setFont('Helvetica', 6.8)
    pdf.drawString(
        104,
        height - 211,
        'Shade one answer completely. Keep the QR and all four corner marks clean and visible.',
    )

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[page_start: page_start + OMR_ITEMS_PER_PAGE]

    # Print each section title at the exact item where that section starts.
    # The answer bubbles remain at their original scanner-safe coordinates.
    _draw_inline_section_breaks(
        pdf,
        all_questions=questions,
        page_questions=page_questions,
        page_start=page_start,
        accent=accent,
    )

    base_positions, _, _ = _answer_page_layout(len(page_questions))
    for base_x in base_positions:
        _draw_answer_block_headers(pdf, base_x)

    for local_index, question in enumerate(page_questions):
        _draw_question_answer_row(
            pdf,
            question,
            local_index,
            len(page_questions),
        )

    pdf.setFillColor(black)
    pdf.setFont('Helvetica', 6)
    pdf.drawString(50, 48, 'EvalSmart Academic OMR')
    pdf.drawRightString(
        width - 50,
        48,
        f'Page {page_number} of {total_pages}',
    )


def draw_academic_omr_pages(
    pdf,
    *,
    paper,
    questions,
    school_name='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    campus_name='Lucena City',
    accent_hex='#7A0019',
):
    questions = list(questions)
    total_pages = total_omr_pages(len(questions))
    if total_pages <= 0:
        return 0

    for page_number in range(1, total_pages + 1):
        if page_number > 1:
            pdf.showPage()
        _draw_academic_page(
            pdf,
            paper=paper,
            questions=questions,
            page_number=page_number,
            total_pages=total_pages,
            school_name=school_name,
            campus_name=campus_name,
            accent_hex=accent_hex,
        )

    return total_pages


def _find_registration_centers(image):
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)
    _, binary = cv2.threshold(
        blurred,
        0,
        255,
        cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU,
    )

    contours, _ = cv2.findContours(
        binary,
        cv2.RETR_EXTERNAL,
        cv2.CHAIN_APPROX_SIMPLE,
    )

    height, width = gray.shape[:2]
    min_side = min(width, height)

    # In a camera frame the paper does not need to touch the image edges.
    # Select the small square that is closest to each IMAGE corner; the
    # printed registration marks are always farther outward than the QR and
    # answer bubbles.
    expected = {
        'tl': (0.0, 0.0),
        'tr': (1.0, 0.0),
        'bl': (0.0, 1.0),
        'br': (1.0, 1.0),
    }
    candidates = []

    for contour in contours:
        area = cv2.contourArea(contour)
        if area < 30:
            continue

        x, y, w, h = cv2.boundingRect(contour)
        if w <= 0 or h <= 0:
            continue

        ratio = w / float(h)
        if ratio < 0.65 or ratio > 1.45:
            continue

        size_ratio = max(w, h) / float(min_side)
        # Registration marks are small. This excludes the QR itself while
        # preserving the four printed corner squares across camera resolutions.
        if size_ratio < 0.006 or size_ratio > 0.055:
            continue

        cx = x + (w / 2.0)
        cy = y + (h / 2.0)
        nx = cx / width
        ny = cy / height

        near_corner = (nx < 0.35 or nx > 0.65) and (ny < 0.35 or ny > 0.65)
        if not near_corner:
            continue

        candidates.append((cx, cy, nx, ny))

    if len(candidates) < 4:
        raise AcademicOMRScanError(
            'Could not detect all four corner markers. Keep the whole paper visible and retake the scan.',
            code='REGISTRATION_MARKS_NOT_FOUND',
        )

    selected = {}
    used = set()

    for key, target in expected.items():
        ranked = []
        for index, candidate in enumerate(candidates):
            if index in used:
                continue
            _, _, nx, ny = candidate
            distance = math.hypot(nx - target[0], ny - target[1])
            ranked.append((distance, index, candidate))

        if not ranked:
            raise AcademicOMRScanError(
                'One or more corner markers are outside the camera frame.',
                code='REGISTRATION_MARKS_INCOMPLETE',
            )

        distance, index, candidate = min(ranked, key=lambda item: item[0])
        if distance > 0.52:
            raise AcademicOMRScanError(
                'The paper is not aligned clearly enough. Keep all four corner markers visible.',
                code='REGISTRATION_MARKS_INCOMPLETE',
            )

        used.add(index)
        selected[key] = candidate

    return np.float32([
        [selected['tl'][0], selected['tl'][1]],
        [selected['tr'][0], selected['tr'][1]],
        [selected['br'][0], selected['br'][1]],
        [selected['bl'][0], selected['bl'][1]],
    ])


def _warp_to_canonical(image):
    source = _find_registration_centers(image)

    marker_half = REG_MARK_SIZE_PT / 2.0
    tl = _pt_to_px(REG_LEFT_X_PT + marker_half, REG_TOP_Y_PT + marker_half)
    tr = _pt_to_px(REG_RIGHT_X_PT + marker_half, REG_TOP_Y_PT + marker_half)
    br = _pt_to_px(REG_RIGHT_X_PT + marker_half, REG_BOTTOM_Y_PT + marker_half)
    bl = _pt_to_px(REG_LEFT_X_PT + marker_half, REG_BOTTOM_Y_PT + marker_half)

    destination = np.float32([tl, tr, br, bl])
    matrix = cv2.getPerspectiveTransform(source, destination)

    return cv2.warpPerspective(
        image,
        matrix,
        (OMR_CANONICAL_WIDTH, OMR_CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR,
        borderValue=(255, 255, 255),
    )


def _decode_qr(image):
    detector = cv2.QRCodeDetector()
    data, points, _ = detector.detectAndDecode(image)

    if not data:
        raise AcademicOMRScanError(
            'The QR code could not be read. Make sure the upper-right QR is fully visible and in focus.',
            code='QR_NOT_FOUND',
        )

    parts = data.strip().split('|')
    if len(parts) != 4 or parts[0] != ACADEMIC_QR_PREFIX:
        raise AcademicOMRScanError(
            'This is not a valid EvalSmart academic answer sheet.',
            code='QR_INVALID',
        )

    token = parts[1].strip()
    try:
        page_number = int(parts[2])
        total_pages = int(parts[3])
    except (TypeError, ValueError):
        raise AcademicOMRScanError(
            'The QR page information is invalid.',
            code='QR_INVALID',
        )

    return {
        'paper_token': token,
        'page_number': page_number,
        'total_pages': total_pages,
    }


def scan_academic_omr_page(image_bytes, *, questions):
    questions = list(questions)
    expected_total_pages = total_omr_pages(len(questions))

    if expected_total_pages <= 0:
        raise AcademicOMRScanError(
            'This academic test has no questions.',
            code='NO_QUESTIONS',
        )

    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
    if image is None:
        raise AcademicOMRScanError(
            'The camera image could not be opened.',
            code='INVALID_IMAGE',
        )

    warped = _warp_to_canonical(image)
    qr = _decode_qr(warped)

    if qr['total_pages'] != expected_total_pages:
        raise AcademicOMRScanError(
            'The QR page count does not match the current exam. Regenerate the answer sheet.',
            code='PAPER_OUTDATED',
        )

    page_number = qr['page_number']
    if page_number < 1 or page_number > expected_total_pages:
        raise AcademicOMRScanError(
            'The QR contains an invalid page number.',
            code='INVALID_PAGE',
        )

    gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
    gray = cv2.GaussianBlur(gray, (3, 3), 0)

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[page_start: page_start + OMR_ITEMS_PER_PAGE]

    answers = []
    issues = []
    page_score = 0

    for local_index, question in enumerate(page_questions):
        detected = _read_answer(gray, local_index, len(page_questions))
        is_correct = (
            detected['status'] == 'OK'
            and detected['selected_answer'] == question.correct_answer
        )
        if is_correct:
            page_score += 1

        section = getattr(question, 'section', None)
        answer = {
            'question': question.id,
            'order': question.order,
            'section': getattr(section, 'id', None),
            'section_title': getattr(section, 'title', '') if section is not None else '',
            'selected_answer': detected['selected_answer'],
            'status': detected['status'],
            'confidence': detected['confidence'],
            'is_correct': is_correct,
        }
        answers.append(answer)

        if detected['status'] != 'OK':
            issues.append({
                'question': question.id,
                'order': question.order,
                'section': getattr(section, 'id', None),
                'section_title': getattr(section, 'title', '') if section is not None else '',
                'status': detected['status'],
            })

    return {
        **qr,
        'question_count': len(questions),
        'page_question_count': len(page_questions),
        'page_score': page_score,
        'answers': answers,
        'issues': issues,
    }


def decode_academic_paper_qr(image_bytes):
    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
    if image is None:
        raise AcademicOMRScanError(
            'The camera image could not be opened.',
            code='INVALID_IMAGE',
        )

    warped = _warp_to_canonical(image)
    return _decode_qr(warped)
