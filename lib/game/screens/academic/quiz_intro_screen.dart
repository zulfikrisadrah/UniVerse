import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../models/player_model.dart';
import '../../../models/academic_models.dart';
import '../../../models/game_constants.dart';
import '../../../../theme/app_theme.dart';
import 'quiz_screen.dart';

class QuizIntroScreen extends StatelessWidget {
  final Course course;
  final SubChapter? subChapter;
  final List<AcademicQuestion> questions;
  final String type;

  const QuizIntroScreen({
    super.key,
    required this.course,
    this.subChapter,
    required this.questions,
    this.type = 'QUIZ',
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gm, child) {
        final PlayerModel player = gm.currentPlayer!;
        final progress = player.academicProgress[course.id] ?? CourseProgress.empty();
        
        double energyCost = GameBalance.energyCostPerQuiz;
        if (type == 'PRE-TEST') energyCost = GameBalance.energyCostPerPreTest;
        if (type == 'FINAL EXAM') energyCost = 20.0;

        double? bestScore;
        List<QuizAttempt> history = [];
        
        if (type == 'QUIZ' && subChapter != null) {
          bestScore = progress.quizScores[subChapter!.id];
          history = List<QuizAttempt>.from(progress.quizHistory[subChapter!.id] ?? []);
        } else if (type == 'FINAL EXAM') {
          bestScore = progress.finalExamScore;
          history = List<QuizAttempt>.from(progress.finalExamHistory);
        } else if (type == 'PRE-TEST') {
          bestScore = progress.preTestScore;
          history = List<QuizAttempt>.from(progress.preTestHistory);
        }
        
        // Sort history (Newest first)
        history.sort((a, b) => b.timestamp.compareTo(a.timestamp));

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text('${type.toUpperCase()} BRIEFING', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(player),
                const SizedBox(height: 32),
                _buildRequirementsGrid([
                  _Req(Icons.bolt, 'Energy Cost', '${energyCost.toInt()}%', Colors.blueAccent),
                  _Req(Icons.help_outline, 'Questions', '${questions.length}', Colors.purpleAccent),
                  _Req(Icons.timer_outlined, 'Duration', type == 'QUIZ' ? '10 MIN' : '20 MIN', Colors.cyanAccent),
                  _Req(Icons.grade_outlined, 'Pass Grade', type == 'QUIZ' ? '70%' : 'N/A', Colors.greenAccent),
                  _Req(
                    (type == 'FINAL EXAM' || type == 'PRE-TEST') ? Icons.warning_amber_rounded : Icons.replay,
                    'Attempts',
                    (type == 'FINAL EXAM' || type == 'PRE-TEST') ? '1 ATTEMPT' : 'UNLIMITED',
                    (type == 'FINAL EXAM' || type == 'PRE-TEST') ? Colors.orangeAccent : Colors.tealAccent,
                  ),
                ]),
                const SizedBox(height: 24),
                if (!((type == 'PRE-TEST' && progress.isPreTestPassed) || 
                      (type == 'FINAL EXAM' && progress.isFinalExamPassed) || 
                      ((bestScore ?? 0) >= 0.7)))
                  _buildRewardSection(type, isAlreadyPassed: (bestScore ?? 0) >= 0.7),
                if (!((type == 'PRE-TEST' && progress.isPreTestPassed) || 
                      (type == 'FINAL EXAM' && progress.isFinalExamPassed) || 
                      ((bestScore ?? 0) >= 0.7)))
                  const SizedBox(height: 24),
                if (history.isNotEmpty)
                  _buildAttemptHistory(history),
                const SizedBox(height: 32),
              ],
            ),
          ),
          bottomNavigationBar: ((type == 'PRE-TEST' && progress.isPreTestPassed) || (type == 'FINAL EXAM' && progress.isFinalExamPassed))
            ? _buildCompletedBadge()
            : _buildBottomBar(context, gm, energyCost, bestScore),
        );
      },
    );
  }

  Widget _buildCompletedBadge() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.softTagDecoration(Colors.greenAccent).copyWith(
            color: Colors.greenAccent.withOpacity(0.1),
            border: Border.all(color: Colors.greenAccent.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Colors.greenAccent),
              const SizedBox(width: 12),
              Text(
                '${type.replaceAll('_', ' ')} COMPLETED',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, GameManager gm, double energyCost, double? bestScore) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _buildStartButton(context, gm, energyCost, bestScore),
      ),
    );
  }

  Widget _buildHeader(PlayerModel player) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 4,
              height: 24,
              decoration: AppTheme.tagDecoration(Colors.blueAccent).copyWith(
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                subChapter?.title ?? course.name,
                style: const TextStyle(
                  color: Colors.white, 
                  fontWeight: FontWeight.w900, 
                  fontSize: 24,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (course.semester < player.semesterNumber)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: AppTheme.tagDecoration(Colors.redAccent).copyWith(
              color: Colors.redAccent.withOpacity(0.1),
              border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_clock, color: Colors.redAccent, size: 16),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Passed Semester: Quizzes and Exams are locked for previous semesters.',
                    style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        Text(
          'Please review the session requirements and rewards before starting. Once started, energy will be deducted immediately.',
          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildRewardSection(String type, {bool isAlreadyPassed = false}) {
    int trophyReward = GameBalance.trophiesPerStudySession;
    if (type == 'FINAL EXAM') trophyReward = GameBalance.trophiesPerExamPass;
    if (type == 'PRE-TEST') trophyReward = GameBalance.trophiesPerPreTest; 

    final bool showClaimed = isAlreadyPassed && type == 'QUIZ';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'REWARDS', 
              style: TextStyle(color: Colors.white38, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 2)
            ),
            if (type != 'PRE-TEST')
              const Text(
                'ONE-TIME ONLY',
                style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 8, letterSpacing: 1),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.glassCard.copyWith(
            gradient: LinearGradient(
              colors: showClaimed 
                ? [Colors.white.withOpacity(0.05), Colors.white.withOpacity(0.02)]
                : [Colors.orangeAccent.withOpacity(0.15), Colors.orangeAccent.withOpacity(0.05)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: showClaimed ? Colors.white.withOpacity(0.1) : Colors.orangeAccent.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: AppTheme.circleIconDecoration(showClaimed ? Colors.greenAccent : Colors.orangeAccent, hasBorder: false).copyWith(
                  color: (showClaimed ? Colors.greenAccent : Colors.orangeAccent).withOpacity(0.1),
                ),
                child: Icon(
                  showClaimed ? Icons.check_circle : Icons.emoji_events, 
                  color: showClaimed ? Colors.greenAccent : Colors.orangeAccent, 
                  size: 24
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showClaimed ? 'Collected' : 'TROPHY REWARD',
                      style: TextStyle(
                        color: (showClaimed ? Colors.greenAccent : Colors.orangeAccent).withOpacity(0.8), 
                        fontWeight: FontWeight.w900, 
                        fontSize: 14, 
                        letterSpacing: 1
                      ),
                    ),
                  ],
                ),
              ),
              if (!showClaimed)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '+$trophyReward',
                      style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w900, fontSize: 24, fontFamily: 'monospace'),
                    ),
                    const Text(
                      'Trophies',
                      style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                )
              else
                const Text(
                  'Done',
                  style: TextStyle(color: Colors.white24, fontWeight: FontWeight.w900, fontSize: 18),
                ),
            ],
          ),
        ),
        if (!showClaimed && type != 'PRE-TEST')
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(
              '* Trophies are awarded once upon first successful completion.',
              style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 9, fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }

  Widget _buildRequirementsGrid(List<_Req> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'SESSION INFO', 
              style: TextStyle(color: Colors.white38, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 2)
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: AppTheme.tagDecoration(Colors.blueAccent).copyWith(
                color: Colors.blueAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 2.5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: AppTheme.glassCard.copyWith(
                color: const Color(0xFF1E293B),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: AppTheme.softTagDecoration(item.color).copyWith(
                      color: item.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(item.icon, size: 16, color: item.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.label.toUpperCase(), 
                          style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.5)
                        ),
                        Text(
                          item.value, 
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAttemptHistory(List<QuizAttempt> history) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('HISTORY', style: TextStyle(color: Colors.white38, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: AppTheme.softTagDecoration(Colors.white).copyWith(
            color: Colors.white.withOpacity(0.03),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: const Row(
            children: [
              SizedBox(width: 24, child: Text('ID', style: TextStyle(color: Colors.white24, fontSize: 12, fontWeight: FontWeight.bold))),
              Expanded(flex: 3, child: Text('DATE', style: TextStyle(color: Colors.white24, fontSize: 12, fontWeight: FontWeight.bold))),
              Expanded(flex: 2, child: Text('ACCURACY', style: TextStyle(color: Colors.white24, fontSize: 12, fontWeight: FontWeight.bold))),
              SizedBox(width: 80, child: Text('STATUS', textAlign: TextAlign.right, style: TextStyle(color: Colors.white24, fontSize: 12, fontWeight: FontWeight.bold))),
            ],
          ),
        ),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: history.length,
          separatorBuilder: (_, __) => Divider(height: 1, color: Colors.white.withOpacity(0.05)),
          itemBuilder: (context, index) {
            final attempt = history[index];
            final t = attempt.timestamp;
            final dateStr = '${t.day}/${t.month} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
            final bool isPassed = (type == 'PRE-TEST' || type == 'FINAL EXAM') ? true : attempt.score >= 0.7;
            
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: AppTheme.softTagDecoration(Colors.white).copyWith(
                color: Colors.white.withOpacity(index % 2 == 0 ? 0.01 : 0.0),
                borderRadius: BorderRadius.zero,
                border: Border.all(color: Colors.transparent),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 24, 
                    child: Text('#${history.length - index}', style: const TextStyle(color: Colors.white24, fontSize: 10, fontFamily: 'monospace'))
                  ),
                  Expanded(
                    flex: 3, 
                    child: Text(dateStr, style: const TextStyle(color: Colors.white60, fontSize: 11, fontFamily: 'monospace'))
                  ),
                  Expanded(
                    flex: 2, 
                    child: Text('${(attempt.score * 100).toInt()}%', style: TextStyle(color: isPassed ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.w900, fontSize: 12, fontFamily: 'monospace'))
                  ),
                  SizedBox(
                    width: 80, 
                    child: Text(
                      isPassed ? 'PASSED' : 'FAILED', 
                      textAlign: TextAlign.right,
                      style: TextStyle(color: isPassed ? Colors.greenAccent.withOpacity(0.5) : Colors.redAccent.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.w900)
                    )
                  ),
                ],
              ),
            );
          },
        ),
        Container(
          height: 8,
          decoration: AppTheme.softTagDecoration(Colors.white).copyWith(
            color: Colors.white.withOpacity(0.03),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
          ),
        ),
      ],
    );
  }
  Widget _buildStartButton(BuildContext context, GameManager gm, double cost, double? bestScore) {
    final bool isPreviousSemester = course.semester < gm.currentPlayer!.semesterNumber;
    final bool canStart = gm.currentPlayer!.energy >= cost && !isPreviousSemester;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isPreviousSemester ? null : () async {
          if (!canStart) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.bolt, color: Colors.orangeAccent, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'NOT ENOUGH ENERGY! ${cost.toInt()}% REQUIRED',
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
            return;
          }

          if (type == 'PRE-TEST' || type == 'FINAL EXAM') {
            final bool? confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: const Color(0xFF1E293B),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: Colors.white.withOpacity(0.05))),
                title: Text('START $type', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
                contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: 12),
                    Text(
                      'This examination can only be taken once. \n\nAre you ready to commence?',
                      style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                    ),
                  ],
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: AppTheme.dangerButtonStyle,
                    child: const Text('CANCEL'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: AppTheme.primaryButtonStyle,
                    child: const Text('START'),
                  ),
                ],
              ),
            );
            if (confirmed != true) return;
          }
          
          gm.restoreEnergy(-cost);
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => QuizScreen(
                  course: course,
                  subChapter: subChapter,
                  questions: questions,
                  type: type,
                  isAlreadyPassed: (bestScore ?? 0) >= 0.7,
                ),
              ),
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isPreviousSemester ? Colors.white10 : Colors.blueAccent,
          foregroundColor: isPreviousSemester ? Colors.white24 : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(
          isPreviousSemester ? 'LOCKED (PREVIOUS SEMESTER)' : 'START SESSION',
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
      ),
    );
  }

  Widget _buildHUDInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: AppTheme.circleIconDecoration(color, hasBorder: false).copyWith(
            color: color.withOpacity(0.1),
          ),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          ],
        ),
      ],
    );
  }

  Widget _buildOfflineErrorView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 64, color: Colors.redAccent),
            const SizedBox(height: 24),
            const Text(
              'CONNECTION LOST',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1),
            ),
            const SizedBox(height: 12),
            const Text(
              'You need an active internet connection to load quiz questions and sync resources. Please check your network and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('GO BACK'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Req {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  _Req(this.icon, this.label, this.value, this.color);
}
