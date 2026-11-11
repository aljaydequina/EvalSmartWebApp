from functools import lru_cache

import cv2
import numpy as np


CANONICAL_WIDTH = 1200
CANONICAL_HEIGHT = 1650

# The official DAT sheet already contains letters inside the bubbles. A blank
# bubble therefore contains some dark ink even when the applicant did not mark
# it. Detection is intentionally conservative: printed letters, circle outlines,
# shadows, dust, and tiny specks should remain BLANK; weak evidence becomes
# UNCLEAR instead of being guessed as an answer.
MARK_THRESHOLD_MIN = 0.42
MARK_THRESHOLD_MAX = 0.58
UNCLEAR_THRESHOLD_MIN = 0.20
MIN_MARK_MARGIN = 0.12

# Additional evidence required for a real mark. A filled/shaded bubble changes
# a meaningful part of the bubble centre, whereas the pre-printed option letter
# usually changes only thin strokes.
MIN_MEDIAN_DROP = 24.0
MIN_MEAN_DROP = 18.0
MIN_CLEAN_COVERAGE = 0.22
# A printed glyph may darken half of the core. A shaded bubble must also
# darken the lighter core pixels, with comparable contrast across the area.
MIN_BROAD_DROP = 24.0
MIN_WEAK_BROAD_DROP = 18.0
MIN_FILL_UNIFORMITY = 0.65

# Extremely blurry captures are rejected before answer extraction. The existing
# template-match guard remains the primary alignment check.
MIN_FOCUS_SCORE = 28.0

# Bubble-outline detection is used only to refine/snap the stored template
# coordinates after the photographed page has been perspective corrected.
BUBBLE_SNAP_DISTANCE = 18.0

# A page must align with enough printed bubble centres before any answers are
# accepted. This prevents a wrong DAT page, a sideways/upside-down sheet, or a
# badly cropped/blurred capture from being treated as a valid scan.
MIN_TEMPLATE_MATCH = 0.70
MIN_PAGE_MATCH_MARGIN = 0.08


