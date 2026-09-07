import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:file_picker/file_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';

part 'parts/applicant_dashboard_state.dart';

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
