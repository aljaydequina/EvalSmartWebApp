"""Synthetic norms for the OptiQ software demo, never official DAT norms.

The reference group contains one fictitious case at each raw score 0..N.
Its midrank percentile is 100 * (raw + 0.5) / (N + 1), rounded half-up
and limited to 1..99. The same reference group applies to every sex.
Stanine bands follow the common nine-band convention documented by ERB:
https://www.erblearn.org/wp-content/uploads/documents/isee/ERB_ISEE_Understanding_Score_Reports.pdf
Only the band convention is reused; ERB/ISEE and DAT norms are NOT used.
"""

from decimal import Decimal, ROUND_HALF_UP

from .standardized_scoring import StandardizedScoringError, attach_percentile_and_stanine


DEMO_NORM_ID = 'OPTIQ_DEMO_UNIFORM_V1'
STANINE_UPPER_BOUNDS = (3, 10, 22, 39, 59, 76, 88, 95, 99)


def is_demo_answer_key(exam):
    # Read the stored key filename, never a client-supplied mode flag.
    name = str(getattr(exam, 'answer_key_source_name', '') or '')
    return name.strip().upper().startswith('TEST_ONLY_')


def demo_metric(raw_score, total_items):
    """Calculate deterministic UI-test values with explicit provenance."""
    if (type(total_items) is not int or total_items <= 0
            or type(raw_score) is not int or not 0 <= raw_score <= total_items):
        raise ValueError('Demo scores require integers with 0 <= raw <= total.')
    rank = Decimal(100) * (Decimal(raw_score) + Decimal('0.5'))
    rank /= Decimal(total_items + 1)
    percentile = max(1, min(99, int(rank.quantize(Decimal('1'), rounding=ROUND_HALF_UP))))
    stanine = next(i for i, bound in enumerate(STANINE_UPPER_BOUNDS, 1)
                   if percentile <= bound)
    return {
        'percentile': percentile,
        'stanine': stanine,
        'norm_source': DEMO_NORM_ID,
        'norm_group': 'combined_demo',
        'is_simulated': True,
    }


def add_demo_norms(exam, scoring):
    """Return a copy; preserve raw scoring and every non-demo response."""
    result = dict(scoring)
    result['is_test_key'] = is_demo_answer_key(exam)
    if not result['is_test_key']:
        return result

    result['section_scores'] = [dict(row) for row in scoring['section_scores']]
    result.update(
        metrics_mode='demo_simulation',
        norm_source=DEMO_NORM_ID,
        norm_group='combined_demo',
        can_save_final=False,
        simulated_stanine_average=None,
        simulated_overall_stanine=None,
        metrics_notice=(
            'DEMO ONLY: Automatic values use synthetic comparison data, the '
            'same for all sexes. Save these scores as a labeled DEMO result. '
            'They are not official DAT norms or an admission decision.'
        ),
    )
    # Clear possible stale metrics before checking for incomplete scan evidence.
    for row in result['section_scores']:
        row.update(percentile=None, stanine=None)
    all_blank = (scoring.get('total_items', 0) > 0
                 and scoring.get('blank_count', 0) == scoring['total_items'])
    if scoring.get('review_count', 0) > 0 or all_blank:
        result['metrics_mode'] = 'demo_pending_scan'
        result['metrics_notice'] = (
            'DEMO ONLY: No filled answers were detected. If the sheet is shaded, '
            'rescan it before reviewing simulated standard scores.' if all_blank else
            'DEMO ONLY: Rescan UNCLEAR or MULTIPLE marks before calculating '
            'simulated standard scores.'
        )
        return result

    stanines = []
    for row in result['section_scores']:
        row.update(demo_metric(row['raw_score'], row['total_items']))
        stanines.append(row['stanine'])
    if stanines:
        average = (Decimal(sum(stanines)) / Decimal(len(stanines))).quantize(
            Decimal('0.01'), rounding=ROUND_HALF_UP,
        )
        result['simulated_stanine_average'] = float(average)
        result['simulated_overall_stanine'] = int(average.quantize(
            Decimal('1'), rounding=ROUND_HALF_UP,
        ))
    result['can_save_final'] = bool(stanines)
    return result


def complete_standardized_metrics(exam, scoring, metrics):
    """Recalculate saved demo norms on the server; retain real-key manual scoring."""
    if not is_demo_answer_key(exam):
        return attach_percentile_and_stanine(scoring['section_scores'], metrics)

    simulated = add_demo_norms(exam, scoring)
    if not simulated['can_save_final']:
        raise StandardizedScoringError(
            'Rescan the sheet before saving demo scores: no filled answers were '
            'detected, or UNCLEAR/MULTIPLE marks remain.',
            code='DEMO_SCAN_REVIEW_REQUIRED',
        )
    # The JSON rows retain provenance even if the exam's answer key is renamed.
    return (
        simulated['section_scores'],
        Decimal(str(simulated['simulated_stanine_average'])),
        simulated['simulated_overall_stanine'],
    )