class StandardizedOMRScanError(Exception):
    def __init__(self, message, code='STANDARDIZED_SCAN_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


def _regular_labels(item_number, choice_count):
    if choice_count == 3:
        return ('A', 'B', 'C')
    if choice_count == 4:
        return (
            ('A', 'B', 'C', 'D')
            if item_number % 2 == 1
            else ('F', 'G', 'H', 'J')
        )
    if choice_count == 5:
        return (
            ('A', 'B', 'C', 'D', 'E')
            if item_number % 2 == 1
            else ('F', 'G', 'H', 'J', 'K')
        )
    return tuple(str(i + 1) for i in range(choice_count))


def _grid_block(start_item, count, xs, y_start, y_step, *, label_mode='regular'):
    return {
        'start_item': start_item,
        'count': count,
        'xs': tuple(float(x) for x in xs),
        'y_start': float(y_start),
        'y_step': float(y_step),
        'label_mode': label_mode,
    }


def _section(title, page_number, blocks):
    return {
        'title': title,
        'page_number': page_number,
        'blocks': blocks,
    }


# DAT Level 2, Form C answer-document template.
#
# The positions below are intentionally approximate "anchor" coordinates.
# After perspective correction the scanner searches for the printed bubble
# outline close to each anchor and snaps to the detected centre. This makes
# the scanner less sensitive to small camera/paper distortions while keeping
# the official standardized answer document unchanged.
#
# SAMPLE boxes are deliberately excluded from every block.
DAT_LEVEL_2_FORM_C = {
    'code': 'DAT_L2_FORM_C',
    'name': 'Differential Aptitude Tests - Level 2, Form C',
    'page_count': 2,
    'sections': [
        # PAGE 1 ----------------------------------------------------------
        _section('Verbal Reasoning', 1, [
            _grid_block(1, 5, (256, 279, 302, 324, 348), 241, 22.8),
            _grid_block(6, 7, (416, 439, 462, 484, 508), 198, 22.7),
            _grid_block(13, 7, (574, 597, 620, 642, 666), 201, 22.7),
            _grid_block(20, 7, (733, 756, 779, 801, 826), 205, 22.4),
            _grid_block(27, 7, (893, 915, 938, 961, 984), 209, 22.3),
            _grid_block(34, 7, (1049, 1071, 1093, 1115, 1138), 214, 22.3),
        ]),
        _section('Numerical Reasoning', 1, [
            _grid_block(1, 5, (250, 273, 296, 319, 343), 425.6, 23.3),
            _grid_block(6, 7, (411, 434, 458, 480, 504), 381.8, 23.4),
            _grid_block(13, 7, (571, 594, 617, 639, 663), 385.1, 23.5),
            _grid_block(20, 7, (731, 754, 777, 800, 824), 388.0, 23.4),
            _grid_block(27, 7, (893, 916, 939, 961, 985), 391.1, 23.3),
            _grid_block(34, 7, (1050, 1072, 1095, 1116, 1139), 395.2, 22.9),
        ]),
        _section('Abstract Reasoning', 1, [
            _grid_block(1, 5, (246, 269, 293, 316, 340), 613.3, 23.6),
            _grid_block(6, 7, (408, 432, 455, 478, 502), 571.0, 23.4),
            _grid_block(13, 7, (569, 592, 615, 637, 661), 573.7, 23.3),
            _grid_block(20, 7, (729, 752, 775, 797, 822), 577.0, 23.3),
            _grid_block(27, 7, (890, 914, 937, 960, 984), 578.9, 23.2),
            _grid_block(34, 7, (1049, 1072, 1095, 1117, 1141), 580.9, 23.2),
        ]),
        _section('Perceptual Speed and Accuracy - Part 2', 1, [
            _grid_block(1, 15, (77, 101, 124, 147, 171), 797, 48.2, label_mode='position'),
            _grid_block(16, 15, (239, 262, 286, 309, 333), 800, 48.3, label_mode='position'),
            _grid_block(31, 14, (399, 422, 445, 469, 492), 803, 48.4, label_mode='position'),
            _grid_block(45, 14, (558, 581, 604, 628, 651), 807, 48.4, label_mode='position'),
            _grid_block(59, 14, (717, 740, 764, 787, 810), 810, 48.2, label_mode='position'),
            _grid_block(73, 14, (877, 900, 924, 947, 970), 813, 48.2, label_mode='position'),
            _grid_block(87, 14, (1038, 1061, 1084, 1108, 1131), 815, 48.2, label_mode='position'),
        ]),

        # PAGE 2 ----------------------------------------------------------
        _section('Mechanical Reasoning', 2, [
            _grid_block(1, 10, (224, 247, 269), 332, 23.8),
            _grid_block(11, 10, (396, 418, 441), 331, 24.1),
            _grid_block(21, 10, (568, 591, 614), 333, 24.1),
            _grid_block(31, 10, (739, 761, 784), 331, 24.1),
            _grid_block(41, 10, (914, 936, 959), 332, 23.8),
            _grid_block(51, 10, (1082, 1105, 1126), 332, 23.5),
        ]),
        _section('Space Relations', 2, [
            _grid_block(1, 10, (235, 258, 282, 304), 665, 23.8),
            _grid_block(11, 10, (444, 467, 490, 512), 666, 23.8),
            _grid_block(21, 10, (647, 669, 692, 714), 666, 23.8),
            _grid_block(31, 10, (850, 873, 896, 919), 664, 23.8),
            _grid_block(41, 10, (1056, 1079, 1103, 1125), 663, 23.7),
        ]),
        _section('Spelling', 2, [
            _grid_block(1, 8, (237, 260, 282, 305), 998.3, 23.8),
            _grid_block(9, 8, (442, 465, 488, 510), 998.3, 23.8),
            _grid_block(17, 8, (645, 667, 689, 711), 998.3, 23.8),
            _grid_block(25, 8, (852, 875, 899, 921), 998.3, 23.8),
            _grid_block(33, 8, (1057, 1081, 1103, 1126), 998.3, 23.8),
        ]),
        _section('Language Usage', 2, [
            _grid_block(1, 8, (263, 285, 308, 330, 354), 1285.2, 23.8),
            _grid_block(9, 8, (458, 480, 503, 525, 549), 1285.2, 23.8),
            _grid_block(17, 8, (654, 676, 699, 721, 744), 1285.2, 23.8),
            _grid_block(25, 8, (847, 870, 893, 915, 939), 1285.2, 23.8),
            _grid_block(33, 8, (1041, 1062, 1085, 1107, 1130), 1285.2, 23.8),
        ]),
    ],
}


TEMPLATES = {
    DAT_LEVEL_2_FORM_C['code']: DAT_LEVEL_2_FORM_C,
}


def get_standardized_template(template_code):
    template = TEMPLATES.get(str(template_code or '').strip().upper())
    if template is None:
        raise StandardizedOMRScanError(
            'Unsupported standardized OMR template.',
            code='STANDARDIZED_TEMPLATE_NOT_FOUND',
        )
    return template


def _order_points(points):
    pts = np.asarray(points, dtype=np.float32)
    centre = pts.mean(axis=0)
    # Sum/difference extrema can select the same vertex twice at 45 degrees.
    ordered = pts[np.argsort(np.arctan2(pts[:, 1] - centre[1], pts[:, 0] - centre[0]))]
    return np.roll(ordered, -int(np.argmin(ordered.sum(axis=1))), axis=0)


def _robust_linear_fit(independent, dependent, *, iterations=5):
    x = np.asarray(independent, dtype=np.float64)
    y = np.asarray(dependent, dtype=np.float64)

    valid = np.isfinite(x) & np.isfinite(y)
    x = x[valid]
    y = y[valid]

    if x.size < 20:
        raise StandardizedOMRScanError(
            'The paper edges are not clear enough. Use a contrasting background.',
            code='PAPER_EDGE_UNCLEAR',
        )

    for _ in range(iterations):
        slope, intercept = np.polyfit(x, y, 1)
        residual = y - (slope * x + intercept)
        median = np.median(residual)
        mad = np.median(np.abs(residual - median)) + 1e-6
        tolerance = max(5.0, 3.5 * 1.4826 * mad)
        keep = np.abs(residual - median) <= tolerance

        if keep.sum() == x.size:
            break
        if keep.sum() < 20:
            break

        x = x[keep]
        y = y[keep]

    slope, intercept = np.polyfit(x, y, 1)
    return float(slope), float(intercept)


def _paper_mask(image):
    """
    Segment the light/neutral standardized answer sheet from the surrounding
    desk/background. A small downscaled image keeps this fast enough for
    webcam/mobile captures.
    """
    height, width = image.shape[:2]
    small_width = 384
    small_height = max(256, int(round(height * small_width / width)))

    small = cv2.resize(
        image,
        (small_width, small_height),
        interpolation=cv2.INTER_AREA,
    )

    hsv = cv2.cvtColor(small, cv2.COLOR_BGR2HSV)
    lab = cv2.cvtColor(small, cv2.COLOR_BGR2LAB)

    samples = lab.reshape((-1, 3)).astype(np.float32)
    criteria = (
        cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER,
        25,
        0.5,
    )

    # OpenCV k-means uses a random initializer. Without a fixed seed the
    # exact same captured sheet can occasionally produce a different paper
    # mask and therefore a different perspective warp. Keep this deterministic
    # so repeated scans of the same image align the same way.
    cv2.setRNGSeed(11)
    _, labels_flat, _ = cv2.kmeans(
        samples,
        5,
        None,
        criteria,
        2,
        cv2.KMEANS_PP_CENTERS,
    )
    labels = labels_flat.reshape((small_height, small_width))

    selected_clusters = []
    saturation = hsv[:, :, 1]
    brightness = hsv[:, :, 2]

    for cluster in range(5):
        pixels = labels == cluster
        if not np.any(pixels):
            continue

        mean_saturation = float(saturation[pixels].mean())
        mean_brightness = float(brightness[pixels].mean())

        # Cream/white paper remains relatively neutral even when a shadow is
        # cast over the page. Brown desks and coloured objects are excluded.
        if mean_saturation < 60 and mean_brightness > 105:
            selected_clusters.append(cluster)

    if not selected_clusters:
        raise StandardizedOMRScanError(
            'The answer sheet could not be separated from the background.',
            code='PAPER_NOT_FOUND',
        )

    mask = np.isin(labels, selected_clusters).astype(np.uint8) * 255
    mask = cv2.morphologyEx(
        mask,
        cv2.MORPH_CLOSE,
        np.ones((9, 9), np.uint8),
        iterations=2,
    )

    count, components, stats, _ = cv2.connectedComponentsWithStats(
        (mask > 0).astype(np.uint8),
        8,
    )

    if count <= 1:
        raise StandardizedOMRScanError(
            'The answer sheet could not be detected.',
            code='PAPER_NOT_FOUND',
        )

    largest = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    component = (components == largest).astype(np.uint8) * 255

    return cv2.resize(
        component,
        (width, height),
        interpolation=cv2.INTER_NEAREST,
    )


def _intersect_x_of_y_with_y_of_x(x_slope, x_intercept, y_slope, y_intercept):
    denominator = 1.0 - (x_slope * y_slope)
    if abs(denominator) < 1e-8:
        raise StandardizedOMRScanError(
            'The paper edges could not be aligned.',
            code='PAPER_EDGE_UNCLEAR',
        )

    x = (x_slope * y_intercept + x_intercept) / denominator
    y = y_slope * x + y_intercept
    return [x, y]


def _detect_page_quad_from_mask(image):
    mask = _paper_mask(image)
    height, width = mask.shape[:2]

    contours, _ = cv2.findContours(
        mask,
        cv2.RETR_EXTERNAL,
        cv2.CHAIN_APPROX_NONE,
    )
    if not contours:
        raise StandardizedOMRScanError(
            'The answer sheet could not be detected.',
            code='PAPER_NOT_FOUND',
        )

    contour = max(contours, key=cv2.contourArea)
    image_area = float(height * width)
    if cv2.contourArea(contour) < image_area * 0.45:
        raise StandardizedOMRScanError(
            'Move the camera back so the complete answer sheet is visible.',
            code='PAPER_TOO_SMALL',
        )

    points = contour[:, 0, :]

    top = points[
        (points[:, 1] < height * 0.16)
        & (points[:, 0] > width * 0.03)
        & (points[:, 0] < width * 0.95)
    ]
    bottom = points[
        (points[:, 1] > height * 0.82)
        & (points[:, 0] > width * 0.01)
        & (points[:, 0] < width * 0.98)
    ]
    left = points[
        (points[:, 0] < width * 0.12)
        & (points[:, 1] > height * 0.03)
        & (points[:, 1] < height * 0.98)
    ]
    right = points[
        (points[:, 0] > width * 0.80)
        & (points[:, 0] < width * 0.985)
        & (points[:, 1] > height * 0.04)
        & (points[:, 1] < height * 0.98)
    ]

    # top/bottom: y = a*x + b
    top_slope, top_intercept = _robust_linear_fit(top[:, 0], top[:, 1])
    bottom_slope, bottom_intercept = _robust_linear_fit(
        bottom[:, 0],
        bottom[:, 1],
    )

    # left/right: x = a*y + b
    left_slope, left_intercept = _robust_linear_fit(left[:, 1], left[:, 0])
    right_slope, right_intercept = _robust_linear_fit(
        right[:, 1],
        right[:, 0],
    )

    quad = np.float32([
        _intersect_x_of_y_with_y_of_x(
            left_slope,
            left_intercept,
            top_slope,
            top_intercept,
        ),
        _intersect_x_of_y_with_y_of_x(
            right_slope,
            right_intercept,
            top_slope,
            top_intercept,
        ),
        _intersect_x_of_y_with_y_of_x(
            right_slope,
            right_intercept,
            bottom_slope,
            bottom_intercept,
        ),
        _intersect_x_of_y_with_y_of_x(
            left_slope,
            left_intercept,
            bottom_slope,
            bottom_intercept,
        ),
    ])

    quad[:, 0] = np.clip(quad[:, 0], 0, width - 1)
    quad[:, 1] = np.clip(quad[:, 1], 0, height - 1)
    return quad


def _detect_page_quad_legacy(image):
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (7, 7), 0)
    edges = cv2.Canny(blurred, 45, 135)
    edges = cv2.dilate(edges, np.ones((5, 5), np.uint8), iterations=1)

    contours, _ = cv2.findContours(
        edges,
        cv2.RETR_LIST,
        cv2.CHAIN_APPROX_SIMPLE,
    )

    image_area = float(image.shape[0] * image.shape[1])
    for contour in sorted(contours, key=cv2.contourArea, reverse=True):
        area = cv2.contourArea(contour)
        # A diagonal or off-centre page occupies less of the frame. Focus and
        # the full bubble-template match still decide whether it is readable.
        if area < image_area * 0.10:
            continue

        perimeter = cv2.arcLength(contour, True)
        approx = cv2.approxPolyDP(contour, 0.02 * perimeter, True)
        if len(approx) == 4 and cv2.isContourConvex(approx):
            return _order_points(approx.reshape(4, 2))

    raise StandardizedOMRScanError(
        'The complete answer sheet could not be detected. Keep all paper edges visible.',
        code='PAPER_NOT_FOUND',
    )


