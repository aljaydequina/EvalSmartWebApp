import math

import cv2
import numpy as np

from reportlab.lib.pagesizes import A4


OMR_ITEMS_PER_PAGE = 40
OMR_ROWS_PER_COLUMN = 20
OMR_ANSWER_COLUMNS = 2
OMR_APP_ID_DIGITS = 10

OMR_CANONICAL_WIDTH = 1240
OMR_CANONICAL_HEIGHT = 1754

# ReportLab A4 points. Keep every scanner coordinate derived from these values.
PAGE_WIDTH_PT, PAGE_HEIGHT_PT = A4

# Registration marks.
REG_MARK_SIZE_PT = 14
REG_LEFT_X_PT = 26
REG_RIGHT_X_PT = PAGE_WIDTH_PT - 26 - REG_MARK_SIZE_PT
REG_BOTTOM_Y_PT = 26
REG_TOP_Y_PT = PAGE_HEIGHT_PT - 26 - REG_MARK_SIZE_PT

# Machine-readable form code.
FORM_CODE_BITS = 48
FORM_CODE_START_X_PT = 86
FORM_CODE_Y_PT = PAGE_HEIGHT_PT - 184
FORM_CODE_CELL_PT = 5.2
FORM_CODE_SPACING_PT = 8.5

# Applicant ID grid.
APP_ID_START_X_PT = 86
APP_ID_TOP_Y_PT = PAGE_HEIGHT_PT - 224
APP_ID_COL_SPACING_PT = 18.5
APP_ID_ROW_SPACING_PT = 10.0
APP_ID_BUBBLE_RADIUS_PT = 3.2

# Answers.
ANSWER_START_Y_PT = PAGE_HEIGHT_PT - 388
ANSWER_ROW_SPACING_PT = 19.0
ANSWER_BUBBLE_RADIUS_PT = 5.2
ANSWER_BLOCK_X_PT = (58, 314)
ANSWER_BUBBLE_OFFSETS_PT = (48, 73, 98, 123)

ANSWER_LABELS = ('A', 'B', 'C', 'D')


