import math
import random
from types import SimpleNamespace
from unittest import mock

import cv2
import numpy as np
import qrcode
from django.test import SimpleTestCase

from . import academic_omr as omr
from . import standardized_omr as standardized
from .capture_readiness import check_capture
from .omr_geometry import find_square_marks


SCALE = 2
PHOTO_W, PHOTO_H = 1944, 2592
LETTERS = 'ABCD'


def page_point(x_pt, y_pt):
    x, y = omr._pt_to_px(x_pt, y_pt)
    return int(x * SCALE), int(y * SCALE)


def draw_sheet(item_count=50, seed=4, with_qr=True):
    """A clean copy of the printed sheet, without the PDF renderer."""
    rng = random.Random(seed)
    sheet = np.full(
        (omr.OMR_CANONICAL_HEIGHT * SCALE, omr.OMR_CANONICAL_WIDTH * SCALE, 3),
        250, np.uint8,
    )
    for x_pt, y_pt in (
        (omr.REG_LEFT_X_PT, omr.REG_TOP_Y_PT),
        (omr.REG_RIGHT_X_PT, omr.REG_TOP_Y_PT),
        (omr.REG_LEFT_X_PT, omr.REG_BOTTOM_Y_PT),
        (omr.REG_RIGHT_X_PT, omr.REG_BOTTOM_Y_PT),
    ):
        cv2.rectangle(
            sheet, page_point(x_pt, y_pt + omr.REG_MARK_SIZE_PT),
            page_point(x_pt + omr.REG_MARK_SIZE_PT, y_pt), (0, 0, 0), -1,
        )

    if with_qr:
        qr = qrcode.QRCode(
            error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=8, border=2,
        )
        qr.add_data(omr._qr_payload('angle-test', 1, 1))
        qr.make(fit=True)
        code = np.array(qr.make_image(fill_color='black', back_color='white').convert('L'))
        left, top = page_point(
            omr.PAGE_WIDTH_PT - omr.ACADEMIC_QR_RIGHT_PT - omr.ACADEMIC_QR_SIZE_PT,
            omr.PAGE_HEIGHT_PT - omr.ACADEMIC_QR_TOP_PT,
        )
        side = int(omr.ACADEMIC_QR_SIZE_PT * omr.OMR_CANONICAL_WIDTH / omr.PAGE_WIDTH_PT * SCALE)
        code = cv2.resize(code, (side, side), interpolation=cv2.INTER_NEAREST)
        sheet[top:top + side, left:left + side] = code[:, :, None]

    bases, rows, spacing = omr._academic_answer_page_layout(item_count)
    radius = int(omr.ANSWER_BUBBLE_RADIUS_PT * omr.OMR_CANONICAL_WIDTH / omr.PAGE_WIDTH_PT * SCALE)
    truth = {}
    for index in range(item_count):
        y_pt = omr.ANSWER_START_Y_PT - (index % rows) * spacing
        choice = rng.randrange(4)
        truth[index + 1] = LETTERS[choice]
        for option, offset in enumerate(omr.ANSWER_BUBBLE_OFFSETS_PT):
            centre = page_point(bases[index // rows] + offset, y_pt)
            cv2.circle(sheet, centre, radius, (40, 40, 40), 2, cv2.LINE_AA)
            if option == choice:
                cv2.circle(sheet, centre, radius - 2, (45, 45, 45), -1, cv2.LINE_AA)
    return sheet, truth


def photograph(sheet, roll=0, pitch=0, yaw=0, fill=0.9, desk=(70, 72, 78)):
    """Where a pinhole camera would see the page, as a phone JPEG."""
    height, width = sheet.shape[:2]
    corners = np.array(
        [[-width, -height, 0], [width, -height, 0], [width, height, 0], [-width, height, 0]],
        float,
    ) / 2
    r, p, y = (math.radians(value) for value in (roll, pitch, yaw))
    turn = np.array([[math.cos(r), -math.sin(r), 0], [math.sin(r), math.cos(r), 0], [0, 0, 1]])
    tip = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]])
    lean = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    world = (lean @ tip @ turn @ corners.T).T

    focal = 1900.0
    distance = max(width, height) * 12.0
    while True:
        depth = distance + world[:, 2]
        quad = np.stack([
            PHOTO_W / 2 + focal * world[:, 0] / depth,
            PHOTO_H / 2 + focal * world[:, 1] / depth,
        ], axis=1)
        reach = max(
            np.abs(quad[:, 0] - PHOTO_W / 2).max() / (PHOTO_W / 2),
            np.abs(quad[:, 1] - PHOTO_H / 2).max() / (PHOTO_H / 2),
        )
        if reach >= fill or distance <= max(width, height):
            break
        distance *= 0.98

    matrix = cv2.getPerspectiveTransform(
        np.float32([[0, 0], [width, 0], [width, height], [0, height]]),
        quad.astype(np.float32),
    )
    photo = cv2.warpPerspective(sheet, matrix, (PHOTO_W, PHOTO_H), borderValue=desk)
    photo = cv2.GaussianBlur(photo, (0, 0), 0.8)
    return cv2.imencode('.jpg', photo, [cv2.IMWRITE_JPEG_QUALITY, 92])[1].tobytes()