def _detect_page_quad(image):
    try:
        return _detect_page_quad_from_mask(image)
    except StandardizedOMRScanError:
        return _detect_page_quad_legacy(image)


def _warp_document(image, source=None):
    if source is None:
        source = _detect_page_quad(image)
    destination = np.float32([
        [0, 0],
        [CANONICAL_WIDTH - 1, 0],
        [CANONICAL_WIDTH - 1, CANONICAL_HEIGHT - 1],
        [0, CANONICAL_HEIGHT - 1],
    ])

    matrix = cv2.getPerspectiveTransform(source, destination)
    return cv2.warpPerspective(
        image,
        matrix,
        (CANONICAL_WIDTH, CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR,
        borderValue=(255, 255, 255),
    )


def _detect_bubble_centres(gray):
    blurred = cv2.GaussianBlur(gray, (3, 3), 0)
    circles = cv2.HoughCircles(
        blurred,
        cv2.HOUGH_GRADIENT,
        dp=1.10,
        minDist=10,
        param1=100,
        param2=16,
        minRadius=7,
        maxRadius=12,
    )

    if circles is None:
        return np.empty((0, 2), dtype=np.float32)

    return np.asarray(circles[0, :, :2], dtype=np.float32)


def _snap_bubble_centre(x, y, centres):
    if centres.size == 0:
        return float(x), float(y), False

    dx = centres[:, 0] - float(x)
    dy = centres[:, 1] - float(y)
    distances = np.sqrt((dx * dx) + (dy * dy))
    nearest = int(np.argmin(distances))

    if distances[nearest] <= BUBBLE_SNAP_DISTANCE:
        return (
            float(centres[nearest, 0]),
            float(centres[nearest, 1]),
            True,
        )

    return float(x), float(y), False


# Every bubble of the same size uses the same masks, so build each one once
# instead of thousands of times per page. Callers must not modify them.
@lru_cache(maxsize=64)
def _annulus_mask(shape, radius, background_radius):
    yy_bg, xx_bg = np.ogrid[:shape[0], :shape[1]]
    bg_cx = (shape[1] - 1) / 2.0
    bg_cy = (shape[0] - 1) / 2.0
    bg_distance_sq = (xx_bg - bg_cx) ** 2 + (yy_bg - bg_cy) ** 2
    mask = (
        (bg_distance_sq >= (radius * 1.25) ** 2)
        & (bg_distance_sq <= (background_radius * 0.95) ** 2)
    )
    mask.flags.writeable = False
    return mask


@lru_cache(maxsize=64)
def _core_mask(shape, radius):
    yy, xx = np.ogrid[:shape[0], :shape[1]]
    cx = (shape[1] - 1) / 2.0
    cy = (shape[0] - 1) / 2.0
    mask = (xx - cx) ** 2 + (yy - cy) ** 2 <= (radius * 0.70) ** 2
    mask.flags.writeable = False
    return mask


def _bubble_metrics(gray, x, y, *, radius=9):
    """
    Measure one standardized bubble while ignoring the printed option letter
    and the circle outline as much as possible.

    We measure local paper contrast, the lighter core pixels, median/mean
    darkness, and cleaned dark-pixel coverage. Broad shading darkens the
    lighter pixels as well; printed glyphs leave white gaps in that region.

    Even a thick printed glyph can have a high median drop. Contrast across
    the lighter pixels and the median must agree before accepting a mark.
    """
    x = int(round(x))
    y = int(round(y))
    radius = int(radius)

    background_radius = max(radius + 7, int(round(radius * 2.30)))
    bx1 = max(0, x - background_radius)
    bx2 = min(gray.shape[1], x + background_radius + 1)
    by1 = max(0, y - background_radius)
    by2 = min(gray.shape[0], y + background_radius + 1)
    background_roi = gray[by1:by2, bx1:bx2]

    empty = {
        'score': 0.0,
        'upper_drop': 0.0,
        'fill_uniformity': 0.0,
        'median_drop': 0.0,
        'mean_drop': 0.0,
        'clean_coverage': 0.0,
        'soft_coverage': 0.0,
        'largest_component': 0.0,
    }
    if background_roi.size == 0:
        return empty

    annulus = background_roi[
        _annulus_mask(background_roi.shape, radius, background_radius)
    ]
    if annulus.size < 20:
        annulus = background_roi.reshape(-1)

    local_background = float(np.percentile(annulus, 88))

    x1 = max(0, x - radius)
    x2 = min(gray.shape[1], x + radius + 1)
    y1 = max(0, y - radius)
    y2 = min(gray.shape[0], y + radius + 1)
    roi = gray[y1:y2, x1:x2]
    if roi.size == 0:
        return empty

    # Ignore most of the printed circle outline. The option letter remains
    # inside this region, so morphology and median contrast are both used.
    core = _core_mask(roi.shape, radius)
    core_pixels = roi[core].astype(np.float32)
    if core_pixels.size == 0:
        return empty

    median_value = float(np.median(core_pixels))
    mean_value = float(np.mean(core_pixels))
    median_drop = max(0.0, local_background - median_value)
    mean_drop = max(0.0, local_background - mean_value)
    upper_drop = max(0.0, local_background - float(np.percentile(core_pixels, 80)))
    fill_uniformity = upper_drop / max(1.0, median_drop)

    dark_threshold = max(
        45.0,
        min(235.0, local_background - max(18.0, min(45.0, upper_drop * 0.65))),
    )
    dark = (
        (roi < dark_threshold).astype(np.uint8)
        * core.astype(np.uint8)
        * 255
    )

    # Morphology supplies supporting evidence; thick printed letters may
    # survive it, so broad contrast is also required by the mark classifier.
    opened_soft = cv2.morphologyEx(
        dark,
        cv2.MORPH_OPEN,
        np.ones((3, 3), np.uint8),
    )
    opened_clean = cv2.morphologyEx(
        dark,
        cv2.MORPH_OPEN,
        np.ones((5, 5), np.uint8),
    )

    denominator = int(core.sum())
    if denominator <= 0:
        return empty

    soft_coverage = float(
        np.count_nonzero(opened_soft) / denominator
    )
    clean_coverage = float(
        np.count_nonzero(opened_clean) / denominator
    )

    component_count, _, stats, _ = cv2.connectedComponentsWithStats(
        (opened_soft > 0).astype(np.uint8),
        8,
    )
    if component_count <= 1:
        largest_component = 0.0
    else:
        largest_component = float(
            stats[1:, cv2.CC_STAT_AREA].max() / denominator
        )

    broad_score = min(1.0, upper_drop / 60.0)
    mean_score = min(1.0, mean_drop / 85.0)

    # A true fill should score highly on multiple signals. Keeping the score
    # bounded to 0..1 also makes page-adaptive thresholds stable.
    score = (
        (broad_score * 0.65)
        + (mean_score * 0.15)
        + (clean_coverage * 0.20)
    )

    return {
        'score': float(min(1.0, max(0.0, score))),
        'upper_drop': upper_drop,
        'fill_uniformity': fill_uniformity,
        'median_drop': median_drop,
        'mean_drop': mean_drop,
        'clean_coverage': clean_coverage,
        'soft_coverage': soft_coverage,
        'largest_component': largest_component,
    }


def _block_offset(centres, block):
    """Fit the complete block, including its first/last columns and rows.

    Independent nearest-circle matches can jump one option when a page warp
    drifts by half a bubble spacing. Whole-block support disambiguates these
    repeated grids; filled/missed outlines are treated as bounded outliers.
    """
    expected = np.float32([
        (x, block['y_start'] + row * block['y_step'])
        for row in range(block['count']) for x in block['xs']
    ])
    nearby = centres[
        np.all(centres >= expected.min(axis=0) - 26, axis=1)
        & np.all(centres <= expected.max(axis=0) + 26, axis=1)
    ]
    if not nearby.size:
        return (0.0, 0.0)
    differences = nearby[None, :, :] - expected[:, None, :]
    offsets = differences.reshape(-1, 2)
    offsets = offsets[np.all(np.abs(offsets) <= 26, axis=1)]
    if not offsets.size:
        return (0.0, 0.0)
    votes, x_edges, y_edges = np.histogram2d(
        offsets[:, 0], offsets[:, 1], bins=26, range=[[-26, 26], [-26, 26]],
    )
    candidates = [(0.0, 0.0)]
    for flat in np.argsort(votes.ravel())[-16:]:
        ix, iy = np.unravel_index(flat, votes.shape)
        if votes[ix, iy]:
            candidates.append((x_edges[ix] + 1, y_edges[iy] + 1))
    best = None
    for candidate in candidates:
        distance_sq = np.sum((differences - candidate) ** 2, axis=2)
        nearest = np.argmin(distance_sq, axis=1)
        residual = distance_sq[np.arange(len(expected)), nearest]
        score = float(np.minimum(residual, 64).mean())
        score += 0.0001 * float(np.dot(candidate, candidate))
        if best is None or score < best[0]:
            best = (score, candidate, nearest, residual)
    _, candidate, nearest, residual = best
    supported = residual < 64
    if supported.sum() >= 3:
        fitted = nearby[nearest[supported]] - expected[supported]
        return tuple(np.median(fitted, axis=0))
    return candidate


def _choice_centres(centres, xs, y, centre_offset=None):
    """Align a row together; never read one detected circle as two choices.

    A filled circle can be missed by Hough. Nearby unfilled outlines provide
    the row translation, so its missing centre can still be sampled without
    snapping to a neighbouring choice or item number.
    """
    if centre_offset is None:
        offsets = []
        for x in xs:
            sx, sy, snapped = _snap_bubble_centre(x, y, centres)
            if snapped:
                offsets.append((sx - x, sy - y))
        centre_offset = np.median(offsets, axis=0) if offsets else (0.0, 0.0)
    dx, dy = centre_offset
    spacing = min(np.diff(sorted(xs))) if len(xs) > 1 else 23.0
    limit = min(8.0, float(spacing) * 0.35)
    # Small perspective/shear residuals vary down a tall block. Refine from
    # at least two nearby outlines without crossing half an option spacing.
    row_offsets = []
    if centres.size:
        for x in xs:
            distances = np.linalg.norm(centres - np.float32([x + dx, y + dy]), axis=1)
            nearest = int(np.argmin(distances))
            if distances[nearest] <= limit:
                row_offsets.append((centres[nearest, 0] - x, centres[nearest, 1] - y))
    if len(row_offsets) >= 2:
        dx, dy = np.median(row_offsets, axis=0)
    positions = []
    used = set()
    for x in xs:
        tx, ty = float(x + dx), float(y + dy)
        selected = None
        if centres.size:
            distances = np.linalg.norm(centres - np.float32([tx, ty]), axis=1)
            for nearest in np.argsort(distances):
                if distances[nearest] > limit:
                    break
                if int(nearest) not in used:
                    used.add(int(nearest))
                    selected = (float(centres[nearest, 0]), float(centres[nearest, 1]), True)
                    break
        # A missing circle uses the translated anchor, never an adjacent one.
        positions.append(selected if selected is not None else (tx, ty, False))
    return positions


def _choice_metrics(gray, centres, xs, y, centre_offset=None):
    metrics = []
    snapped_count = 0

    for sx, sy, snapped in _choice_centres(centres, xs, y, centre_offset):
        snapped_count += int(snapped)

        # A tiny local search compensates for sub-pixel perspective/template
        # differences after snapping. We keep the strongest nearby candidate.
        candidates = []
        for dx, dy in (
            (0.0, 0.0),
            (-1.0, 0.0),
            (1.0, 0.0),
            (0.0, -1.0),
            (0.0, 1.0),
        ):
            candidates.append(
                _bubble_metrics(gray, sx + dx, sy + dy)
            )

        metrics.append(
            max(
                candidates,
                key=lambda row: (
                    row['score'],
                    row['median_drop'],
                    row['clean_coverage'],
                ),
            )
        )

    return metrics, snapped_count


def _metric_is_uneven_fill(metric):
    # A substantial dark fill with a much lighter region needs review even
    # when small capture/JPEG changes move it across the acceptance boundary.
    # Require strong contrast as printed letters can survive morphology.
    return (
        metric['mean_drop'] >= 60.0
        and metric['upper_drop'] >= 30.0
        and metric['clean_coverage'] >= 0.60
        and metric['largest_component'] >= 0.65
        and metric['fill_uniformity'] < 0.80
    )


def _metric_is_real_mark(metric, mark_threshold):
    strong_coverage = (
        metric['clean_coverage'] >= MIN_CLEAN_COVERAGE
        or metric['soft_coverage'] >= (MIN_CLEAN_COVERAGE + 0.10)
    )
    strong_contrast = (
        metric['median_drop'] >= MIN_MEDIAN_DROP
        and metric['mean_drop'] >= MIN_MEAN_DROP
    )

    # Allow a heavily scribbled/filled mark even when the centre median is
    # slightly affected by glare, but never accept contrast alone.
    return (
        not _metric_is_uneven_fill(metric)
        and metric['score'] >= mark_threshold
        and metric['upper_drop'] >= MIN_BROAD_DROP
        and metric['fill_uniformity'] >= MIN_FILL_UNIFORMITY
        and (
            (strong_contrast and strong_coverage)
            or (
                metric['clean_coverage'] >= 0.36
                and metric['mean_drop'] >= 26.0
            )
        )
    )


def _metric_is_weak_mark(metric):
    # Contrast from a printed letter alone must not create a review item.
    # A lighter but spatially broad response is retained for manual review.
    return _metric_is_uneven_fill(metric) or (
        metric['upper_drop'] >= MIN_WEAK_BROAD_DROP
        and metric['fill_uniformity'] >= MIN_FILL_UNIFORMITY
        and metric['mean_drop'] >= MIN_MEAN_DROP
    )


def _measure_page_rows(gray, centres, template, page_number):
    """Measure every answer row on the page once, keyed by (block, offset)."""
    measured = {}
    for section in template['sections']:
        if section['page_number'] != page_number:
            continue

        for block in section['blocks']:
            centre_offset = _block_offset(centres, block)
            for offset in range(block['count']):
                y = block['y_start'] + (offset * block['y_step'])
                measured[(id(block), offset)] = _choice_metrics(
                    gray,
                    centres,
                    block['xs'],
                    y,
                    centre_offset,
                )
    return measured


def _page_choice_thresholds(gray, centres, template, page_number, *, measured=None):
    """
    Estimate the blank/noise ceiling from this exact captured page.

    A multiple-choice item can contain at most one intended answer, therefore
    most printed bubbles on a page are blank. The 70th percentile is a robust
    estimate of the page's blank/noise level and adapts to phone exposure,
    shadows, paper tone, and print darkness.

    `measured` holds the rows from _measure_page_rows(), so the page is not
    measured a second time.
    """
    if measured is None:
        measured = _measure_page_rows(gray, centres, template, page_number)

    scores = []
    for metrics, _ in measured.values():
        scores.extend(metric['score'] for metric in metrics)

    if not scores:
        return {
            'mark_threshold': MARK_THRESHOLD_MIN,
            'unclear_threshold': UNCLEAR_THRESHOLD_MIN,
            'margin': MIN_MARK_MARGIN,
            'blank_ceiling': 0.0,
        }

    blank_ceiling = float(np.percentile(scores, 70))
    mark_threshold = max(
        MARK_THRESHOLD_MIN,
        min(MARK_THRESHOLD_MAX, blank_ceiling + 0.16),
    )
    unclear_threshold = max(
        UNCLEAR_THRESHOLD_MIN,
        min(mark_threshold - 0.08, blank_ceiling + 0.07),
    )

    return {
        'mark_threshold': mark_threshold,
        'unclear_threshold': unclear_threshold,
        'margin': MIN_MARK_MARGIN,
        'blank_ceiling': blank_ceiling,
    }


def _read_choice(
    gray,
    centres,
    item_number,
    xs,
    y,
    label_mode,
    *,
    thresholds=None,
    centre_offset=None,
    measured=None,
):
    if label_mode == 'position':
        labels = tuple(str(i + 1) for i in range(len(xs)))
    else:
        labels = _regular_labels(item_number, len(xs))

    metrics, snapped_count = measured or _choice_metrics(
        gray,
        centres,
        xs,
        y,
        centre_offset,
    )
    scores = [metric['score'] for metric in metrics]

    thresholds = thresholds or {
        'mark_threshold': MARK_THRESHOLD_MIN,
        'unclear_threshold': UNCLEAR_THRESHOLD_MIN,
        'margin': MIN_MARK_MARGIN,
        'blank_ceiling': 0.0,
    }
    mark_threshold = float(thresholds['mark_threshold'])
    min_margin = float(thresholds['margin'])

    order = sorted(
        range(len(scores)),
        key=lambda index: scores[index],
        reverse=True,
    )
    best_index = order[0]
    best = scores[best_index]
    second = scores[order[1]] if len(order) > 1 else 0.0

    marked = [
        index
        for index, metric in enumerate(metrics)
        if _metric_is_real_mark(metric, mark_threshold)
    ]

    if len(marked) == 1:
        selected_index = marked[0]
        selected_score = scores[selected_index]
        competing = max(
            (
                score
                for index, score in enumerate(scores)
                if index != selected_index
            ),
            default=0.0,
        )

        weak_competitor = any(
            _metric_is_weak_mark(metric)
            for index, metric in enumerate(metrics)
            if index != selected_index
        )
        if (selected_score - competing) >= min_margin and not weak_competitor:
            selected = labels[selected_index]
            result_status = 'OK'
            confidence = min(
                1.0,
                max(
                    0.0,
                    0.45
                    + (selected_score - competing)
                    + (selected_score * 0.30),
                ),
            )
        else:
            selected = None
            result_status = 'UNCLEAR'
            confidence = max(
                0.0,
                min(0.49, selected_score - competing),
            )
    elif len(marked) > 1:
        selected = None
        result_status = 'MULTIPLE'
        confidence = 0.0
    else:
        weak_evidence = any(_metric_is_weak_mark(metric) for metric in metrics)

        if weak_evidence:
            selected = None
            result_status = 'UNCLEAR'
            confidence = max(0.0, min(0.49, best - second))
        else:
            selected = None
            result_status = 'BLANK'
            confidence = min(1.0, max(0.0, 1.0 - best))

    return {
        'item': item_number,
        'selected_answer': selected,
        'selected_index': (
            labels.index(selected) + 1
            if selected
            else None
        ),
        'status': result_status,
        'confidence': round(confidence, 3),
        'bubble_snap_count': snapped_count,
        'fill_scores': {
            labels[index]: round(scores[index], 3)
            for index in range(len(labels))
        },
        'mark_threshold': round(mark_threshold, 3),
    }


def _template_match_for_page(centres, template, page_number):
    total_expected = 0
    total_snapped = 0

    for section in template['sections']:
        if section['page_number'] != page_number:
            continue

        for block in section['blocks']:
            for offset in range(block['count']):
                y = block['y_start'] + (offset * block['y_step'])
                for x in block['xs']:
                    _, _, snapped = _snap_bubble_centre(x, y, centres)
                    total_expected += 1
                    total_snapped += int(snapped)

    if total_expected <= 0:
        return 0.0

    return float(total_snapped / total_expected)


def _detect_standardized_page(centres, template):
    matches = {
        page: _template_match_for_page(centres, template, page)
        for page in range(1, int(template['page_count']) + 1)
    }

    detected_page = max(matches, key=matches.get)
    return detected_page, matches



def _scan_focus_score(gray):
    """Return a simple sharpness score for the perspective-corrected page."""
    resized = gray
    if gray.shape[1] > 900:
        scale = 900.0 / gray.shape[1]
        resized = cv2.resize(
            gray,
            (
                int(round(gray.shape[1] * scale)),
                int(round(gray.shape[0] * scale)),
            ),
            interpolation=cv2.INTER_AREA,
        )

    return float(cv2.Laplacian(resized, cv2.CV_64F).var())


def _registered_standardized_image(image, template, rotations=(0, 1, 2, 3)):
    """Find the page once, then test its four possible upright orientations.

    Cyclic corner assignments also cover diagonals where rotating the photo
    and reordering extrema can miss one orientation. Template guards remain.
    """
    demo = _registered_demo_image(image, template)
    if demo is not None:
        return demo
    page_corners = _detect_page_quad(image)
    best = None
    last_error = None
    for turns in rotations:
        try:
            source = np.roll(page_corners, -turns, axis=0)
            warped = _warp_document(image, source)
            gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
            focus = _scan_focus_score(gray)
            if focus < MIN_FOCUS_SCORE:
                last_error = StandardizedOMRScanError(
                    'The answer area is blurry. Hold steady and focus on the paper.',
                    code='STANDARDIZED_IMAGE_BLURRY',
                )
                continue
            centres = _detect_bubble_centres(gray)
            detected, matches = _detect_standardized_page(centres, template)
            candidate = (warped, gray, centres, detected, matches, focus,
                         source / np.float32([image.shape[1], image.shape[0]]))
            if best is None or matches[detected] > best[4][best[3]]:
                best = candidate
            if matches[detected] >= MIN_TEMPLATE_MATCH:
                return candidate
        except StandardizedOMRScanError as exc:
            last_error = exc
    if best is not None:
        return best
    raise last_error or StandardizedOMRScanError(
        'Keep all four paper corners visible.', code='DOCUMENT_NOT_FOUND',
    )



# OptiQ's disposable D410 demo sheet has four encoded alignment markers.
# It is NOT the publisher's DAT sheet. Marker IDs identify page and layout;
# the original unmarked DAT path below is preserved.
DEMO_LAYOUT_VERSION = 'OPTIQ_D410_V5'
DEMO_MARKER_IDS = {1: (626, 627, 628, 629), 2: (630, 631, 632, 633)}
DEMO_V4_MARKER_IDS = {1: (618, 619, 620, 621), 2: (622, 623, 624, 625)}
DEMO_V3_MARKER_IDS = {1: (610, 611, 612, 613), 2: (614, 615, 616, 617)}
DEMO_MARKER_ORIGINS = ((52, 32), (1072, 32), (1072, 1564), (52, 1564))
DEMO_MARKER_SIZE = 56


def _legacy_demo_sheet_template(template, layout_version='OPTIQ_D410_V4'):
    from copy import deepcopy
    result = deepcopy(template)
    if layout_version == 'OPTIQ_D410_V3':
        for section in result['sections']:
            if section['title'] == 'Perceptual Speed and Accuracy - Part 2':
                for block in section['blocks']:
                    block.update(y_start=807.0, y_step=48.2)
        return result
    if layout_version != 'OPTIQ_D410_V4':
        raise StandardizedOMRScanError('Unsupported demo sheet version.',
                                       code='DEMO_LAYOUT_UNSUPPORTED')
    # Every numbered column in a section shares one horizontal baseline and
    # one row spacing. Original item numbers/counts and choice labels stay put.
    # title: (first bubble y, row spacing, first bubble x, column spacing)
    grids = {
        'Verbal Reasoning': (235, 22, 250, 158),
        'Numerical Reasoning': (440, 22, 250, 158),
        'Abstract Reasoning': (645, 22, 250, 158),
        'Perceptual Speed and Accuracy - Part 2': (850, 46, 77, 160),
        'Mechanical Reasoning': (315, 26, 250, 158),
        'Space Relations': (640, 26, 250, 200),
        'Spelling': (960, 26, 250, 200),
        'Language Usage': (1228, 26, 250, 200),
    }
    for section in result['sections']:
        y_start, y_step, x_start, column_step = grids[section['title']]
        for column, block in enumerate(section['blocks']):
            block.update(
                y_start=float(y_start), y_step=float(y_step),
                xs=tuple(float(x_start + column*column_step + choice*23)
                         for choice in range(len(block['xs']))),
            )
    return result

def _demo_sheet_template(template, layout_version=DEMO_LAYOUT_VERSION):
    if layout_version in ('OPTIQ_D410_V3', 'OPTIQ_D410_V4'):
        return _legacy_demo_sheet_template(template, layout_version)
    if layout_version != DEMO_LAYOUT_VERSION:
        raise StandardizedOMRScanError('Unsupported demo sheet version.',
                                       code='DEMO_LAYOUT_UNSUPPORTED')
    from copy import deepcopy
    result = deepcopy(template)
    # Equal-height 5 x 8 grids for the first three 40-item sections. Their
    # answer labels/item numbers are unchanged; only their printed positions
    # move. Reserve clear title/separator space between the sections.
    grids = {
        'Verbal Reasoning': (235, 22, 250, 200),
        'Numerical Reasoning': (485, 22, 250, 200),
        'Abstract Reasoning': (735, 22, 250, 200),
        'Perceptual Speed and Accuracy - Part 2': (975, 37, 77, 160),
        'Mechanical Reasoning': (315, 26, 250, 158),
        'Space Relations': (640, 26, 250, 200),
        'Spelling': (960, 26, 250, 200),
        'Language Usage': (1228, 26, 250, 200),
    }
    for section in result['sections']:
        y_start, y_step, x_start, column_step = grids[section['title']]
        if section['title'] in ('Verbal Reasoning', 'Numerical Reasoning', 'Abstract Reasoning'):
            section['blocks'] = [
                _grid_block(1+column*8, 8,
                    tuple(x_start+column*column_step+choice*23 for choice in range(5)),
                    y_start, y_step)
                for column in range(5)
            ]
        else:
            for column, block in enumerate(section['blocks']):
                block.update(y_start=float(y_start), y_step=float(y_step),
                    xs=tuple(float(x_start+column*column_step+choice*23)
                             for choice in range(len(block['xs']))))
    return result



def _find_demo_markers(image, expected_ids, valid_groups):
    """Retry low-contrast markers without altering pixels used for answers."""
    dictionary = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_5X5_1000)
    parameters = cv2.aruco.DetectorParameters()
    parameters.cornerRefinementMethod = cv2.aruco.CORNER_REFINE_SUBPIX
    detector = cv2.aruco.ArucoDetector(dictionary, parameters)

    def detect(view):
        corners, ids, _ = detector.detectMarkers(view)
        found = {}
        if ids is not None:
            for points, marker_id in zip(corners, ids.flatten()):
                marker_id = int(marker_id)
                if marker_id not in expected_ids:
                    continue
                if marker_id in found:
                    raise StandardizedOMRScanError(
                        'More than one demo sheet is visible. Capture one page at a time.',
                        code='DEMO_MARKERS_AMBIGUOUS',
                    )
                found[marker_id] = np.asarray(points[0], dtype=np.float32)
        return found

    found = detect(image)
    if any(set(found) == set(group) for group in valid_groups):
        return found
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    enhanced = cv2.createCLAHE(clipLimit=4.0, tileGridSize=(8, 8)).apply(gray)
    # Retain original coordinates and all recognized IDs: never conceal a mixed
    # page by replacing the first detection with a more convenient second one.
    for marker_id, points in detect(enhanced).items():
        found.setdefault(marker_id, points)
    if found and not any(set(found) == set(group) for group in valid_groups):
        # Part of a sheet is visible: its far markers may just be too small.
        for marker_id, points in _zoomed_demo_markers(gray, expected_ids).items():
            found.setdefault(marker_id, points)
    return found


