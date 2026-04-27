import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../services/game_manager.dart';
import '../../../models/academic_models.dart';
import '../../../models/game_constants.dart';
import '../../../theme/app_theme.dart';

class QuizScreen extends StatefulWidget {
  final Course course;
  final SubChapter? subChapter;
  final List<AcademicQuestion> questions;
  final String type; // 'QUIZ', 'PRE-TEST', 'FINAL EXAM'

  const QuizScreen({
    super.key, 
    required this.course, 
    this.subChapter, 
    required this.questions, 
    this.type = 'QUIZ',
    this.isAlreadyPassed = false,
  });

  final bool isAlreadyPassed;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentIndex = 0;
  int _correctAnswers = 0;
  int? _selectedOption;
  bool _isAnswered = false;
  Timer? _timer;
  late int _secondsRemaining;
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    _secondsRemaining = widget.type == 'QUIZ' ? 600 : 1200;
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        _handleTimeout();
      }
    });
  }

  void _handleTimeout() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.timer_off_outlined, color: Colors.redAccent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Notice: Time is up! Submitting...'.toUpperCase(),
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
      
      if (_selectedOption != null && !_isAnswered) {
        _submitAnswer();
      }
      
      _showResults();
    }
  }

  String _formatTime(int seconds) {
    final int m = seconds ~/ 60;
    final int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _submitAnswer() {
    if (_selectedOption == null) return;
    
    setState(() {
      _isAnswered = true;
      if (_selectedOption == widget.questions[_currentIndex].correctOptionIndex) {
        _correctAnswers++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentIndex < widget.questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _isAnswered = false;
      });
    } else {
      _showResults();
    }
  }

  void _showResults() {
    final double score = _correctAnswers / widget.questions.length;
    final bool passed = (widget.type == 'PRE-TEST' || widget.type == 'FINAL EXAM') ? true : score >= 0.7;
    
    final int durationSeconds = _startTime != null ? DateTime.now().difference(_startTime!).inSeconds : 0;

    final gm = Provider.of<GameManager>(context, listen: false);
    gm.submitQuizResult(
      courseId: widget.course.id,
      subChapterId: widget.subChapter?.id,
      scorePercent: score,
      totalSubChapters: widget.course.subChapters.length,
      type: widget.type,
      durationSeconds: durationSeconds,
    );

    _timer?.cancel();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.glassCardDeep.copyWith(
            color: const Color(0xFF1E293B).withOpacity(0.98),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'RESULTS',
                style: TextStyle(
                  color: Colors.blueAccent.withOpacity(0.8),
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 32),
              
              Container(
                width: 100,
                height: 100,
                decoration: AppTheme.circleIconDecoration(passed ? Colors.greenAccent : Colors.redAccent).copyWith(
                  border: Border.all(
                    color: passed ? Colors.greenAccent.withOpacity(0.5) : Colors.redAccent.withOpacity(0.5),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (passed ? Colors.greenAccent : Colors.redAccent).withOpacity(0.1),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${(score * 100).toInt()}%',
                        style: TextStyle(
                          color: passed ? Colors.greenAccent : Colors.redAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'SCORE',
                        style: TextStyle(
                          color: (passed ? Colors.greenAccent : Colors.redAccent).withOpacity(0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              Text(
                widget.type == 'QUIZ' 
                  ? (passed ? 'PASSED' : 'FAILED')
                  : 'COMPLETED',
                style: TextStyle(
                  color: passed ? Colors.greenAccent : (widget.type == 'QUIZ' ? Colors.redAccent : Colors.blueAccent),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 32),
              
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.glassCard.copyWith(
                  color: Colors.black.withOpacity(0.3),
                ),
                child: Column(
                  children: [
                    _buildResultStatRow('ACCURACY', '${(score * 100).toInt()}%', passed ? Colors.greenAccent : Colors.orangeAccent),
                    const Divider(color: Colors.white10, height: 24),
                    _buildResultStatRow('CORRECT ANSWERS', '$_correctAnswers/${widget.questions.length}', Colors.blueAccent),
                    if (!(widget.isAlreadyPassed && widget.type == 'QUIZ')) ...[
                      const Divider(color: Colors.white10, height: 24),
                      _buildResultStatRow(
                        'REWARD', 
                        passed 
                          ? '+${widget.type == 'FINAL EXAM' ? GameBalance.trophiesPerExamPass : (widget.type == 'PRE-TEST' ? GameBalance.trophiesPerPreTest : GameBalance.trophiesPerStudySession)} TROPHIES'
                          : '+0 TROPHIES', 
                        Colors.amberAccent
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    
                    if (passed && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  style: AppTheme.primaryButtonStyle.copyWith(
                    padding: WidgetStateProperty.all(const EdgeInsets.symmetric(vertical: 16)),
                  ),
                  child: const Text('CONTINUE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label, 
          style: TextStyle(
            color: Colors.white.withOpacity(0.4), 
            fontSize: 12, 
            fontWeight: FontWeight.w900, 
            letterSpacing: 1.2,
          )
        ),
        Text(
          value, 
          style: TextStyle(
            color: color, 
            fontSize: 16, 
            fontWeight: FontWeight.w900,
          )
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gm, child) {
        if (widget.questions.isEmpty) {
          return Scaffold(
            appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
            backgroundColor: const Color(0xFF0F172A),
            body: const Center(child: Text("No questions available.", style: TextStyle(color: Colors.white38))),
          );
        }

        Color timerColor = Colors.white;
        if (_secondsRemaining < 60) {
          timerColor = Colors.redAccent;
        } else if (_secondsRemaining < 300) {
          timerColor = Colors.orangeAccent;
        }

        final double progress = (_currentIndex + 1) / widget.questions.length;

        return PopScope(
          canPop: false,
          onPopInvoked: (didPop) async {
            if (didPop) return;
            
            final shouldPop = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('QUIT GAME?'),
                contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                content: const Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Divider(color: Colors.white12, height: 1),
                    SizedBox(height: 12),
                    Text('Quitting now will result in session termination and a score of 0.'),
                  ],
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: AppTheme.primaryButtonStyle,
                    child: const Text('BACK'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: AppTheme.dangerButtonStyle,
                    child: const Text('QUIT'),
                  ),
                ],
              ),
            );

            if (shouldPop == true && context.mounted) {
              // Score auto-submit 0 if back/abort
              final gm = Provider.of<GameManager>(context, listen: false);
              final int durationSeconds = _startTime != null ? DateTime.now().difference(_startTime!).inSeconds : 0;
              gm.submitQuizResult(
                courseId: widget.course.id,
                subChapterId: widget.subChapter?.id,
                scorePercent: 0.0,
                totalSubChapters: widget.course.subChapters.length,
                type: widget.type,
                durationSeconds: durationSeconds,
              );
              Navigator.of(context).pop();
            }
          },
          child: Scaffold(
            backgroundColor: const Color(0xFF0F172A),
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.maybePop(context),
              ),
              title: Text('${widget.type} SESSION', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 2)),
              centerTitle: true,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: Text(
                      '${_currentIndex + 1}/${widget.questions.length}',
                      style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                  ),
                ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 110, 20, 20),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: AppTheme.glassCardDeep.copyWith(
                      color: const Color(0xFF1E293B).withOpacity(0.9),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: AppTheme.glassCardDeep.copyWith(
                              color: Colors.black.withOpacity(0.2),
                              borderRadius: BorderRadius.zero,
                              border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'ASSESSMENT IN PROGRESS',
                                  style: TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1),
                                ),
                                Row(
                                  children: [
                                    Icon(Icons.timer, color: timerColor, size: 14),
                                    const SizedBox(width: 6),
                                    Text(
                                      _formatTime(_secondsRemaining),
                                      style: TextStyle(color: timerColor, fontWeight: FontWeight.w900, fontSize: 12, fontFamily: 'monospace'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          
                          LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.white.withOpacity(0.05),
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.orangeAccent),
                            minHeight: 2,
                          ),

                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                    const SizedBox(height: 20),
                                    
                                    MarkdownBody(
                                      data: widget.questions[_currentIndex].question,
                                      styleSheet: MarkdownStyleSheet(
                                        p: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.5, color: Colors.white),
                                        code: const TextStyle(fontSize: 14, fontFamily: 'monospace', color: Colors.white),
                                        codeblockDecoration: AppTheme.softTagDecoration(Colors.white).copyWith(
                                          color: Colors.black.withOpacity(0.3),
                                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 32),
                                    ...List.generate(widget.questions[_currentIndex].options.length, (index) {
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _buildAnswerButton(index, widget.questions[_currentIndex].options[index]),
                                      );
                                    }),

                                    const SizedBox(height: 24),
                                    _buildTacticalButton(),
                                ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOfflineErrorView() {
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
              'Academic assessment requires a stable connection. Please check your network.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('EXIT ASSESSMENT'),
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

  Widget _buildAnswerButton(int index, String text) {
    bool isSelected = _selectedOption == index;
    Color borderColor = Colors.white.withOpacity(0.1);
    Color bgColor = Colors.white.withOpacity(0.05);
    Color textColor = Colors.white70;
    
    if (_isAnswered) {
      // Disable immediate feedback (visual) for final exam
      final bool hideFeedback = widget.type == 'FINAL EXAM';
      
      if (hideFeedback) {
        if (isSelected) {
          borderColor = Colors.blueAccent;
          bgColor = Colors.blueAccent.withOpacity(0.1);
          textColor = Colors.blueAccent;
        }
      } else {
        if (index == widget.questions[_currentIndex].correctOptionIndex) {
          borderColor = Colors.greenAccent;
          bgColor = Colors.greenAccent.withOpacity(0.1);
          textColor = Colors.greenAccent;
        } else if (isSelected) {
          borderColor = Colors.redAccent;
          bgColor = Colors.redAccent.withOpacity(0.1);
          textColor = Colors.redAccent;
        }
      }
    } else if (isSelected) {
      borderColor = Colors.blueAccent;
      bgColor = Colors.blueAccent.withOpacity(0.1);
      textColor = Colors.blueAccent;
    }

    return InkWell(
      onTap: _isAnswered ? null : () => setState(() => _selectedOption = index),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: AppTheme.softTagDecoration(borderColor).copyWith(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: AppTheme.circleIconDecoration(isSelected ? (_isAnswered ? borderColor : Colors.blueAccent) : Colors.white12).copyWith(
                color: isSelected ? (_isAnswered ? borderColor : Colors.blueAccent) : Colors.transparent,
                border: Border.all(color: isSelected ? (_isAnswered ? borderColor : Colors.blueAccent) : Colors.white24, width: 1),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    color: isSelected ? Colors.black : Colors.white24,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              height: 20,
              child: _isAnswered && widget.type != 'FINAL EXAM'
                ? (index == widget.questions[_currentIndex].correctOptionIndex
                    ? const Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: 20)
                    : (isSelected && index != widget.questions[_currentIndex].correctOptionIndex
                        ? const Icon(Icons.error_outline, color: Colors.redAccent, size: 20)
                        : null))
                : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTacticalButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _selectedOption == null ? null : (_isAnswered ? _nextQuestion : _submitAnswer),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          disabledBackgroundColor: Colors.white.withOpacity(0.05),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white38,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 16), 
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _isAnswered 
                  ? (_currentIndex < widget.questions.length - 1 ? 'NEXT QUESTION' : 'FINISH EXAM')
                  : 'SUBMIT ANSWER',
              style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
            if (_isAnswered || _selectedOption != null) ...[
              const SizedBox(width: 8),
              Icon(
                  _isAnswered 
                    ? (_currentIndex < widget.questions.length - 1 ? Icons.arrow_forward : Icons.check_circle)
                    : Icons.check, 
                  size: 18
              ),
            ],
          ],
        ),
      ),
    );
  }
}    
