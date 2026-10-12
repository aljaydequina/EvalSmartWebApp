import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/screens/auth/register.dart';
import 'package:evalsmart_app/screens/auth/forgot_password.dart';
import 'package:evalsmart_app/screens/admin/admin_dashboard.dart';
import 'package:evalsmart_app/screens/admission/osas_dashboard.dart';
import 'package:evalsmart_app/screens/department/dept_dashboard.dart';
import 'package:evalsmart_app/screens/student/student_dashboard.dart';
import 'package:evalsmart_app/screens/instructor/instructor_dashboard.dart';
import 'package:evalsmart_app/screens/applicant/applicant_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color blue = Color(0xFF108CF7);
  static const Color deepBlue = Color(0xFF1A27C8);
  static const Color bodyBlue = Color(0xFF4561A7);
  static const Color hintBlue = Color(0xFF85A8EB);
  static const Color borderBlue = Color(0xFFB9DBFF);
  static const Color pageBg = Color(0xFFF3F8FF);

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _keepSignedIn = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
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
      final result = await AuthService.login(username, password);

      if (!mounted) return;

      final role = result['role']?.toString().trim().toUpperCase();
      final resultUsername = result['username']?.toString() ?? username;
      final displayName = result['display_name']?.toString().trim() ?? '';
      final studentNumber =
          result['student_number']?.toString().trim() ?? '';
      final schoolEmail = result['school_email']?.toString().trim() ?? '';
      final accessToken = result['access']?.toString() ?? '';

      if (accessToken.isEmpty) {
        setState(() {
          _errorMessage =
              'Login failed. Access token was not received.';
        });
        return;
      }

      Widget destination;

      if (role == 'ADMIN') {
        destination = AdminDashboard(
          username: resultUsername,
          token: accessToken,
        );
      } else if (role == 'OSAS') {
        destination = OsasDashboard(
          username: resultUsername,
          token: accessToken,
        );
      } else if (role == 'DEPT_HEAD') {
        destination = DeptDashboard(
          username: resultUsername,
          token: accessToken,
        );
      } else if (role == 'INSTRUCTOR') {
        destination = InstructorDashboard(
          username: resultUsername,
          token: accessToken,
        );
      } else if (role == 'STUDENT') {
        destination = StudentDashboard(
          username: displayName.isNotEmpty
              ? displayName
              : resultUsername,
          token: accessToken,
          studentNumber: studentNumber,
          schoolEmail: schoolEmail,
        );
      } else if (role == 'APPLICANT') {
        destination = ApplicantDashboard(
          username: resultUsername,
          token: accessToken,
        );
      } else {
        setState(() {
          _errorMessage =
              'This account does not have an available dashboard yet.';
        });
        return;
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    } catch (e) {
      if (!mounted) return;

      final error = e.toString().toLowerCase();
      String message;

      if (error.contains('no active account') ||
          error.contains('invalid username') ||
          error.contains('invalid credentials') ||
          error.contains('unauthorized') ||
          error.contains('401')) {
        message = 'Invalid username or password.';
      } else if (error.contains('too many sign-in attempts')) {
        message = e.toString().replaceFirst('Exception: ', '');
      } else if (error.contains('failed to fetch') ||
          error.contains('clientfailed') ||
          error.contains('clientexception') ||
          error.contains('xmlhttprequest') ||
          error.contains('socketexception') ||
          error.contains('connection refused') ||
          error.contains('network')) {
        message =
            'Unable to connect to the server. Please try again later.';
      } else {
        message = 'Login failed. Please try again.';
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
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: pageBg,
      body: width < 900 ? _buildMobile() : _buildDesktop(),
    );
  }

  // ============================================================
  // DESKTOP
  // ============================================================

  Widget _buildDesktop() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;

        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: pageBg),

            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: w * 0.645,
              child: ClipPath(
                clipper: const _DiagonalClipper(),
                child: _buildLeftPanel(),
              ),
            ),

            // soft translucent strip beside the diagonal
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DiagonalStripPainter(),
                ),
              ),
            ),

            // Transparent right region so it never cuts the diagonal.
            Positioned(
              left: w * 0.615,
              right: 0,
              top: 0,
              bottom: 0,
              child: _buildRightPanel(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLeftPanel() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/enverga_login_background.png',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),

        Container(
          color: const Color(0xFF1268C5).withValues(alpha: 0.52),
        ),

        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF6FB5EE).withValues(alpha: 0.14),
                Colors.transparent,
                const Color(0xFF06488C).withValues(alpha: 0.29),
              ],
            ),
          ),
        ),

        LayoutBuilder(
          builder: (context, c) {
            return Stack(
              children: [
                Positioned(
                  left: c.maxWidth * 0.082,
                  top: 38,
                  child: Text(
                    'P E O P L E   •   P U R P O S E   •   P R O G R E S S',
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 11.2,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.8,
                      shadows: const [
                        Shadow(
                          color: Color(0x55000000),
                          blurRadius: 7,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),

                Align(
                  alignment: const Alignment(-0.12, 0.00),
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: c.maxWidth * 0.10,
                    ),
                    child: SizedBox(
                      width: c.maxWidth * 0.54,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/evalsmart_logo.png',
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 12),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'SCAN  •  ANALYZE  •  EMPOWER',
                              maxLines: 1,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.0,
                                shadows: const [
                                  Shadow(
                                    color: Color(0x55000000),
                                    blurRadius: 7,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Positioned(
                  left: c.maxWidth * 0.08,
                  right: c.maxWidth * 0.19,
                  bottom: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'M A N U E L   S .   E N V E R G A   U N I V E R S I T Y   F O U N D A T I O N',
                      maxLines: 1,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 10.2,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.05,
                        shadows: const [
                          Shadow(
                            color: Color(0x55000000),
                            blurRadius: 7,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildRightPanel() {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 20,
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 620,
            height: 732,
            child: _referenceFormFrame(),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // RIGHT FORM — native Flutter, coordinates based on reference
  // ============================================================

  Widget _referenceFormFrame() {
    final errorShown = _errorMessage != null;

    return Stack(
      children: [
        const Positioned(
          left: 34,
          top: 71,
          child: _RoundedCorner(topLeft: true),
        ),
        const Positioned(
          right: 34,
          top: 71,
          child: _RoundedCorner(topRight: true),
        ),
        const Positioned(
          left: 34,
          bottom: 75,
          child: _RoundedCorner(bottomLeft: true),
        ),
        const Positioned(
          right: 34,
          bottom: 75,
          child: _RoundedCorner(bottomRight: true),
        ),

        Positioned(
          left: 67,
          top: 149,
          child: Text(
            'Welcome back',
            style: GoogleFonts.poppins(
              color: deepBlue,
              fontSize: 50,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.8,
            ),
          ),
        ),

        Positioned(
          left: 68,
          top: 211,
          child: Text(
            'Sign in to your EvalSmart account',
            style: GoogleFonts.poppins(
              color: const Color(0xFF4C68B4),
              fontSize: 16,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
          ),
        ),

        Positioned(
          left: 68,
          top: 268,
          width: 508,
          child: _buildEmailField(),
        ),

        Positioned(
          left: 68,
          top: 357,
          width: 508,
          child: _buildPasswordField(),
        ),

        if (errorShown)
          Positioned(
            left: 68,
            top: 431,
            width: 508,
            child: _buildErrorBox(),
          ),

        Positioned(
          left: 68,
          top: errorShown ? 474 : 444,
          width: 508,
          child: _buildOptionsRow(),
        ),

        Positioned(
          left: 68,
          top: errorShown ? 523 : 492,
          width: 508,
          child: _buildLoginButton(),
        ),

        Positioned(
          left: 68,
          top: errorShown ? 612 : 589,
          width: 508,
          child: _buildRegisterRow(),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderBlue,
          width: 1.25,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D1C68D9),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.mail_outline_rounded,
            color: blue,
            size: 21,
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: 93,
            child: Text(
              'Email / ID',
              style: GoogleFonts.poppins(
                color: deepBlue,
                fontSize: 14.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _usernameController,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const <String>[],
              style: GoogleFonts.poppins(
                color: bodyBlue,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                hintText: 'name\@mseuf.edu.ph',
                hintStyle: GoogleFonts.poppins(
                  color: hintBlue,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField() {
    return Container(
      height: 68,
      padding: const EdgeInsets.only(
        left: 18,
        right: 7,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderBlue,
          width: 1.25,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D1C68D9),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: blue,
            size: 21,
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: 93,
            child: Text(
              'Password',
              style: GoogleFonts.poppins(
                color: deepBlue,
                fontSize: 14.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[],
              enableSuggestions: false,
              autocorrect: false,
              onSubmitted: (_) {
                if (!_isLoading) {
                  _handleLogin();
                }
              },
              style: GoogleFonts.poppins(
                color: bodyBlue,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                hintText: 'Enter your password',
                hintStyle: GoogleFonts.poppins(
                  color: hintBlue,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          IconButton(
            splashRadius: 17,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 38,
            ),
            onPressed: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: blue,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsRow() {
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _keepSignedIn = !_keepSignedIn;
              });
            },
            borderRadius: BorderRadius.circular(5),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: _keepSignedIn ? blue : Colors.white,
                    border: Border.all(
                      color: const Color(0xFF7B93D7),
                      width: 1.35,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: _keepSignedIn
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Text(
                  'Keep me signed in',
                  style: GoogleFonts.poppins(
                    color: bodyBlue,
                    fontSize: 13.3,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          TextButton(
            onPressed: _isLoading ? null : () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ForgotPasswordScreen(
                    initialIdentifier: _usernameController.text.trim(),
                  ),
                ),
              );
            },
            style: TextButton.styleFrom(
              foregroundColor: blue,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Forgot password?',
              style: GoogleFonts.poppins(
                fontSize: 13.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.25),
            blurRadius: 25,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading ? null : _handleLogin,
          borderRadius: BorderRadius.circular(13),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xFF28A0FF),
                  Color(0xFF0B84F1),
                ],
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 26,
              ),
              child: _isLoading
                  ? const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Log in',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 29,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterRow() {
    return SizedBox(
      height: 25,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'New to EvalSmart?',
            style: GoogleFonts.poppins(
              color: bodyBlue,
              fontSize: 13.2,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(width: 5),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RegisterScreen(),
                ),
              );
            },
            style: TextButton.styleFrom(
              foregroundColor: blue,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Register here',
              style: GoogleFonts.poppins(
                fontSize: 13.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFFECACA),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              _errorMessage!,
              style: GoogleFonts.poppins(
                color: const Color(0xFFB42318),
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MOBILE
  // ============================================================

  Widget _buildMobile() {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 275,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/enverga_login_background.png',
                    fit: BoxFit.cover,
                  ),
                  Container(
                    color: const Color(0xFF1268C5)
                        .withValues(alpha: 0.52),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Image.asset(
                        'assets/images/evalsmart_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 12,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 620,
                  height: 732,
                  child: _referenceFormFrame(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DIAGONAL
// ============================================================

class _DiagonalClipper extends CustomClipper<Path> {
  const _DiagonalClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.75, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _DiagonalClipper oldClipper) => false;
}

class _DiagonalStripPainter extends CustomPainter {
  const _DiagonalStripPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final topX = size.width * 0.645;
    final bottomX = topX * 0.75;
    final strip = size.width * 0.018;

    final path = Path()
      ..moveTo(topX, 0)
      ..lineTo(topX + strip, 0)
      ..lineTo(bottomX + strip, size.height)
      ..lineTo(bottomX, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFD7ECFF)
            .withValues(alpha: 0.48),
    );
  }

  @override
  bool shouldRepaint(
    covariant _DiagonalStripPainter oldDelegate,
  ) =>
      false;
}

// ============================================================
// ROUNDED SCANNER CORNERS
// ============================================================

class _RoundedCorner extends StatelessWidget {
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  const _RoundedCorner({
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(
        painter: _RoundedCornerPainter(
          topLeft: topLeft,
          topRight: topRight,
          bottomLeft: bottomLeft,
          bottomRight: bottomRight,
        ),
      ),
    );
  }
}

class _RoundedCornerPainter extends CustomPainter {
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  const _RoundedCornerPainter({
    required this.topLeft,
    required this.topRight,
    required this.bottomLeft,
    required this.bottomRight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _LoginScreenState.blue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const arm = 34.0;
    const radius = 8.0;
    final path = Path();

    if (topLeft) {
      path
        ..moveTo(0, arm)
        ..lineTo(0, radius)
        ..quadraticBezierTo(0, 0, radius, 0)
        ..lineTo(arm, 0);
    }

    if (topRight) {
      path
        ..moveTo(size.width - arm, 0)
        ..lineTo(size.width - radius, 0)
        ..quadraticBezierTo(
          size.width,
          0,
          size.width,
          radius,
        )
        ..lineTo(size.width, arm);
    }

    if (bottomLeft) {
      path
        ..moveTo(0, size.height - arm)
        ..lineTo(0, size.height - radius)
        ..quadraticBezierTo(
          0,
          size.height,
          radius,
          size.height,
        )
        ..lineTo(arm, size.height);
    }

    if (bottomRight) {
      path
        ..moveTo(size.width, size.height - arm)
        ..lineTo(size.width, size.height - radius)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width - radius,
          size.height,
        )
        ..lineTo(size.width - arm, size.height);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
    covariant _RoundedCornerPainter oldDelegate,
  ) =>
      false;
}
