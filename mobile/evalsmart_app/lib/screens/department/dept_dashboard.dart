import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/theme/portal_header.dart';
import 'package:evalsmart_app/services/auth_service.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

part 'parts/dept_dashboard_state.dart';
part 'shared/department_shared.dart';
part 'navigation/department_navigation.dart';
part 'subjects/department_subjects.dart';
part 'programs/department_program_stanines.dart';

class DeptDashboard extends StatefulWidget {
  final String username;
  final String token;

  const DeptDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<DeptDashboard> createState() =>
      _DeptDashboardState();
}
