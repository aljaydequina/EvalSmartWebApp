"""Conservative, task-aware Bloom suggestions; not a calibrated AI assessment.

Classify what the learner is asked to do, not a verb mentioned inside a
definition (e.g. "Which HTML element is used to create a hyperlink?").
Short stems cannot establish course context, prior instruction or the quality
of distractors. An instructor must review these suggestions against the TOS.
No external service, credentials or additional dependencies are required.
"""
import re
import unicodedata

CLASSIFIER_VERSION = 'task-aware-3'


def _result(level, evidence, reason, confidence=65):
    return {
        'level': level,
        # Backward-compatible field: rule strength, NOT percent accuracy.
        'confidence': confidence,
        'matched_keywords': [evidence] if evidence else [],
        'reason': reason,
        'needs_review': True,
        'classifier_version': CLASSIFIER_VERSION,
    }


def _task_clauses(text):
    """Return candidate requests, excluding options and quoted/code content."""
    text = unicodedata.normalize('NFKC', str(text or '')).strip().lower()
    text = re.split(r'(?m)^\s*(?:[a-d][.)]\s+|answer\s*:)', text, maxsplit=1)[0]
    text = re.sub(r'\x60{3}[\s\S]*?\x60{3}', ' [code] ', text)
    text = re.sub(r'"[^"\n]*"|“[^”\n]*”|\x60[^\x60\n]*\x60', ' [quoted material] ', text)
    text = re.sub(r'^\s*\d+[.)]\s*', '', text)
    text = re.sub(r'\s+', ' ', text).strip()
    clauses = re.split(r'(?<=[.?!;])\s+', text)
    # "Given x = 5, calculate ..." has a contextual prefix, then a request.
    clauses += re.split(r',\s*', text)[1:]
    return text, [re.sub(
        r'^(?:please\s+|you\s+(?:must|should|need to|are asked to)\s+)',
        '', clause,
    ).strip() for clause in clauses if clause.strip()]


