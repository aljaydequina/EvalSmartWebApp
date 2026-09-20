part of '../dept_dashboard.dart';

extension _DepartmentSubjectsActions on _DeptDashboardState {
  Widget _buildMobileSubjectManagement() {
    return RefreshIndicator(
      onRefresh:
          _loadSubjects,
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
                  'Department Subjects',
              subtitle:
                  'View subjects created by instructors in your department',
              icon: Icons
                  .menu_book_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingSubjects)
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
            else if (_subjects.isEmpty)
              _mobileDeptEmptyCard(
                icon: Icons
                    .menu_book_outlined,
                title:
                    'No subjects yet',
                subtitle:
                    'Subjects created by your instructors will appear here.',
              )
            else
              ..._subjects.map(
                (subject) =>
                    _mobileDeptSubjectCard(
                  subject,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileInstructorsPage() {
    return RefreshIndicator(
      onRefresh:
          _loadInstructors,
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
                  'Instructors',
              subtitle:
                  'Instructors assigned to your department',
              icon:
                  Icons.school_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingInstructors)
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
            else if (_instructors.isEmpty)
              _mobileDeptEmptyCard(
                icon:
                    Icons.school_outlined,
                title:
                    'No instructors found',
                subtitle:
                    'No active instructors are assigned to your department.',
              )
            else
              ..._instructors.map(
                (person) =>
                    _mobileDeptPersonCard(
                  person,
                  'Instructor',
                  Icons.school_outlined,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructorsPage() {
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
            'Instructors',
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
            'Instructors assigned to your department.',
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
                _isLoadingInstructors
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _instructors
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .school_outlined,
                            'No instructors found',
                            'No active instructors are assigned '
                                'to your department.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _instructors
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _personCard(
                                _instructors[
                                    index],
                                'Instructor',
                                Icons
                                    .school_outlined,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectManagement() {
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
          const Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                'Department Subjects',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      AppColors.textDark,
                ),
              ),
              SizedBox(
                height: 4,
              ),
              Text(
                'View subjects created by instructors in your department.',
                style: TextStyle(
                  fontSize: 13,
                  color:
                      AppColors.textGray,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 24,
          ),

          Expanded(
            child:
                _isLoadingSubjects
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _subjects
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .menu_book_outlined,
                            'No subjects yet',
                            'Subjects created by your instructors will appear here.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _subjects
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _subjectCard(
                                _subjects[
                                    index],
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

}
