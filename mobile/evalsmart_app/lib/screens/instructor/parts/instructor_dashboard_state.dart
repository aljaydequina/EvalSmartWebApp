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
  bool _isLoadingQuestionBank = false;
  bool _isLoadingAcademicResults = false;
  String? _academicResultsError;
  List<Map<String, dynamic>> _academicResults = [];


  // Dashboard-only test summary state.
  bool _isLoadingDashboardTests = false;
  String? _dashboardTestsError;

  String? _subjectError;

  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _enrolledStudents = [];
  List<Map<String, dynamic>> _availableStudents = [];
  List<Map<String, dynamic>> _tests = [];
  List<Map<String, dynamic>> _questionBank = [];

  // Tests from all Instructor subjects for the
  // Upcoming Activities panel.
  List<Map<String, dynamic>> _dashboardTests = [];

  final Map<int, List<Map<String, dynamic>>> _questionsByTest = {};
  final Map<int, List<Map<String, dynamic>>> _schedulesByTest = {};
  final Map<int, List<dynamic>> _sectionsByTest = {};
  final Map<int, Map<String, dynamic>> _bloomBlueprintByTest = {};
  final Set<int> _loadingTestDetails = {};

  Map<String, dynamic>? _selectedSubject;

  // Monday of the week currently displayed on the dashboard.
  late DateTime _dashboardWeekStart;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    _dashboardWeekStart = today.subtract(
      Duration(
        days:
            today.weekday -
            DateTime.monday,
      ),
    );

    _loadSubjects(showMainLoader: true);
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.sizeOf(context).width <
        700;

    // Mobile keeps its own existing layout.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE LAYOUT
  // =========================================================
}
