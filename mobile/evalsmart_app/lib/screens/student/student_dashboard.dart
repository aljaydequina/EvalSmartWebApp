import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/student_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

part 'parts/student_dashboard_state.dart';
part 'subjects/student_subjects.dart';
part 'shared/student_shared.dart';
part 'navigation/student_navigation.dart';
part 'results/student_results.dart';
part 'exams/student_exams.dart';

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
