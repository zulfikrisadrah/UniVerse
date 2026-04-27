import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'game_manager.dart';
import 'auth_screen.dart';
import 'database_service.dart';
import '../game/screens/home/game_dashboard.dart';
import '../game/widgets/brand_logo_text.dart';

class SplashScreen extends StatefulWidget {
  final String? loadingText;
  final Widget? nextScreen;
  final Duration duration;

  const SplashScreen({
    super.key,
    this.loadingText,
    this.nextScreen,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await Future.delayed(widget.duration);
    
    if (!mounted) return;

    if (widget.nextScreen != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => widget.nextScreen!),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    String? uid = user?.uid;

    if (uid == null) {
      uid = DatabaseService.instance.getLastLoggedInUid();
      debugPrint('SplashScreen: Firebase user is null. Found local session UID: $uid');
    }

    if (uid != null) {
      await GameManager.instance.initializeWithPlayer(uid);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const GameDashboard()),
        );
      }
    } else {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/app_logo.png',
                width: 256,
                height: 256,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 20),
              const BrandLogoText(fontSize: 30, letterSpacing: 6),
              const SizedBox(height: 20),
              const SizedBox(
                width: 150,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white10,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                  minHeight: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
