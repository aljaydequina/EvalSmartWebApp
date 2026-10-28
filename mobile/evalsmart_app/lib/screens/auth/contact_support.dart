import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:evalsmart_app/config/api.dart';
import 'package:evalsmart_app/widgets/optiq_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


import 'package:evalsmart_app/config/support_contact.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

enum ContactReason { instructorAccount, concern }

/// Shared entry points for the web and native login screens.
class SupportContactLinks extends StatelessWidget {
  final bool enabled;
  const SupportContactLinks({super.key, this.enabled = true});

  void _open(BuildContext context, ContactReason reason) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ContactSupportScreen(initialReason: reason),
    ));
  }

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 4,
    children: [
      TextButton(
        onPressed: enabled ? () => _open(context, ContactReason.instructorAccount) : null,
        child: const Text('Instructor? Request an account',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
      ),
      TextButton(
        onPressed: enabled ? () => _open(context, ContactReason.concern) : null,
        child: const Text('Questions or concerns?',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
      ),
    ],
  );
}

class ContactSupportScreen extends StatefulWidget {
  final ContactReason initialReason;
  const ContactSupportScreen({super.key, required this.initialReason});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _replyEmail = TextEditingController();
  final _school = TextEditingController();
  final _department = TextEditingController();
  final _employeeId = TextEditingController();
  final _message = TextEditingController();
  late ContactReason _reason;
  bool _opening = false;
  String? _notice;

  bool get _isRequest => _reason == ContactReason.instructorAccount;

  @override
  void initState() {
    super.initState();
    _reason = widget.initialReason;
  }