class AnyAngleScanTests(SimpleTestCase):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.sheet, cls.truth = draw_sheet()
        cls.questions = [
            SimpleNamespace(id=i, order=i, correct_answer=cls.truth[i], section=None)
            for i in range(1, 51)
        ]

    def assert_reads_every_answer(self, data):
        result = omr.scan_academic_omr_page(data, questions=self.questions)
        self.assertEqual(result['page_score'], 50)
        self.assertEqual(result['issues'], [])

    def test_turned_and_tilted_sheets_are_read(self):
        for roll, pitch, yaw in (
            (20, 0, 0), (45, 0, 0), (135, 0, 0), (200, 0, 0), (300, 0, 0),
            (0, 30, 0), (0, 0, 30), (30, 35, 0), (120, 25, 25), (250, 45, 0),
        ):
            with self.subTest(roll=roll, pitch=pitch, yaw=yaw):
                self.assert_reads_every_answer(
                    photograph(self.sheet, roll, pitch, yaw),
                )

    def test_upright_photo_keeps_the_original_alignment(self):
        data = photograph(self.sheet, roll=2, pitch=6)
        with mock.patch.object(omr, '_registered_at_any_angle') as any_angle:
            self.assert_reads_every_answer(data)
        any_angle.assert_not_called()

    def test_camera_preview_turns_ready_at_an_angle(self):
        photo = cv2.imdecode(
            np.frombuffer(photograph(self.sheet, 35, 20), np.uint8), cv2.IMREAD_COLOR,
        )
        small = cv2.resize(photo, None, fx=0.62, fy=0.62, interpolation=cv2.INTER_AREA)
        preview = cv2.imencode('.jpg', small, [cv2.IMWRITE_JPEG_QUALITY, 85])[1].tobytes()
        result = check_capture(preview, mode='academic')
        self.assertTrue(result['ready'], result)

    def test_wrong_alignment_gets_a_second_look(self):
        data = photograph(self.sheet, 30, 25)
        image = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
        warped, qr, _ = omr._registered_at_any_angle(image)
        # The QR still decodes, but the answer grid sits in the wrong place.
        shifted = cv2.warpAffine(
            warped, np.float32([[1, 0, 0], [0, 1, 40]]),
            (warped.shape[1], warped.shape[0]), borderValue=(255, 255, 255),
        )
        result = omr.scan_academic_omr_page(
            data, questions=self.questions, registered=(shifted, qr),
        )
        self.assertEqual(result['page_score'], 50)

    def test_curled_paper_is_flattened(self):
        height, width = self.sheet.shape[:2]
        ys, xs = np.mgrid[0:height, 0:width].astype(np.float32)
        # About 2 mm of bend, more than the normal bubble search can reach.
        map_x = xs + 24 * np.sin(ys / height * math.pi * 1.3 + 3)
        map_y = ys + 14 * np.sin(xs / width * math.pi * 1.1 + 3)
        curled = cv2.remap(self.sheet, map_x, map_y, cv2.INTER_LINEAR, borderValue=(250, 250, 250))
        for roll, pitch in ((0, 0), (30, 20)):
            with self.subTest(roll=roll, pitch=pitch):
                self.assert_reads_every_answer(photograph(curled, roll, pitch))

    def test_flat_page_is_not_reshaped(self):
        data = photograph(self.sheet, roll=2, pitch=6)
        with mock.patch.object(omr, '_flattened_page') as flatten:
            self.assert_reads_every_answer(data)
        flatten.assert_not_called()

    def test_small_webcam_frame_is_read_at_an_angle(self):
        photo = cv2.imdecode(
            np.frombuffer(photograph(self.sheet, 30, 15), np.uint8), cv2.IMREAD_COLOR,
        )
        frame = cv2.resize(photo, None, fx=0.40, fy=0.40, interpolation=cv2.INTER_AREA)
        self.assert_reads_every_answer(cv2.imencode('.jpg', frame)[1].tobytes())

    def test_sheet_without_a_readable_qr_is_never_read(self):
        sheet, _ = draw_sheet(with_qr=False)
        with self.assertRaises(omr.AcademicOMRScanError) as caught:
            omr.scan_academic_omr_page(
                photograph(sheet, 30, 20), questions=self.questions,
            )
        self.assertTrue(caught.exception.code.startswith('QR'))

    def test_sheet_with_a_missing_corner_mark_is_not_guessed(self):
        sheet = self.sheet.copy()
        x, y = page_point(omr.REG_LEFT_X_PT, omr.REG_BOTTOM_Y_PT + omr.REG_MARK_SIZE_PT)
        sheet[y - 6:y + 70, x - 6:x + 70] = 250
        with self.assertRaises(omr.AcademicOMRScanError):
            omr.scan_academic_omr_page(
                photograph(sheet, 30, 20), questions=self.questions,
            )

    def test_squares_on_a_desk_are_not_taken_for_a_sheet(self):
        desk = np.full((1200, 900, 3), 70, np.uint8)
        for x, y in ((100, 100), (700, 150), (120, 950), (680, 1000)):
            cv2.rectangle(desk, (x, y), (x + 40, y + 40), (10, 10, 10), -1)
        data = cv2.imencode('.jpg', desk)[1].tobytes()
        with self.assertRaises(omr.AcademicOMRScanError):
            omr.scan_academic_omr_page(data, questions=self.questions)

    def test_mark_search_finds_all_four_at_a_steep_view(self):
        photo = cv2.imdecode(
            np.frombuffer(photograph(self.sheet, 75, 45), np.uint8), cv2.IMREAD_GRAYSCALE,
        )
        self.assertGreaterEqual(len(find_square_marks(photo)), 4)


