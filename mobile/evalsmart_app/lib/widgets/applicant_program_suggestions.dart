import 'package:flutter/material.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;

const applicantRequirementsNotMet = 'Program requirements not met';

class ApplicantProgramSuggestions extends StatelessWidget {
  const ApplicantProgramSuggestions({super.key, required this.data});
  final dynamic data;

  @override
  Widget build(BuildContext context) {
    final payload = data is Map ? Map<String, dynamic>.from(data as Map) : null;
    final groups = (payload?['departments'] is List ? payload!['departments'] as List : const [])
        .whereType<Map>().toList();
    final simulated = payload?['is_simulated'] == true;
    final skipped = int.tryParse('${payload?['unassessable_programs']}') ?? 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white,
        border: Border.all(color: AppColors.adminBorder), borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Other programs to consider',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.adminPrimary)),
        const SizedBox(height: 8),
        if (payload == null)
          const Text('Program suggestions are unavailable. Refresh your results or contact OSAS.')
        else if (payload['status'] == 'NO_STANINE_DATA')
          const Text('Saved section stanines are needed to compare other programs. Contact OSAS for assessment.')
        else if (groups.isEmpty)
          const Text('No alternative program could be confirmed as meeting its stanine requirement using your available scores. Contact OSAS to discuss your options.')
        else
          const Text('These active programs meet their configured stanine requirements using your available section scores. Programs are grouped by department.'),
        if (simulated) ...[
          const SizedBox(height: 10),
          const Text('Demonstration results only. These suggestions are not official admission decisions.',
            style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.adminWarning)),
        ],
        for (final group in groups) ...[
          const SizedBox(height: 20),
          Text('${group['department_name'] ?? 'Department'} (${group['department_code'] ?? ''})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final program in (group['programs'] is List ? group['programs'] as List : const []).whereType<Map>())
            Container(
              margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.adminPrimarySoft, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${program['name']} (${program['code']})', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 16, runSpacing: 6, children: [
                  Text('Assessed stanine: ${program['assessed_stanine']}'),
                  Text('Required: ${program['required_stanine']}'),
                ]),
                const SizedBox(height: 6),
                Text('Based on: ${(program['required_sections'] is List ? program['required_sections'] as List : const []).join(', ')}',
                  style: const TextStyle(fontSize: 12, color: AppColors.adminTextMuted)),
              ]),
            ),
        ],
        if (skipped > 0) ...[
          const SizedBox(height: 8),
          const Text('Programs with incomplete criteria or missing required section scores are not listed as matches.'),
        ],
        const SizedBox(height: 12),
        const Text('Each program may use different sections, so its assessed stanine may differ from your selected program. Contact OSAS before changing programs. Your application has not been changed.',
          style: TextStyle(fontSize: 12, color: AppColors.adminTextMuted)),
      ]),
    );
  }
}