  @override
  void dispose() {
    for (final controller in [_name, _replyEmail, _school, _department, _employeeId, _message]) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _subject => '${SupportContact.appName} - '
      '${_isRequest ? 'Instructor account request' : 'User concern'}';

  String get _body {
    final lines = <String>[
      'Hello ${SupportContact.appName} Admin,',
      '',
      _isRequest ? 'I would like to request an instructor account.'
          : 'I would like to ask for assistance.',
      '',
      'Full name: ${_name.text.trim()}',
      'Reply email: ${_replyEmail.text.trim()}',
      if (_isRequest) ...[
        'School / campus: ${_school.text.trim()}',
        'Department: ${_department.text.trim()}',
        if (_employeeId.text.trim().isNotEmpty)
          'Employee ID: ${_employeeId.text.trim()}',
      ],
      if (_message.text.trim().isNotEmpty) ...['', 'Message:', _message.text.trim()],
      if (_isRequest) ...[
        '',
        'Please verify my faculty affiliation before creating the account.',
      ],
      '',
      'Thank you.',
    ];
    return lines.join('\n');
  }

  bool _ready() => SupportContact.isConfigured && (_form.currentState?.validate() ?? false);

  Future<void> _sendRequest() async {
    if (_opening || !_ready()) return;
    setState(() { _opening = true; _notice = null; });
    try {
      final response = await http.post(Uri.parse('${ApiConfig.baseUrl}/contact-request/'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode({
          'reason': _isRequest ? 'instructor' : 'concern', 'name': _name.text.trim(),
          'email': _replyEmail.text.trim(), 'school': _school.text.trim(),
          'department': _department.text.trim(), 'employee_id': _employeeId.text.trim(),
          'message': _message.text.trim(),
        })).timeout(const Duration(seconds: 45));
      if (!mounted) return;
      final data = jsonDecode(response.body);
      setState(() => _notice = data is Map && data['detail'] != null
        ? data['detail'].toString() : 'Please check the form and try again.');
      if (response.statusCode == 200) {
        await showDialog<void>(context: context, builder: (context) => AlertDialog(
          title: const Text('Request submitted'), content: Text(_notice!),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))],
        ));
        if (mounted) Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) setState(() => _notice = 'Delivery could not be confirmed. Contact support before retrying to avoid sending twice.');
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _copy(String value, String success) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) setState(() => _notice = success);
    } catch (_) {
      if (mounted) setState(() => _notice =
          'Copy is unavailable. Select the text in the draft preview and copy it manually.');
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Please complete this field.' : null;

  Widget _field(String label, TextEditingController controller, {
    bool isRequired = true,
    int maxLength = 120,
    int lines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      enabled: !_opening,
      maxLength: maxLength,
      minLines: lines,
      maxLines: lines,
      keyboardType: keyboardType,
      textCapitalization: keyboardType == TextInputType.emailAddress
          ? TextCapitalization.none : TextCapitalization.sentences,
      textInputAction: lines > 1 ? TextInputAction.newline : TextInputAction.next,
      decoration: InputDecoration(labelText: label, counterText: '', filled: true, fillColor: const Color(0xFFF5F9FC), alignLabelWithHint: true),
      validator: validator ?? (isRequired ? _required : null),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final configured = SupportContact.isConfigured;
    return Scaffold(
      appBar: AppBar(title: const Text('Contact ${SupportContact.appName}')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), child: Padding(padding: const EdgeInsets.all(24), child: Form(key: _form, child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_isRequest ? 'Request an instructor account' : 'Contact support', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              const Text('1. Enter your details   2. Send your request   3. Wait for admin review\nYour request is emailed directly to the admin. No need to open Gmail.'),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Admin email', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SelectableText(configured ? SupportContact.address
                      : 'Contact email will be available soon.'),
                  if (configured) TextButton.icon(
                    onPressed: () => _copy(SupportContact.address, 'Email address copied.'),
                    icon: const Icon(Icons.copy_outlined, size: 16),
                    label: const Text('Copy email address'),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
              OptiqDropdownFormField<ContactReason>(
                initialValue: _reason,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Reason for contacting us'),
                items: const [
                  DropdownMenuItem(value: ContactReason.instructorAccount,
                    child: Text('Instructor account request')),
                  DropdownMenuItem(value: ContactReason.concern,
                    child: Text('Question or concern')),
                ],
                onChanged: _opening ? null : (value) {
                  if (value != null) setState(() { _reason = value; _notice = null; });
                },
              ),
              const SizedBox(height: 20),
              if (_isRequest) ...[
                const Text('The admin will confirm your affiliation with faculty records '
                  'or your department before creating an account.'),
                const SizedBox(height: 20),
              ],
              _field('Full name', _name),
              _field('Your email address', _replyEmail,
                maxLength: 254, keyboardType: TextInputType.emailAddress,
                validator: (value) => value != null &&
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
                    ? null : 'Enter a valid email address.'),
              if (_isRequest) ...[
                _field('School / campus', _school),
                _field('Department', _department),
                _field('Employee ID (optional)', _employeeId, isRequired: false, maxLength: 40),
              ],
              _field(_isRequest ? 'Additional message (optional)' : 'Your question or concern',
                _message, isRequired: !_isRequest, maxLength: 1000,
                lines: 4, keyboardType: TextInputType.multiline),
              const Text('Do not include passwords or password-reset links.',
                style: TextStyle(color: AppColors.textGray, fontSize: 12)),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: configured && !_opening ? () => _sendRequest() : null,
                icon: const Icon(Icons.mail_outline),
                label: Text(_opening ? 'Opening...' : (_isRequest ? 'Send account request' : 'Send message')),
              ),
              const Padding(padding: EdgeInsets.only(top: 12), child: Text('The admin will reply to the email you provided. An account is created only after verification.', textAlign: TextAlign.center)),
              if (_notice != null) Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(liveRegion: true, child: Text(_notice!)),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([_name, _replyEmail, _school, _department, _employeeId, _message]),
                builder: (context, child) => ExpansionTile(
                  title: const Text('Review request details'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 20),
                  children: [Align(alignment: Alignment.centerLeft,
                    child: SelectableText('To: ${configured ? SupportContact.address : "Not yet available"}'
                      '\nSubject: $_subject\n\n$_body'))],
                ),
              ),
            ],
          )))),
        ),
      ))),
    );
  }
}
