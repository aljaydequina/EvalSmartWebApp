"""Bounded QTI 3 item-bank import into OptiQ's text/A-D/single-answer model.

This is an import subset, not a general QTI delivery or scoring engine.
"""
from io import BytesIO
from pathlib import PurePosixPath
from urllib.parse import unquote
import xml.etree.ElementTree as ET
from zipfile import ZipFile, BadZipFile

NS = 'http://www.imsglobal.org/xsd/imsqtiasi_v3p0'
CP = 'http://www.imsglobal.org/xsd/imscp_v1p1'
MAX_BYTES = 2 * 1024 * 1024
MAX_EXPANDED = 10 * MAX_BYTES
MAX_ITEMS = 1000


def _xml(data):
    # Accept UTF-8 only so declarations cannot bypass the entity/DTD check.
    text = data.decode('utf-8-sig')
    if '<!DOCTYPE' in text.upper() or '<!ENTITY' in text.upper():
        raise ValueError('DTD and entity declarations are not supported.')
    return ET.fromstring(text)


def _tag(name):
    return '{' + NS + '}qti-' + name


def _text(node):
    allowed = {'p', 'div', 'span', 'br', 'strong', 'em', 'b', 'i', 'u'}
    for child in node.iter():
        if child is node:
            continue
        if child.tag not in {'{' + NS + '}' + name for name in allowed}:
            raise ValueError('Only plain text questions/choices are supported; images, math markup and media need a later update.')
        if child.attrib:
            raise ValueError('Styled or conditional content is not supported. Use plain text.')
    value = ' '.join(' '.join(node.itertext()).split())
    if not value:
        raise ValueError('Question and choice text cannot be empty.')
    return value


def _item(root):
    if root.tag != _tag('assessment-item'):
        raise ValueError('Expected a QTI 3 assessment item XML file.')
    if root.get('adaptive', 'false') != 'false':
        raise ValueError('Adaptive items are not supported.')
    allowed = {_tag(x) for x in ('response-declaration', 'outcome-declaration', 'item-body', 'response-processing')}
    if any(child.tag not in allowed for child in root):
        raise ValueError('Feedback, templates, stimuli and other extended item content are not supported.')
    bodies = root.findall(_tag('item-body'))
    responses = root.findall(_tag('response-declaration'))
    if len(bodies) != 1 or len(responses) != 1:
        raise ValueError('Each item must have one body and one response declaration.')
    body, response = bodies[0], responses[0]
    if body.attrib or any((child.tail or '').strip() for child in body):
        raise ValueError('Conditional content or text outside the choice interaction is not supported.')
    if len(body) != 1 or body[0].tag != _tag('choice-interaction') or (body.text or '').strip():
        raise ValueError('Each body must contain only one choice interaction, with the question in qti-prompt.')
    interaction = body[0]
    if set(interaction.attrib) - {'response-identifier', 'max-choices', 'min-choices', 'shuffle', 'orientation'}:
        raise ValueError('Extended choice-interaction attributes are not supported.')
    if (interaction.text or '').strip() or any((c.tail or '').strip() for c in interaction):
        raise ValueError('Put all question text inside qti-prompt.')
    if (interaction.get('response-identifier') != response.get('identifier')
            or response.get('cardinality') != 'single' or response.get('base-type') != 'identifier'
            or interaction.get('max-choices') != '1'):
        raise ValueError('Only single-answer multiple-choice items are supported, with max-choices="1".')
    if response.find(_tag('mapping')) is not None:
        raise ValueError('Partial-credit or mapped scoring is not supported.')
    prompts = interaction.findall(_tag('prompt'))
    choices = interaction.findall(_tag('simple-choice'))
    if len(prompts) != 1 or len(choices) != 4 or len(interaction) != 5:
        raise ValueError('Each item needs one prompt and exactly four choices (A-D).')
    identifiers = [c.get('identifier') for c in choices]
    if any(set(c.attrib) - {'identifier', 'fixed'} for c in choices) or prompts[0].attrib:
        raise ValueError('Conditional choices, labels and styled prompts are not supported.')
    correct = response.findall('./' + _tag('correct-response') + '/' + _tag('value'))
    if (len(set(identifiers)) != 4 or not all(identifiers) or len(correct) != 1
            or correct[0].text not in identifiers):
        raise ValueError('Each item needs unique choice identifiers and one matching correct response.')
    processors = root.findall(_tag('response-processing'))
    templates = {scheme + '://purl.imsglobal.org/spec/qti/v3p0/rptemplates/match_correct.xml' for scheme in ('http', 'https')}
    if len(processors) != 1 or processors[0].get('template') not in templates or len(processors[0]):
        raise ValueError('Only standard QTI 3 match_correct scoring is supported.')
    outcomes = root.findall(_tag('outcome-declaration'))
    if len(outcomes) != 1 or outcomes[0].get('identifier') != 'SCORE' or outcomes[0].get('cardinality') != 'single' or outcomes[0].get('base-type') not in {'float', 'integer'}:
        raise ValueError('Only a single numeric SCORE outcome is supported.')
    if set(outcomes[0].attrib) - {'identifier', 'cardinality', 'base-type'}:
        raise ValueError('Custom score weights or limits are not supported.')
    defaults = outcomes[0].findall('./' + _tag('default-value') + '/' + _tag('value'))
    if len(outcomes[0]) and (len(outcomes[0]) != 1 or len(defaults) != 1 or defaults[0].text not in {'0', '0.0'}):
        raise ValueError('SCORE must default to zero.')
    values = [_text(c) for c in choices]
    if any(len(v) > 255 for v in values):
        raise ValueError('Choice text must be at most 255 characters.')
    return dict(question_text=_text(prompts[0]),
                **dict(zip(('choice_a', 'choice_b', 'choice_c', 'choice_d'), values)),
                correct_answer='ABCD'[identifiers.index(correct[0].text)])


