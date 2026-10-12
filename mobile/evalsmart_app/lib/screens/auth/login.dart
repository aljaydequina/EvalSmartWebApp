import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'mobile_login_view.dart';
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
  static const Color deepBlue = Color(0xFF183D69);
  static const Color bodyBlue = Color(0xFF45617E);
  static const Color borderBlue = Color(0xFFB9DBFF);
  static const Color pageBg = Color(0xFFF3F8FF);

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  _LoginSide _side = _LoginSide.overview;
  bool _photosPaused = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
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


  Duration get _motionDuration => MediaQuery.of(context).disableAnimations
      ? Duration.zero
      : const Duration(milliseconds: 520);

  void _selectSide(_LoginSide side) {
    if (_side == side) return;
    if (side != _LoginSide.login) FocusScope.of(context).unfocus();
    setState(() => _side = side);
  }

  @override
  Widget build(BuildContext context) {
    // Native phones and tablets have their own sign-in flow at any orientation.
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return MobileLoginView(
        usernameController: _usernameController,
        passwordController: _passwordController,
        isLoading: _isLoading,
        obscurePassword: _obscurePassword,
        errorMessage: _errorMessage,
        onTogglePassword: () => setState(() => _obscurePassword = !_obscurePassword),
        onLogin: _handleLogin,
        onForgotPassword: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ForgotPasswordScreen(
            initialIdentifier: _usernameController.text.trim()),
        )),
        onRegister: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
        )),
      );
    }
    return Scaffold(
      backgroundColor: pageBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: IgnorePointer(child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFD8EEFF), Color(0xFFBDD9F2), Color(0xFFE1E5F5)],
            )),
            child: CustomPaint(painter: _LoginBackdropPainter()),
          ))),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth >= 1000
                  ? _buildDesktop()
                  : _buildMobile(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktop() {
    final target = switch (_side) {
      _LoginSide.overview => 0.60,
      _LoginSide.about => 0.78,
      _LoginSide.login => 0.42,
    };
    return LayoutBuilder(
      builder: (context, constraints) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.60, end: target),
        duration: _motionDuration,
        curve: Curves.easeInOutCubic,
        builder: (context, fraction, child) {
          final width = constraints.maxWidth;
          final cut = width * 0.10;
          return Stack(
            fit: StackFit.expand,
            children: [
              // Paint the login surface first; the photo owns the diagonal.
              Positioned(
                left: width * fraction,
                right: 0,
                top: 0,
                bottom: 0,
                child: _buildRightPanel(),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: width * fraction,
                child: ClipPath(
                  clipper: _DiagonalClipper(cut: cut),
                  child: _buildPicturePanel(diagonalPadding: cut),
                ),
              ),
              // The small diagonal gap belongs to the right-side selector.
              Positioned(
                left: width * fraction - cut,
                top: 0,
                bottom: 0,
                width: cut,
                child: ClipPath(
                  clipper: const _RightWedgeClipper(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _selectSide(_LoginSide.login),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPicturePanel({double diagonalPadding = 0, bool mobile = false}) {
    final about = _side == _LoginSide.about;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedScale(
          scale: about ? 1.08 : 1.0,
          duration: _motionDuration,
          curve: Curves.easeOutCubic,
          child: _LoginPhotoSlideshow(
            active: !_photosPaused && (!mobile || _side != _LoginSide.login),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xBB10365B), Color(0x77175486), Color(0xD40B3158)],
            ),
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: about ? null : () => _selectSide(_LoginSide.about),
            child: Padding(
              padding: EdgeInsets.only(right: diagonalPadding),
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: mobile ? 24 : 36,
                    vertical: mobile ? 24 : 36,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - (mobile ? 48 : 72))
                          .clamp(0.0, double.infinity).toDouble(),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedSwitcher(
                          duration: _motionDuration,
                          switchInCurve: Curves.easeOutCubic,
                          transitionBuilder: (child, animation) => FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
                              child: child,
                            ),
                          ),
                          child: about
                              ? _buildAbout()
                              : Column(
                                  key: const ValueKey('picture-intro'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text('EvalSmart',
                                        style: GoogleFonts.poppins(color: Colors.white,
                                          fontSize: mobile ? 44 : 60, height: 1.1,
                                          letterSpacing: -2, fontWeight: FontWeight.w700)),
                                    ),
                                    const SizedBox(height: 24),
                                    OutlinedButton.icon(
                                      onPressed: () => _selectSide(_LoginSide.about),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(color: Colors.white54)),
                                      icon: const Icon(Icons.north_west_rounded, size: 16),
                                      label: const Text('About'),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: diagonalPadding + 12,
          bottom: 12,
          child: IconButton.filledTonal(
            tooltip: _photosPaused ? 'Play background photos' : 'Pause background photos',
            style: IconButton.styleFrom(backgroundColor: const Color(0x66132D49),
              foregroundColor: Colors.white),
            onPressed: () => setState(() => _photosPaused = !_photosPaused),
            icon: Icon(_photosPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 19),
          ),
        ),
      ],
    );
  }

  Widget _buildAbout() {
    return ConstrainedBox(
      key: const ValueKey('about-content'),
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About', style: GoogleFonts.poppins(color: Colors.white70,
            fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Text('EvalSmart', style: GoogleFonts.poppins(color: Colors.white,
            fontSize: 40, height: 1.15, fontWeight: FontWeight.w700,
            letterSpacing: -1.5)),
          const SizedBox(height: 18),
          Text('Admissions, exams, and results in one place.',
            style: GoogleFonts.poppins(color: Colors.white,
              fontSize: 16, height: 1.7)),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: () => _selectSide(_LoginSide.login),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE2F1FF),
              foregroundColor: deepBlue),
            label: const Text('Log in'),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildRightPanel() {
    final about = _side == _LoginSide.about;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectSide(_LoginSide.login),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 20, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _selectSide(_LoginSide.overview),
                icon: const Icon(Icons.grid_view_rounded, size: 16),
                label: const Text('Overview'),
              ),
            ),
          ),
          Expanded(
            child: about
                ? Center(child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextButton(
                      onPressed: () => _selectSide(_LoginSide.login),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.login_rounded, size: 28),
                          SizedBox(height: 12),
                          Text('Log in', textAlign: TextAlign.center),
                          SizedBox(height: 8),
                          Icon(Icons.arrow_back_rounded, size: 18),
                        ],
                      ),
                    ),
                  ))
                : LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 24, 32),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 56)
                              .clamp(0.0, double.infinity).toDouble()),
                        child: Center(
                          child: AnimatedScale(
                            scale: _side == _LoginSide.login ? 1 : 0.97,
                            duration: _motionDuration,
                            curve: Curves.easeOutCubic,
                            child: _buildLoginCard(),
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

  Widget _buildLoginCard() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFFF1F8FF), Color(0xFFDDECFB)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xE6FFFFFF), width: 1.5),
          boxShadow: const [
            BoxShadow(color: Color(0x22295682), blurRadius: 48, offset: Offset(0, 20)),
            BoxShadow(color: Color(0x0D1C4A78), blurRadius: 8, offset: Offset(0, 3)),
          ],
        ),
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF329FF4), Color(0xFF245AC3)]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [BoxShadow(color: Color(0x30247BCD),
                      blurRadius: 14, offset: Offset(0, 5))]),
                  child: const Icon(Icons.login_rounded, color: Colors.white, size: 22),
                ),
              ),
              const SizedBox(height: 18),
              Text('Welcome back', style: GoogleFonts.poppins(
                color: deepBlue, fontSize: 26, height: 1.2,
                fontWeight: FontWeight.w700, letterSpacing: -0.8)),
              const SizedBox(height: 8),
              Text('Sign in to continue.',
                style: GoogleFonts.poppins(color: bodyBlue, fontSize: 12, height: 1.6)),
              const SizedBox(height: 24),
              TextField(
                controller: _usernameController,
                enabled: !_isLoading,
                onTap: () => _selectSide(_LoginSide.login),
                textInputAction: TextInputAction.next,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                autocorrect: false,
                style: const TextStyle(fontSize: 14, color: bodyBlue),
                decoration: _inputDecoration('Email / username', Icons.person_outline_rounded),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                enabled: !_isLoading,
                onTap: () => _selectSide(_LoginSide.login),
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => _handleLogin(),
                style: const TextStyle(fontSize: 14, color: bodyBlue),
                decoration: _inputDecoration('Password', Icons.lock_outline_rounded).copyWith(
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(_obscurePassword
                      ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20, color: blue),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isLoading ? null : () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ForgotPasswordScreen(
                        initialIdentifier: _usernameController.text.trim()),
                    ));
                  },
                  child: const Text('Forgot password?', style: TextStyle(fontSize: 12)),
                ),
              ),
              if (_errorMessage != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(10)),
                    child: Text(_errorMessage!, style: const TextStyle(
                      color: Color(0xFFB42318), fontSize: 12, height: 1.5)),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              FilledButton(
                onPressed: _isLoading ? null : _handleLogin,
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF176ACA),
                  elevation: 5, shadowColor: const Color(0x663078BD),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: _isLoading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Text('Log in'), SizedBox(width: 12),
                          Icon(Icons.arrow_forward_rounded, size: 18)],
                      ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('New to EvalSmart?', style: TextStyle(color: bodyBlue, fontSize: 12)),
                  TextButton(
                    onPressed: _isLoading ? null : () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const RegisterScreen()));
                    },
                    child: const Text('Register here', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: bodyBlue, fontSize: 13),
      prefixIcon: Icon(icon, size: 20, color: blue),
      filled: true,
      fillColor: const Color(0xFFEEF6FF),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderBlue)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: blue, width: 1.5)),
    );
  }

  Widget _buildMobile() {
    final about = _side == _LoginSide.about;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                TextButton(onPressed: () => _selectSide(_LoginSide.overview),
                  child: const Text('Overview')),
                TextButton(onPressed: () => _selectSide(_LoginSide.about),
                  child: const Text('About')),
                TextButton(onPressed: () => _selectSide(_LoginSide.login),
                  child: const Text('Log in')),
              ],
            ),
          ),
          AnimatedContainer(
            duration: _motionDuration,
            curve: Curves.easeInOutCubic,
            height: about ? 390 : (_side == _LoginSide.login ? 0 : 250),
            clipBehavior: Clip.hardEdge,
            decoration: const BoxDecoration(),
            child: _buildPicturePanel(mobile: true),
          ),
          if (!about)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: _buildLoginCard(),
            ),
        ],
      ),
    );
  }
}

