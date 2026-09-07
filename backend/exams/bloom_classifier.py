import re


BLOOM_KEYWORDS = {
    'REMEMBER': {
        'define': 4,
        'identify': 4,
        'list': 4,
        'name': 4,
        'recall': 4,
        'recognize': 4,
        'state': 3,
        'label': 3,
        'match': 3,
        'what is': 3,
        'who is': 3,
        'when did': 3,
        'where is': 3,
    },

    'UNDERSTAND': {
        'explain': 5,
        'describe': 5,
        'summarize': 5,
        'interpret': 5,
        'discuss': 4,
        'classify': 4,
        'give an example': 4,
        'in your own words': 5,
        'why does': 3,
        'why is': 3,
    },

    'APPLY': {
        'apply': 5,
        'solve': 5,
        'calculate': 5,
        'compute': 5,
        'demonstrate': 5,
        'use': 3,
        'execute': 4,
        'implement': 4,
        'determine': 3,
        'find the result': 4,
        'what is the output': 4,
    },

    'ANALYZE': {
        'analyze': 6,
        'compare': 6,
        'contrast': 6,
        'differentiate': 6,
        'distinguish': 6,
        'examine': 5,
        'categorize': 4,
        'relationship': 3,
        'why did': 3,
        'which statement best explains': 4,
    },

    'EVALUATE': {
        'evaluate': 7,
        'justify': 7,
        'assess': 6,
        'critique': 7,
        'defend': 6,
        'judge': 6,
        'recommend': 5,
        'which is better': 5,
        'most appropriate': 4,
        'best solution': 5,
    },

    'CREATE': {
        'create': 8,
        'design': 8,
        'develop': 8,
        'construct': 7,
        'formulate': 7,
        'produce': 6,
        'compose': 6,
        'propose': 6,
        'plan': 5,
        'build': 6,
    },
}


LEVEL_PRIORITY = [
    'CREATE',
    'EVALUATE',
    'ANALYZE',
    'APPLY',
    'UNDERSTAND',
    'REMEMBER',
]


def _contains_keyword(text, keyword):
    """
    Check whether a Bloom keyword or phrase is present
    in the question text.
    """

    if ' ' in keyword:
        return keyword in text

    pattern = rf'\b{re.escape(keyword)}\b'

    return bool(
        re.search(
            pattern,
            text,
            re.IGNORECASE,
        )
    )


def classify_bloom_question(question_text):
    """
    Automatically classify a question into one Bloom level.

    Returns:
        {
            'level': 'ANALYZE',
            'confidence': 90,
            'matched_keywords': ['compare']
        }

    This classifier is rule-based. The confidence score
    indicates how strongly the question text matched the
    configured Bloom keywords.
    """

    text = str(
        question_text or ''
    ).strip().lower()

    if not text:
        return {
            'level': 'REMEMBER',
            'confidence': 30,
            'matched_keywords': [],
        }

    scores = {
        level: 0
        for level in BLOOM_KEYWORDS
    }

    matches = {
        level: []
        for level in BLOOM_KEYWORDS
    }

    for level, keywords in BLOOM_KEYWORDS.items():
        for keyword, weight in keywords.items():
            if _contains_keyword(
                text,
                keyword,
            ):
                scores[level] += weight

                matches[level].append(
                    keyword
                )

    highest_score = max(
        scores.values()
    )

    # If there is no clear Bloom verb/pattern,
    # use Remember as a conservative fallback.
    if highest_score == 0:
        return {
            'level': 'REMEMBER',
            'confidence': 40,
            'matched_keywords': [],
        }

    candidates = [
        level
        for level, score in scores.items()
        if score == highest_score
    ]

    # If two levels have the same score, prefer the
    # higher-order Bloom level.
    selected_level = next(
        level
        for level in LEVEL_PRIORITY
        if level in candidates
    )

    sorted_scores = sorted(
        scores.values(),
        reverse=True,
    )

    second_score = (
        sorted_scores[1]
        if len(sorted_scores) > 1
        else 0
    )

    margin = (
        highest_score
        - second_score
    )

    matched_count = len(
        matches[selected_level]
    )

    confidence = (
        55
        + (highest_score * 4)
        + (margin * 3)
        + ((matched_count - 1) * 5)
    )

    confidence = max(
        40,
        min(
            int(confidence),
            95,
        ),
    )

    return {
        'level': selected_level,
        'confidence': confidence,
        'matched_keywords':
            matches[selected_level],
    }
