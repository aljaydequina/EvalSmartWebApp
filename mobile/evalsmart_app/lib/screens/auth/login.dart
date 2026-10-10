import 'package:evalsmart_app/screens/auth/forgot_password.dart';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

import 'package:evalsmart_app/screens/auth/register.dart';
import 'package:evalsmart_app/screens/admin/admin_dashboard.dart';
import 'package:evalsmart_app/screens/admission/osas_dashboard.dart';
import 'package:evalsmart_app/screens/department/dept_dashboard.dart';
import 'package:evalsmart_app/screens/student/student_dashboard.dart';
import 'package:evalsmart_app/screens/instructor/instructor_dashboard.dart';
import 'package:evalsmart_app/screens/applicant/applicant_dashboard.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() =>
      _LoginScreenState();
}


class _LoginScreenState
    extends State<LoginScreen> {
  final _usernameController =
      TextEditingController();

  final _passwordController =
      TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;


  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  Future<void> _handleLogin() async {
    final username =
        _usernameController.text.trim();

    final password =
        _passwordController.text;

    if (username.isEmpty ||
        password.isEmpty) {
      setState(() {
        _errorMessage =
            'Please enter your username/student email and password.';
      });

      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result =
          await AuthService.login(
        username,
        password,
      );

      if (!mounted) return;

      final role =
          result['role']
              ?.toString()
              .trim()
              .toUpperCase();

      final resultUsername =
          result['username']
                  ?.toString() ??
              username;

      final displayName =
          result['display_name']
                  ?.toString()
                  .trim() ??
              '';

      final studentNumber =
          result['student_number']
                  ?.toString()
                  .trim() ??
              '';

      final schoolEmail =
          result['school_email']
                  ?.toString()
                  .trim() ??
              '';

      final accessToken =
          result['access']
                  ?.toString() ??
              '';

      if (accessToken.isEmpty) {
        setState(() {
          _errorMessage =
              'Login failed. Access token was not received.';
        });

        return;
      }

      Widget destination;


      // =====================================================
      // ADMIN
      // =====================================================

      if (role == 'ADMIN') {
        destination =
            AdminDashboard(
          username: resultUsername,
          token: accessToken,
        );
      }


      // =====================================================
      // OSAS
      // =====================================================

      else if (role == 'OSAS') {
        destination =
            OsasDashboard(
          username: resultUsername,
          token: accessToken,
        );
      }


      // =====================================================
      // DEPARTMENT HEAD
      // =====================================================

      else if (
          role == 'DEPT_HEAD') {
        destination =
            DeptDashboard(
          username: resultUsername,
          token: accessToken,
        );
      }


      // =====================================================
      // INSTRUCTOR
      // =====================================================

      else if (
          role == 'INSTRUCTOR') {
        destination =
            InstructorDashboard(
          username: resultUsername,
          token: accessToken,
        );
      }


      // =====================================================
      // STUDENT
      // =====================================================

      else if (
          role == 'STUDENT') {
        destination =
            StudentDashboard(
          username: displayName.isNotEmpty
              ? displayName
              : resultUsername,
          token: accessToken,
          studentNumber: studentNumber,
          schoolEmail: schoolEmail,
        );
      }

      // =====================================================
      // APPLICANT
      // =====================================================

      else if (role == 'APPLICANT') {
        destination = ApplicantDashboard(
          username: resultUsername,
          token: accessToken,
        );
      }


      // =====================================================
      // UNKNOWN ROLE
      // =====================================================

      else {
        setState(() {
          _errorMessage =
              'This account does not have an available dashboard yet.';
        });

        return;
      }


      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              destination,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      final error =
          e.toString().toLowerCase();

      String message;

      if (error.contains(
              'no active account') ||
          error.contains(
              'invalid username') ||
          error.contains(
              'invalid credentials') ||
          error.contains(
              'unauthorized') ||
          error.contains('401')) {
        message =
            'Invalid username or password.';
      } else if (error.contains('too many sign-in attempts.')) {
        message = e.toString().replaceFirst('Exception: ', '');
      } else if (
          error.contains(
              'failed to fetch') ||
          error.contains(
              'clientfailed') ||
          error.contains(
              'clientexception') ||
          error.contains(
              'xmlhttprequest') ||
          error.contains(
              'socketexception') ||
          error.contains(
              'connection refused') ||
          error.contains(
              'network')) {
        message =
            'Unable to connect to the server. Please try again later.';
      } else {
        message =
            'Login failed. Please try again.';
      }

      setState(() {
        _errorMessage = message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 700;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/enverga_login_background.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),

          // Soft blue wash keeps the campus photo subtle behind the form.
          Container(
            color: AppColors.background.withValues(alpha: 0.78),
          ),

          // Cool blue tint near the bottom.
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.adminPrimary.withValues(alpha: 0.08),
                ],
              ),
            ),
          ),

          if (!isMobile) ...[
            const Positioned(
              top: 48,
              left: 50,
              child: _TopLeftDecoration(),
            ),
            const Positioned(
              top: 48,
              right: 58,
              child: _TopRightDecoration(),
            ),
            const Positioned(
              left: 48,
              bottom: 28,
              child: Text(
                'MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3.2,
                  color: Color(0xFF3F6685),
                ),
              ),
            ),
            const Positioned(
              right: 58,
              bottom: 28,
              child: Text(
                'LUCENA CITY, PHILIPPINES',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3.2,
                  color: Color(0xFF3F6685),
                ),
              ),
            ),
          ],

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 18 : 32,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isMobile ? 360 : 450,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      isMobile ? 22 : 26,
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 12,
                        sigmaY: 12,
                      ),
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 20 : 32,
                          isMobile ? 22 : 28,
                          isMobile ? 20 : 32,
                          isMobile ? 20 : 26,
                        ),
                        decoration: BoxDecoration(
                          // Requested 90% opacity.
                          color: AppColors.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(
                            isMobile ? 22 : 26,
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.shadow.withValues(alpha: 0.14),
                              blurRadius: 34,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildBranding(isMobile: isMobile),

                            SizedBox(height: isMobile ? 16 : 18),

                            Divider(
                              color: AppColors.adminBorder.withValues(
                                alpha: 0.88,
                              ),
                            ),

                            SizedBox(height: isMobile ? 16 : 20),

                            Text(
                              'Welcome back',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: isMobile ? 24 : 28,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                color: AppColors.adminPrimary,
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              'Sign in to your EvalSmart account',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.adminTextMuted,
                              ),
                            ),

                            SizedBox(height: isMobile ? 18 : 20),

                            _buildTextField(
                              controller: _usernameController,
                              hintText: 'Username / Student Email',
                              icon: Icons.person_outline_rounded,
                              isPassword: false,
                            ),

                            const SizedBox(height: 10),

                            _buildTextField(
                              controller: _passwordController,
                              hintText: 'Password',
                              icon: Icons.lock_outline_rounded,
                              isPassword: true,
                            ),

                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isLoading ? null : () {
                                  Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => const ForgotPasswordScreen(),
                                  ));
                                },
                                child: const Text('Forgot password?'),
                              ),
                            ),

                            if (_errorMessage != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.adminDangerSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: AppColors.adminDanger,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: const TextStyle(
                                          color: AppColors.adminDanger,
                                          fontSize: 12,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 14),

                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton(
                                onPressed:
                                    _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.adminPrimary,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      AppColors.adminPrimary.withValues(
                                    alpha: 0.58,
                                  ),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Log In',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          SizedBox(width: 10),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            Divider(
                              color: AppColors.adminBorder.withValues(
                                alpha: 0.85,
                              ),
                            ),

                            const SizedBox(height: 10),

                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.center,
                              children: [
                                const Text(
                                  "Don't have an account?",
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.adminTextMuted,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const RegisterScreen(),
                                      ),
                                    );
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.adminPrimary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                  ),
                                  child: const Text(
                                    'Register here',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranding({
    required bool isMobile,
  }) {
    if (isMobile) {
      return Column(
        children: [
          Image.asset(
            'assets/images/enverga_university_logo.png',
            width: 105,
            height: 82,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 10),
          _buildEvalSmartLogo(centered: true),
          const SizedBox(height: 13),
          const Text(
            'Manuel S. Enverga University Foundation',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'KNOWLEDGE FOR A BETTER TOMORROW',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.5,
              color: AppColors.adminTextMuted,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/enverga_university_logo.png',
              width: 96,
              height: 96,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 18),
            Container(
              width: 1,
              height: 82,
              color: AppColors.adminBorder,
            ),
            const SizedBox(width: 20),
            Flexible(
              child: _buildEvalSmartLogo(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Manuel S. Enverga University Foundation',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.adminPrimary,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'KNOWLEDGE FOR A BETTER TOMORROW',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 3.1,
            color: AppColors.adminTextMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildEvalSmartLogo({
    bool centered = false,
  }) {
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.school_rounded,
              size: 30,
              color: AppColors.adminPrimary,
            ),
            const SizedBox(width: 9),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                ),
                children: [
                  TextSpan(
                    text: 'Eval',
                    style: TextStyle(
                      color: AppColors.adminText,
                    ),
                  ),
                  TextSpan(
                    text: 'Smart',
                    style: TextStyle(
                      color: AppColors.adminPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        const Text(
          'E V A L U A T E   •   E N G A G E   •   E M P O W E R',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 7.5,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w700,
            color: AppColors.adminTextMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required bool isPassword,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword ? _obscurePassword : false,
      textInputAction:
          isPassword ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (isPassword && !_isLoading) {
          _handleLogin();
        }
      },
      style: const TextStyle(
        fontSize: 14,
        color: AppColors.adminText,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.adminTextMuted,
        ),
        prefixIcon: Icon(
          icon,
          size: 21,
          color: AppColors.adminTextMuted,
        ),
        suffixIcon: isPassword
            ? IconButton(
                tooltip: _obscurePassword
                    ? 'Show password'
                    : 'Hide password',
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.adminTextMuted,
                ),
              )
            : null,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.adminBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.adminBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.adminPrimary,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _TopLeftDecoration extends StatelessWidget {
  const _TopLeftDecoration();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'P E O P L E',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
            color: Color(0xFF3F6685),
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'P U R P O S E',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
            color: Color(0xFF3F6685),
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'P R O G R E S S',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
            color: Color(0xFF3F6685),
          ),
        ),
        const SizedBox(height: 15),
        Container(
          width: 40,
          height: 2,
          color: AppColors.adminPrimary,
        ),
      ],
    );
  }
}

class _TopRightDecoration extends StatelessWidget {
  const _TopRightDecoration();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'A Brighter\nTomorrow\nTogether',
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: 19,
            height: 1.05,
            fontStyle: FontStyle.italic,
            color: Color(0xFF7A8599),
          ),
        ),
        const SizedBox(height: 13),
        Container(
          width: 40,
          height: 2,
          color: AppColors.adminPrimary,
        ),
      ],
    );
  }
}