def _zoomed_demo_markers(gray, expected_ids):
    """Look again at double size for markers on a far or tilted page."""
    dictionary = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_5X5_1000)
    parameters = cv2.aruco.DetectorParameters()
    parameters.cornerRefinementMethod = cv2.aruco.CORNER_REFINE_SUBPIX
    parameters.minMarkerPerimeterRate = 0.01
    detector = cv2.aruco.ArucoDetector(dictionary, parameters)
    zoomed = cv2.resize(gray, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
    corners, ids, _ = detector.detectMarkers(zoomed)
    found = {}
    if ids is not None:
        for points, marker_id in zip(corners, ids.flatten()):
            marker_id = int(marker_id)
            if marker_id not in expected_ids:
                continue
            if marker_id in found:
                raise StandardizedOMRScanError(
                    'More than one demo sheet is visible. Capture one page at a time.',
                    code='DEMO_MARKERS_AMBIGUOUS',
                )
            found[marker_id] = np.asarray(points[0], dtype=np.float32) / 2
    return found


def _fit_demo_markers(found, marker_ids):
    """Fit one homography to all 16 corners; returns it with its worst miss."""
    detected_points, target_points = [], []
    for marker_id, (x, y) in zip(marker_ids, DEMO_MARKER_ORIGINS):
        detected_points.extend(found[marker_id])
        side = DEMO_MARKER_SIZE
        target_points.extend(((x, y), (x+side, y), (x+side, y+side), (x, y+side)))
    detected_points = np.float32(detected_points)
    target_points = np.float32(target_points)
    matrix, _ = cv2.findHomography(detected_points, target_points, method=0)
    if matrix is None or not np.isfinite(matrix).all():
        return None, float('inf')
    projected = cv2.perspectiveTransform(detected_points[None], matrix)[0]
    error = np.linalg.norm(projected-target_points, axis=1)
    return matrix, float(error.max())


def _registered_demo_image(image, template, *, include_layout=False):
    """Register the printed grid, independent of printer margins/page edges.

    Four IDs and all 16 corners must agree with a single homography. A partly
    visible or mixed demo sheet is rejected rather than read at shifted rows.
    Returns None for an ordinary sheet with no recognized demo markers.
    No answer key is used in registration or bubble detection.
    """
    layouts = {DEMO_LAYOUT_VERSION: DEMO_MARKER_IDS,
               'OPTIQ_D410_V4': DEMO_V4_MARKER_IDS, 'OPTIQ_D410_V3': DEMO_V3_MARKER_IDS}
    expected_ids = {item for pages in layouts.values() for group in pages.values() for item in group}
    found = _find_demo_markers(
        image, expected_ids,
        [group for pages in layouts.values() for group in pages.values()],
    )
    if not found:
        return (None, None) if include_layout else None
    identity = next(((version, p) for version, pages in layouts.items()
                     for p, group in pages.items() if set(found) == set(group)), None)
    if identity is None:
        raise StandardizedOMRScanError(
            'Keep all four square alignment marks visible on one demo page. '
            'Move back, flatten the paper and retake the photo.',
            code='DEMO_MARKERS_INCOMPLETE',
        )
    layout_version, page = identity
    marker_ids = layouts[layout_version][page]
    matrix, worst_error = _fit_demo_markers(found, marker_ids)
    if matrix is None or worst_error > 4.0:
        # Corners of tiny markers are imprecise; measure them at double size.
        zoomed = _zoomed_demo_markers(
            cv2.cvtColor(image, cv2.COLOR_BGR2GRAY), set(marker_ids),
        )
        if set(zoomed) == set(marker_ids):
            matrix, worst_error = _fit_demo_markers(zoomed, marker_ids)
    if matrix is None:
        raise StandardizedOMRScanError(
            'The demo sheet could not be aligned. Flatten it and retake the photo.',
            code='DEMO_ALIGNMENT_UNCLEAR',
        )
    if worst_error > 4.0:
        raise StandardizedOMRScanError(
            'The alignment marks do not agree. Flatten the complete sheet and rescan.',
            code='DEMO_ALIGNMENT_UNCLEAR',
        )
    warped = cv2.warpPerspective(
        image, matrix, (CANONICAL_WIDTH, CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR, borderValue=(255, 255, 255),
    )
    gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
    centres = _detect_bubble_centres(gray)
    demo_template = _demo_sheet_template(template, layout_version)
    _, matches = _detect_standardized_page(centres, demo_template)
    # Page identity comes from four decoded IDs, not similarity to another grid.
    focus = _scan_focus_score(gray)
    if focus < MIN_FOCUS_SCORE:
        raise StandardizedOMRScanError(
            'The answer area is blurry. Hold steady and focus on the paper.',
            code='STANDARDIZED_IMAGE_BLURRY',
        )
    # Stable normalized outer-marker corners for OSAS auto-capture preflight.
    bounds = np.float32([[[52,32],[1128,32],[1128,1620],[52,1620]]])
    inverse = np.linalg.inv(matrix)
    quad = cv2.perspectiveTransform(bounds, inverse)[0]
    quad /= np.float32([image.shape[1],image.shape[0]])
    registration = (warped, gray, centres, page, matches, focus, quad)
    return (registration, layout_version) if include_layout else registration


def scan_standardized_omr_page(
    image_bytes,
    *,
    template_code='DAT_L2_FORM_C',
    page_number,
):
    template = get_standardized_template(template_code)

    try:
        page_number = int(page_number)
    except (TypeError, ValueError):
        raise StandardizedOMRScanError(
            'Page number is required.',
            code='PAGE_NUMBER_REQUIRED',
        )

    if page_number < 1 or page_number > template['page_count']:
        raise StandardizedOMRScanError(
            'Invalid page number for this standardized answer sheet.',
            code='INVALID_STANDARDIZED_PAGE',
        )

    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
    if image is None:
        raise StandardizedOMRScanError(
            'The uploaded image could not be opened.',
            code='INVALID_IMAGE',
        )

    registration, demo_layout = _registered_demo_image(image, template, include_layout=True)
    is_demo_sheet = registration is not None
    if is_demo_sheet:
        template = _demo_sheet_template(template, demo_layout)
    else:
        registration = _registered_standardized_image(image, template)
    warped, gray, centres, detected_page, page_matches, focus_score, _ = registration
    if focus_score < MIN_FOCUS_SCORE:
        raise StandardizedOMRScanError(
            (
                'The photo is too blurry for reliable OMR reading. '
                'Hold the phone steady, use the rear camera, tap to focus, '
                'and retake the complete page.'
            ),
            code='STANDARDIZED_IMAGE_BLURRY',
        )

    detected_match = page_matches.get(detected_page, 0.0)
    requested_match = page_matches.get(page_number, 0.0)

    if detected_match < MIN_TEMPLATE_MATCH:
        raise StandardizedOMRScanError(
            (
                'The answer sheet could not be matched reliably. Keep the '
                'complete page and all answer bubbles visible, '
                'and retake the image in good lighting.'
            ),
            code='LOW_TEMPLATE_MATCH',
        )

    if (
        detected_page != page_number
        and (is_demo_sheet or (detected_match - requested_match) >= MIN_PAGE_MATCH_MARGIN)
    ):
        raise StandardizedOMRScanError(
            (
                f'This appears to be Page {detected_page}, not Page '
                f'{page_number}. Scan the correct page with all corners visible.'
            ),
            code='WRONG_STANDARDIZED_PAGE',
        )

    if requested_match < MIN_TEMPLATE_MATCH:
        raise StandardizedOMRScanError(
            (
                f'Page {page_number} does not match the standardized '
                'template closely enough. Keep all four paper corners '
                'visible and retake the image.'
            ),
            code='LOW_TEMPLATE_MATCH',
        )

    measured = _measure_page_rows(gray, centres, template, page_number)
    thresholds = _page_choice_thresholds(
        gray,
        centres,
        template,
        page_number,
        measured=measured,
    )

    section_results = []
    all_issues = []
    total_items = 0
    total_expected_bubbles = 0
    total_snapped_bubbles = 0

    for section in template['sections']:
        if section['page_number'] != page_number:
            continue

        answers = []
        for block in section['blocks']:
            for offset in range(block['count']):
                item_number = block['start_item'] + offset
                y = block['y_start'] + (offset * block['y_step'])

                answer = _read_choice(
                    gray,
                    centres,
                    item_number,
                    block['xs'],
                    y,
                    block['label_mode'],
                    thresholds=thresholds,
                    measured=measured[(id(block), offset)],
                )
                answers.append(answer)

                total_expected_bubbles += len(block['xs'])
                total_snapped_bubbles += answer['bubble_snap_count']

                if answer['status'] in ('UNCLEAR', 'MULTIPLE'):
                    all_issues.append({
                        'section': section['title'],
                        'item': item_number,
                        'status': answer['status'],
                    })

        answers.sort(key=lambda row: row['item'])
        total_items += len(answers)

        section_results.append({
            'section': section['title'],
            'page_number': page_number,
            'item_count': len(answers),
            'marked_count': sum(1 for a in answers if a['status'] == 'OK'),
            'blank_count': sum(1 for a in answers if a['status'] == 'BLANK'),
            'review_count': sum(
                1
                for a in answers
                if a['status'] in ('UNCLEAR', 'MULTIPLE')
            ),
            'answers': answers,
        })

    snap_ratio = (
        total_snapped_bubbles / total_expected_bubbles
        if total_expected_bubbles
        else 0.0
    )

    return {
        'template_code': template['code'],
        'template_name': template['name'],
        'page_number': page_number,
        'detected_page_number': detected_page,
        'page_matches': {
            str(page): round(match, 3)
            for page, match in page_matches.items()
        },
        'total_pages': template['page_count'],
        'item_count_on_page': total_items,
        'template_match': round(snap_ratio, 3),
        'scan_quality': {
            'alignment_method': demo_layout if is_demo_sheet else 'paper_edges',
            'status': 'GOOD' if not all_issues else 'REVIEW',
            'focus_score': round(focus_score, 1),
            'mark_threshold': round(
                float(thresholds['mark_threshold']),
                3,
            ),
            'unclear_threshold': round(
                float(thresholds['unclear_threshold']),
                3,
            ),
            'blank_ceiling': round(
                float(thresholds['blank_ceiling']), 
                3,
            ),
        },
        'sections': section_results,
        'issues': all_issues,
    }
