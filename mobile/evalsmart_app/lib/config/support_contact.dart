/// Public contact details only. Never put an email password or app password here.
class SupportContact {
  static const appName = 'OptiQ';

  // May be overridden at build time with --dart-define=SUPPORT_EMAIL=your-address.
  static const email = String.fromEnvironment(
    'SUPPORT_EMAIL', defaultValue: 'optiq.helpdesk@gmail.com',
  );

  static String get address => email.trim();

  static bool get isConfigured =>
      RegExp(r'^[A-Za-z0-9.!#$%&\x27*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$')
          .hasMatch(address);
}
