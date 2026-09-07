import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/user_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

part 'parts/user_management_state.dart';

class UserManagement extends StatefulWidget {
  final String username;
  final String token;

  const UserManagement({super.key, this.username = '', required this.token});

  @override
  State<UserManagement> createState() => _UserManagementState();
}