def _path(value):
    value = unquote(value or '')
    path = PurePosixPath(value)
    if not value or '\\' in value or ':' in value or '?' in value or '#' in value or path.is_absolute() or '..' in path.parts:
        raise ValueError('Package references must be safe local relative paths.')
    return str(path)


def parse_qti_upload(upload):
    """Read all items before callers replace any existing questions."""
    try:
        raw = upload.read(MAX_BYTES + 1)
        if len(raw) > MAX_BYTES:
            raise ValueError('QTI uploads must be 2 MB or smaller.')
        if upload.name.lower().endswith('.xml'):
            return [_item(_xml(raw))]
        with ZipFile(BytesIO(raw)) as archive:
            entries = archive.infolist()
            names = [entry.filename for entry in entries]
            if len(entries) > MAX_ITEMS + 10 or len(set(names)) != len(names):
                raise ValueError('Package contains too many files or duplicate paths.')
            if sum(entry.file_size for entry in entries) > MAX_EXPANDED:
                raise ValueError('Expanded QTI package exceeds 20 MB.')
            for entry in entries:
                _path(entry.filename)
                if entry.flag_bits & 1:
                    raise ValueError('Encrypted ZIP files are not supported.')
            manifest = _xml(archive.read('imsmanifest.xml'))
            if any('{http://www.w3.org/XML/1998/namespace}base' in node.attrib for node in manifest.iter()):
                raise ValueError('Manifest xml:base references are not supported.')
            if manifest.tag != '{' + CP + '}manifest':
                raise ValueError('Expected a standard content-package manifest.')
            resources = manifest.findall('./{' + CP + '}resources/{' + CP + '}resource')
            if not resources or len(resources) > MAX_ITEMS:
                raise ValueError('Package must contain 1-1000 QTI items.')
            if any(r.get('type') != 'imsqti_item_xmlv3p0' for r in resources):
                raise ValueError('Import a QTI 3 item-bank package. Tests, sections and media resources are not supported yet.')
            paths = [_path(r.get('href')) for r in resources]
            if len(set(paths)) != len(paths):
                raise ValueError('Package references an item more than once.')
            result = []
            for index, path in enumerate(paths, 1):
                try:
                    result.append(_item(_xml(archive.read(path))))
                except ValueError as exc:
                    raise ValueError(f'Item {index}: {exc}') from exc
            return result
    except (BadZipFile, KeyError, UnicodeError, ET.ParseError, NotImplementedError, RuntimeError) as exc:
        raise ValueError('Invalid QTI file. Use UTF-8 QTI 3 XML or an item-bank ZIP with imsmanifest.xml and all referenced items.') from exc
