import 'package:flutter/material.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../models/player_model.dart';
import '../sidejob/sidejob_screen.dart';
import '../canteen/canteen_screen.dart';
import '../arcade/arcade_hub.dart';
import '../academic/academic_screen.dart';
import '../../widgets/brand_logo_text.dart';
import '../../../theme/app_theme.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Timer? _uiUpdateTimer;

  @override
  void initState() {
    super.initState();
    _uiUpdateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _uiUpdateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final player = gameManager.currentPlayer;
        if (player == null) {
          return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
        }

        return Scaffold(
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
                child: Icon(Icons.blur_on, size: 200, color: Colors.white.withOpacity(0.02)),
              ),

              // MAIN LAYOUT
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SafeArea(
                    bottom: false,
                    child: _buildTopBar(player),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildProfileHUD(player, gameManager),
                  ),
                  const SizedBox(height: 32),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 0),
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Row(
                              children: [
                                Icon(Icons.terminal, size: 14, color: Colors.white38),
                                SizedBox(width: 8),
                                  Text(
                                    'MAIN MENU',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white38,
                                      letterSpacing: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          _buildMenuGrid(context, player),
                        ],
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

  // PROFILE HUD
  Widget _buildProfileHUD(PlayerModel player, GameManager gameManager) {
    final double energyPercent = (player.energy / 100).clamp(0.0, 1.0);
    final Color energyColor = player.energy < 30
        ? Colors.redAccent
        : player.energy < 70
            ? Colors.orangeAccent
            : Colors.greenAccent;

    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.glassCardDeep,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: AppTheme.circleIconDecoration(Colors.blueAccent),
                    child: const Icon(Icons.account_circle, color: Colors.blueAccent, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.username,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: Colors.white,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buildHUDTag('SEMESTER ${player.semesterNumber}', Colors.orangeAccent),
                            _buildHUDTag('GPA ${player.ipkKumulatif.toStringAsFixed(2)}', Colors.blueAccent),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (details) {
                          _showBuffBalloonTooltip(
                            _HUDStatusData(
                              icon: Icons.battery_charging_full,
                              label: 'ENERGY REGEN',
                              description: 'Restores 1% every 3 minutes while you are offline.',
                              color: Colors.blueAccent,
                            ),
                            details.globalPosition.dx,
                            top: details.globalPosition.dy + 10,
                          );
                        },
                        child: Row(
                          children: [
                            const Text(
                              'ENERGY',
                              style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.info_outline, size: 12, color: Colors.blueAccent.withOpacity(0.4)),
                          ],
                        ),
                      ),
                          Text(
                            '${player.energy.toInt()}%',
                            style: TextStyle(color: energyColor, fontSize: 12, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          Container(
                            height: 6,
                            decoration: AppTheme.progressBarBack,
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            height: 6,
                            width: constraints.maxWidth * energyPercent,
                            decoration: AppTheme.progressBarFore(energyColor),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        if (player.isWorking || player.isRewardBonusActive)
          Positioned(
            top: 12,
            right: 12,
            child: _buildFloatingStatusBar(player),
          ),
      ],
    );
  }

  // TOP BAR
  Widget _buildTopBar(PlayerModel player) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.security, color: Colors.blueAccent, size: 20),
              SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandLogoText(fontSize: 12, letterSpacing: 2),
                ],
              ),
            ],
          ),
          Row(
            children: [
              _buildTopStat(
                icon: Icons.emoji_events,
                value: '${player.trophies}',
                color: Colors.amberAccent,
              ),
              const SizedBox(width: 16),
              _buildTopStat(
                icon: Icons.account_balance_wallet,
                value: player.formattedMoney,
                color: Colors.greenAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopStat({
    required IconData icon,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: AppTheme.tagDecoration(color),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // FLOATING STATUS
  Widget _buildFloatingStatusBar(PlayerModel player) {
    final List<_HUDStatusData> statuses = [];

    if (player.isWorking) {
      statuses.add(
        _HUDStatusData(
          icon: Icons.work,
          label: 'WORKING',
          description: player.currentSideJobData.name.toUpperCase(),
          balloonOnlyText: 'Income: Rp ${player.currentSideJobData.incomePerMinute.toInt()}/min',
          color: Colors.greenAccent,
        ),
      );
    }


    if (player.isRewardBonusActive) {
      final int secs = player.rewardRemainingSeconds;
      final String timeText = secs >= 60 ? '${(secs / 60).floor()}m' : '${secs}s';

      statuses.add(
        _HUDStatusData(
          icon: Icons.trending_up,
          label: 'REWARD BUFF',
          description: '20% Bonus Money from Arcade',
          valueText: timeText,
          color: Colors.orangeAccent,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: statuses
          .map((s) => Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GestureDetector(
              onTapDown: (details) => _showBuffTooltip(player, s, details.globalPosition.dx),
              child: _HUDStatusChip(s),
            ),
          ))
          .toList(),
    );
  }

  void _showBuffTooltip(PlayerModel player, _HUDStatusData status, double tapX, {double top = 140}) {
    _showBuffBalloonTooltip(status, tapX, top: top);
  }

  void _showBuffBalloonTooltip(_HUDStatusData status, double tapX, {double top = 140}) {
    OverlayState? overlayState = Overlay.of(context);
    late OverlayEntry overlayEntry;

    final double screenWidth = MediaQuery.of(context).size.width;
    
    final bool useLeft = tapX < screenWidth / 2;
    double? left = useLeft ? 20 : null;
    double? right = useLeft ? null : 20;

    double arrowX = useLeft ? (tapX - 20) : (screenWidth - tapX - 20);

    overlayEntry = OverlayEntry(
      builder: (context) => _BalloonTooltip(
        status: status,
        left: left,
        right: right,
        arrowX: arrowX,
        top: top,
        onDismiss: () => overlayEntry.remove(),
      ),
    );

    overlayState.insert(overlayEntry);
    
    Future.delayed(const Duration(seconds: 3), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  // HUD TAG
  Widget _buildHUDTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: AppTheme.tagDecoration(color),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // MENU GRID
  Widget _buildMenuGrid(BuildContext context, PlayerModel player) {
    final List<_MenuItem> menuItems = [
      _MenuItem(
        icon: Icons.school,
        label: 'ACADEMIC',
        color: Colors.blueAccent,
        description: 'Courses & Exams',
        onTap: () {
          if (player.isWorking) {
             _showHUDError(context, 'Cannot access while working!');
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AcademicScreen()),
          );
        },
      ),
      _MenuItem(
        icon: Icons.sports_esports,
        label: 'ARCADE',
        color: Colors.pinkAccent,
        description: 'Mini Games',
        onTap: () {
          if (player.isWorking) {
            _showHUDError(context, 'Cannot access while working!');
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ArcadeHub()),
          );
        },
      ),
      _MenuItem(
        icon: Icons.work_outline,
        label: 'SIDE JOBS',
        color: Colors.indigoAccent,
        description: 'Earn Money',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SideJobScreen()),
          );
        },
      ),
      _MenuItem(
        icon: Icons.restaurant_menu,
        label: 'CANTEEN',
        color: Colors.greenAccent,
        description: 'Restore Energy',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CanteenScreen()),
          );
        },
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      itemCount: menuItems.length,
      itemBuilder: (_, i) => _buildMenuCard(context, menuItems[i]),
    );
  }

  Widget _buildMenuCard(BuildContext context, _MenuItem item) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        decoration: AppTheme.glassCard,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: AppTheme.circleIconDecoration(item.color),
                child: Icon(item.icon, color: item.color, size: 32),
              ),
              const SizedBox(height: 12),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.description,
                style: const TextStyle(fontSize: 10, color: Colors.white38, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHUDError(BuildContext context, String message) {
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
}

// HUD STATUS CHIP
class _HUDStatusChip extends StatelessWidget {
  final _HUDStatusData data;
  const _HUDStatusChip(this.data);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      width: 42,
      height: 42,
      decoration: AppTheme.circleIconDecoration(data.color, hasBorder: true).copyWith(
        color: const Color(0xFF1E293B),
        border: Border.all(color: data.color.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(color: data.color.withOpacity(0.2), blurRadius: 8),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Icon(data.icon, color: data.color, size: 18),
          if (data.valueText != null)
            Positioned(
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: AppTheme.tagDecoration(data.color).copyWith(
                  color: data.color,
                  border: Border.all(color: const Color(0xFF0F172A), width: 1),
                ),
                  child: Text(
                    data.valueText!,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
              ),
            ),
        ],
      ),
    );
  }
}

