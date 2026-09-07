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
            'Please enter your username and password.';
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
          username: resultUsername,
          token: accessToken,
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
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          AppColors.background,

      body: Center(
        child: Container(
          width: 400,

          padding:
              const EdgeInsets.all(
            32,
          ),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius:
                BorderRadius.circular(
              24,
            ),

            boxShadow: [
              BoxShadow(
                color: Colors.black
                    .withValues(
                  alpha: 0.05,
                ),

                blurRadius: 20,

                offset:
                    const Offset(
                  0,
                  8,
                ),
              ),
            ],
          ),

          child: Column(
            mainAxisSize:
                MainAxisSize.min,

            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Container(
                width: 44,
                height: 44,

                decoration:
                    BoxDecoration(
                  gradient:
                      const LinearGradient(
                    colors: [
                      AppColors
                          .primaryStart,

                      AppColors
                          .primaryEnd,
                    ],
                  ),

                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),

                child: const Icon(
                  Icons.circle,

                  color:
                      AppColors.amber,

                  size: 20,
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              const Text(
                'Welcome back',

                style: TextStyle(
                  fontSize: 24,

                  fontWeight:
                      FontWeight.bold,

                  color:
                      AppColors.textDark,
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              const Text(
                'Log in to your EvalSmart account',

                style: TextStyle(
                  fontSize: 14,

                  color:
                      AppColors.textGray,
                ),
              ),

              const SizedBox(
                height: 28,
              ),

              _buildTextField(
                _usernameController,
                'Username',
                false,
              ),

              const SizedBox(
                height: 16,
              ),

              _buildTextField(
                _passwordController,
                'Password',
                true,
              ),

              const SizedBox(
                height: 20,
              ),

              if (_errorMessage != null)
                Padding(
                  padding:
                      const EdgeInsets.only(
                    bottom: 16,
                  ),

                  child: Text(
                    _errorMessage!,

                    style:
                        const TextStyle(
                      color:
                          AppColors.error,

                      fontSize: 13,
                    ),
                  ),
                ),

              SizedBox(
                width:
                    double.infinity,

                height: 48,

                child: ElevatedButton(
                  onPressed:
                      _isLoading
                          ? null
                          : _handleLogin,

                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        AppColors
                            .primaryStart,

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                  ),

                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,

                          child:
                              CircularProgressIndicator(
                            color:
                                Colors.white,

                            strokeWidth:
                                2,
                          ),
                        )

                      : const Text(
                          'Log in',

                          style:
                              TextStyle(
                            color:
                                Colors.white,

                            fontSize:
                                15,

                            fontWeight:
                                FontWeight
                                    .w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(
                height: 16,
              ),

              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder:
                            (context) =>
                                const RegisterScreen(),
                      ),
                    );
                  },

                  child: const Text(
                    "Don't have an account? Register here",

                    style: TextStyle(
                      color:
                          AppColors
                              .primaryStart,

                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildTextField(
    TextEditingController controller,
    String label,
    bool isPassword,
  ) {
    return TextField(
      controller: controller,

      obscureText: isPassword,

      onSubmitted: (_) {
        if (!_isLoading) {
          _handleLogin();
        }
      },

      decoration:
          InputDecoration(
        labelText: label,

        filled: true,

        fillColor:
            AppColors.background,

        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            12,
          ),

          borderSide:
              BorderSide.none,
        ),

        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}