def draw_demo_sheet(page=1, seed=4):
    """OptiQ's OSAS demo layout: four ArUco markers and its bubble grid."""
    rng = random.Random(seed)
    template = standardized._demo_sheet_template(
        standardized.get_standardized_template('DAT_L2_FORM_C'),
    )
    sheet = np.full(
        (standardized.CANONICAL_HEIGHT * SCALE, standardized.CANONICAL_WIDTH * SCALE, 3),
        250, np.uint8,
    )
    dictionary = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_5X5_1000)
    side = standardized.DEMO_MARKER_SIZE * SCALE
    for marker_id, (x, y) in zip(
        standardized.DEMO_MARKER_IDS[page], standardized.DEMO_MARKER_ORIGINS,
    ):
        marker = cv2.aruco.generateImageMarker(dictionary, marker_id, side)
        sheet[y * SCALE:y * SCALE + side, x * SCALE:x * SCALE + side] = marker[:, :, None]

    truth = {}
    for section in template['sections']:
        if section['page_number'] != page:
            continue
        for block in section['blocks']:
            for offset in range(block['count']):
                y = int((block['y_start'] + offset * block['y_step']) * SCALE)
                choice = rng.randrange(len(block['xs']))
                truth[(section['title'], block['start_item'] + offset)] = choice + 1
                for index, x in enumerate(block['xs']):
                    centre = (int(x * SCALE), y)
                    cv2.circle(sheet, centre, 9 * SCALE, (70, 70, 70), 2, cv2.LINE_AA)
                    if index == choice:
                        cv2.circle(sheet, centre, 15, (55, 55, 55), -1, cv2.LINE_AA)
    return sheet, truth


class AnyAngleDemoSheetTests(SimpleTestCase):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.sheet, cls.truth = draw_demo_sheet()

    def assert_reads_every_answer(self, data):
        result = standardized.scan_standardized_omr_page(data, page_number=1)
        read = 0
        for section in result['sections']:
            for answer in section['answers']:
                self.assertEqual(answer['status'], 'OK')
                self.assertEqual(
                    answer['selected_index'],
                    self.truth[(section['section'], answer['item'])],
                )
                read += 1
        self.assertEqual(read, len(self.truth))

    def test_turned_and_tilted_demo_sheets_are_read(self):
        for roll, pitch, yaw in ((30, 0, 0), (135, 25, 25), (250, 45, 0)):
            with self.subTest(roll=roll, pitch=pitch, yaw=yaw):
                self.assert_reads_every_answer(
                    photograph(self.sheet, roll, pitch, yaw),
                )

    def test_far_tilted_page_is_found_by_the_zoomed_search(self):
        data = photograph(self.sheet, 20, 45, 10, fill=0.55)
        image = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_GRAYSCALE)
        expected = set(standardized.DEMO_MARKER_IDS[1])
        self.assertEqual(
            set(standardized._zoomed_demo_markers(image, expected)), expected,
        )

    def test_two_copies_of_a_marker_are_rejected_at_double_size(self):
        data = photograph(self.sheet, 20, 30, fill=0.5)
        image = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_GRAYSCALE)
        doubled = np.hstack([image, image])
        with self.assertRaises(standardized.StandardizedOMRScanError) as caught:
            standardized._zoomed_demo_markers(doubled, set(standardized.DEMO_MARKER_IDS[1]))
        self.assertEqual(caught.exception.code, 'DEMO_MARKERS_AMBIGUOUS')
