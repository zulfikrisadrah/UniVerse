import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'services/database_service.dart';
import 'services/game_manager.dart';
import 'services/splash_screen.dart';
import 'theme/app_theme.dart';
import 'dart:async';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await DatabaseService.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: GameManager.instance,
      child: MaterialApp(
        title: 'UniVerse',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        builder: (context, child) {
          return ConnectivityOverlay(child: child!);
        },
        home: const SplashScreen(),
      ),
    );
  }
}

class ConnectivityOverlay extends StatefulWidget {
  final Widget child;
  const ConnectivityOverlay({super.key, required this.child});

  @override
  State<ConnectivityOverlay> createState() => _ConnectivityOverlayState();
}

class _ConnectivityOverlayState extends State<ConnectivityOverlay> {
  StreamSubscription<bool>? _connectionSubscription;
  bool _showBanner = false;
  bool _isOnlineEvent = true;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final gm = Provider.of<GameManager>(context, listen: false);
      if (gm.isOffline) {
        setState(() {
          _showBanner = true;
          _isOnlineEvent = false;
        });
        _bannerTimer = Timer(const Duration(seconds: 10), () {
          if (mounted) setState(() => _showBanner = false);
        });
      }
      _connectionSubscription = gm.connectionStream.listen((isOnline) {
        if (mounted) _handleConnectionChange(isOnline);
      });
    });
  }

  void _handleConnectionChange(bool isOnline) {
    _bannerTimer?.cancel();
    setState(() {
      _showBanner = true;
      _isOnlineEvent = isOnline;
    });
    
    final duration = isOnline ? const Duration(seconds: 5) : const Duration(seconds: 10);
    _bannerTimer = Timer(duration, () {
      if (mounted) setState(() => _showBanner = false);
    });
  }

  @override
  void dispose() {
    _connectionSubscription?.cancel();
    _bannerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showBanner)
          Positioned(
            bottom: 100,
            left: 20,
            right: 20,
            child: Material(
              color: Colors.transparent,
              child: AnimatedOpacity(
                opacity: _showBanner ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: AppTheme.glassCard.copyWith(
                    color: const Color(0xFF1E293B).withOpacity(0.9),
                    border: Border.all(
                      color: (_isOnlineEvent ? Colors.greenAccent : Colors.redAccent).withOpacity(0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isOnlineEvent ? Icons.wifi_rounded : Icons.wifi_off_rounded, 
                        color: _isOnlineEvent ? Colors.greenAccent : Colors.redAccent, 
                        size: 18
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          (_isOnlineEvent ? 'CONNECTION RESTORED - SYNCING DATA' : 'YOU ARE CURRENTLY OFFLINE').toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white, 
                            fontSize: 10, 
                            fontWeight: FontWeight.w900, 
                            letterSpacing: 1.2,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
