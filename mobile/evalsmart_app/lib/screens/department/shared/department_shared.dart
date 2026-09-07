part of '../dept_dashboard.dart';

extension _DepartmentSharedActions on _DeptDashboardState {
  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Subject Management':
        content = _buildMobileSubjectManagement();
        break;

      case 'Instructors':
        content = _buildMobileInstructorsPage();
        break;

      case 'Students':
        content = _buildMobileStudentsPage();
        break;

      case 'Reports':
        content = _buildMobileComingSoon(
          title: 'Reports',
          subtitle:
              'View department examination reports.',
          icon: Icons.bar_chart_outlined,
        );
        break;

      case 'Settings':
        content = _buildMobileSettings();
        break;

      default:
        content = _buildMobileDashboard();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: SafeArea(
        child: content,
      ),
      bottomNavigationBar:
          _buildMobileBottomNavigation(),
    );
  }

  Widget _buildMobileStudentsPage() {
    return RefreshIndicator(
      onRefresh:
          _loadStudents,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobileDeptPageHeader(
              title:
                  'Students',
              subtitle:
                  'Students assigned to your department',
              icon:
                  Icons.groups_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingStudents)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_students.isEmpty)
              _mobileDeptEmptyCard(
                icon:
                    Icons.groups_outlined,
                title:
                    'No students found',
                subtitle:
                    'No active students are assigned to your department.',
              )
            else
              ..._students.map(
                (person) =>
                    _mobileDeptPersonCard(
                  person,
                  'Student',
                  Icons.person_outline,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileSettings() {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        20,
        18,
        30,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _mobileDeptPageHeader(
            title:
                'Settings',
            subtitle:
                'Department Head account',
            icon:
                Icons.settings_outlined,
          ),
          const SizedBox(
            height: 22,
          ),
          Container(
            width:
                double.infinity,
            padding:
                const EdgeInsets.all(
              18,
            ),
            decoration:
                BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(
                16,
              ),
              border: Border.all(
                color: const Color(
                  0xFFE3E7EF,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .primaryStart
                        .withValues(
                      alpha: 0.10,
                    ),
                    shape:
                        BoxShape.circle,
                  ),
                  child:
                      const Icon(
                    Icons
                        .person_outline_rounded,
                    color: AppColors
                        .primaryStart,
                    size: 28,
                  ),
                ),
                const SizedBox(
                  width: 14,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        widget.username,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 18,
                          fontWeight:
                              FontWeight
                                  .w800,
                          color: AppColors
                              .textDark,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      const Text(
                        'Department Head',
                        style:
                            TextStyle(
                          color: AppColors
                              .textGray,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          _mobileDeptAction(
            icon: Icons
                .logout_rounded,
            title:
                'Logout',
            subtitle:
                'Sign out of your EvalSmart account',
            onTap:
                _confirmLogout,
            destructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'Subject Management':
        currentIndex = 1;
        break;

      case 'Instructors':
        currentIndex = 2;
        break;

      case 'Students':
        currentIndex = 3;
        break;

      case 'Settings':
        currentIndex = 4;
        break;

      default:
        currentIndex = 0;
    }

    return Container(
      decoration:
          const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(
              0xFFE8EAF0,
            ),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child:
            BottomNavigationBar(
          currentIndex:
              currentIndex,
          type:
              BottomNavigationBarType
                  .fixed,
          backgroundColor:
              Colors.white,
          elevation: 0,
          selectedItemColor:
              AppColors.primaryStart,
          unselectedItemColor:
              AppColors.textGray,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          onTap: (index) async {
            final label =
                switch (index) {
              1 =>
                'Subject Management',
              2 =>
                'Instructors',
              3 =>
                'Students',
              4 =>
                'Settings',
              _ =>
                'Dashboard',
            };

            setState(() {
              _selectedMenu =
                  label;
            });

            if (label ==
                'Dashboard') {
              await _loadDashboardData();
            } else if (label ==
                'Subject Management') {
              await _loadSubjects();
            } else if (label ==
                'Instructors') {
              await _loadInstructors();
            } else if (label ==
                'Students') {
              await _loadStudents();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon:
                  Icon(Icons.home_outlined),
              activeIcon:
                  Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.menu_book_outlined,
              ),
              activeIcon: Icon(
                Icons.menu_book_rounded,
              ),
              label: 'Subjects',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.school_outlined,
              ),
              activeIcon: Icon(
                Icons.school_rounded,
              ),
              label:
                  'Instructors',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.groups_outlined,
              ),
              activeIcon: Icon(
                Icons.groups_rounded,
              ),
              label:
                  'Students',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.settings_outlined,
              ),
              activeIcon: Icon(
                Icons.settings_rounded,
              ),
              label:
                  'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentsPage() {
    return Padding(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          const Text(
            'Students',
            style: TextStyle(
              fontSize: 22,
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
            'Students assigned to your department.',
            style: TextStyle(
              fontSize: 13,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          Expanded(
            child:
                _isLoadingStudents
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _students
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .groups_outlined,
                            'No students found',
                            'No active students are assigned '
                                'to your department.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _students
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _personCard(
                                _students[
                                    index],
                                'Student',
                                Icons
                                    .person_outline,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

}
