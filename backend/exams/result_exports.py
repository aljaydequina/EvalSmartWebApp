"""Authenticated Excel snapshots of the existing results and analytics."""
from collections import Counter
from datetime import date, datetime
from decimal import Decimal
from io import BytesIO

from django.http import HttpResponse
from django.utils import timezone
from openpyxl import Workbook
from openpyxl.cell.cell import ILLEGAL_CHARACTERS_RE
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.table import Table, TableStyleInfo
from rest_framework.exceptions import ValidationError

from .scanner_views import AcademicTestAnalyticsView
from .views import AdmissionResultListCreateView, AdmissionItemAnalysisView


MIME = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'


def _sheet(book, name, columns, rows):
    sheet = book.create_sheet(name)
    sheet.append([label for key, label in columns])
    for row in rows:
        values = [row.get(key) for key, label in columns]
        sheet.append([None] * len(columns))
        for index, value in enumerate(values, 1):
            if isinstance(value, (date, datetime)):
                value = value.isoformat()
            elif isinstance(value, Decimal):
                value = float(value)
            cell = sheet.cell(sheet.max_row, index)
            if isinstance(value, str):
                # Keep identifiers and untrusted names/questions as literal text,
                # including strings beginning with '='. Never create formulas.
                cell.value = ILLEGAL_CHARACTERS_RE.sub('', value)[:32767]
                cell.data_type = 's'
            else:
                cell.value = value
            cell.alignment = Alignment(vertical='top', wrap_text=True)
    for cell in sheet[1]:
        cell.fill = PatternFill('solid', fgColor='0067B8')
        cell.font = Font(color='FFFFFF', bold=True)
        cell.alignment = Alignment(wrap_text=True, vertical='center')
    sheet.row_dimensions[1].height = 32
    sheet.freeze_panes = 'A2'
    sheet.sheet_view.showGridLines = False
    if sheet.max_row > 1:
        # Tables own their filter. A second worksheet filter on the same range
        # creates overlapping filters that Excel may repair on opening.
        table = Table(displayName=f'ReportTable{len(book.worksheets)}', ref=sheet.dimensions)
        table.tableStyleInfo = TableStyleInfo(name='TableStyleMedium2', showRowStripes=True)
        sheet.add_table(table)
    for index, (key, label) in enumerate(columns, 1):
        sheet.column_dimensions[get_column_letter(index)].width = (
            55 if key in ('question_text', 'reason', 'value') else
            30 if 'name' in key or 'title' in key or 'at' == key[-2:] else 22
        )
    return sheet


def _columns(*keys):
    return [(key, key.replace('_', ' ').title()) for key in keys]


def _new_book(scope, note='Analytics use the same calculations as the OptiQ results screen.'):
    book = Workbook()
    book.remove(book.active)
    _sheet(book, 'Report Info', [('field', 'Field'), ('value', 'Value')], [
        {'field': 'Report', 'value': scope},
        {'field': 'Generated at', 'value': timezone.now().isoformat()},
        {'field': 'Scope', 'value': 'All saved results for this report; screen search/status filters do not apply.'},
        {'field': 'Editing', 'value': 'Editable snapshot. Changes in Excel do not update OptiQ or recalculate exported analytics.'},
        {'field': 'Missing values', 'value': 'Blank means unavailable. Zero is an actual exported value.'},
        {'field': 'Dates', 'value': 'ISO 8601 timestamps include their timezone offset.'},
        {'field': 'Analytics coverage', 'value': note},
    ])
    return book


def _response(book, filename):
    output = BytesIO()
    book.save(output)
    response = HttpResponse(output.getvalue(), content_type=MIME)
    response['Content-Disposition'] = f'attachment; filename="{filename}"'
    response['Cache-Control'] = 'private, no-store'
    response['X-Content-Type-Options'] = 'nosniff'
    return response


def _item_rows(rows, **context):
    for row in rows:
        yield {**context, **row, **row.get('answer_distribution', {})}


ITEM_COLUMNS = _columns('question_text', 'total_responses', 'correct_count',
                        'incorrect_count', 'blank_count', 'A', 'B', 'C', 'D',
                        'difficulty_percentage', 'difficulty_level')


