import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../mission/daily_mission_screen.dart';
import 'home_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../profile/profile_screen.dart';
import '../../../theme/app_theme.dart';
import 'dart:async';

class GameDashboard extends StatefulWidget {
  const GameDashboard({super.key});

  @override
  State<GameDashboard> createState() => _GameDashboardState();
}

class _GameDashboardState extends State<GameDashboard> {
  int _selectedIndex = 1;

  final List<Widget> _screens = const [
    DailyMissionScreen(),
    HomeTab(),
    LeaderboardScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, _) {
        if (gameManager.currentPlayer == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOut,
            child: _screens[_selectedIndex],
          ),

          // BOTTOM NAV
          bottomNavigationBar: Container(
            height: 80,
            padding: EdgeInsets.only(
              top: 8,
              bottom: MediaQuery.of(context).viewPadding.bottom.clamp(0, 20),
            ),
            decoration: AppTheme.glassCardDeep.copyWith(
              color: const Color(0xFF1E293B).withOpacity(0.9),
              borderRadius: BorderRadius.zero,
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: Icons.assignment_outlined,
                      activeIcon: Icons.assignment_rounded,
                      isSelected: _selectedIndex == 0,
                      onTap: () => _changeTab(0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      isSelected: _selectedIndex == 1,
                      onTap: () => _changeTab(1),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.leaderboard_outlined,
                      activeIcon: Icons.leaderboard_rounded,
                      isSelected: _selectedIndex == 2,
                      onTap: () => _changeTab(2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.account_circle_outlined,
                      activeIcon: Icons.account_circle_rounded,
                      isSelected: _selectedIndex == 3,
                      onTap: () => _changeTab(3),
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

  void _changeTab(int index) {
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
  }
}

// NAV ITEM
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color activeColor = Colors.blueAccent.shade100;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: activeColor.withOpacity(0.1),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: AnimatedScale(
                scale: isSelected ? 1.15 : 1.0,
                duration: const Duration(milliseconds: 300),
                child: Icon(
                  isSelected ? activeIcon : icon,
                  size: 28,
                  color: isSelected ? activeColor : Colors.white24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
