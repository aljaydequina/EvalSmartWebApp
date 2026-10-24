from django.test import SimpleTestCase

from .academic_omr import _read_academic_answer


def bubble(score, drop=60.0):
    return {'score': score, 'median_drop': drop, 'mean_drop': drop, 'dark_ratio': 0.5}


THRESHOLDS = {'mark_threshold': 0.34, 'unclear_threshold': 0.18, 'margin': 0.12,
              'typical_mark': 0.95}


def read(*scores, thresholds=THRESHOLDS):
    return _read_academic_answer(None, 0, 1, thresholds=thresholds,
                                 metrics=[bubble(score) for score in scores])


class AcademicReadingTests(SimpleTestCase):
    def test_lighter_erasure_beside_the_answer_is_not_a_second_answer(self):
        result = read(0.95, 0.40, 0.02, 0.02)
        self.assertEqual((result['status'], result['selected_answer']), ('OK', 'A'))

    def test_two_equally_dark_marks_stay_multiple(self):
        self.assertEqual(read(0.92, 0.88, 0.02, 0.02)['status'], 'MULTIPLE')

    def test_lone_mark_far_lighter_than_the_students_others_is_unclear(self):
        self.assertEqual(read(0.02, 0.40, 0.02, 0.02)['status'], 'UNCLEAR')

    def test_without_a_typical_mark_the_previous_rules_apply(self):
        old = dict(THRESHOLDS, typical_mark=None)
        self.assertEqual(read(0.95, 0.40, 0.02, 0.02, thresholds=old)['status'], 'MULTIPLE')
        self.assertEqual(read(0.02, 0.40, 0.02, 0.02, thresholds=old)['status'], 'OK')