class AcademicResultsExportView(AcademicTestAnalyticsView):
    def get(self, request, test_id):
        # Reuse the existing instructor ownership check AND calculations.
        response = super().get(request, test_id)
        if response.status_code != 200:
            return response
        data = response.data
        book = _new_book('Academic results and analytics')
        metadata = {**{f'subject_{k}': v for k, v in data['subject'].items()},
                    **{f'test_{k}': v for k, v in data['test'].items()},
                    **data['summary'], 'answer_records_available': data['answer_records_available']}
        _sheet(book, 'Summary', [('metric', 'Metric'), ('value', 'Value')],
               [{'metric': k.replace('_', ' ').title(), 'value': v} for k, v in metadata.items()])
        _sheet(book, 'Student Results', _columns('result_id', 'student_number', 'student_name',
               'score', 'total_items', 'percentage', 'status', 'processed_at'), data['student_results'])
        _sheet(book, 'Score Distribution', _columns('range', 'count'), data['score_distribution'])
        _sheet(book, 'Bloom Performance', _columns('bloom_label', 'total_responses', 'correct_count',
               'incorrect_or_blank_count', 'percentage'), data['bloom_performance'])
        _sheet(book, 'Topic Performance', _columns('topic', 'total_responses', 'correct_count',
               'incorrect_or_blank_count', 'percentage'), data['topic_performance'])
        _sheet(book, 'Item Analysis', _columns('order', 'bloom_level') + ITEM_COLUMNS,
               _item_rows(data['item_analysis']))
        return _response(book, f'OptiQ_Academic_Test_{test_id}.xlsx')


class AdmissionResultsExportView(AdmissionResultListCreateView):
    http_method_names = ['get', 'head', 'options']

    def list(self, request, *args, **kwargs):
        # Export all OSAS results so each exam's existing item analysis and its
        # result population stay aligned. Do not silently apply partial filters.
        if request.query_params:
            raise ValidationError('This report exports all admission results without filters.')
        response = super().list(request, *args, **kwargs)
        results = response.data
        book = _new_book('OSAS results and analytics — all admission exams',
            'Standardized exams: use Section Scores. Custom Item Analysis only includes stored custom-question responses; unavailable item data is not reconstructed.')
        rows, sections, exams = [], [], {}
        for result in results:
            details = result.get('qualification_details') or {}
            row = {**result,
                   'stanine_average': (float(result['stanine_average'])
                                       if result.get('stanine_average') is not None else None),
                   'applicant_name': f"{result.get('applicant_first_name', '')} {result.get('applicant_last_name', '')}".strip(),
                   **{key: details.get(key) for key in ('program_name', 'required_stanine',
                      'assessment_status', 'is_simulated', 'reason')}}
            rows.append(row)
            exams[result['exam']] = result['exam_title']
            for section in result.get('section_scores') or []:
                sections.append({'result_id': result['id'], 'exam_title': result['exam_title'],
                                 'applicant_username': result['applicant_username'], **section})
        _sheet(book, 'Applicant Results', _columns('id', 'exam_title', 'applicant_username',
               'applicant_name', 'score', 'total_items', 'stanine_average', 'overall_stanine',
               'program_name', 'required_stanine', 'qualification_status', 'assessment_status',
               'is_simulated', 'reason', 'processed_at'), rows)
        _sheet(book, 'Section Scores', _columns('result_id', 'exam_title', 'applicant_username',
               'section_title', 'raw_score', 'total_items', 'percentile', 'stanine', 'is_simulated'), sections)
        counts = Counter((r['exam_title'], r['exam'], r['qualification_status']) for r in results)
        _sheet(book, 'Qualification Summary', _columns('exam_id', 'exam_title', 'status', 'count'),
               [{'exam_id': exam_id, 'exam_title': title, 'status': status, 'count': count}
                for (title, exam_id, status), count in counts.items()])
        analysis = []
        for exam_id, title in exams.items():
            # Same permission scope as this view; no alternative scoring engine.
            data = AdmissionItemAnalysisView().get(request, exam_id)
            if data.status_code != 200:
                return data
            analysis.extend(_item_rows(data.data['analysis'], exam_id=exam_id, exam_title=title))
        _sheet(book, 'Custom Item Analysis', _columns('exam_id', 'exam_title', 'question_order') + ITEM_COLUMNS, analysis)
        return _response(book, 'OptiQ_OSAS_Results_Analytics.xlsx')
