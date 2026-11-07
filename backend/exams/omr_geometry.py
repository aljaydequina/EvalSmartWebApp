"""Find a sheet's printed square corner marks at any rotation or camera tilt.

Nothing here assumes where the marks sit in the photo. A candidate must be a
solid dark square on clean paper, and four candidates must agree with one
perspective view of the printed page. The caller still has to confirm the
result with the sheet's QR code before reading any answers.
"""
import math
from itertools import combinations

import cv2
import numpy as np


# Keeps the four-mark search short on photos with many square shapes.
MAX_MARK_CANDIDATES = 18
MAX_PAGE_POSES = 8

SMALL_FRAME_SIDE = 1000
MIN_MARK_AREA_PX = 36
MAX_MARK_SIDE_RATIO = 0.06
# A square seen at about 70 degrees of camera tilt is three times as long as
# it is wide. Steeper views also lose the bubbles, so they are not searched.
MAX_MARK_ELONGATION = 3.2
MIN_MARK_SOLIDITY = 0.88
MAX_MARK_ROUNDNESS = 1.32
MIN_MARK_CONTRAST = 45.0

# Printed marks may differ from a perfect projection by this share of their
# side: camera blur rounds their corners and paper is never perfectly flat.
MAX_MARK_FIT_ERROR = 0.42
MIN_PAGE_AREA_RATIO = 0.04


def _mark_from_contour(gray, contour, max_side):
    area = cv2.contourArea(contour)
    side = math.sqrt(area)
    if area < MIN_MARK_AREA_PX or side > max_side:
        return None

    _, (rect_w, rect_h), _ = cv2.minAreaRect(contour)
    short, long = sorted((rect_w, rect_h))
    if short < 3 or long / short > MAX_MARK_ELONGATION:
        return None
    # Perspective turns a square into a slanted four-sided shape, so compare
    # it with its own outline rather than with an upright rectangle.
    hull_area = cv2.contourArea(cv2.convexHull(contour))
    if area / max(1.0, hull_area) < MIN_MARK_SOLIDITY:
        return None

    polygon = cv2.approxPolyDP(
        contour, 0.06 * cv2.arcLength(contour, True), True,
    )
    if len(polygon) != 4 or not cv2.isContourConvex(polygon):
        return None
    # Four points on a shaded bubble cut off its curved sides; a square's
    # outline and its four corners enclose nearly the same area.
    if area / max(1.0, cv2.contourArea(polygon)) > MAX_MARK_ROUNDNESS:
        return None

    # The clean margin around a real mark separates it from the QR code's own
    # squares and from other ink. A dark square on a plain desk can still pass
    # here; the page-shape and QR checks are what reject those.
    pad = max(3, int(side * 0.45))
    x, y, w, h = cv2.boundingRect(contour)
    left, top = max(0, x - pad), max(0, y - pad)
    right = min(gray.shape[1], x + w + pad)
    bottom = min(gray.shape[0], y + h + pad)
    view = gray[top:bottom, left:right]

    inside = np.zeros(view.shape, np.uint8)
    cv2.drawContours(inside, [contour], -1, 255, -1, offset=(-left, -top))
    outer = cv2.dilate(inside, np.ones((2 * pad + 1, 2 * pad + 1), np.uint8))
    inner = cv2.dilate(inside, np.ones((3, 3), np.uint8))
    ring = view[(outer > 0) & (inner == 0)]
    if ring.size == 0:
        return None

    dark = cv2.mean(view, inside)[0]
    if np.percentile(ring, 10) - dark < MIN_MARK_CONTRAST:
        return None

    corners = polygon.reshape(4, 2).astype(np.float32)
    return {
        'centre': _diagonal_crossing(corners),
        'corners': corners,
        'area': area,
    }


def _diagonal_crossing(corners):
    """The true centre of a square in perspective; a plain mean drifts."""
    ordered = corners[
        np.argsort(np.arctan2(*(corners - corners.mean(axis=0)).T[::-1]))
    ]
    p, r = ordered[0], ordered[2] - ordered[0]
    q, s = ordered[1], ordered[3] - ordered[1]
    denominator = r[0] * s[1] - r[1] * s[0]
    if abs(denominator) < 1e-6:
        return corners.mean(axis=0)
    t = ((q[0] - p[0]) * s[1] - (q[1] - p[1]) * s[0]) / denominator
    return p + t * r


