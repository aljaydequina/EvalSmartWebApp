import 'package:flutter/material.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class OsasSettingsScreen extends StatefulWidget {
  final String username;
  final String token;

  const OsasSettingsScreen({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<OsasSettingsScreen> createState() => _OsasSettingsScreenState();
}

class _OsasSettingsScreenState extends State<OsasSettingsScreen> {
  final _usernameController = TextEditingController();

  final _emailController = TextEditingController();

  final _currentPasswordController = TextEditingController();

  final _newPasswordController = TextEditingController();

  final _confirmPasswordController = TextEditingController();

  Map<String, dynamic>? _profile;

  bool _isLoading = true;
  bool _isEditingProfile = false;
  bool _isSavingProfile = false;

  bool _isSavingPassword = false;
  bool _showPasswords = false;

  @override
  void initState() {
    super.initState();

    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();

    _currentPasswordController.dispose();

    _newPasswordController.dispose();

    _confirmPasswordController.dispose();

    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AuthService.getProfile(widget.token);

      if (!mounted) return;

      setState(() {
        _profile = profile;

        _usernameController.text =
            profile['username']?.toString() ?? widget.username;

        _emailController.text = profile['email']?.toString() ?? '';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _usernameController.text = widget.username;

        _emailController.text = '';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    final username = _usernameController.text.trim();

    final email = _emailController.text.trim();

    if (username.isEmpty) {
      _showMessage('Username is required.', true);

      return;
    }

    if (email.isEmpty) {
      _showMessage('Email is required.', true);

      return;
    }

    setState(() {
      _isSavingProfile = true;
    });

    try {
      final updatedProfile = await AuthService.updateProfile(
        widget.token,
        username,
        email,
      );

      if (!mounted) return;

      setState(() {
        _profile = updatedProfile;

        _usernameController.text =
            updatedProfile['username']?.toString() ?? username;

        _emailController.text = updatedProfile['email']?.toString() ?? email;

        _isEditingProfile = false;
      });

      _showMessage('Profile updated successfully.', false);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''), true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingProfile = false;
        });
      }
    }
  }

  void _cancelEdit() {
    setState(() {
      _usernameController.text =
          _profile?['username']?.toString() ?? widget.username;

      _emailController.text = _profile?['email']?.toString() ?? '';

      _isEditingProfile = false;
    });
  }

  Future<void> _changePassword() async {
    final currentPassword = _currentPasswordController.text.trim();

    final newPassword = _newPasswordController.text.trim();

    final confirmPassword = _confirmPasswordController.text.trim();

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage('Please complete all password fields.', true);

      return;
    }

    if (newPassword.length < 8) {
      _showMessage('New password must be at least 8 characters.', true);

      return;
    }

    if (newPassword != confirmPassword) {
      _showMessage('New passwords do not match.', true);

      return;
    }

    setState(() {
      _isSavingPassword = true;
    });

    try {
      await AuthService.changePassword(
        widget.token,
        currentPassword,
        newPassword,
      );

      _currentPasswordController.clear();

      _newPasswordController.clear();

      _confirmPasswordController.clear();

      _showMessage('Password changed successfully.', false);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''), true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPassword = false;
        });
      }
    }
  }

  void _showMessage(String message, bool isError) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final username = _profile?['username']?.toString() ?? widget.username;

    final email = _profile?['email']?.toString() ?? '-';

    final isMobile = MediaQuery.of(context).size.width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 28,
        isMobile ? 16 : 24,
        isMobile ? 16 : 28,
        isMobile ? 24 : 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account Settings',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Manage your profile information and account security.',
            style: TextStyle(fontSize: 12, color: AppColors.textGray),
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 800) {
                return Column(
                  children: [
                    _settingsCard(
                      title: 'Profile Information',
                      subtitle: 'Your basic account details.',
                      icon: Icons.person_outline,
                      child: _isLoading
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : _isEditingProfile
                          ? _buildEditProfile()
                          : _buildProfileInformation(username, email),
                    ),

                    const SizedBox(height: 18),

                    _settingsCard(
                      title: 'Security',
                      subtitle: 'Update your account password.',
                      icon: Icons.lock_outline,
                      child: _buildChangePassword(),
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _settingsCard(
                      title: 'Profile Information',
                      subtitle: 'Your basic account details.',
                      icon: Icons.person_outline,
                      child: _isLoading
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : _isEditingProfile
                          ? _buildEditProfile()
                          : _buildProfileInformation(username, email),
                    ),
                  ),

                  const SizedBox(width: 18),

                  Expanded(
                    flex: 2,
                    child: _settingsCard(
                      title: 'Security',
                      subtitle: 'Update your account password.',
                      icon: Icons.lock_outline,
                      child: _buildChangePassword(),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInformation(String username, String email) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoRow('Username', username),

        const Divider(height: 32, color: Color(0xFFEEF0F4)),

        _infoRow('Email Address', email),

        const Divider(height: 32, color: Color(0xFFEEF0F4)),

        _infoRow('Role', 'Admission Officer'),

        const SizedBox(height: 24),

        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              _usernameController.text =
                  _profile?['username']?.toString() ?? widget.username;

              _emailController.text = _profile?['email']?.toString() ?? '';

              _isEditingProfile = true;
            });
          },
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit Profile'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryStart,
            side: BorderSide(
              color: AppColors.primaryStart.withValues(alpha: 0.35),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditProfile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Username',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textGray,
          ),
        ),

        const SizedBox(height: 7),

        TextField(
          controller: _usernameController,
          decoration: _fieldDecoration(hintText: 'Enter username'),
        ),

        const SizedBox(height: 16),

        const Text(
          'Email Address',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textGray,
          ),
        ),

        const SizedBox(height: 7),

        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: _fieldDecoration(hintText: 'Enter email address'),
        ),

        const SizedBox(height: 16),

        const Text(
          'Role',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textGray,
          ),
        ),

        const SizedBox(height: 7),

        TextFormField(
          initialValue: 'Admission Officer',
          enabled: false,
          decoration: _fieldDecoration(
            hintText: 'Admission Officer',
            disabled: true,
          ),
        ),

        const SizedBox(height: 22),

        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: _isSavingProfile ? null : _cancelEdit,
              child: const Text('Cancel'),
            ),

            ElevatedButton.icon(
              onPressed: _isSavingProfile ? null : _saveProfile,
              icon: _isSavingProfile
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check, size: 16),
              label: Text(_isSavingProfile ? 'Saving...' : 'Save Changes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChangePassword() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Current Password',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textGray,
          ),
        ),

        const SizedBox(height: 7),

        _passwordField(_currentPasswordController, 'Enter current password'),

        const SizedBox(height: 16),

        const Text(
          'New Password',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textGray,
          ),
        ),

        const SizedBox(height: 7),

        _passwordField(_newPasswordController, 'Enter new password'),

        const SizedBox(height: 16),

        const Text(
          'Confirm New Password',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textGray,
          ),
        ),

        const SizedBox(height: 7),

        _passwordField(_confirmPasswordController, 'Confirm new password'),

        const SizedBox(height: 12),

        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () {
            setState(() {
              _showPasswords = !_showPasswords;
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _showPasswords,
                    activeColor: AppColors.primaryStart,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) {
                      setState(() {
                        _showPasswords = value ?? false;
                      });
                    },
                  ),
                ),

                const SizedBox(width: 8),

                const Text(
                  'Show passwords',
                  style: TextStyle(fontSize: 11, color: AppColors.textGray),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isSavingPassword ? null : _changePassword,
            icon: _isSavingPassword
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.lock_reset_outlined, size: 16),
            label: Text(_isSavingPassword ? 'Updating...' : 'Update Password'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryStart,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _settingsCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE6E9EF)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryStart.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 18, color: AppColors.primaryStart),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Divider(height: 1, color: Color(0xFFEEF0F4)),

          const SizedBox(height: 20),

          child,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textGray),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textGray),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    bool disabled = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textGray),
      filled: true,
      fillColor: disabled ? const Color(0xFFF7F8FA) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFE1E4EA)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFE1E4EA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: AppColors.primaryStart, width: 1.2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFE6E9EF)),
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, String hintText) {
    return TextField(
      controller: controller,
      obscureText: !_showPasswords,
      decoration: _fieldDecoration(hintText: hintText).copyWith(
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              _showPasswords = !_showPasswords;
            });
          },
          icon: Icon(
            _showPasswords
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 18,
            color: AppColors.textGray,
          ),
        ),
      ),
    );
  }
}
