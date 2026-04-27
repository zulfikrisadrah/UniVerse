import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../services/database_service.dart';
import '../../../services/splash_screen.dart';
import '../../../services/auth_screen.dart';
import '../../../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final player = gameManager.currentPlayer;
        if (player == null) return const Scaffold(body: Center(child: CircularProgressIndicator(color: Colors.blueAccent)));

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            centerTitle: true,
            title: const Text(
              'STUDENT PROFILE',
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
                top: -100,
                right: -100,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: AppTheme.ambientDecoration(Colors.blueAccent),
                ),
              ),
              
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20, 
                  MediaQuery.of(context).padding.top + kToolbarHeight + 16, 
                  20, 
                  20
                ),
                child: Column(
                  children: [
                    _buildStudentCard(context, player, gameManager),
                    const SizedBox(height: 32),
                    
                    _buildStatsGrid(player),
                    const SizedBox(height: 32),

                    _buildActionButton(
                      context, 
                      'SIGN OUT SYSTEM', 
                      Icons.logout, 
                      Colors.redAccent, 
                      () => _showLogoutDialog(context)
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }



  Widget _buildStudentCard(BuildContext context, dynamic player, GameManager gameManager) {
    return Container(
      width: double.infinity,
      decoration: AppTheme.glassCardDeep,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: Icon(Icons.school, size: 150, color: Colors.white.withOpacity(0.03)),
            ),
            
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'STUDENT PROPERTY',
                        style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      Icon(Icons.nfc, color: Colors.blueAccent.withOpacity(0.5), size: 18),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  Row(
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 80, 
                            height: 80,
                            decoration: AppTheme.circleIconDecoration(Colors.blueAccent),
                            child: const Icon(Icons.person, size: 40, color: Colors.white),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: AppTheme.tagDecoration(Colors.amberAccent),
                              child: Text(
                                'SEM ${player.semesterNumber}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  player.username,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _showChangeUsernameDialog(context, gameManager, player.username),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.edit, color: Colors.white38, size: 14),
                                  splashRadius: 16,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: AppTheme.softTagDecoration(Colors.black),
                              child: Text(
                                player.email,
                                style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(dynamic player) {
    return Column(
      children: [
        Row(
          children: [
            _buildStatCard(
              'MONEY', 
              'Rp ${(player.money / 1000).toStringAsFixed(0)}K', 
              Icons.account_balance_wallet_rounded, 
              Colors.greenAccent
            ),
            const SizedBox(width: 16),
            _buildStatCard(
              'TROPHIES', 
              '${player.trophies}', 
              Icons.emoji_events_rounded, 
              Colors.amberAccent
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildStatCard(
              'GPA SCORE', 
              '${player.ipkKumulatif.toStringAsFixed(2)}/4.00', 
              Icons.auto_graph_rounded, 
              Colors.blueAccent
            ),
            const SizedBox(width: 16),
            _buildStatCard(
              'TOTAL SKS', 
              '${player.totalSks}', 
              Icons.menu_book_rounded, 
              Colors.orangeAccent
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: AppTheme.glassCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: AppTheme.circleIconDecoration(color, hasBorder: false).copyWith(
                    color: color.withOpacity(0.15),
                  ),
                  child: Icon(icon, color: color, size: 14),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 0.5),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildActionButton(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: AppTheme.softTagDecoration(color).copyWith(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangeUsernameDialog(BuildContext context, GameManager gameManager, String currentUsername) {
    final controller = TextEditingController(text: currentUsername);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('CHANGE USERNAME'),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: AppTheme.tagDecoration(Colors.orangeAccent),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.payments_outlined, color: Colors.orangeAccent, size: 12),
                    SizedBox(width: 8),
                    Text(
                      'CHANGE FEE: Rp 50K',
                      style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: controller,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'New Username',
                  labelStyle: const TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1),
                  filled: true,
                  fillColor: Colors.black.withOpacity(0.2),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5),
                  ),
                  errorStyle: const TextStyle(fontSize: 10, color: Colors.redAccent),
                ),
                validator: (v) {
                  if (v?.isEmpty ?? true) return 'Username cannot be empty';
                  if (v!.contains(RegExp(r'[^\w]'))) return 'No spaces or special characters allowed';
                  if (v.length < 3) return 'Minimal 3 characters';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: AppTheme.dangerButtonStyle,
            child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final newName = controller.text.trim();
                
                if (newName == currentUsername) {
                  Navigator.pop(context);
                  return;
                }
                
                final success = await gameManager.changeUsername(newName);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          Icon(
                            success ? Icons.check_circle_outline : Icons.error_outline,
                            color: success ? Colors.greenAccent : Colors.redAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              (success ? 'USERNAME CHANGED' : 'NOT ENOUGH MONEY'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: const Color(0xFF1E293B),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: (success ? Colors.greenAccent : Colors.redAccent).withOpacity(0.3),
                        ),
                      ),
                    ),
                  );
                }
              }
            },
            style: AppTheme.primaryButtonStyle,
            child: const Text('CONFIRM'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('LOG OUT'),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Divider(color: Colors.white12, height: 1),
            SizedBox(height: 12),
            const Text('Are you sure you want to sign out?'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: AppTheme.dangerButtonStyle,
            child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => const SplashScreen(
                    loadingText: 'Logging out...',
                    duration: Duration(seconds: 2),
                    nextScreen: AuthScreen(),
                  ),
                ),
                (route) => false,
              );

              await GameManager.instance.cleanup();
              await DatabaseService.instance.clearLastLoggedInUid();
              await FirebaseAuth.instance.signOut();
            },
            style: AppTheme.primaryButtonStyle,
            child: const Text('SIGN OUT'),
          ),
        ],
      ),
    );
  }
}