def classify_bloom_question(question_text):
    text, clauses = _task_clauses(question_text)
    if not text:
        return _result('REMEMBER', '', 'No question text; review required.', 30)

    def asked(pattern):
        for clause in reversed(clauses):
            match = re.match(pattern, clause)
            if match:
                return match.group(0)
        return None

    # Direct production instructions, not nouns such as "design principle".
    evidence = asked(
        r'(?:create|design|develop|construct|formulate|compose|propose|invent|'
        r'devise|build|plan|produce|generate)\s+'
        r'(?!(?:patterns?|principles?|tools?|methods?|errors?|process|'
        r'phase|team|thinking)\b)\S+'
    )
    if evidence:
        routine = asked(r'(?:create|build|generate)\s+(?:(?:a|an|the)\s+)?'
                        r'(?:backup|folder|directory|user account|database table)\b')
        if routine or re.search(r'\b(?:given|provided|specified)\s+(?:algorithm|steps|procedure)\b', text):
            return _result('APPLY', evidence,
                           'Carry out a supplied procedure rather than invent a new solution.', 75)
        return _result('CREATE', evidence,
                       'Directly asks the learner to produce or design an artifact; review the task context.', 75)

    evidence = asked(r'(?:evaluate|justify|critique|defend|assess|judge|recommend)\s+\S+')
    criteria = re.search(
        r'\b(?:criteria|trade[- ]?offs?|constraints?|requirements|budget|'
        r'cost|latency|availability|evidence|standards?|alternatives)\b', text)
    decision = asked(
        r'(?:which|what)\b.{0,150}\b(?:best|most appropriate|better|'
        r'recommend|should.{0,30}(?:choose|select)|prefer)\b'
    )
    constrained_choice = (re.search(r'\b(?:must|needs? to|required|acceptable)\b', text)
                          and asked(r'(?:which|what)\s+(?:approach|design|solution|choice|strategy)\b'))
    if evidence or (decision and (criteria or constrained_choice)):
        return _result('EVALUATE', evidence or decision,
                       'Asks for a judgment, justification or choice against stated criteria.', 75)

    evidence = asked(
        r'(?:analyze|analyse|diagnose|troubleshoot|deconstruct|'
        r'break down|trace the cause)\s+\S+'
    )
    diagnosis = re.search(
        r'\b(?:root cause|most likely cause|likely reason|cause of (?:the|this) '
        r'(?:failure|error)|service.{0,35}(?:failing|failed))\b', text)
    definition_request = asked(
        r'(?:which|what)\s+(?:(?:type|kind)\s+of\s+)?'
        r'(?:tool|command|method|term|technique|process|concept|principle)\b'
    )
    # Symptom-based questions often ask "which explanation" or "check first"
    # without using the literal words "root cause".
    symptom = re.search(
        r'\b(?:fails?|cannot|incorrect|intermittent|lower than expected|'
        r'decreases? significantly|unexpected|not working|does not work)\b', text)
    diagnostic_request = asked(
        r'(?:which|what)\b.{0,130}\b(?:most likely explanation|'
        r'explanation best fits|should be (?:checked|investigated) first)\b'
    )
    truth_table = re.search(r'\btruth table\b', text) and re.search(
        r'\b[01]\s*,\s*[01]\s*(?:->|→)\s*[01]\b', text)
    relationship_request = asked(
        r'which\b.{0,80}\b(?:operation|gate|expression)\b.{0,50}\bmatches\b'
    )
    inferred_relationship = truth_table and relationship_request
    if (evidence or (diagnosis and not definition_request)
            or (symptom and diagnostic_request) or inferred_relationship):
        return _result('ANALYZE', evidence or (diagnosis.group(0) if diagnosis else None)
                       or diagnostic_request or relationship_request,
                       'Asks the learner to investigate a cause or break down a problem.', 75)

    evidence = asked(
        r'(?:calculate|compute|solve|convert|execute|implement|trace|'
        r'carry out|determine|find)\s+\S+'
    )
    output_request = asked(
        r'(?:what (?:is|will be) (?:the )?(?:output|result)\s+(?:of|for|when)|'
        r'what (?:does|will) .{0,80}(?:code|program|function|loop).{0,40}(?:print|return)|'
        r'which .{0,50}(?:will be printed|is returned))\b'
    )
    use_procedure = asked(
        r'(?:use|using)\b.{0,110}\b(?:calculate|compute|solve|convert|'
        r'find|determine|trace)\b'
    )
    numeric_scenario = re.search(r'\b(?:given|if)\b.*\d', text)
    numeric_task = re.search(r'\b(?:how many|how much|what (?:is|will be) the '
                             r'(?:value|total|address|subnet|size))\b', text)
    # A supplied engineering scenario need not begin with "Given" or "If".
    # Require numeric inputs plus a quantitative request, not just any number.
    measured_input = re.search(
        r'\b\d+(?:\.\d+)?\s*[- ]?\s*(?:v|volts?|mv|a|ma|amps?|ohms?|'
        r'kohms?|kω|ω|bits?|bytes?|khz|mhz|hz|clock cycles?|address lines?)\b', text)
    quantity_request = asked(
        r'(?:what\s+(?:current|voltage|power|resistance|frequency)\b|'
        r'what (?:is|will be) (?:the |its )?(?:total )?'
        r'(?:addressable capacity|capacity|width|current|voltage|power|resistance|frequency)\b|'
        r'how (?:long|many|much)\b)'
    )
    conversion = asked(
        r'what (?:is|will be) the (?:decimal|binary|hexadecimal|octal) equivalent\b'
    ) if re.search(r'\d', text) else None
    code_context = re.search(r'\b(?:loop|program|code|algorithm)\b', text)
    final_value = asked(r'what (?:is|will be) the final value\b') if code_context else None
    subnet_input = re.search(r'\bsubnet mask\b.{0,60}(?:\d+\.\d+\.\d+\.\d+|/\d+)', text)
    scenario_calculation = quantity_request and (measured_input or subnet_input)
    if (evidence or output_request or use_procedure or (numeric_scenario and numeric_task)
            or scenario_calculation or conversion or final_value):
        return _result('APPLY', evidence or output_request or use_procedure
                       or quantity_request or conversion or final_value or numeric_task.group(0),
                       'Asks the learner to execute a procedure, calculation or code trace.', 75)

    evidence = asked(
        r'(?:explain|summarize|summarise|interpret|paraphrase|describe|'
        r'classify|give an example|compare|contrast|differentiate|distinguish)\b'
    )
    explanation = asked(
        r'(?:why (?:does|is|are|do)|which (?:statement|explanation) best explains|'
        r'what (?:is|are) (?:the )?(?:(?:main|primary) )?(?:purpose|function|goal))\b'
    )
    example = asked(
        r'which\b.{0,90}\b(?:is an? example|best illustrates|best represents|'
        r'is in a .{0,30}range|is most appropriate for showing)\b'
    )
    if evidence or explanation or example:
        return _result('UNDERSTAND', evidence or explanation or example,
                       'Asks for an explanation, conceptual purpose, comparison or category/example.', 70)

    # Recognition stays low-order even when the topic mentions create/design/use.
    evidence = asked(r'(?:which|what|who|when|where|define|identify|name|list|'
                     r'recall|recognize|state|label|select)\b')
    if evidence:
        return _result('REMEMBER', evidence,
                       'Primarily asks to recognize or recall a fact, term or definition.', 65)
    return _result('REMEMBER', '',
                   'No clear requested cognitive task found; tentative label needs instructor review.', 40)
