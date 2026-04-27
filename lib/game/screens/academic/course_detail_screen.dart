import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../models/academic_models.dart';
import '../../../models/game_constants.dart';
import 'module_screen.dart';
import 'quiz_intro_screen.dart';
import '../../../theme/app_theme.dart';

class CourseDetailScreen extends StatefulWidget {
  final Course course;
  final bool isReviewOnly;

  const CourseDetailScreen({
    super.key, 
    required this.course, 
    this.isReviewOnly = false,
  });

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  bool _isGradingExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gm, child) {
        final player = gm.currentPlayer!;
        final progress = player.academicProgress[widget.course.id] ?? CourseProgress.empty();

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(widget.course.name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            children: [
              _buildHeader(progress),
              const SizedBox(height: 32),
              if (widget.isReviewOnly)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: AppTheme.softTagDecoration(Colors.greenAccent),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.greenAccent, size: 20),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Review Mode Active. Quizzes and Exams are disabled.',
                          style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              const Text(
                'Learning Path',
                style: TextStyle(color: Colors.white38, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 2),
              ),
              const SizedBox(height: 24),
              _buildLearningPath(context, gm, progress),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(CourseProgress progress) {
    final double finalScore = progress.calculateFinalGrade(widget.course);
    final String letterGrade = progress.getLetterGrade(finalScore);

    return Container(
      decoration: AppTheme.glassCardDeep.copyWith(
        color: const Color(0xFF1E293B).withOpacity(0.5),
      ),
      child: Column(
        children: [
          // Main Info
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('COURSE PROFILE', style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    if (progress.isCoursePassed)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: AppTheme.tagDecoration(Colors.greenAccent).copyWith(
                          color: Colors.greenAccent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('GRADUATED', style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w900)),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.course.name.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
                          ),
                          const SizedBox(height: 4),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: AppTheme.tagDecoration(Colors.blueAccent).copyWith(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            letterGrade,
                            style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 24),
                          ),
                          Text(
                            '${progress.getGradePoint(finalScore)}/4',
                            style: TextStyle(color: Colors.blueAccent.withOpacity(0.5), fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Colors.white10),

          InkWell(
            onTap: () => setState(() => _isGradingExpanded = !_isGradingExpanded),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.analytics_outlined, color: Colors.white38, size: 14),
                  const SizedBox(width: 8),
                  const Text('GRADE BREAKDOWN', style: TextStyle(color: Colors.white38, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1)),
                  const Spacer(),
                  Icon(
                    _isGradingExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: Colors.white38,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),

          if (_isGradingExpanded)
            _buildGradingBreakdown(progress, finalScore),
        ],
      ),
    );
  }

  Widget _buildGradingBreakdown(CourseProgress progress, double finalScore) {
    double totalQuizScore = 0;
    for (var sub in widget.course.subChapters) {
      totalQuizScore += (progress.quizScores[sub.id] ?? 0);
    }
    double quizAvg = widget.course.subChapters.isNotEmpty ? totalQuizScore / widget.course.subChapters.length : 0;
    double quizCont = quizAvg * 50;
    double examCont = (progress.finalExamScore ?? 0) * 50;

    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.black.withOpacity(0.2),
      child: Column(
        children: [
          _buildBreakdownRow('Average Quizzes (50%)', '${(quizAvg * 100).toInt()}%', '+${quizCont.toStringAsFixed(1)} pts'),
          const SizedBox(height: 12),
          _buildBreakdownRow('Final Examination (50%)', '${((progress.finalExamScore ?? 0) * 100).toInt()}%', '+${examCont.toStringAsFixed(1)} pts'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Colors.white10),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOTAL SCORE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
              Text('${finalScore.toStringAsFixed(1)} / 100.0', style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 12, fontFamily: 'monospace')),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: AppTheme.softTagDecoration(Colors.white).copyWith(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.functions, color: Colors.blueAccent, size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Formula: (Average Quizzes + Final Exam Score) / 2',
                    style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(String label, String value, String points) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
            ],
          ),
        ),
        Text(points, style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 11, fontFamily: 'monospace')),
      ],
    );
  }

  Widget _buildLearningPath(BuildContext context, GameManager gm, CourseProgress progress) {
    List<Widget> steps = [];

    // 1. PRE-TEST
    steps.add(_buildPathStep(
      context,
      title: 'Pre-Test',
      subtitle: progress.isPreTestPassed 
          ? 'Score: ${((progress.preTestScore ?? 0) * 100).toInt()}%' 
          : 'Initial skill assessment',
      icon: Icons.assignment_ind,
      color: Colors.blueAccent,
      isCompleted: progress.isPreTestPassed,
      energyCost: GameBalance.energyCostPerPreTest.toInt(),
      trophyReward: GameBalance.trophiesPerPreTest,
      isLocked: false,
      isLast: false,
      onTap: () {
        if (widget.isReviewOnly) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orangeAccent, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'CANNOT TAKE TEST IN REVIEW MODE',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF1E293B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.orangeAccent.withOpacity(0.3)),
              ),
            ),
          );
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuizIntroScreen(
              course: widget.course,
              questions: widget.course.preTestQuestions,
              type: 'PRE-TEST',
            ),
          ),
        );
      },
    ));

    // 2. Sub-Chapter (Materi & Quiz)
    for (int i = 0; i < widget.course.subChapters.length; i++) {
      final sub = widget.course.subChapters[i];
      
      // Step A: Materi
      final bool isMateriUnlocked = i == 0 ? progress.isPreTestPassed : (progress.quizScores[widget.course.subChapters[i-1].id] ?? 0) >= 0.7;
      final bool isMateriDone = progress.completedSubChapterIds.contains(sub.id);
      
      steps.add(_buildPathStep(
        context,
        title: 'Modul ${i + 1}: Materi',
        subtitle: sub.title,
        icon: Icons.menu_book,
        color: Colors.cyanAccent,
        isCompleted: isMateriDone,
        energyCost: GameBalance.energyCostPerSubChapter.toInt(),
        trophyReward: GameBalance.trophiesPerStudySession,
        isLocked: !isMateriUnlocked,
        isLast: false,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ModuleScreen(course: widget.course, subChapter: sub))),
      ));

      // Step B: Quiz
      final bool isQuizUnlocked = isMateriDone;
      final double? quizScore = progress.quizScores[sub.id];
      final bool isQuizPassed = quizScore != null && quizScore >= 0.7;

      steps.add(_buildPathStep(
        context,
        title: 'Quiz ${i + 1}',
        subtitle: isQuizPassed ? 'Score: ${(quizScore! * 100).toInt()}%' : 'Minimum 70% to pass',
        icon: Icons.quiz,
        color: Colors.orangeAccent,
        isCompleted: isQuizPassed,
        energyCost: GameBalance.energyCostPerQuiz.toInt(),
        trophyReward: GameBalance.trophiesPerStudySession,
        isLocked: !isQuizUnlocked,
        isLast: (i == widget.course.subChapters.length - 1) && widget.course.finalExamQuestions.isEmpty,
        onTap: () {
          if (widget.isReviewOnly) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orangeAccent, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'CANNOT TAKE QUIZ IN REVIEW MODE',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF1E293B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.orangeAccent.withOpacity(0.3)),
                ),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => QuizIntroScreen(
                course: widget.course,
                subChapter: sub,
                questions: sub.quizQuestions,
                type: 'QUIZ',
              ),
            ),
          );
        },
      ));
    }

    // 3. REVIEW SESSION
    if (widget.course.reviewPdfPath != null) {
      bool allQuizzesPassed = progress.quizScores.length >= widget.course.subChapters.length &&
          progress.quizScores.values.every((s) => s >= 0.7);
      
      steps.add(_buildPathStep(
        context,
        title: 'Review Session',
        subtitle: progress.isReviewSessionDone ? 'Review Full Module' : 'Comprehensive course review',
        icon: Icons.menu_book,
        color: Colors.tealAccent,
        isCompleted: progress.isReviewSessionDone,
        energyCost: 0,
        isLocked: !allQuizzesPassed,
        isLast: widget.course.finalExamQuestions.isEmpty,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ModuleScreen(course: widget.course)),
        ),
      ));
    }

    // 4. FINAL EXAM
    if (widget.course.finalExamQuestions.isNotEmpty) {
      bool allQuizzesPassed = true;
      for (var sub in widget.course.subChapters) {
          if ((progress.quizScores[sub.id] ?? 0) < 0.7) {
              allQuizzesPassed = false;
              break;
          }
      }
      if (progress.quizScores.length < widget.course.subChapters.length) allQuizzesPassed = false;

      bool finalExamUnlocked = allQuizzesPassed && (widget.course.reviewPdfPath == null || progress.isReviewSessionDone);

      steps.add(_buildPathStep(
        context,
        title: 'Final Exam',
        subtitle: progress.finalExamScore != null 
            ? 'COMPLETED (Score: ${((progress.finalExamScore ?? 0) * 100).toInt()}%)' 
            : 'Final graduation requirement',
        icon: Icons.workspace_premium,
        color: Colors.purpleAccent,
        isCompleted: progress.finalExamScore != null,
        energyCost: GameBalance.energyCostPerFinalExam.toInt(),
        trophyReward: GameBalance.trophiesPerExamPass,
        isLocked: !finalExamUnlocked,
        isLast: true,
        onTap: () {
          if (widget.isReviewOnly) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orangeAccent, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'CANNOT TAKE EXAM IN REVIEW MODE',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF1E293B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.orangeAccent.withOpacity(0.3)),
                ),
              ),
            );
            return;
          }
          Navigator.push(
            context, 
            MaterialPageRoute(
              builder: (_) => QuizIntroScreen(
                course: widget.course, 
                questions: widget.course.finalExamQuestions, 
                type: 'FINAL EXAM',
              ),
            ),
          );
        },
      ));
    }

    return Column(children: steps);
  }

  Widget _buildPathStep(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isCompleted,
    required bool isLocked,
    required bool isLast,
    required VoidCallback onTap,
    int? energyCost,
    int? trophyReward,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: AppTheme.circleIconDecoration(
                  color,
                  hasBorder: !isLocked,
                ).copyWith(
                  color: isLocked ? Colors.white12 : (isCompleted ? color : Colors.transparent),
                ),
                child: Icon(
                  isCompleted ? Icons.check : (isLocked ? Icons.lock_outline : icon),
                  size: 16,
                  color: isCompleted ? Colors.black : (isLocked ? Colors.white24 : color),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted ? color : Colors.white12,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: GestureDetector(
              onTap: isLocked ? null : onTap,
              child: Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.glassCard.copyWith(
                  color: isLocked ? Colors.white.withOpacity(0.02) : const Color(0xFF1E293B),
                  border: Border.all(
                    color: isLocked ? Colors.transparent : (isCompleted ? color.withOpacity(0.3) : Colors.white10),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.toUpperCase(),
                            style: TextStyle(
                              color: isLocked ? Colors.white24 : color,
                              fontWeight: FontWeight.w900,
                               fontSize: 12,
                               letterSpacing: 1,
                             ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: isLocked ? Colors.white10 : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          if (!isLocked && !isCompleted && energyCost != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: AppTheme.tagDecoration(Colors.redAccent).copyWith(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.bolt, size: 10, color: Colors.redAccent),
                                        const SizedBox(width: 4),
                                         Text('-${energyCost.toInt()} ENERGY', style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                  if (trophyReward != null) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: AppTheme.tagDecoration(Colors.orangeAccent).copyWith(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.emoji_events, size: 10, color: Colors.orangeAccent),
                                          const SizedBox(width: 4),
                                           Text('+$trophyReward', style: const TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!isLocked)
                      Icon(Icons.arrow_forward_ios, size: 14, color: color.withOpacity(0.5)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
