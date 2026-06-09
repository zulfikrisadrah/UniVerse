import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../models/player_model.dart';
import '../../../models/game_constants.dart';
import '../../../theme/app_theme.dart';

class SideJobScreen extends StatelessWidget {
  const SideJobScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final player = gameManager.currentPlayer;

        if (player == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF0F172A),
            body: Center(
                child: CircularProgressIndicator(color: Colors.blueAccent)),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: const Text(
              'JOB CENTER',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2.5,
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
                  decoration: AppTheme.ambientDecoration(Colors.indigoAccent),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _buildHUDStat(
                              'ENERGY',
                              '${player.energy.toStringAsFixed(0)}%',
                              Colors.redAccent,
                              Icons.bolt),
                          const SizedBox(width: 20),
                          _buildHUDStat('MONEY', player.formattedMoney,
                              Colors.greenAccent, Icons.account_balance_wallet),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        children: [
                          _buildOperationCenter(context, player, gameManager),
                          const SizedBox(height: 32),
                          const Row(
                            children: [
                              Icon(Icons.hub_outlined,
                                  size: 12, color: Colors.white38),
                              SizedBox(width: 8),
                              Text(
                                'AVAILABLE JOBS',
                                style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ...SideJobLevel.values
                              .where((l) => l != SideJobLevel.none)
                              .map((level) {
                            final data = sideJobDataMap[level]!;
                            final isUnlocked =
                                player.sideJobLevel.index >= level.index;
                            final isCurrent = player.sideJobLevel == level;
                            final canUnlock = !isUnlocked &&
                                player.sideJobLevel.index == level.index - 1 &&
                                player.money >= data.upgradeCost;

                            return _buildCareerNode(
                              context,
                              gameManager,
                              data,
                              isUnlocked: isUnlocked,
                              isCurrent: isCurrent,
                              canUnlock: canUnlock,
                            );
                          }),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHUDStat(String label, String value, Color color, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(
              color: color.withOpacity(0.5),
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOperationCenter(
      BuildContext context, dynamic player, GameManager gameManager) {
    if (player.sideJobLevel == SideJobLevel.none) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: AppTheme.glassCardDeep,
        child: Column(
          children: [
            Icon(Icons.lock_person_outlined,
                size: 48, color: Colors.indigoAccent.withOpacity(0.2)),
            const SizedBox(height: 16),
            const Text(
              'No Job Selected',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  letterSpacing: 1),
            ),
            const SizedBox(height: 8),
            const Text(
              'SELECT A JOB BELOW TO START WORKING.',
              style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final jobData = player.currentSideJobData;
    final progress = (player.workMinutesToday / jobData.maxWorkMinutesPerDay)
        .clamp(0.0, 1.0);
    final isWorking = player.isWorking;

    return Container(
      decoration: AppTheme.glassCardDeep.copyWith(
        border: Border.all(
          color: isWorking
              ? Colors.greenAccent.withOpacity(0.3)
              : Colors.blueAccent.withOpacity(0.1),
        ),
        boxShadow: [
          if (isWorking)
            BoxShadow(
                color: Colors.greenAccent.withOpacity(0.05),
                blurRadius: 20,
                spreadRadius: -5),
          ...AppTheme.glassCardDeep.boxShadow!,
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.glassCardDeep.copyWith(
              color: const Color(0xFF1E293B).withOpacity(0.5),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                  bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.softTagDecoration(
                      (isWorking ? Colors.greenAccent : Colors.blueAccent)),
                  child: Icon(
                    _getJobIcon(player.sideJobLevel),
                    color: isWorking ? Colors.greenAccent : Colors.blueAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isWorking ? 'Working' : 'Resting',
                        style: TextStyle(
                          color: isWorking
                              ? Colors.greenAccent
                              : Colors.blueAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        jobData.name.toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildPanelStat(
                        'Wage/Min',
                        '+${PlayerModel.formatCurrency(jobData.incomePerMinute.toDouble())}',
                        Colors.greenAccent),
                    _buildPanelStat(
                        'Energy/Min',
                        '-${jobData.energyCostPerMinute.toInt()}',
                        Colors.redAccent),
                    _buildPanelStat(
                        'Failure Risk',
                        '${(jobData.failureChance * 100).toInt()}%',
                        Colors.orangeAccent),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('DAILY PROGRESS',
                        style: TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1)),
                    Text(
                        '${player.workMinutesToday}/${jobData.maxWorkMinutesPerDay} MIN',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 8),
                Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: AppTheme.progressBarBack,
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      height: 6,
                      width:
                          (MediaQuery.of(context).size.width - 80) * progress,
                      decoration: AppTheme.progressBarFore(
                          isWorking ? Colors.greenAccent : Colors.blueAccent),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      if (isWorking) {
                        gameManager.stopWorking();
                      } else if (player.energy <= 10) {
                        _showHUDSnackbar(
                            context,
                            'NOT ENOUGH ENERGY! 10% REQUIRED.',
                            Colors.redAccent);
                      } else if (player.canWorkToday()) {
                        gameManager.startWorking();
                      } else {
                        _showHUDSnackbar(context, 'DAILY WORK LIMIT REACHED!',
                            Colors.redAccent);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isWorking
                          ? Colors.redAccent.withOpacity(0.1)
                          : Colors.greenAccent.withOpacity(0.1),
                      foregroundColor:
                          isWorking ? Colors.redAccent : Colors.greenAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                            color: isWorking
                                ? Colors.redAccent.withOpacity(0.5)
                                : Colors.greenAccent.withOpacity(0.5)),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(isWorking ? Icons.stop : Icons.play_arrow,
                            size: 20),
                        const SizedBox(width: 12),
                        Text(
                          isWorking ? 'STOP WORK' : 'START WORK',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              letterSpacing: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(
                color: Colors.white24,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w900)),
      ],
    );
  }

  Widget _buildCareerNode(
    BuildContext context,
    GameManager gameManager,
    SideJobData data, {
    required bool isUnlocked,
    required bool isCurrent,
    required bool canUnlock,
  }) {
    final statusColor = isCurrent
        ? Colors.blueAccent
        : (isUnlocked ? Colors.greenAccent : Colors.white24);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.glassCard,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: AppTheme.softTagDecoration(statusColor),
          child: Icon(_getJobIcon(data.level), color: statusColor, size: 22),
        ),
        title: Text(
          data.name.toUpperCase(),
          style: TextStyle(
            color: isUnlocked ? Colors.white : Colors.white24,
            fontWeight: FontWeight.w900,
            fontSize: 13,
            letterSpacing: 0.5,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            isUnlocked
                ? 'INCOME: +${PlayerModel.formatCurrency(data.incomePerMinute.toDouble())}/MIN'
                : 'COST: ${PlayerModel.formatCurrency(data.upgradeCost)}',
            style: TextStyle(
                color: isUnlocked
                    ? Colors.greenAccent.withOpacity(0.7)
                    : Colors.white24,
                fontSize: 12,
                fontWeight: FontWeight.bold),
          ),
        ),
        trailing: _buildActionNode(
            context, gameManager, data, isUnlocked, isCurrent, canUnlock),
      ),
    );
  }

  Widget? _buildActionNode(BuildContext context, GameManager gameManager,
      SideJobData data, bool isUnlocked, bool isCurrent, bool canUnlock) {
    if (isCurrent) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: AppTheme.tagDecoration(Colors.blueAccent),
        child: const Text('SELECTED',
            style: TextStyle(
                color: Colors.blueAccent,
                fontSize: 12,
                fontWeight: FontWeight.w900)),
      );
    }

    if (isUnlocked) {
      return const Icon(Icons.check_circle_outline,
          color: Colors.greenAccent, size: 20);
    }

    return SizedBox(
      height: 32,
      child: ElevatedButton(
        onPressed: canUnlock
            ? () => _confirmUnlockSideJob(context, gameManager, data)
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigoAccent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white.withOpacity(0.05),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          elevation: 0,
        ),
        child: const Text('UNLOCK',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
      ),
    );
  }

  void _confirmUnlockSideJob(
      BuildContext context, GameManager gameManager, SideJobData data) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      pageBuilder: (context, _, __) => Container(),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, a1, a2, child) {
        return Transform.scale(
          scale: a1.value,
          child: Opacity(
            opacity: a1.value,
            child: AlertDialog(
              title: Text(
                '${data.name.toUpperCase()}',
                textAlign: TextAlign.center,
              ),
              contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(color: Colors.white12, height: 1),
                  const SizedBox(height: 12),
                  _buildDialogStat(
                      'Upgrade Cost',
                      PlayerModel.formatCurrency(data.upgradeCost),
                      Colors.blueAccent),
                  _buildDialogStat(
                      'Income',
                      '+${PlayerModel.formatCurrency(data.incomePerMinute.toDouble())}/min',
                      Colors.greenAccent),
                  _buildDialogStat(
                      'Energy',
                      '-${data.energyCostPerMinute.toInt()}/min',
                      Colors.redAccent),
                  if (data.level != SideJobLevel.ojol)
                    _buildDialogStat(
                        'Bonus',
                        '+${GameBalance.trophiesPerUpgrade} Trophies',
                        Colors.orangeAccent),
                ],
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: AppTheme.dangerButtonStyle,
                  child: const Text('CANCEL'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await gameManager.unlockSideJob(data.level);
                  },
                  style: AppTheme.primaryButtonStyle,
                  child: const Text('UNLOCK'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogStat(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  void _showHUDSnackbar(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              color == Colors.redAccent
                  ? Icons.error_outline
                  : Icons.info_outline,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message.toUpperCase(),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withOpacity(0.3)),
        ),
      ),
    );
  }

  IconData _getJobIcon(SideJobLevel level) {
    switch (level) {
      case SideJobLevel.ojol:
        return Icons.motorcycle;
      case SideJobLevel.jualanOnline:
        return Icons.storefront;
      case SideJobLevel.investasi:
        return Icons.trending_up;
      default:
        return Icons.work;
    }
  }
}