enum _LoginSide { overview, about, login }

class _DiagonalClipper extends CustomClipper<Path> {
  final double cut;
  const _DiagonalClipper({required this.cut});

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width - cut, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant _DiagonalClipper oldClipper) => oldClipper.cut != cut;
}

class _RightWedgeClipper extends CustomClipper<Path> {
  const _RightWedgeClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant _RightWedgeClipper oldClipper) => false;
}


class _LoginBackdropPainter extends CustomPainter {
  const _LoginBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0x283F7BAD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * 0.96, size.height * 0.10);
    for (final radius in [110.0, 175.0, 240.0]) {
      canvas.drawCircle(center, radius, stroke);
    }
    final fill = Paint()..color = const Color(0x303887BB);
    for (var row = 0; row < 4; row++) {
      for (var column = 0; column < 5; column++) {
        canvas.drawCircle(Offset(size.width * 0.68 + column * 18,
          size.height - 44 - row * 18), 2, fill);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LoginBackdropPainter oldDelegate) => false;
}

class _LoginPhotoSlideshow extends StatefulWidget {
  final bool active;
  const _LoginPhotoSlideshow({required this.active});

  @override
  State<_LoginPhotoSlideshow> createState() => _LoginPhotoSlideshowState();
}

class _LoginPhotoSlideshowState extends State<_LoginPhotoSlideshow>
    with WidgetsBindingObserver {
  static const _photos = [
    'assets/images/login_bubbles_pen.png',
    'assets/images/login_answer_sheet.png',
  ];
  Timer? _timer;
  bool _secondPhoto = false;
  bool _reduceMotion = false;
  bool _foreground = true;
  bool _preloaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (!_preloaded) {
      _preloaded = true;
      for (final photo in _photos) {
        precacheImage(AssetImage(photo), context, onError: (error, stackTrace) {});
      }
    }
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _LoginPhotoSlideshow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  void _syncTimer() {
    final shouldPlay = widget.active && _foreground && !_reduceMotion;
    if (!shouldPlay) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(seconds: 6), (_) {
        if (mounted) setState(() => _secondPhoto = !_secondPhoto);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _photo(String asset) => Image.asset(asset,
    fit: BoxFit.cover, alignment: const Alignment(0.35, 0),
    excludeFromSemantics: true,
    errorBuilder: (context, error, stackTrace) =>
      const ColoredBox(color: Color(0xFF286A99)),
  );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _photo(_photos[0]),
      AnimatedOpacity(
        opacity: _secondPhoto ? 1 : 0,
        duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 1400),
        curve: Curves.easeInOut,
        child: _photo(_photos[1]),
      ),
    ],
  );
}