// MODELS
class _MenuItem {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final VoidCallback onTap;

  _MenuItem({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.onTap,
  });
}

class _HUDStatusData {
  final IconData icon;
  final String label;
  final String description;
  final String? valueText;
  final String? balloonOnlyText;
  final Color color;

  _HUDStatusData({
    required this.icon,
    required this.label,
    required this.description,
    this.valueText,
    this.balloonOnlyText,
    required this.color,
  });
}

// BALLOON TOOLTIP
class _BalloonTooltip extends StatefulWidget {
  final _HUDStatusData status;
  final double arrowX;
  final double? left;
  final double? right;
  final double top;
  final VoidCallback onDismiss;

  const _BalloonTooltip({
    required this.status,
    required this.arrowX,
    this.left,
    this.right,
    required this.top,
    required this.onDismiss,
  });

  @override
  State<_BalloonTooltip> createState() => _BalloonTooltipState();
}

class _BalloonTooltipState extends State<_BalloonTooltip> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _opacityAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          GestureDetector(
            onTap: widget.onDismiss,
            child: Container(color: Colors.transparent),
          ),
          Positioned(
            top: widget.top, 
            left: widget.left,
            right: widget.right,
            child: FadeTransition(
              opacity: _opacityAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                alignment: widget.left != null ? Alignment.topLeft : Alignment.topRight,
                child: Column(
                  crossAxisAlignment: widget.left != null ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                  children: [
                    Container(
                      margin: widget.left != null 
                          ? EdgeInsets.only(left: (widget.arrowX - 6).clamp(12.0, 200.0))
                          : EdgeInsets.only(right: (widget.arrowX - 6).clamp(12.0, 200.0)),
                      child: CustomPaint(
                        size: const Size(12, 8),
                        painter: _TrianglePainter(color: const Color(0xFF1E293B)),
                      ),
                    ),
                    Container(
                      width: 220,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: AppTheme.glassCardDeep.copyWith(
                        color: const Color(0xFF1E293B),
                        border: Border.all(color: widget.status.color.withOpacity(0.3), width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(widget.status.icon, color: widget.status.color, size: 14),
                              const SizedBox(width: 8),
                              Text(
                                widget.status.label,
                                style: TextStyle(
                                  color: widget.status.color,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.status.description,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          if (widget.status.valueText != null || widget.status.balloonOnlyText != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              widget.status.balloonOnlyText ?? 
                              'Time left: ${widget.status.valueText}',
                              style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ],
                      ),
                    ),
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

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(0, size.height);
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
