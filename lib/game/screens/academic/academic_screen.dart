import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../services/academic_service.dart';
import '../../../models/player_model.dart';
import '../../../models/game_constants.dart';
import '../../../models/academic_models.dart';
import '../../../theme/app_theme.dart';
import 'course_detail_screen.dart';

class AcademicScreen extends StatefulWidget {
  const AcademicScreen({super.key});

  @override
  State<AcademicScreen> createState() => _AcademicScreenState();
}

class _AcademicScreenState extends State<AcademicScreen> {
  bool _isProcessing = false;
  late Future<List<Course>> _coursesFuture;

  @override
  void initState() {
    super.initState();
    _coursesFuture = AcademicService().loadCourses();
  }

  void _refreshData() {
    setState(() {
      _coursesFuture = AcademicService().refreshCourses();
    });
  }

  Future<void> _showSppConfirmation(GameManager gm) async {
    final player = gm.currentPlayer;
    if (player == null) return;

    int targetSemesterDisplay = player.semesterNumber;
    
    final currentSem = player.currentSemester;
    final academicService = AcademicService();
    final courses = await academicService.getCoursesForSemester(currentSem);
    final isCompleted = player.isSemesterCompleted(courses);
    final isFinalized = courses.isNotEmpty && courses.every((c) => 
          player.academicProgress[c.id]?.isFinalized ?? false);
    
    if (currentSem == Semester.s0) {
      targetSemesterDisplay = 1;
    } else if (isCompleted && isFinalized && currentSem.index < Semester.values.length - 1) {
      targetSemesterDisplay = currentSem.index + 1;
    }

    if (!mounted) return;
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('PAYMENT CONFIRMATION'),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 12),
            Text(
              'Are you sure you want to pay SPP for Semester $targetSemesterDisplay?\n\nTotal Amount: Rp ${GameBalance.sppCost.toInt().toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]}.")}',
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, false),
            style: AppTheme.dangerButtonStyle,
            child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: AppTheme.primaryButtonStyle,
            child: const Text('PROCEED', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _handlePayment(gm);
    }
  }

  Future<void> _handlePayment(GameManager gm) async {
    if (gm.currentPlayer!.money < GameBalance.sppCost) {
      _showError('NOT ENOUGH MONEY TO PAY SPP.');
      return;
    }

    setState(() => _isProcessing = true);
    final success = await gm.paySpp();
    if (mounted) {
      setState(() => _isProcessing = false);
      if (!success) {
        _showError('FAILED TO PROCESS PAYMENT.');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message.toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.3)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gm, child) {
        final player = gm.currentPlayer!;

        return Scaffold(
          appBar: AppBar(
            title: const Text('ACADEMIC', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
            centerTitle: true,
          ),
          body: FutureBuilder<List<Course>>(
            future: _coursesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final allCourses = snapshot.data ?? [];
              final int currentSemInt = player.semesterNumber;
              
              final Map<int, List<Course>> coursesBySemester = {};
              for (var course in allCourses) {
                coursesBySemester.putIfAbsent(course.semester, () => []).add(course);
              }
              
              final currentSemesterCourses = coursesBySemester[currentSemInt] ?? [];
              final isS0 = player.semesterNumber == 0;
              final bool isCurrentFinalized = !isS0 && currentSemesterCourses.isNotEmpty && 
                  currentSemesterCourses.every((c) => player.academicProgress[c.id]?.isFinalized ?? false);
              
              final int lastFinishedSem = isCurrentFinalized ? currentSemInt : currentSemInt - 1;
              final int headerSem = isS0 ? 1 : (isCurrentFinalized && currentSemInt < 7 ? currentSemInt + 1 : currentSemInt);

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(player, coursesBySemester[currentSemInt] ?? [], gm),
                    const SizedBox(height: 24),
                    
                    if (lastFinishedSem >= 1) ...[
                      const _CategoryHeader(title: 'FINISHED SEMESTERS', icon: Icons.verified_user),
                      ...List.generate(lastFinishedSem, (index) {
                        final semNum = index + 1;
                        return _buildSemesterTile(
                          gm: gm,
                          player: player,
                          semesterNumber: semNum,
                          courses: coursesBySemester[semNum] ?? [],
                          currentSemInt: currentSemInt,
                        );
                      }),
                    ],

                    const _CategoryHeader(title: 'LOCKED SEMESTERS', icon: Icons.lock_outline),
                    ...List.generate(7, (index) {
                      final semNum = index + 1;
                      
                      if (semNum <= lastFinishedSem) return const SizedBox.shrink();
                      
                      if (semNum == headerSem) return const SizedBox.shrink();

                      return _buildSemesterTile(
                        gm: gm,
                        player: player,
                        semesterNumber: semNum,
                        courses: coursesBySemester[semNum] ?? [],
                        currentSemInt: currentSemInt,
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSemesterTile({
    required GameManager gm,
    required PlayerModel player,
    required int semesterNumber,
    required List<Course> courses,
    required int currentSemInt,
  }) {
    final bool isFinalized = courses.isNotEmpty && 
        courses.every((c) => player.academicProgress[c.id]?.isFinalized ?? false);

    final bool isPassed = semesterNumber < currentSemInt || isFinalized;
    final bool isCurrent = semesterNumber == currentSemInt && !isFinalized;
    final bool isUpcoming = semesterNumber > currentSemInt;
    final bool isLocked = isUpcoming && !isFinalized;
    
    final bool isReviewOnly = isPassed;

    int passedCourses = 0;
    for (var course in courses) {
      final progress = player.academicProgress[course.id];
      if (progress != null && progress.isCoursePassed) passedCourses++;
    }
    final bool allCoursesPassed = courses.isNotEmpty && passedCourses == courses.length;
    final String progressText = '$passedCourses/${courses.length} Courses Passed';

    double tileGpa = 0.0;
    if (courses.isNotEmpty) {
      double totalPoints = 0;
      int totalSksInSem = 0;
      for (var course in courses) {
        final progress = player.academicProgress[course.id];
        if (progress != null && (progress.isFinalized || progress.finalExamScore != null)) {
          final double score = progress.calculateFinalGrade(course);
          final double gp = progress.getGradePoint(score);
          totalPoints += gp * course.sks;
        }
        totalSksInSem += course.sks;
      }
      tileGpa = totalSksInSem > 0 ? totalPoints / totalSksInSem : 0.0;
    }

    double displayGpa = tileGpa;
    if (isFinalized && semesterNumber < player.ipPerSemester.length) {
      final storedIp = player.ipPerSemester[semesterNumber];
      if (storedIp > 0) displayGpa = storedIp;
    }

    Color headerColor;
    IconData statusIcon;
    if (isPassed) {
      headerColor = Colors.greenAccent;
      statusIcon = Icons.check_circle;
    } else if (isCurrent) {
      headerColor = Colors.blueAccent;
      statusIcon = Icons.play_circle_fill;
    } else {
      headerColor = Colors.grey;
      statusIcon = Icons.lock;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
        decoration: AppTheme.glassCard,
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          cardColor: Colors.transparent,
        ),
        child: ExpansionTile(
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          leading: Icon(statusIcon, color: headerColor),
          title: Row(
            children: [
              Text(
                'SEMESTER $semesterNumber',
                style: TextStyle(color: headerColor, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: AppTheme.tagDecoration(headerColor),
                child: Text(
                  isPassed ? 'COMPLETED' : (isCurrent ? 'ACTIVE' : 'LOCKED'),
                  style: TextStyle(color: headerColor, fontSize: 8, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          subtitle: Row(
            children: [
              Text(
                isLocked ? 'LOCKED' : progressText,
                style: TextStyle(color: isLocked ? Colors.grey : Colors.white38, fontSize: 12),
              ),
              if (!isLocked && semesterNumber >= 1 && (displayGpa > 0 || semesterNumber < player.ipPerSemester.length)) ...[
                const SizedBox(width: 8),
                Container(
                  width: 4,
                  height: 4,
                  decoration: AppTheme.circleIconDecoration(Colors.white, hasBorder: false).copyWith(
                    color: Colors.white10,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'GPA: ${displayGpa.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ],
          ),
          trailing: Icon(Icons.expand_more, color: isLocked ? Colors.grey : Colors.white),
          initiallyExpanded: isCurrent,
          collapsedIconColor: headerColor,
          iconColor: headerColor,
          children: isLocked
              ? [_buildLockedMessage()]
              : [
                  if (isCurrent && !player.isSppPaid && !allCoursesPassed)
                    _buildPaymentNeeded(gm)
                  else if (courses.isEmpty)
                    _buildEmptyCoursesMessage()
                  else ...[
                    ...courses.map((c) => _buildCourseCard(player, c, isReviewOnly: isReviewOnly)),
                    
                    if (isCurrent && allCoursesPassed && !isFinalized) 
                      _buildFinishSemesterSection(gm),
                  ],
                ],
        ),
      ),
    );
  }


  Widget _buildFinishSemesterSection(GameManager gm) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Divider(color: Colors.white10),
        ),
        Container(
          padding: const EdgeInsets.all(16),
            decoration: AppTheme.glassCard,
          child: Column(
            children: [
              const Row(
                children: [
                  Icon(Icons.stars, color: Colors.orangeAccent, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'All courses in this semester are completed!',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                label: 'FINISH SEMESTER',
                icon: Icons.navigate_next,
                onPressed: () => _showFinishSemesterConfirmation(gm),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showFinishSemesterConfirmation(GameManager gm) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('FINISH SEMESTER'),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Divider(color: Colors.white12, height: 1),
            SizedBox(height: 12),
            Text(
              'Are you ready to finish this semester and advance to the next one?',
            ),
            SizedBox(height: 16),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 18),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                      'NOTE: Once you finish, you can only review courses in this semester.',
                      style: const TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, false),
            style: AppTheme.dangerButtonStyle,
            child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text('FINISH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isProcessing = true);
      final success = await gm.advanceSemester();
      if (mounted) {
        setState(() => _isProcessing = false);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.greenAccent, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'SEMESTER ADVANCED',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF1E293B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.greenAccent.withOpacity(0.3)),
              ),
            ),
          );
        } else {
          _showError('Failed to advance semester.');
        }
      }
    }
  }

  Widget _buildSemesterCompleteAction(GameManager gm, PlayerModel player) {
    final bool isLastSem = player.semesterNumber == 7;
    
    return Column(
      children: [
        const SizedBox(height: 8),
        Icon(
          isLastSem ? Icons.workspace_premium : Icons.stars, 
          color: isLastSem ? Colors.orangeAccent : Colors.greenAccent, 
          size: 40
        ),
        const SizedBox(height: 12),
        Text(
          isLastSem ? 'CONGRATULATIONS, GRADUATE!' : 'SEMESTER COMPLETED!',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            isLastSem 
              ? 'You have finished all requirements for your degree. Click below to finalize your final semester grades and graduate!'
              : 'You have passed all courses in Semester ${player.semesterNumber}. Click below to finalize your grades and prepare for the next enrollment.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.5),
          ),
        ),
        const SizedBox(height: 20),
        _buildActionButton(
          label: isLastSem ? 'FINALIZE & GRADUATE' : 'COMPLETE SEMESTER',
          icon: isLastSem ? Icons.school : Icons.auto_awesome,
          onPressed: _isProcessing ? null : () => _showFinishSemesterConfirmation(gm),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildLockedMessage() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.orangeAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Complete the previous semester and pay SPP to unlock.',
              style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCoursesMessage() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.glassCard.copyWith(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.library_books_outlined, color: Colors.white.withOpacity(0.1), size: 48),
          const SizedBox(height: 16),
          const Text(
            'NO COURSES AVAILABLE',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
          ),
          const SizedBox(height: 8),
          const Text(
            'We couldn\'t find any course content for this semester in your local cache or cloud database.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 20),
          TextButton.icon(
            onPressed: _refreshData,
            icon: const Icon(Icons.sync, size: 16),
            label: const Text('SYNC FROM CLOUD'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.blueAccent,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildHeader(PlayerModel player, List<Course> currentCourses, GameManager gm) {
    final bool isS0 = player.semesterNumber == 0;
    final bool isSppPaid = player.isSppPaid;
    final bool isKrsRegistered = player.isKrsRegistered;
    
    final bool isCurrentFinalized = currentCourses.isNotEmpty && 
        currentCourses.every((c) => player.academicProgress[c.id]?.isFinalized ?? false);
    
    int displaySem = player.semesterNumber;
    if (displaySem == 0) {
      displaySem = 1;
    } else if (isCurrentFinalized && displaySem < 7) {
      displaySem++;
    }
    
    double totalProgress = 0;
    double semesterIp = 0;
    int semesterSks = 0;

    if (currentCourses.isNotEmpty) {
      double sumProgress = 0;
      double totalQualityPoints = 0;
      int totalSksInSem = 0;

      for (var course in currentCourses) {
        final progress = player.academicProgress[course.id] ?? CourseProgress.empty();
        
        int totalSteps = 2 + (2 * course.subChapters.length);
        int completedSteps = 0;
        if (progress.isPreTestPassed) completedSteps++;
        completedSteps += progress.completedSubChapterIds.length;
        completedSteps += progress.quizScores.values.where((score) => score >= 0.7).length;
        if (progress.isFinalExamPassed) completedSteps++;
        sumProgress += completedSteps / totalSteps;

        if (progress.isFinalized || progress.finalExamScore != null) {
          final double finalGrade = progress.calculateFinalGrade(course);
          final double gp = progress.getGradePoint(finalGrade);
          totalQualityPoints += gp * course.sks;
        }
        totalSksInSem += course.sks;
      }
      
      totalProgress = sumProgress / currentCourses.length;
      semesterSks = totalSksInSem;
      semesterIp = totalSksInSem > 0 ? totalQualityPoints / totalSksInSem : 0;
    }

    return Container(
      width: double.infinity,
      decoration: AppTheme.glassCardDeep,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.tagDecoration(isSppPaid ? Colors.blueAccent : Colors.orangeAccent).copyWith(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isS0 ? Icons.assignment_ind : (isSppPaid ? Icons.school : Icons.lock_clock), 
                    color: isSppPaid ? Colors.blueAccent : Colors.orangeAccent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isS0 ? 'ADMISSIONS' : (player.isGraduated ? 'GRADUATE' : 'SEMESTER $displaySem'),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: AppTheme.circleIconDecoration(
                              isSppPaid ? (isKrsRegistered ? Colors.greenAccent : Colors.blueAccent) : Colors.orangeAccent,
                            ).copyWith(
                              border: Border.all(color: Colors.transparent),
                              boxShadow: [
                                BoxShadow(
                                  color: (isSppPaid ? (isKrsRegistered ? Colors.greenAccent : Colors.blueAccent) : Colors.orangeAccent),
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isSppPaid 
                              ? (isKrsRegistered ? "ACTIVE LEARNING" : "REGISTRATION PERIOD")
                              : "PAYMENT PENDING",
                            style: TextStyle(
                              color: isSppPaid ? Colors.white70 : Colors.orangeAccent, 
                              fontSize: 11, 
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isSppPaid)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: AppTheme.tagDecoration(Colors.blueAccent).copyWith(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${(totalProgress * 100).toInt()}%',
                      style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          
          const Divider(height: 1, color: Colors.white10),

          if (!isSppPaid && !player.isGraduated) ...[
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.orangeAccent, size: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isS0 
                            ? 'Unlock your curriculum and start classes by completing the initial SPP payment below.'
                            : 'You have finished Semester ${player.semesterNumber}. Enroll in Semester $displaySem to continue your studies.',
                          style: const TextStyle(color: Colors.white38, fontSize: 11, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildActionButton(
                    label: 'ENROLL & PAY SPP (SEM $displaySem)',
                    icon: Icons.payments,
                    onPressed: _isProcessing ? null : () => _showSppConfirmation(gm),
                  ),
                ],
              ),
            ),
          ] else if (player.isGraduated) ...[
            Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.softTagDecoration(Colors.orangeAccent),
                child: const Row(
                  children: [
                     Icon(Icons.workspace_premium, color: Colors.orangeAccent, size: 20),
                     SizedBox(width: 12),
                     Expanded(
                      child: Text(
                        'CONGRATULATIONS! You have completed all semesters and have graduated!',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSummaryChip(Icons.book, '${currentCourses.length} COURSES'),
                      _buildSummaryChip(Icons.auto_awesome, '$semesterSks SKS'),
                      _buildSummaryChip(Icons.star, 'GPA: ${semesterIp.toStringAsFixed(2)}'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: totalProgress,
                      backgroundColor: Colors.white.withOpacity(0.05),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
            
            if (currentCourses.isEmpty && isSppPaid && !player.isGraduated)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.softTagDecoration(Colors.orangeAccent),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Colors.orangeAccent, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No course content found for Semester $displaySem locally. Please ensure you are online and sync from cloud.',
                              style: const TextStyle(color: Colors.white, fontSize: 11, height: 1.4, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildActionButton(
                      label: 'SYNC FROM CLOUD',
                      icon: Icons.sync,
                      onPressed: _isProcessing ? null : _refreshData,
                    ),
                  ],
                ),
              ),
            
            if (currentCourses.isNotEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.all(12),
                decoration: AppTheme.softTagDecoration(Colors.black).copyWith(
                  color: Colors.black.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.transparent),
                ),
                child: Column(
                  children: [
                    ...currentCourses.map((c) => _buildCourseCardInHeader(player, c)).toList(),
                    if (totalProgress >= 1.0) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(color: Colors.white10),
                      ),
                      _buildSemesterCompleteAction(context.read<GameManager>(), player),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCourseCardInHeader(PlayerModel player, Course course) {
    final progress = player.academicProgress[course.id] ?? CourseProgress.empty();
    int totalSteps = 2 + (2 * course.subChapters.length);
    int completedSteps = 0;
    if (progress.isPreTestPassed) completedSteps++;
    completedSteps += progress.completedSubChapterIds.length;
    completedSteps += progress.quizScores.values.where((score) => score >= 0.7).length;
    if (progress.isFinalExamPassed) completedSteps++;
    final double progressPercent = completedSteps / totalSteps;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: AppTheme.softTagDecoration(Colors.white).copyWith(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.03)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: AppTheme.tagDecoration(Colors.blueAccent).copyWith(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.school_rounded, color: Colors.blueAccent, size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    course.name,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (progress.isCoursePassed)
                  const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16)
                else
                  Text(
                    '${(progressPercent * 100).toInt()}%',
                    style: TextStyle(
                      color: Colors.blueAccent.withOpacity(0.7), 
                      fontSize: 10, 
                      fontWeight: FontWeight.w900
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progressPercent,
                minHeight: 3,
                backgroundColor: Colors.white.withOpacity(0.05),
                valueColor: AlwaysStoppedAnimation<Color>((progress.isCoursePassed ? Colors.greenAccent : Colors.blueAccent).withOpacity(0.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryChip(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, color: Colors.white24, size: 12),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildPaymentNeeded(GameManager gm) {
    return Center(
      child: Column(
        children: [
          const Icon(Icons.payments_outlined, size: 64, color: Colors.white10),
          const SizedBox(height: 16),
          const Text(
            'SPP PAYMENT REQUIRED',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Amount Required: Rp ${GameBalance.sppCost.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 24),
          _buildActionButton(
            label: 'PAY SPP',
            icon: Icons.check_circle_outline,
            onPressed: _isProcessing ? null : () => _showSppConfirmation(gm),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(PlayerModel player, Course course, {bool isLocked = false, bool isReviewOnly = false}) {
    final progress = player.academicProgress[course.id] ?? CourseProgress.empty();

    int totalSteps = 2 + (2 * course.subChapters.length);
    int completedSteps = 0;
    
    if (progress.isPreTestPassed) completedSteps++;
    completedSteps += progress.completedSubChapterIds.length;
    completedSteps += progress.quizScores.values.where((score) => score >= 0.7).length;
    if (progress.isFinalExamPassed) completedSteps++;
    
    final double progressPercent = completedSteps / totalSteps;
    final Color cardColor = isLocked ? Colors.white.withOpacity(0.02) : const Color(0xFF1E293B).withOpacity(0.5);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: AppTheme.glassCard.copyWith(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: InkWell(
        onTap: isLocked ? null : () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course, isReviewOnly: isReviewOnly)),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: AppTheme.tagDecoration(isReviewOnly ? Colors.greenAccent : Colors.blueAccent).copyWith(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isLocked ? Icons.lock_outline : (isReviewOnly ? Icons.assignment_turned_in : Icons.book),
                  color: (isReviewOnly ? Colors.greenAccent : Colors.blueAccent).withOpacity(isLocked ? 0.3 : 0.8),
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.name,
                      style: TextStyle(
                        color: Colors.white.withOpacity(isLocked ? 0.3 : 0.8),
                        fontWeight: FontWeight.bold,
                        fontSize: 12
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isLocked ? 'LOCKED' : (isReviewOnly ? 'COMPLETED' : '${(progressPercent * 100).toInt()}% Done'),
                      style: TextStyle(
                        color: (isReviewOnly ? Colors.greenAccent : Colors.white24).withOpacity(isLocked ? 0.2 : 0.5),
                        fontSize: 9,
                        fontWeight: FontWeight.bold
                      ),
                    ),
                  ],
                ),
              ),
              if (progress.isCoursePassed)
                const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({required String label, required IconData icon, required VoidCallback? onPressed}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _CategoryHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.white24),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white24,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
