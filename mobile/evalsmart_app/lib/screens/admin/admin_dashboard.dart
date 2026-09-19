import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/services/user_service.dart';
import 'package:evalsmart_app/screens/admin/user_management.dart';

part 'parts/admin_dashboard_state.dart';
part 'navigation/admin_navigation.dart';
part 'shared/admin_shared.dart';

class AdminDashboard extends StatefulWidget {
  final String username;
  final String token;

  const AdminDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}
