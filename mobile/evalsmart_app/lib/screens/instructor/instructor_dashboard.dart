import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/instructor_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/utils/download_helper.dart';
import 'package:printing/printing.dart';
import 'package:evalsmart_app/screens/auth/login.dart';

part 'parts/instructor_dashboard_state.dart';

class InstructorDashboard extends StatefulWidget {
  final String username;
  final String token;

  const InstructorDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<InstructorDashboard> createState() => _InstructorDashboardState();
}
