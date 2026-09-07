import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/student_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

part 'parts/student_dashboard_state.dart';

class StudentDashboard
    extends StatefulWidget {
  final String username;
  final String token;

  const StudentDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<StudentDashboard> createState() =>
      _StudentDashboardState();
}