def find_square_marks(gray):
    """Return solid dark squares with a clean margin, in any orientation."""
    # Marks are tiny in a webcam frame, so search those at double size.
    zoom = 2 if min(gray.shape) < SMALL_FRAME_SIDE else 1
    if zoom > 1:
        gray = cv2.resize(gray, None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC)

    blurred = cv2.GaussianBlur(gray, (5, 5), 0)
    _, global_mask = cv2.threshold(
        blurred, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU,
    )
    # Uneven light can join a mark to a shadow under one global threshold.
    block_size = max(51, int(min(gray.shape) * 0.12) | 1)
    local_mask = cv2.adaptiveThreshold(
        blurred, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY_INV, block_size, 7,
    )

    max_side = min(gray.shape) * MAX_MARK_SIDE_RATIO
    marks = []
    for mask in (global_mask, local_mask):
        contours, _ = cv2.findContours(
            mask, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE,
        )
        for contour in contours:
            mark = _mark_from_contour(gray, contour, max_side)
            if mark is None:
                continue
            duplicate = any(
                np.linalg.norm(mark['centre'] - kept['centre'])
                < math.sqrt(kept['area']) * 0.5
                for kept in marks
            )
            if not duplicate:
                marks.append(mark)

    if not marks:
        return marks

    for mark in marks:
        mark['centre'] = mark['centre'] / zoom
        mark['corners'] = mark['corners'] / zoom
        mark['area'] = mark['area'] / (zoom * zoom)

    # Corner marks lie outside everything else printed on the page, and the
    # far ones can look smaller than the shapes near the camera.
    middle = np.median([mark['centre'] for mark in marks], axis=0)
    marks.sort(
        key=lambda mark: float(np.linalg.norm(mark['centre'] - middle)),
        reverse=True,
    )
    return marks[:MAX_MARK_CANDIDATES]


def outermost_marks(marks):
    """The marks on the outline of the group, where a page's corners lie.

    Trying these first avoids most of the four-mark search. Marks on the desk
    can hide a corner, so the caller falls back to the full list.
    """
    if len(marks) <= 4:
        return marks
    centres = np.float32([mark['centre'] for mark in marks])
    outline = cv2.convexHull(centres.reshape(-1, 1, 2), returnPoints=False)
    return [marks[index] for index in outline.flatten()]


def _mark_fit_error(pose, marks, page_corners):
    """Average distance from each printed mark corner to the photographed one,
    as a share of that mark's side."""
    expected = cv2.perspectiveTransform(page_corners, pose)
    total = 0.0
    for index, mark in enumerate(marks):
        gaps = np.linalg.norm(
            expected[index][:, None, :] - mark['corners'][None, :, :], axis=2,
        )
        total += gaps.min(axis=1).mean() / math.sqrt(mark['area'])
    return total / 4


def find_page_poses(marks, page_centres, mark_half, frame_area):
    """List ways four marks fit the printed page, best fit first.

    `page_centres` are the printed centres clockwise from top-left. Each
    result maps photo to page. A view can also fit a quarter or half turn
    away, so the caller picks the true one with the QR code.
    """
    page_points = np.float32(page_centres)
    offsets = np.float32([
        [-mark_half, -mark_half],
        [mark_half, -mark_half],
        [mark_half, mark_half],
        [-mark_half, mark_half],
    ])
    page_corners = (page_points[:, None, :] + offsets[None, :, :]).reshape(4, 4, 2)
    flat_page_corners = page_corners.reshape(-1, 2)

    fits = []
    for group in combinations(marks, 4):
        centres = np.float32([mark['centre'] for mark in group])
        middle = centres.mean(axis=0)
        # Clockwise on screen, because image y points down.
        order = np.argsort(np.arctan2(*(centres - middle).T[::-1]))
        clockwise = centres[order]
        if not cv2.isContourConvex(clockwise.reshape(-1, 1, 2)):
            continue
        if cv2.contourArea(clockwise) < frame_area * MIN_PAGE_AREA_RATIO:
            continue
        areas = [mark['area'] for mark in group]
        if max(areas) / min(areas) > 9:
            continue

        for turn in range(4):
            placed = [group[order[(turn + i) % 4]] for i in range(4)]
            source = np.roll(clockwise, -turn, axis=0)
            to_photo = cv2.getPerspectiveTransform(page_points, source)
            error = _mark_fit_error(to_photo, placed, page_corners)
            if error <= MAX_MARK_FIT_ERROR:
                fits.append((error, turn, source, placed, to_photo))

    fits.sort(key=lambda fit: fit[0])

    poses = []
    for error, _, source, placed, to_photo in fits[:MAX_PAGE_POSES]:
        expected = cv2.perspectiveTransform(
            flat_page_corners.reshape(1, -1, 2), to_photo,
        )[0].reshape(4, 4, 2)
        photo_corners = []
        for index, mark in enumerate(placed):
            gaps = np.linalg.norm(
                expected[index][:, None, :] - mark['corners'][None, :, :],
                axis=2,
            )
            photo_corners.append(mark['corners'][gaps.argmin(axis=1)])
        photo_corners = np.float32(photo_corners).reshape(-1, 2)

        # All sixteen corners average out blur on any single mark.
        to_page, _ = cv2.findHomography(photo_corners, flat_page_corners, 0)
        if to_page is None or not np.isfinite(to_page).all():
            to_page = cv2.getPerspectiveTransform(source, page_points)
        poses.append({
            'to_page': to_page,
            'centres': source,
            'error': error,
        })
    return poses