class OMRScanError(Exception):
    def __init__(self, message, code='SCAN_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


def total_omr_pages(question_count):
    if question_count <= 0:
        return 0
    return math.ceil(question_count / OMR_ITEMS_PER_PAGE)


def _draw_registration_marks(pdf):
    pdf.setFillColorRGB(0, 0, 0)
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


def _form_checksum(exam_id, schedule_id, page_number, total_pages):
    values = (
        exam_id & 0xFF,
        (exam_id >> 8) & 0xFF,
        schedule_id & 0xFF,
        (schedule_id >> 8) & 0xFF,
        page_number & 0xFF,
        total_pages & 0xFF,
    )
    checksum = 0
    for value in values:
        checksum ^= value
    return checksum & 0xFF


def _int_to_bits(value, width):
    return [
        (value >> shift) & 1
        for shift in range(width - 1, -1, -1)
    ]


def _encode_form_bits(exam_id, schedule_id, page_number, total_pages):
    if exam_id < 0 or exam_id > 0xFFFF:
        raise ValueError('Exam ID is too large for the OMR form code.')
    if schedule_id < 0 or schedule_id > 0xFFFF:
        raise ValueError('Schedule ID is too large for the OMR form code.')
    if page_number < 1 or page_number > 0xFF:
        raise ValueError('Page number is outside the supported OMR range.')

    checksum = _form_checksum(
        exam_id,
        schedule_id,
        page_number,
        total_pages,
    )

    return (
        _int_to_bits(exam_id, 16)
        + _int_to_bits(schedule_id, 16)
        + _int_to_bits(page_number, 8)
        + _int_to_bits(checksum, 8)
    )


def _decode_form_bits(bits, total_pages):
    if len(bits) != FORM_CODE_BITS:
        raise OMRScanError(
            'The OMR form code could not be read.',
            code='FORM_CODE_INVALID',
        )

    def bits_to_int(values):
        result = 0
        for bit in values:
            result = (result << 1) | int(bit)
        return result

    exam_id = bits_to_int(bits[0:16])
    schedule_id = bits_to_int(bits[16:32])
    page_number = bits_to_int(bits[32:40])
    checksum = bits_to_int(bits[40:48])

    expected = _form_checksum(
        exam_id,
        schedule_id,
        page_number,
        total_pages,
    )

    if checksum != expected:
        raise OMRScanError(
            'The OMR form code is damaged or unreadable. Retake the photo.',
            code='FORM_CODE_CHECKSUM',
        )

    return {
        'exam_id': exam_id,
        'schedule_id': schedule_id,
        'page_number': page_number,
    }


def _draw_form_code(
    pdf,
    exam_id,
    schedule_id,
    page_number,
    total_pages,
):
    bits = _encode_form_bits(
        exam_id,
        schedule_id,
        page_number,
        total_pages,
    )

    pdf.setFont('Helvetica-Bold', 7)
    pdf.drawString(
        50,
        FORM_CODE_Y_PT + 1,
        'OMR FORM',
    )

    for index, bit in enumerate(bits):
        x = FORM_CODE_START_X_PT + (index * FORM_CODE_SPACING_PT)
        y = FORM_CODE_Y_PT
        pdf.rect(
            x,
            y,
            FORM_CODE_CELL_PT,
            FORM_CODE_CELL_PT,
            stroke=1,
            fill=1 if bit else 0,
        )


def _normalized_applicant_digits(applicant_id):
    text = str(int(applicant_id))
    if len(text) > OMR_APP_ID_DIGITS:
        raise ValueError(
            f'Applicant ID exceeds {OMR_APP_ID_DIGITS} digits.'
        )
    return text.zfill(OMR_APP_ID_DIGITS)


def _draw_applicant_id_grid(pdf, applicant_id):
    digits = _normalized_applicant_digits(applicant_id)

    pdf.setFont('Helvetica-Bold', 8)
    pdf.drawString(
        50,
        APP_ID_TOP_Y_PT + 15,
        'APPLICANT ID',
    )

    pdf.setFont('Helvetica', 5.5)
    for column in range(OMR_APP_ID_DIGITS):
        x = APP_ID_START_X_PT + (column * APP_ID_COL_SPACING_PT)
        pdf.drawCentredString(
            x,
            APP_ID_TOP_Y_PT + 15,
            str(column + 1),
        )

    for digit in range(10):
        y = APP_ID_TOP_Y_PT - (digit * APP_ID_ROW_SPACING_PT)
        pdf.setFont('Helvetica', 5.5)
        pdf.drawRightString(
            APP_ID_START_X_PT - 10,
            y - 2,
            str(digit),
        )

        for column in range(OMR_APP_ID_DIGITS):
            x = APP_ID_START_X_PT + (column * APP_ID_COL_SPACING_PT)
            should_fill = int(digits[column]) == digit
            pdf.circle(
                x,
                y,
                APP_ID_BUBBLE_RADIUS_PT,
                stroke=1,
                fill=1 if should_fill else 0,
            )


def _draw_answer_block_headers(pdf, base_x):
    pdf.setFont('Helvetica-Bold', 7.5)
    for offset, label in zip(ANSWER_BUBBLE_OFFSETS_PT, ANSWER_LABELS):
        pdf.drawCentredString(
            base_x + offset,
            ANSWER_START_Y_PT + 15,
            label,
        )


def _draw_question_answer_row(pdf, question, local_index):
    column = local_index // OMR_ROWS_PER_COLUMN
    row = local_index % OMR_ROWS_PER_COLUMN

    base_x = ANSWER_BLOCK_X_PT[column]
    y = ANSWER_START_Y_PT - (row * ANSWER_ROW_SPACING_PT)

    pdf.setFont('Helvetica', 7.5)
    pdf.drawRightString(
        base_x + 24,
        y - 2.3,
        f'{question.order}.',
    )

    for offset in ANSWER_BUBBLE_OFFSETS_PT:
        pdf.circle(
            base_x + offset,
            y,
            ANSWER_BUBBLE_RADIUS_PT,
            stroke=1,
            fill=0,
        )


def _draw_omr_page(
    pdf,
    *,
    exam,
    applicant,
    questions,
    schedule,
    page_number,
    total_pages,
    header,
    paper_title,
    subtitle,
    instructions,
):
    width, height = A4
    schedule_id = schedule.id if schedule is not None else 0

    _draw_registration_marks(pdf)

    pdf.setFont('Helvetica-Bold', 13)
    pdf.drawCentredString(width / 2, height - 45, header)

    pdf.setFont('Helvetica-Bold', 11)
    pdf.drawCentredString(width / 2, height - 64, paper_title)

    pdf.setFont('Helvetica', 8.5)
    pdf.drawCentredString(width / 2, height - 80, subtitle)

    applicant_name = (
        f'{(applicant.first_name or "").strip()} '
        f'{(applicant.last_name or "").strip()}'
    ).strip() or applicant.username

    pdf.setFont('Helvetica', 8)
    pdf.drawString(50, height - 105, f'Exam: {exam.title}')
    pdf.drawString(50, height - 119, f'Applicant: {applicant_name}')
    pdf.drawString(50, height - 133, f'Applicant ID: {applicant.id}')

    if schedule is not None:
        pdf.drawString(
            50,
            height - 147,
            (
                f'Schedule: {schedule.schedule_date} '
                f'{schedule.start_time} - {schedule.end_time}'
            ),
        )
    else:
        pdf.drawString(50, height - 147, 'Schedule: Not assigned')

    pdf.drawRightString(
        width - 50,
        height - 105,
        f'Page {page_number} of {total_pages}',
    )
    pdf.drawRightString(
        width - 50,
        height - 119,
        f'Total Items: {len(questions)}',
    )

    _draw_form_code(
        pdf,
        exam.id,
        schedule_id,
        page_number,
        total_pages,
    )
    _draw_applicant_id_grid(pdf, applicant.id)

    pdf.setFont('Helvetica-Bold', 7)
    pdf.drawString(300, APP_ID_TOP_Y_PT + 15, 'INSTRUCTIONS')
    pdf.setFont('Helvetica', 6.7)
    instruction_text = instructions.strip() or (
        'Shade one circle only for each item. '
        'Use a dark, complete mark.'
    )
    if len(instruction_text) > 105:
        instruction_text = instruction_text[:102] + '...'
    pdf.drawString(300, APP_ID_TOP_Y_PT + 2, instruction_text)
    pdf.drawString(
        300,
        APP_ID_TOP_Y_PT - 12,
        'Do not fold, tear, or write over the black corner marks.',
    )

    for base_x in ANSWER_BLOCK_X_PT:
        _draw_answer_block_headers(pdf, base_x)

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[
        page_start: page_start + OMR_ITEMS_PER_PAGE
    ]

    for local_index, question in enumerate(page_questions):
        _draw_question_answer_row(
            pdf,
            question,
            local_index,
        )

    pdf.setFont('Helvetica', 6.5)
    pdf.drawCentredString(
        width / 2,
        44,
        'Scanner area: keep the entire sheet visible inside the camera frame.',
    )


def draw_admission_omr_pages(
    pdf,
    *,
    exam,
    applicant,
    questions,
    schedule=None,
    header='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    paper_title='ADMISSION EXAMINATION',
    subtitle='Office of Student Affairs and Services',
    instructions=(
        'Shade only one answer for each item. '
        'Make sure the mark is dark and completely fills the circle.'
    ),
):
    questions = list(questions)
    total_pages = total_omr_pages(len(questions))

    if total_pages == 0:
        return 0

    for page_number in range(1, total_pages + 1):
        if page_number > 1:
            pdf.showPage()

        _draw_omr_page(
            pdf,
            exam=exam,
            applicant=applicant,
            questions=questions,
            schedule=schedule,
            page_number=page_number,
            total_pages=total_pages,
            header=header,
            paper_title=paper_title,
            subtitle=subtitle,
            instructions=instructions,
        )

    return total_pages


def _pt_to_px(x_pt, y_pt):
    x = int(round((x_pt / PAGE_WIDTH_PT) * OMR_CANONICAL_WIDTH))
    y = int(round(((PAGE_HEIGHT_PT - y_pt) / PAGE_HEIGHT_PT) * OMR_CANONICAL_HEIGHT))
    return x, y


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
    candidates = []

    for contour in contours:
        area = cv2.contourArea(contour)
        if area < 40:
            continue

        x, y, w, h = cv2.boundingRect(contour)
        if w <= 0 or h <= 0:
            continue

        ratio = w / float(h)
        if ratio < 0.55 or ratio > 1.8:
            continue

        center_x = x + (w / 2.0)
        center_y = y + (h / 2.0)

        near_edge = (
            center_x < width * 0.25
            or center_x > width * 0.75
        ) and (
            center_y < height * 0.25
            or center_y > height * 0.75
        )

        if not near_edge:
            continue

        candidates.append((area, center_x, center_y))

    if len(candidates) < 4:
        raise OMRScanError(
            'Could not detect all four corner markers. '
            'Keep the whole paper visible and retake the photo.',
            code='REGISTRATION_MARKS_NOT_FOUND',
        )

    quadrants = {
        'tl': [],
        'tr': [],
        'bl': [],
        'br': [],
    }

    for item in candidates:
        _, cx, cy = item
        if cx < width / 2 and cy < height / 2:
            quadrants['tl'].append(item)
        elif cx >= width / 2 and cy < height / 2:
            quadrants['tr'].append(item)
        elif cx < width / 2 and cy >= height / 2:
            quadrants['bl'].append(item)
        else:
            quadrants['br'].append(item)

    selected = {}
    for key, values in quadrants.items():
        if not values:
            raise OMRScanError(
                'One or more corner markers are outside the photo. '
                'Retake the photo with all four markers visible.',
                code='REGISTRATION_MARKS_INCOMPLETE',
            )
        selected[key] = max(values, key=lambda item: item[0])

    return np.float32([
        [selected['tl'][1], selected['tl'][2]],
        [selected['tr'][1], selected['tr'][2]],
        [selected['br'][1], selected['br'][2]],
        [selected['bl'][1], selected['bl'][2]],
    ])


def _warp_to_canonical(image):
    source = _find_registration_centers(image)

    marker_half = REG_MARK_SIZE_PT / 2.0
    tl = _pt_to_px(
        REG_LEFT_X_PT + marker_half,
        REG_TOP_Y_PT + marker_half,
    )
    tr = _pt_to_px(
        REG_RIGHT_X_PT + marker_half,
        REG_TOP_Y_PT + marker_half,
    )
    br = _pt_to_px(
        REG_RIGHT_X_PT + marker_half,
        REG_BOTTOM_Y_PT + marker_half,
    )
    bl = _pt_to_px(
        REG_LEFT_X_PT + marker_half,
        REG_BOTTOM_Y_PT + marker_half,
    )

    destination = np.float32([tl, tr, br, bl])
    matrix = cv2.getPerspectiveTransform(source, destination)

    return cv2.warpPerspective(
        image,
        matrix,
        (OMR_CANONICAL_WIDTH, OMR_CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR,
        borderValue=(255, 255, 255),
    )


def _dark_ratio(gray, x_pt, y_pt, radius_pt, threshold=175):
    cx, cy = _pt_to_px(x_pt, y_pt)
    radius_px = max(
        2,
        int(round(
            (radius_pt / PAGE_WIDTH_PT)
            * OMR_CANONICAL_WIDTH
        )),
    )

    x1 = max(0, cx - radius_px)
    x2 = min(gray.shape[1], cx + radius_px + 1)
    y1 = max(0, cy - radius_px)
    y2 = min(gray.shape[0], cy + radius_px + 1)

    roi = gray[y1:y2, x1:x2]
    if roi.size == 0:
        return 0.0

    yy, xx = np.ogrid[:roi.shape[0], :roi.shape[1]]
    center_x = (roi.shape[1] - 1) / 2.0
    center_y = (roi.shape[0] - 1) / 2.0
    mask = (
        (xx - center_x) ** 2
        + (yy - center_y) ** 2
        <= (min(roi.shape) * 0.42) ** 2
    )

    pixels = roi[mask]
    if pixels.size == 0:
        return 0.0

    return float(np.mean(pixels < threshold))


def _square_dark_ratio(gray, x_pt, y_pt, size_pt, threshold=175):
    center_x_pt = x_pt + (size_pt / 2.0)
    center_y_pt = y_pt + (size_pt / 2.0)
    cx, cy = _pt_to_px(center_x_pt, center_y_pt)

    half_px = max(
        1,
        int(round(
            (size_pt * 0.28 / PAGE_WIDTH_PT)
            * OMR_CANONICAL_WIDTH
        )),
    )

    roi = gray[
        max(0, cy - half_px): min(gray.shape[0], cy + half_px + 1),
        max(0, cx - half_px): min(gray.shape[1], cx + half_px + 1),
    ]

    if roi.size == 0:
        return 0.0

    return float(np.mean(roi < threshold))


def _read_form_code(gray, total_pages):
    bits = []

    for index in range(FORM_CODE_BITS):
        x = FORM_CODE_START_X_PT + (index * FORM_CODE_SPACING_PT)
        ratio = _square_dark_ratio(
            gray,
            x,
            FORM_CODE_Y_PT,
            FORM_CODE_CELL_PT,
        )
        bits.append(1 if ratio >= 0.45 else 0)

    return _decode_form_bits(bits, total_pages)


def _read_applicant_id(gray):
    digits = []

    for column in range(OMR_APP_ID_DIGITS):
        x = APP_ID_START_X_PT + (column * APP_ID_COL_SPACING_PT)
        scores = []

        for digit in range(10):
            y = APP_ID_TOP_Y_PT - (digit * APP_ID_ROW_SPACING_PT)
            scores.append(
                _dark_ratio(
                    gray,
                    x,
                    y,
                    APP_ID_BUBBLE_RADIUS_PT,
                )
            )

        best_digit = int(np.argmax(scores))
        best_score = scores[best_digit]
        second_score = sorted(scores, reverse=True)[1]

        if best_score < 0.55 or (best_score - second_score) < 0.18:
            raise OMRScanError(
                'Applicant ID bubbles are unclear. '
                'Retake the photo with better lighting.',
                code='APPLICANT_ID_UNCLEAR',
            )

        digits.append(str(best_digit))

    return int(''.join(digits))


def _read_answer(gray, local_index):
    column = local_index // OMR_ROWS_PER_COLUMN
    row = local_index % OMR_ROWS_PER_COLUMN

    base_x = ANSWER_BLOCK_X_PT[column]
    y = ANSWER_START_Y_PT - (row * ANSWER_ROW_SPACING_PT)

    ratios = []
    for offset in ANSWER_BUBBLE_OFFSETS_PT:
        ratios.append(
            _dark_ratio(
                gray,
                base_x + offset,
                y,
                ANSWER_BUBBLE_RADIUS_PT,
            )
        )

    marked = [
        index
        for index, ratio in enumerate(ratios)
        if ratio >= 0.30
    ]

    if len(marked) == 1:
        selected_index = marked[0]
        sorted_ratios = sorted(ratios, reverse=True)
        confidence = max(
            0.0,
            min(
                1.0,
                0.55
                + (sorted_ratios[0] - sorted_ratios[1])
                + (sorted_ratios[0] * 0.25),
            ),
        )
        return {
            'selected_answer': ANSWER_LABELS[selected_index],
            'status': 'OK',
            'confidence': round(confidence, 3),
            'fill_ratios': {
                label: round(ratios[index], 3)
                for index, label in enumerate(ANSWER_LABELS)
            },
        }

    if len(marked) == 0:
        return {
            'selected_answer': None,
            'status': 'BLANK',
            'confidence': 0.0,
            'fill_ratios': {
                label: round(ratios[index], 3)
                for index, label in enumerate(ANSWER_LABELS)
            },
        }

    return {
        'selected_answer': None,
        'status': 'MULTIPLE',
        'confidence': 0.0,
        'fill_ratios': {
            label: round(ratios[index], 3)
            for index, label in enumerate(ANSWER_LABELS)
        },
    }


def scan_admission_omr_page(
    image_bytes,
    *,
    exam_id,
    schedule_id,
    questions,
):
    question_count = len(questions)
    total_pages = total_omr_pages(question_count)

    if total_pages == 0:
        raise OMRScanError(
            'The selected admission exam has no questions.',
            code='NO_QUESTIONS',
        )

    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)

    if image is None:
        raise OMRScanError(
            'The uploaded image could not be opened.',
            code='INVALID_IMAGE',
        )

    warped = _warp_to_canonical(image)
    gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
    gray = cv2.GaussianBlur(gray, (3, 3), 0)

    form = _read_form_code(gray, total_pages)

    if form['exam_id'] != int(exam_id):
        raise OMRScanError(
            'Wrong exam paper. This sheet belongs to a different admission exam.',
            code='WRONG_EXAM',
        )

    if form['schedule_id'] != int(schedule_id):
        raise OMRScanError(
            'Wrong batch paper. This sheet belongs to a different exam schedule.',
            code='WRONG_SCHEDULE',
        )

    page_number = form['page_number']
    if page_number < 1 or page_number > total_pages:
        raise OMRScanError(
            'The page number on this OMR sheet is invalid.',
            code='INVALID_PAGE',
        )

    applicant_id = _read_applicant_id(gray)

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[
        page_start: page_start + OMR_ITEMS_PER_PAGE
    ]

    answers = []
    issues = []

    for local_index, question in enumerate(page_questions):
        detected = _read_answer(gray, local_index)

        answer = {
            'question': question.id,
            'order': question.order,
            **detected,
        }
        answers.append(answer)

        if detected['status'] != 'OK':
            issues.append({
                'question': question.id,
                'order': question.order,
                'status': detected['status'],
            })

    return {
        'applicant_id': applicant_id,
        'exam_id': form['exam_id'],
        'schedule_id': form['schedule_id'],
        'page_number': page_number,
        'total_pages': total_pages,
        'question_count': question_count,
        'answers': answers,
        'issues': issues,
    }
