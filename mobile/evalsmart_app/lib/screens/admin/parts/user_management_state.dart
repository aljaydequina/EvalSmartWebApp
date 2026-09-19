part of '../user_management.dart';

class _UserManagementState extends State<UserManagement> {
  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> filteredUsers = [];
  List<dynamic> departments = [];

  bool isLoading = true;
  bool _isLoadingDepartments = false;
  String searchText = '';

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    loadUsers();
    loadDepartments();

    if (widget.openAddUserOnLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        widget.onAddUserAutoOpened?.call();
        showAddUserDialog();
      });
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // =========================================================
  // LOAD USERS
  // =========================================================

  Future<void> loadUsers() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final result = await UserService.getUsers(widget.token);

      if (!mounted) return;

      setState(() {
        users = result;
        filteredUsers = _applySearch(result);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load users: $e'),
          backgroundColor: AppColors.adminDanger,
        ),
      );
    }
  }

  // =========================================================
  // SEARCH
  // =========================================================

  void searchUsers(String value) {
    searchText = value.trim().toLowerCase();

    setState(() {
      filteredUsers = _applySearch(users);
    });
  }

  List<Map<String, dynamic>> _applySearch(List<Map<String, dynamic>> source) {
    if (searchText.isEmpty) {
      return List<Map<String, dynamic>>.from(source);
    }

    return source.where((user) {
      final firstName = (user['first_name'] ?? '').toString().toLowerCase();

      final lastName = (user['last_name'] ?? '').toString().toLowerCase();

      final email = (user['email'] ?? '').toString().toLowerCase();

      final role = (user['role'] ?? '').toString().toLowerCase();

      return firstName.contains(searchText) ||
          lastName.contains(searchText) ||
          email.contains(searchText) ||
          role.contains(searchText);
    }).toList();
  }

  // =========================================================
  // ADD USER
  // =========================================================

  void showAddUserDialog() {
    final firstNameController = TextEditingController();

    final lastNameController = TextEditingController();

    final emailController = TextEditingController();

    final passwordController = TextEditingController();

    String selectedRole = 'STUDENT';

    int? selectedDepartmentId;

    bool isActive = true;
    bool obscurePassword = true;
    bool isCreating = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),

              title: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add New User',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.adminText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Create a new EvalSmart account',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.adminTextMuted),
                    onPressed: isCreating
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                  ),
                ],
              ),

              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _dialogTextField(
                              controller: firstNameController,
                              label: 'First Name',
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: _dialogTextField(
                              controller: lastNameController,
                              label: 'Last Name',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _dialogTextField(
                        controller: emailController,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      const SizedBox(height: 16),

                      TextField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: _inputDecoration(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AppColors.adminTextMuted,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: _inputDecoration(
                          label: 'Role',
                          icon: Icons.badge_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ADMIN',
                            child: Text('ICTD Administrator'),
                          ),
                          DropdownMenuItem(
                            value: 'OSAS',
                            child: Text('OSAS Admission Officer'),
                          ),
                          DropdownMenuItem(
                            value: 'DEPT_HEAD',
                            child: Text('Department Head'),
                          ),
                          DropdownMenuItem(
                            value: 'INSTRUCTOR',
                            child: Text('Instructor'),
                          ),
                          DropdownMenuItem(
                            value: 'STUDENT',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'APPLICANT',
                            child: Text('Applicant'),
                          ),
                        ],
                        onChanged: isCreating
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  selectedRole = value;
                                });
                              },
                      ),

                      const SizedBox(height: 16),

                      if (selectedRole == 'DEPT_HEAD' ||
                          selectedRole == 'INSTRUCTOR' ||
                          selectedRole == 'STUDENT') ...[
                        DropdownButtonFormField<int>(
                          value: selectedDepartmentId,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            label: 'Department',
                            icon: Icons.apartment_outlined,
                          ),
                          hint: Text(
                            departments.isEmpty
                                ? 'No departments available'
                                : 'Select department',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          items: departments.map<DropdownMenuItem<int>>((
                            department,
                          ) {
                            return DropdownMenuItem<int>(
                              value: department['id'],
                              child: Text(
                                department['name']?.toString() ??
                                    'Unknown Department',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: isCreating
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    selectedDepartmentId = value;
                                  });
                                },
                        ),

                        const SizedBox(height: 16),
                      ],

                      DropdownButtonFormField<bool>(
                        initialValue: isActive,
                        decoration: _inputDecoration(
                          label: 'Status',
                          icon: Icons.toggle_on_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(value: true, child: Text('Active')),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Inactive'),
                          ),
                        ],
                        onChanged: isCreating
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  isActive = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),

              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),

              actions: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isCreating
                            ? null
                            : () async {
                                final firstName = firstNameController.text
                                    .trim();

                                final lastName = lastNameController.text.trim();

                                final email = emailController.text.trim();

                                final password = passwordController.text;

                                if (firstName.isEmpty ||
                                    lastName.isEmpty ||
                                    email.isEmpty ||
                                    password.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please fill in all required fields.',
                                      ),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }

                                if (password.length < 6) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Password must be at least 6 characters.',
                                      ),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }
                                final needsDepartment =
                                    selectedRole == 'DEPT_HEAD' ||
                                    selectedRole == 'INSTRUCTOR' ||
                                    selectedRole == 'STUDENT';

                                if (needsDepartment &&
                                    selectedDepartmentId == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please select a department.',
                                      ),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );

                                  return;
                                }
                                setDialogState(() {
                                  isCreating = true;
                                });

                                try {
                                  await UserService.createUser(
                                     token: widget.token,
                                    firstName: firstName,
                                    lastName: lastName,
                                    email: email,
                                    password: password,
                                    role: selectedRole,
                                    departmentId: selectedDepartmentId,
                                    isActive: isActive,
                                  );

                                  if (!mounted) {
                                    return;
                                  }

                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'User successfully created!',
                                      ),
                                      backgroundColor: AppColors.adminSuccess,
                                    ),
                                  );

                                  await loadUsers();
                                } catch (e) {
                                  setDialogState(() {
                                    isCreating = false;
                                  });

                                  if (!mounted) {
                                    return;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Failed to create user: $e',
                                      ),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.adminPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isCreating
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Create User',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: OutlinedButton(
                        onPressed: isCreating
                            ? null
                            : () {
                                Navigator.pop(dialogContext);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.adminText,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppColors.adminBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // EDIT USER
  // =========================================================

  void showEditUserDialog(Map<String, dynamic> user) {
    final firstNameController = TextEditingController(
      text: (user['first_name'] ?? '').toString(),
    );

    final lastNameController = TextEditingController(
      text: (user['last_name'] ?? '').toString(),
    );

    final emailController = TextEditingController(
      text: (user['email'] ?? '').toString(),
    );

    String selectedRole = (user['role'] ?? 'STUDENT').toString();

    bool isActive = user['is_active'] == true;

    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),

              title: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edit User',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.adminText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Update account information',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.adminTextMuted),
                    onPressed: isSaving
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                  ),
                ],
              ),

              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _dialogTextField(
                              controller: firstNameController,
                              label: 'First Name',
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: _dialogTextField(
                              controller: lastNameController,
                              label: 'Last Name',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _dialogTextField(
                        controller: emailController,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: _inputDecoration(
                          label: 'Role',
                          icon: Icons.badge_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ADMIN',
                            child: Text('ICTD Administrator'),
                          ),
                          DropdownMenuItem(
                            value: 'OSAS',
                            child: Text('OSAS Admission Officer'),
                          ),
                          DropdownMenuItem(
                            value: 'DEPT_HEAD',
                            child: Text('Department Head'),
                          ),
                          DropdownMenuItem(
                            value: 'INSTRUCTOR',
                            child: Text('Instructor'),
                          ),
                          DropdownMenuItem(
                            value: 'STUDENT',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'APPLICANT',
                            child: Text('Applicant'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  selectedRole = value;
                                });
                              },
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<bool>(
                        initialValue: isActive,
                        decoration: _inputDecoration(
                          label: 'Status',
                          icon: Icons.toggle_on_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(value: true, child: Text('Active')),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Inactive'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  isActive = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),

              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),

              actions: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final firstName = firstNameController.text
                                    .trim();

                                final lastName = lastNameController.text.trim();

                                final email = emailController.text.trim();

                                if (firstName.isEmpty ||
                                    lastName.isEmpty ||
                                    email.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please fill in all required fields.',
                                      ),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }

                                final rawId = user['id'];

                                final int? userId = rawId is int
                                    ? rawId
                                    : int.tryParse(rawId.toString());

                                if (userId == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Invalid user ID.'),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() {
                                  isSaving = true;
                                });

                                try {
                                  await UserService.updateUser(
                                     token: widget.token,
                                    id: userId,
                                    firstName: firstName,
                                    lastName: lastName,
                                    email: email,
                                    role: selectedRole,
                                    isActive: isActive,
                                  );

                                  if (!mounted) {
                                    return;
                                  }

                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'User successfully updated!',
                                      ),
                                      backgroundColor: AppColors.adminSuccess,
                                    ),
                                  );

                                  await loadUsers();
                                } catch (e) {
                                  setDialogState(() {
                                    isSaving = false;
                                  });

                                  if (!mounted) {
                                    return;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Failed to update user: $e',
                                      ),
                                      backgroundColor: AppColors.adminDanger,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.adminPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSaving
                            ? null
                            : () {
                                Navigator.pop(dialogContext);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.adminText,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppColors.adminBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // DELETE USER
  // =========================================================

  Future<void> showDeleteUserDialog(Map<String, dynamic> user) async {
    final firstName = (user['first_name'] ?? '').toString();

    final lastName = (user['last_name'] ?? '').toString();

    final email = (user['email'] ?? '').toString();

    final fullName = '$firstName $lastName'.trim();

    final displayName = fullName.isEmpty ? email : fullName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.adminDanger),
              SizedBox(width: 10),
              Text(
                'Delete User',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminText,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete '
            '$displayName?\n\n'
            'This action cannot be undone.',
            style: const TextStyle(color: AppColors.adminText),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminDanger,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final rawId = user['id'];

    final int? userId = rawId is int ? rawId : int.tryParse(rawId.toString());

    if (userId == null) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid user ID.'),
          backgroundColor: AppColors.adminDanger,
        ),
      );

      return;
    }

    try {
      await UserService.deleteUser(
        token: widget.token,
        id: userId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User successfully deleted!'),
          backgroundColor: AppColors.adminSuccess,
        ),
      );

      await loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete user: $e'),
          backgroundColor: AppColors.adminDanger,
        ),
      );
    }
  }

  // =========================================================
  // DIALOG TEXT FIELD
  // =========================================================

  Widget _dialogTextField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _inputDecoration(label: label, icon: icon),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    IconData? icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.adminTextMuted),
      prefixIcon: icon == null ? null : Icon(icon, color: AppColors.adminTextMuted),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.adminBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.adminBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.adminPrimary, width: 1.4),
      ),
    );
  }

  // =========================================================
  // PAGE
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      body: Padding(
        // Keep the existing desktop spacing exactly the same.
        padding: EdgeInsets.all(isMobile ? 20 : 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            if (isMobile)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'USER MANAGEMENT',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.adminTextMuted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Manage System Users',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.adminText,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Manage system users and their roles',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: showAddUserDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add User'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.adminPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            else
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'USER MANAGEMENT',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.adminTextMuted,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Manage System Users',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.adminText,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Manage system users and their roles',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: showAddUserDialog,
                    icon: const Icon(Icons.add, size: 19),
                    label: const Text('Add User'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.adminPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 24),

            // SEARCH
            TextField(
              controller: searchController,
              onChanged: searchUsers,
              decoration: InputDecoration(
                hintText: 'Search users by name, email, or role...',
                hintStyle: const TextStyle(
                  color: AppColors.adminTextMuted,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.adminTextMuted,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.adminBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.adminBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.adminPrimary),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.adminPrimary,
                      ),
                    )
                  : filteredUsers.isEmpty
                      ? _buildEmptyState()
                      : isMobile
                          ? _buildMobileUserList()
                          : _buildUserTable(),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // MOBILE USER LIST
  // =========================================================

  Widget _buildMobileUserList() {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: filteredUsers.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final user = filteredUsers[index];
        final firstName = (user['first_name'] ?? '').toString();
        final lastName = (user['last_name'] ?? '').toString();
        final email = (user['email'] ?? '').toString();
        final role = (user['role'] ?? 'STUDENT').toString();
        final isActive = user['is_active'] == true;
        final fullName = '$firstName $lastName'.trim();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.adminBorder),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.adminPrimary.withValues(alpha: 0.10),
                    child: Text(
                      _initials(firstName, lastName, email),
                      style: const TextStyle(
                        color: AppColors.adminPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName.isEmpty ? 'Unnamed User' : fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.adminText,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'User actions',
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppColors.adminTextMuted,
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        showEditUserDialog(user);
                      } else if (value == 'delete') {
                        showDeleteUserDialog(user);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 19,
                              color: AppColors.adminPrimary,
                            ),
                            SizedBox(width: 10),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 19,
                              color: AppColors.adminDanger,
                            ),
                            SizedBox(width: 10),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _roleBadge(role),
                  _statusBadge(isActive),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 54, color: AppColors.adminTextMuted),

            SizedBox(height: 12),

            Text(
              'No users found',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.adminText,
              ),
            ),

            SizedBox(height: 5),

            Text(
              'Try adding a new user or changing your search.',
              style: TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // USER TABLE
  // =========================================================

  Widget _buildUserTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // TABLE HEADER
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              color: AppColors.adminBackground,
              border: Border(bottom: BorderSide(color: AppColors.adminBorder)),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'NAME',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ),

                Expanded(
                  flex: 4,
                  child: Text(
                    'EMAIL',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ),

                Expanded(
                  flex: 2,
                  child: Text(
                    'ROLE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ),

                Expanded(
                  flex: 2,
                  child: Text(
                    'STATUS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ),

                Expanded(
                  flex: 2,
                  child: Text(
                    'ACTIONS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ACCOUNT LIST
          Expanded(
            child: ListView.separated(
              itemCount: filteredUsers.length,
              separatorBuilder: (context, index) {
                return const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.adminBorder,
                );
              },
              itemBuilder: (context, index) {
                final user = filteredUsers[index];

                final firstName = (user['first_name'] ?? '').toString();

                final lastName = (user['last_name'] ?? '').toString();

                final email = (user['email'] ?? '').toString();

                final role = (user['role'] ?? 'STUDENT').toString();

                final isActive = user['is_active'] == true;

                final fullName = '$firstName $lastName'.trim();

                return Container(
                  constraints: const BoxConstraints(minHeight: 58),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      // NAME
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.adminPrimary
                                  .withValues(alpha: 0.10),
                              child: Text(
                                _initials(firstName, lastName, email),
                                style: const TextStyle(
                                  color: AppColors.adminPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                            const SizedBox(width: 10),

                            Expanded(
                              child: Text(
                                fullName.isEmpty ? 'Unnamed User' : fullName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.adminText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // EMAIL
                      Expanded(
                        flex: 4,
                        child: Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ),

                      // ROLE
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _roleBadge(role),
                        ),
                      ),

                      // STATUS
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _statusBadge(isActive),
                        ),
                      ),

                      // ACTIONS
                      Expanded(
                        flex: 2,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 19,
                                color: AppColors.adminPrimary,
                              ),
                              onPressed: () {
                                showEditUserDialog(user);
                              },
                            ),

                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 19,
                                color: AppColors.adminDanger,
                              ),
                              onPressed: () {
                                showDeleteUserDialog(user);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // INITIALS
  // =========================================================

  String _initials(String firstName, String lastName, String email) {
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '${firstName[0]}${lastName[0]}'.toUpperCase();
    }

    if (firstName.isNotEmpty) {
      return firstName[0].toUpperCase();
    }

    if (email.isNotEmpty) {
      return email[0].toUpperCase();
    }

    return '?';
  }

  // =========================================================
  // ROLE BADGE
  // =========================================================

  Widget _roleBadge(String role) {
    String text;

    switch (role) {
      case 'ADMIN':
        text = 'admin';
        break;

      case 'OSAS':
        text = 'osas';
        break;

      case 'DEPT_HEAD':
        text = 'dept head';
        break;

      case 'INSTRUCTOR':
        text = 'instructor';
        break;

      case 'STUDENT':
        text = 'student';
        break;

      case 'APPLICANT':
        text = 'applicant';
        break;

      default:
        text = role.toLowerCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.adminPrimary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.adminPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // =========================================================
  // STATUS BADGE
  // =========================================================

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: active
            ? AppColors.adminSuccess.withValues(alpha: 0.10)
            : AppColors.adminDanger.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'Active' : 'Inactive',
        style: TextStyle(
          color: active ? AppColors.adminSuccess : AppColors.adminDanger,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Future<void> loadDepartments() async {
    setState(() {
      _isLoadingDepartments = true;
    });

    try {
      final data = await UserService.getDepartments(widget.token);

      if (!mounted) return;

      setState(() {
        departments = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load departments.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
        });
      }
    }
  }
}
