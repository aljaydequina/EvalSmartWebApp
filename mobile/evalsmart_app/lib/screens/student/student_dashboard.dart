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

const Color _studentPrimary = Color(0xFF7A0019);
const Color _studentPrimaryDark = Color(0xFF5E0014);
const Color _studentSoft = Color(0xFFF8E8EC);
const Color _studentBackground = Color(0xFFF7F8FA);
const Color _studentBorder = Color(0xFFE5E7EB);
const Color _studentTextDark = Color(0xFF1F2937);
const Color _studentTextMuted = Color(0xFF667085);

class StudentDashboard extends StatefulWidget {
  final String username;
  final String token;
  final String studentNumber;
  final String schoolEmail;

  const StudentDashboard({
    super.key,
    required this.username,
    required this.token,
    this.studentNumber = '',
    this.schoolEmail = '',
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}
