part of '../applicant_dashboard.dart';

class _ApplicantDashboardState extends State<ApplicantDashboard> {
  bool? _profileComplete;
  bool _profileLoading = false;
  String? _profileError;

  Future<void> _loadApplicantProfile() async {
    if (_profileLoading) return;
    setState(() { _profileLoading = true; _profileError = null; });
    try {
      final result = await AuthService.getApplicantProfile(widget.token);
      if (mounted) setState(() { _profileComplete = result['profile_complete'] == true; });
    } catch (_) {
      if (mounted) setState(() { _profileError = 'Could not load your profile. Please retry.'; });
    } finally {
      if (mounted) setState(() { _profileLoading = false; });
    }
  }

  Future<void> _openApplicantProfile() async {
    if (_profileLoading || _profileComplete != false || _profileError != null) return;
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => RegisterScreen(profileToken: widget.token),
    ));
    if (!mounted) return;
    if (saved == true) {
      await _loadApplicantProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved. You can now apply for admission.')),
      );
    }
  }

  Widget _withProfilePrompt(Widget content) {
    if (_profileComplete == true) return content;
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 700;
      final retry = _profileError != null;
      final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _profileLoading ? 'Loading your profile' :
                retry ? 'Profile unavailable' : 'Complete your applicant profile',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                color: AppColors.adminText),
          ),
          const SizedBox(height: 5),
          Text(
            _profileLoading ? 'Checking your application details...' :
                _profileError ?? 'Add your personal details, address, education and guardian information before applying.',
            style: const TextStyle(fontSize: 13, height: 1.4,
                color: AppColors.adminTextMuted),
          ),
        ],
      );
      final action = FilledButton.icon(
        onPressed: _profileLoading ? null :
            retry ? _loadApplicantProfile : _openApplicantProfile,
        icon: _profileLoading
            ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(retry ? Icons.refresh : Icons.person_outline, size: 20),
        label: Text(_profileLoading ? 'Loading...' : retry ? 'Retry' : 'Complete Profile'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.adminPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            margin: EdgeInsets.fromLTRB(compact ? 16 : 24, compact ? 16 : 22,
                compact ? 16 : 24, 0),
            padding: EdgeInsets.all(compact ? 16 : 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: compact
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    details,
                    const SizedBox(height: 14),
                    action,
                  ])
                : Row(children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(color: AppColors.adminPrimarySoft,
                          borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.person_outline,
                          color: AppColors.adminPrimary, size: 26),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: details),
                    const SizedBox(width: 24),
                    action,
                  ]),
          ),
          Expanded(child: content),
        ],
      );
    });
  }
  String _selectedMenu = 'Dashboard';
  bool _dashboardBookingLoading = true;
  bool _dashboardExamsLoading = true;
  bool _dashboardBookingError = false;
  bool _dashboardExamsError = false;
  bool _dashboardResultsError = false;
  bool _dashboardRequirementsError = false;

  List<dynamic> _admissionExams = [];

  Map<int, List<dynamic>> _schedulesByExam = {};

  int _scheduleRequest = 0;
  final Set<int> _scheduleErrors = {};

  Map<String, dynamic>? _myBooking;

  List<dynamic> _myResults = [];

  bool _isLoadingResults = true;

  List<dynamic> _admissionIntakes = [];

  int? _selectedIntakeId;

  List<dynamic> _admissionRequirements = [];

  Map<String, dynamic>? _applicantApplication;

  bool _isLoadingRequirements = true;

  bool _isSubmittingRequirements = false;

  bool _isApplyingToIntake = false;

  int? _uploadingRequirementId;

  final List<Map<String, dynamic>> _pendingRequirementFiles = [];

  bool _isUploadingRequirementFiles = false;

  @override
  void initState() {
    super.initState();

    _loadApplicantProfile();

    _loadAdmissionExams();
    _loadMyBooking();
    _loadMyResults();
    _loadApplicantAdmissionIntakes();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) ||
        MediaQuery.sizeOf(context).width < 700;

    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AdminColors.adminBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSidebar(),
          Expanded(child: _withProfilePrompt(_buildContent())),
        ],
      ),
    );
  }

  Widget _functionCard(
    IconData icon,
    String title,
    String subtitle,
    String destination,
  ) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedMenu = destination;
        });

        if (destination == 'Admission Requirements') {
          _loadApplicantAdmissionIntakes();
        }

        if (destination == 'Exam Schedule') {
          _loadAdmissionExams();
          _loadMyBooking();
        }

        if (destination == 'My Result' || destination == 'Qualification') {
          _loadMyResults();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AdminColors.adminSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AdminColors.adminBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: AdminColors.adminPrimary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.adminText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminColors.adminTextMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AdminColors.adminTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
