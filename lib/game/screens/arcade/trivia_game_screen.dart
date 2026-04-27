import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../services/trivia_service.dart';
import '../../../services/game_manager.dart';
import '../../../models/player_model.dart';
import '../../../models/game_constants.dart';
import '../../../models/daily_mission.dart';
import '../../../theme/app_theme.dart';

class TriviaGameScreen extends StatefulWidget {
  final TriviaCategory category;
  
  const TriviaGameScreen({
    super.key,
    required this.category,
  });

  @override
  State<TriviaGameScreen> createState() => _TriviaGameScreenState();
}

class _TriviaGameScreenState extends State<TriviaGameScreen> {
  List<TriviaQuestion>? _questions;
  int _currentIndex = 0;
  int _correctAnswers = 0;
  int _totalEarned = 0;
  bool _isLoading = true;
  String? _error;
  String? _selectedAnswer;
  bool _showResult = false;
  bool _isGameOver = false;
  
  static const int _questionDuration = 30;
  int _timeLeft = _questionDuration;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }
  
  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  void _startTimer() {
    _stopTimer();
    setState(() {
      _timeLeft = _questionDuration;
    });
    
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft--;
        });
      } else {
        _stopTimer();
        _handleTimeout();
      }
    });
  }
  
  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }
  
  void _handleTimeout() {
    if (_showResult || _isGameOver) return;
    
    setState(() {
      _showResult = true;
      _selectedAnswer = null;
    });
    
    Future.delayed(const Duration(milliseconds: 3000), () {
      if (mounted && !_isGameOver) {
        _nextQuestion();
      }
    });
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    try {
      final questions = await TriviaService.fetchQuickGame(
        category: widget.category,
      );
      
      if (questions.isEmpty) {
        throw Exception('Tidak ada pertanyaan tersedia');
      }
      
      final gameManager = GameManager.instance;
      final success = await gameManager.startArcadeGame();
      
      if (!success) {
        throw Exception('Energi tidak cukup untuk memulai permainan');
      }
      
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
      
      _startTimer();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }
  
  void _selectAnswer(String answer) {
    if (_showResult) return;
    
    setState(() {
      _selectedAnswer = answer;
    });
  }
  
  void _submitAnswer() {
    if (_selectedAnswer == null || _showResult) return;
    
    _stopTimer();
    
    setState(() {
      _showResult = true;
    });
    
    final isCorrect = _questions![_currentIndex].isCorrect(_selectedAnswer!);
    
    if (isCorrect) {
      _correctAnswers++;
      _totalEarned += GameBalance.arcadeRewardPerAnswer.toInt();
    }
  }
  
  void _nextQuestion() {
    _stopTimer();
    if (_currentIndex < _questions!.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = null;
        _showResult = false;
      });
      _startTimer();
    } else {
      _finishGame();
    }
  }
  
  Future<void> _finishGame() async {
    _stopTimer();
    final gameManager = GameManager.instance;
    final percentage = (_correctAnswers / _questions!.length * 100).round();
    
    // Save answered question IDs to avoid repeats
    final player = gameManager.currentPlayer;
    if (player != null && _questions != null) {
      final category = widget.category.slug;
      final currentAnswered = player.answeredTriviaIds[category] ?? [];
      
      for (var q in _questions!) {
        final qId = q.question.length.toString() + q.question.substring(0, q.question.length > 20 ? 20 : q.question.length).hashCode.toString();
        if (!currentAnswered.contains(qId)) {
          currentAnswered.add(qId);
        }
      }
      
      player.answeredTriviaIds[category] = currentAnswered;
    }

    await gameManager.addArcadeReward(
      money: _totalEarned.toDouble(),
      score: percentage, 
    );
    
    await gameManager.updateMissionProgress(MissionType.arcadeComplete, 1);
    
    final trophiesEarned = GameBalance.getTrophiesForArcade(_correctAnswers);
    if (trophiesEarned > 0) {
      await gameManager.addTrophies(trophiesEarned);
    }
    
    setState(() {
      _isGameOver = true;
    });

    if (mounted) {
      _showResultsDialog();
    }
  }

  void _showResultsDialog() {
    final percentage = (_correctAnswers / _questions!.length * 100).round();
    final isGreat = percentage >= 80;
    final gameManager = GameManager.instance;
    final player = gameManager.currentPlayer!;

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
              const Text(
                'GAME RESULTS',
                style: TextStyle(
                  color: Colors.blueAccent,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 32),
              
              Container(
                width: 100,
                height: 100,
                decoration: AppTheme.circleIconDecoration(isGreat ? Colors.greenAccent : Colors.blueAccent).copyWith(
                  border: Border.all(
                    color: isGreat ? Colors.greenAccent.withOpacity(0.5) : Colors.blueAccent.withOpacity(0.5),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isGreat ? Colors.greenAccent : Colors.blueAccent).withOpacity(0.1),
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
                        '$percentage%',
                        style: TextStyle(
                          color: isGreat ? Colors.greenAccent : Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'SCORE',
                        style: TextStyle(
                          color: (isGreat ? Colors.greenAccent : Colors.white).withOpacity(0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Stats / Rewards
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.glassCard.copyWith(
                  color: Colors.black.withOpacity(0.3),
                ),
                child: Column(
                  children: [
                    _buildHUDStatRow('EARNINGS', '+ ${PlayerModel.formatCurrency(_totalEarned.toDouble())}', Colors.greenAccent),
                    if (player.isRewardBonusActive) ...[
                      const Divider(color: Colors.white10, height: 24),
                      _buildHUDStatRow('BUFF BONUS', '+ ${PlayerModel.formatCurrency(_totalEarned * player.rewardBonus)}', Colors.orangeAccent),
                    ],
                    const Divider(color: Colors.white10, height: 24),
                    _buildHUDStatRow('TROPHIES', '+${GameBalance.getTrophiesForArcade(_correctAnswers)}', Colors.amberAccent),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              
              Row(
                children: [
                  Expanded(
                    child: _buildTacticalButton(
                      label: 'EXIT',
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      isPrimary: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTacticalButton(
                      label: 'PLAY AGAIN',
                      icon: Icons.refresh,
                      onPressed: () {
                        Navigator.pop(context);
                        _restartGame();
                      },
                      isPrimary: true,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _restartGame() {
    final gameManager = GameManager.instance;
    if ((gameManager.currentPlayer?.energy ?? 0) < GameBalance.arcadeEnergyCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.bolt, color: Colors.orangeAccent, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'INSUFFICIENT ENERGY: SYSTEM SHUTDOWN',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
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
      Navigator.pop(context);
      return;
    }
    setState(() {
      _currentIndex = 0;
      _correctAnswers = 0;
      _totalEarned = 0;
      _selectedAnswer = null;
      _showResult = false;
      _isGameOver = false;
      _questions = null;
      _timeLeft = _questionDuration;
    });
    _loadQuestions();
  }
  
  Future<bool> _showExitConfirmation() async {
    final result = await showDialog<bool>(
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
            Text('Quitting now will result in total loss of session progress and rewards.'),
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
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        if (_isGameOver) {
          Navigator.of(context).pop();
          return;
        }
        final shouldPop = await _showExitConfirmation();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () async {
              if (_isGameOver) {
                Navigator.of(context).pop();
                return;
              }
              final shouldPop = await _showExitConfirmation();
              if (shouldPop && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          title: Text(
            widget.category.displayName.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16),
          ),
          actions: [
            if (!_isGameOver)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    '${_currentIndex + 1}/${_questions?.length ?? 0}',
                    style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }
  
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.blueAccent),
            SizedBox(height: 24),
            Text(
              'ESTABLISHING_SECURE_UPLINK...',
              style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2),
            ),
          ],
        ),
      );
    }
    
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'FAILED TO LOAD QUESTIONS',
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Unable to synchronize with question database.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
              const SizedBox(height: 24),
              _buildTacticalButton(
                onPressed: _loadQuestions,
                label: 'TRY AGAIN',
                icon: Icons.refresh,
                isPrimary: true,
                foregroundColor: Colors.white,
              ),
            ],
          ),
        ),
      );
    }
    
    if (_isGameOver) {
      return _buildQuestionScreen();
    }
    
    return _buildQuestionScreen();
  }
  
  Widget _buildQuestionScreen() {
    final question = _questions![_currentIndex];
    
    final double progress = _timeLeft / _questionDuration;
    
    Color timerColor;
    if (progress > 0.5) {
      timerColor = Colors.green;
    } else if (progress > 0.2) {
      timerColor = Colors.orange;
    } else {
      timerColor = Colors.red;
    }
    
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 110, 20, 20),
      child: Column(
        children: [
          // Question Container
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
                            'GAME IN PROGRESS',
                            style: TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1),
                          ),
                        Row(
                          children: [
                            Icon(Icons.timer, color: timerColor, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              '${_timeLeft}S',
                              style: TextStyle(color: timerColor, fontWeight: FontWeight.w900, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white.withOpacity(0.05),
                    valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                    minHeight: 2,
                  ),
                  
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 10),
                        
                        MarkdownBody(
                          data: question.question,
                          styleSheet: MarkdownStyleSheet(
                            blockSpacing: 16,
                            p: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              height: 1.5,
                              color: Colors.white,
                            ),
                            code: TextStyle(
                              fontSize: 14,
                              fontFamily: 'monospace',
                              color: Colors.white,
                            ),
                            codeblockPadding: const EdgeInsets.all(16),
                            codeblockDecoration: AppTheme.softTagDecoration(Colors.white).copyWith(
                              color: Colors.black.withOpacity(0.3),
                              border: Border.all(color: Colors.white.withOpacity(0.05)),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 32),
                        
                        ...question.allAnswers.map((answer) => 
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildAnswerButton(answer, question),
                          )
                        ).toList(),

                        const SizedBox(height: 24),
                        
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _showResult 
                                ? _nextQuestion 
                                : (_selectedAnswer != null ? _submitAnswer : null),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              disabledBackgroundColor: Colors.white.withOpacity(0.05),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white38,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _showResult 
                                      ? (_currentIndex < _questions!.length - 1 ? 'NEXT QUESTION' : 'FINISH SESSION')
                                      : 'SUBMIT ANSWER',
                                  style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
                                ),
                                if (_showResult || _selectedAnswer != null) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    _showResult 
                                        ? (_currentIndex < _questions!.length - 1 ? Icons.arrow_forward : Icons.check_circle)
                                        : Icons.check, 
                                    size: 18
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildAnswerButton(String answer, TriviaQuestion question) {
    Color backgroundColor = Colors.white.withOpacity(0.05);
    Color textColor = Colors.white70;
    Color borderColor = Colors.white.withOpacity(0.1);
    IconData? icon;
    
    if (_showResult) {
      if (answer == question.correctAnswer) {
        backgroundColor = Colors.greenAccent.withOpacity(0.1);
        textColor = Colors.greenAccent;
        borderColor = Colors.greenAccent;
        icon = Icons.check_circle_outline;
      } else if (answer == _selectedAnswer) {
        backgroundColor = Colors.redAccent.withOpacity(0.1);
        textColor = Colors.redAccent;
        borderColor = Colors.redAccent;
        icon = Icons.error_outline;
      }
    } else if (answer == _selectedAnswer) {
      borderColor = Colors.blueAccent;
      backgroundColor = Colors.blueAccent.withOpacity(0.1);
      textColor = Colors.blueAccent;
    }
    
    return InkWell(
      onTap: _showResult ? null : () => _selectAnswer(answer),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: AppTheme.softTagDecoration(borderColor).copyWith(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                answer,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
                maxLines: null,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              height: 20,
              child: _showResult 
                ? (icon != null ? Icon(icon, color: textColor, size: 20) : null)
                : (answer == _selectedAnswer 
                    ? const Icon(Icons.radio_button_checked, color: Colors.blueAccent, size: 20)
                    : Icon(Icons.radio_button_off, color: Colors.white.withOpacity(0.2), size: 20)
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHUDStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label, 
          style: TextStyle(
            color: Colors.white.withOpacity(0.4), 
            fontSize: 10, 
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

  Widget _buildTacticalButton({
    required String label, 
    required VoidCallback onPressed, 
    bool isPrimary = true, 
    IconData? icon,
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    final bgColor = backgroundColor ?? (isPrimary ? Colors.blueAccent : const Color(0xFF1E293B));
    final fgColor = foregroundColor ?? (isPrimary ? const Color(0xFF0F172A) : Colors.white70);
    
    return Container(
      height: 40,
      decoration: AppTheme.glassCard.copyWith(
        color: Colors.transparent,
        border: Border.all(color: Colors.transparent),
        boxShadow: [
          if (isPrimary || backgroundColor != null) 
            BoxShadow(color: bgColor.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
          side: (isPrimary || backgroundColor != null) ? null : BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 8)],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
