part of '../instructor_dashboard.dart';

class _InstructorDashboardState extends State<InstructorDashboard> {
  String _selectedMenu = 'Dashboard';
  String _selectedSubjectTab = 'Overview';

  bool _isLoadingSubjects = true;
  bool _isRefreshingSubjects = false;

  bool _isLoadingEnrolledStudents = false;
  bool _isLoadingAvailableStudents = false;

  bool _isGeneratingCode = false;
  bool _isSendingInvitations = false;

  bool _isLoadingTests = false;
  bool _isCreatingTest = false;

  String? _subjectError;

  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _enrolledStudents = [];
  List<Map<String, dynamic>> _availableStudents = [];
  List<Map<String, dynamic>> _tests = [];

  final Map<int, List<Map<String, dynamic>>> _questionsByTest = {};
  final Map<int, List<Map<String, dynamic>>> _schedulesByTest = {};
  final Map<int, List<dynamic>> _sectionsByTest = {};
  final Map<int, Map<String, dynamic>> _bloomBlueprintByTest = {};
  final Set<int> _loadingTestDetails = {};

  Map<String, dynamic>? _selectedSubject;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadSubjects(showMainLoader: true);
  }

  // =========================================================
  // LOAD SUBJECTS
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    // Mobile gets its own layout. The existing web layout below is kept
    // unchanged so desktop/web users continue to see the original portal.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AppColors.background,

      body: Row(
        children: [
          _buildSidebar(),

          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE LAYOUT
  // =========================================================

}
