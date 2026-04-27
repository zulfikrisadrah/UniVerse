import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../models/daily_mission.dart';
import '../../../models/player_model.dart';
import '../../../theme/app_theme.dart';

class DailyMissionScreen extends StatefulWidget {
  const DailyMissionScreen({super.key});

  @override
  State<DailyMissionScreen> createState() => _DailyMissionScreenState();
}

class _DailyMissionScreenState extends State<DailyMissionScreen> {
  Timer? _countdownTimer;
  String _timeUntilReset = '';

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _updateTime();
    _countdownTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());
  }

  void _updateTime() {
    final now = DateTime.now();
    final today6AM = DateTime(now.year, now.month, now.day, 6);
    final target =
        now.isAfter(today6AM) ? today6AM.add(const Duration(days: 1)) : today6AM;

    final diff = target.difference(now);

    if (mounted) {
      setState(() {
        _timeUntilReset =
            '${diff.inHours}h ${diff.inMinutes % 60}m ${diff.inSeconds % 60}s';
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }


  void _showClaimModal(String title, String rewardText) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.circleIconDecoration(Colors.greenAccent, hasBorder: false),
                child: const Icon(Icons.stars, color: Colors.greenAccent, size: 48),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                rewardText,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.greenAccent,
                  foregroundColor: const Color(0xFF0F172A),
                  minimumSize: const Size(double.infinity, 45),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('COLLECT REWARD', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, _) {
        final incompleteMissions =
            gameManager.dailyMissions.where((m) => !m.isCompleted).toList();

        final completedMissions =
            gameManager.dailyMissions.where((m) => m.isCompleted).toList();

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            centerTitle: true,
            title: const Text(
              'DAILY MISSIONS',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                fontSize: 16,
              ),
            ),
          ),
          body: Stack(
            children: [
              Positioned(
                bottom: -50,
                left: -50,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: AppTheme.ambientDecoration(Colors.blueAccent),
                ),
              ),
              
              ListView(
                padding: EdgeInsets.fromLTRB(
                  20, 
                  MediaQuery.of(context).padding.top + kToolbarHeight + 16, 
                  20, 
                  20
                ),
                children: [
                  _buildHUDHeader(),
                  const SizedBox(height: 24),

                  if (incompleteMissions.isNotEmpty)
                    _MissionSection(
                      title: 'MISSION AVAILABLE',
                      accentColor: Colors.blueAccent,
                      missions: incompleteMissions,
                      gameManager: gameManager,
                      onClaim: _showClaimModal,
                    ),

                  if (completedMissions.isNotEmpty)
                    _MissionSection(
                      title: 'COMPLETED MISSION',
                      accentColor: Colors.greenAccent,
                      missions: completedMissions,
                      gameManager: gameManager,
                      onClaim: _showClaimModal,
                    ),

                  if (gameManager.dailyMissions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 100),
                      child: Center(
                        child: Text(
                          'NO MISSIONS ASSIGNED',
                          style: TextStyle(color: Colors.white24, letterSpacing: 2, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHUDHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassCard,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MISSION RESET IN:',
                style: TextStyle(color: Colors.white38, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: AppTheme.tagDecoration(Colors.blueAccent),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, color: Colors.blueAccent, size: 18),
                const SizedBox(width: 8),
                Text(
                  _timeUntilReset,
                  style: const TextStyle(
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Courier',
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionSection extends StatelessWidget {
  final String title;
  final Color accentColor;
  final List<DailyMission> missions;
  final GameManager gameManager;
  final Function(String, String) onClaim;

  const _MissionSection({
    required this.title,
    required this.accentColor,
    required this.missions,
    required this.gameManager,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Row(
            children: [
              Container(width: 4, height: 16, color: accentColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: accentColor.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
        ...missions.map((m) => _MissionCard(
          mission: m,
          gameManager: gameManager,
          onClaim: onClaim,
        )),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _MissionCard extends StatelessWidget {
  final DailyMission mission;
  final GameManager gameManager;
  final Function(String, String) onClaim;

  const _MissionCard({
    required this.mission,
    required this.gameManager,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final bool isReady = mission.isCompleted && !mission.isClaimed;
    final Color mainColor = isReady ? Colors.greenAccent : (mission.isClaimed ? Colors.white24 : Colors.blueAccent);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: AppTheme.glassCard.copyWith(
        border: Border.all(
          color: isReady ? Colors.greenAccent.withOpacity(0.3) : Colors.white.withOpacity(0.05),
          width: isReady ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        mission.description.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    _buildRewardBadge(mission.reward),
                  ],
                ),
                const SizedBox(height: 16),
                
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return Stack(
                          children: [
                            Container(
                              height: 6,
                              width: double.infinity,
                              decoration: AppTheme.progressBarBack,
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              height: 6,
                              width: constraints.maxWidth * mission.progress,
                              decoration: AppTheme.progressBarFore(mainColor),
                            ),
                          ],
                        );
                      },
                    ),
                const SizedBox(height: 12),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'STATUS: ${mission.currentValue} / ${mission.targetValue}',
                      style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${(mission.progress * 100).toInt()}%',
                      style: TextStyle(color: mainColor, fontSize: 12, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          if (!mission.isClaimed)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isReady
                    ? () async {
                        await gameManager.claimMissionReward(mission);
                        String rewardText = 'Reward claimed!';
                        if (mission.reward != null) {
                          if (mission.reward!.type == RewardType.money) {
                            rewardText = PlayerModel.formatCurrency(mission.reward!.value);
                          } else if (mission.reward!.type == RewardType.energy) {
                            rewardText = '+${mission.reward!.value.toInt()}% Energy';
                          } else if (mission.reward!.type == RewardType.trophy) {
                            rewardText = '+${mission.reward!.value.toInt()} Trophies';
                          }
                        }
                        onClaim('MISSION COMPLETE', 'Received: $rewardText');
                      }
                    : null,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: AppTheme.softTagDecoration(isReady ? Colors.greenAccent : Colors.white).copyWith(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                    border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
                    color: isReady ? Colors.greenAccent.withOpacity(0.1) : Colors.white.withOpacity(0.02),
                  ),
                  child: Center(
                    child: Text(
                      isReady ? 'CLAIM REWARD' : (mission.isCompleted ? 'CLAIMED' : 'IN PROGRESS'),
                      style: TextStyle(
                        color: isReady ? Colors.greenAccent : Colors.white24,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRewardBadge(MissionReward? reward) {
    if (reward == null) return const SizedBox.shrink();

    IconData icon;
    Color color;
    String text;

    switch (reward.type) {
      case RewardType.money:
        icon = Icons.payments_outlined;
        color = Colors.greenAccent;
        text = PlayerModel.formatCurrency(reward.value);
        break;
      case RewardType.trophy:
        icon = Icons.emoji_events_outlined;
        color = Colors.amberAccent;
        text = '${reward.value.toInt()}';
        break;
      case RewardType.energy:
        icon = Icons.bolt;
        color = Colors.lightBlueAccent;
        text = '+${reward.value.toInt()}%';
        break;
      default:
        icon = Icons.redeem;
        color = Colors.purpleAccent;
        text = 'Bonus';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: AppTheme.tagDecoration(color),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}
