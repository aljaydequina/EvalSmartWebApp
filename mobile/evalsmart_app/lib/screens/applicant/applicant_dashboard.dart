import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/theme/portal_header.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:file_picker/file_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';

part 'parts/applicant_dashboard_state.dart';
part 'booking/applicant_booking.dart';
part 'navigation/applicant_navigation.dart';
part 'results/applicant_results.dart';
part 'requirements/applicant_requirements.dart';

class ApplicantDashboard extends StatefulWidget {
  final String username;
  final String token;

  const ApplicantDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<ApplicantDashboard> createState() => _ApplicantDashboardState();
}
