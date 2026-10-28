import 'package:flutter/material.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;

const applicantRequirementsNotMet = 'Program requirements not met';

class ApplicantProgramSuggestions extends StatelessWidget {
  const ApplicantProgramSuggestions({super.key, required this.data});
  final dynamic data;

  @override
  Widget build(BuildContext context) {
    final payload = data is Map ? Map<String, dynamic>.from(data as Map) : null;
    final groups =
        (payload?['departments'] is List
                ? payload!['departments'] as List
                : const [])
            .whereType<Map>()
            .toList();
    final skipped = int.tryParse('${payload?['unassessable_programs']}') ?? 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Other programs to consider',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (payload == null)
            const Text(
              'Program suggestions are unavailable. Refresh your results or contact OSAS.',
            )
          else if (payload['status'] == 'NO_STANINE_DATA')
            const Text(
              'Your overall stanine must be recorded before programs can be suggested. Contact OSAS.',
            )
          else if (groups.isEmpty)
            const Text(
              'No other active program has a configured minimum stanine within your overall stanine. Contact OSAS to discuss your options.',
            )
          else
            const Text(
              'Your overall stanine meets the minimum stanine of these programs, grouped by department.',
            ),
          for (final group in groups) ...[
            const SizedBox(height: 20),
            Text(
              '${group['department_name'] ?? 'Department'} (${group['department_code'] ?? ''})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final program
                in (group['programs'] is List
                        ? group['programs'] as List
                        : const [])
                    .whereType<Map>())
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${program['name']} (${program['code']})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Your overall stanine: ${program['assessed_stanine']}',
                        ),
                        Text('Required: ${program['required_stanine']}'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Program sections: ${(program['required_sections'] is List ? program['required_sections'] as List : const []).join(', ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (skipped > 0) ...[
            const SizedBox(height: 8),
            const Text(
              'Programs without a configured minimum stanine are not included.',
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'These options compare overall stanine only. OSAS must confirm any additional program requirements before a change. Your application has not been changed.',
            style: TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
          ),
        ],
      ),
    );
  }
}
