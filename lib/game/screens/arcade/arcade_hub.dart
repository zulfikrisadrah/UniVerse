import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../theme/app_theme.dart';
import '../../../services/trivia_service.dart';
import '../../../models/game_constants.dart';
import '../../../theme/app_theme.dart';
import 'trivia_game_screen.dart';
import 'trivia_settings_screen.dart';

class ArcadeHub extends StatelessWidget {
  const ArcadeHub({super.key});

  @override
  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final player = gameManager.currentPlayer;

        if (player == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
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
              'ARCADE CENTER',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                fontSize: 16,
              ),
            ),
          ),
          body: Stack(
            children: [
              Positioned(
                top: -100,
                right: -100,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: AppTheme.ambientDecoration(Colors.blueAccent),
                ),
              ),
              Positioned(
                bottom: 100,
                left: -50,
                child: Icon(Icons.blur_on,
                    size: 200, color: Colors.white.withOpacity(0.02)),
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
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 80),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              decoration: AppTheme.glassCardDeep,
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'GAME INFORMATION',
                                    style: TextStyle(
                                      color: Colors.blueAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  _buildHUDInfoRow(Icons.bolt, 'Game Cost',
                                      '10 ENERGY', Colors.redAccent),
                                  const SizedBox(height: 12),
                                  _buildHUDInfoRow(
                                      Icons.timer,
                                      'Time Limit',
                                      '30 SECONDS / QUESTION',
                                      Colors.orangeAccent),
                                  const SizedBox(height: 12),
                                  _buildHUDInfoRow(
                                      Icons.euro_symbol,
                                      'Rewards / Correct Answer',
                                      'RP 5K & 3 TROPHIES',
                                      Colors.greenAccent),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: const [
                                    Icon(Icons.terminal,
                                        size: 14, color: Colors.white38),
                                    SizedBox(width: 8),
                                    Text(
                                      'SELECT CATEGORY',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white38,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: const Icon(Icons.settings,
                                      size: 18, color: Colors.white38),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const TriviaSettingsScreen()),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 1.1,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: TriviaCategory.values
                                  .where((c) => player.enabledTriviaCategories
                                      .contains(c.slug))
                                  .length,
                              itemBuilder: (context, index) {
                                final filtered = TriviaCategory.values
                                    .where((c) => player.enabledTriviaCategories
                                        .contains(c.slug))
                                    .toList();
                                final category = filtered[index];
                                return _buildHUDCategoryCard(context, category);
                              },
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

  Widget _buildStatLine(
      String label, String value, Color color, double percent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1)),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
                height: 4,
                decoration:
                    AppTheme.progressBarBack.copyWith(color: Colors.white12)),
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              height: 4,
              width: 400 * percent,
              decoration: AppTheme.progressBarFore(color),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHUDInfoRow(
      IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: AppTheme.circleIconDecoration(color, hasBorder: false),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900)),
          ],
        ),
      ],
    );
  }

  Widget _buildHUDCategoryCard(BuildContext context, TriviaCategory category) {
    final gameManager = GameManager.instance;
    final isOffline = gameManager.isOffline;
    final isCached = TriviaService.isCategoryCached(category);
    final showOfflineBadge = isOffline && isCached;
    final isBlocked = isOffline && !isCached;

    return Container(
      decoration: AppTheme.glassCard.copyWith(
        border: Border.all(
          color: isBlocked
              ? Colors.redAccent.withOpacity(0.2)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onCategorySelected(context, category),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(category.emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(height: 12),
              Text(
                category.displayName.toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: isBlocked ? Colors.white24 : Colors.white,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              if (showOfflineBadge)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration:
                      AppTheme.tagDecoration(Colors.greenAccent).copyWith(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'READY OFFLINE',
                    style: TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 7,
                        fontWeight: FontWeight.w900),
                  ),
                )
              else if (isBlocked)
                const Text(
                  'OFFLINE (LOCKED)',
                  style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 7,
                      fontWeight: FontWeight.w900),
                )
              else
                const Text(
                  '> Play Now',
                  style: TextStyle(
                      color: Colors.blueAccent,
                      fontSize: 8,
                      fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _onCategorySelected(BuildContext context, TriviaCategory category) {
    final gameManager = GameManager.instance;
    final player = gameManager.currentPlayer;

    if (player == null) return;

    final isOffline = gameManager.isOffline;
    final isCached = TriviaService.isCategoryCached(category);

    if (isOffline && !isCached) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: Colors.redAccent, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'NETWORKING ERROR: CONNECTION REQUIRED TO DOWNLOAD THIS CATEGORY.',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      letterSpacing: 1),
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

    if (player.energy < GameBalance.arcadeEnergyCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.bolt, color: Colors.orangeAccent, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'NOT ENOUGH ENERGY! 10 ENERGY REQUIRED.',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      letterSpacing: 1),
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

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TriviaGameScreen(
          category: category,
        ),
      ),
    );
  }
}
