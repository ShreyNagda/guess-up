import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:guess_up/constants/app_info.dart';
import 'package:guess_up/screens/home_screen.dart';
import 'package:guess_up/screens/onboarding_screen.dart';
import 'package:guess_up/services/category_service.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/ambient_background.dart';
import 'package:guess_up/widgets/custom_page_route.dart';

class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({super.key});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  double _loadingProgress = 0.0;
  String _statusText = "INITIALIZING...";
  bool _isInitializationComplete = false;

  @override
  void initState() {
    super.initState();
    _setTransparentStatusBar();

    // Smooth, cinematic 900ms controller with physics-inspired easing
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    final smoothCurve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );

    // Buttery smooth scale: gentle entrance from 0.88 to 1.0
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(smoothCurve);

    // Silky fade in from 0.0 to 1.0
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(smoothCurve);

    // Elegant vertical rise by 24px
    _slideAnimation = Tween<double>(begin: 24.0, end: 0.0).animate(smoothCurve);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
      _animController.forward();
      _startLoadingSequence();
    });
  }

  void _setTransparentStatusBar() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
      ),
    );
  }

  Future<void> _startLoadingSequence() async {
    _updateProgress(0.2, "INITIALIZING...");

    try {
      await Firebase.initializeApp();
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        sslEnabled: true,
      );

      final storageService = GameStorageService();
      await storageService.init();

      _updateProgress(0.5, "LOADING AUDIO & STORAGE...");

      final audioEngine = GameAudioEngine();
      await audioEngine.init();

      _updateProgress(0.75, "SYNCING CATEGORIES...");

      final categoryService = CategoryService();
      await categoryService.getAllCategories();

      _updateProgress(1.0, "READY!");
      await Future.delayed(const Duration(milliseconds: 250));

      _navigateToHome(storageService);
    } catch (e) {
      debugPrint("Initialization warning: $e");
      _updateProgress(1.0, "READY!");
      await Future.delayed(const Duration(milliseconds: 200));
      _navigateToHome(GameStorageService());
    }
  }

  void _updateProgress(double progress, String status) {
    if (mounted) {
      setState(() {
        _loadingProgress = progress;
        _statusText = status;
      });
    }
  }

  void _navigateToHome(GameStorageService storageService) {
    if (!mounted || _isInitializationComplete) return;
    _isInitializationComplete = true;

    if (!storageService.hasSeenOnboarding) {
      Navigator.of(context).pushReplacement(
        CustomPageRoute(
          builder: (_) => const OnboardingScreen(isFirstAppLaunch: true),
        ),
      );
    } else {
      Navigator.of(
        context,
      ).pushReplacement(CustomPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0E0C1C) : const Color(0xFF130E26),
      body: AmbientBackground(
        ambientColor: const Color(0xFFFFB700),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),

              // Smooth, Cinematic Logo & Title Emblem
              FadeTransition(
                opacity: _fadeAnimation,
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _slideAnimation.value),
                      child: Transform.scale(
                        scale: _scaleAnimation.value,
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Polished App Emblem with Layered Amber-Orange Glow
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFEA00), Color(0xFFFF6B00)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF9100).withAlpha(115),
                              blurRadius: 32,
                              spreadRadius: 2,
                              offset: const Offset(0, 6),
                            ),
                            BoxShadow(
                              color: Colors.black.withAlpha(120),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(3),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(23),
                            color: const Color(0xFF130E26),
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Image.asset(
                            'assets/images/bujho-splash-icon.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Golden Arcade Title
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0xFFFFFFFF),
                            Color(0xFFFFEA00),
                            Color(0xFFFF8A00),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ).createShader(bounds),
                        child: const Text(
                          "BUJHO",
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 46,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4.0,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Refined Dual-script Subtitle
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            "बुझो",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFD600),
                              letterSpacing: 1.5,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            width: 3.5,
                            height: 3.5,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white38,
                            ),
                          ),
                          const Text(
                            "DESI PARTY CHARADES",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.8,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(flex: 3),

              // Minimalist, Sleek Capsule Progress Bar
              FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 52),
                  child: Column(
                    children: [
                      // 6px Glowing Progress Track
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(20),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: _loadingProgress),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) {
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    width: constraints.maxWidth *
                                        value.clamp(0.0, 1.0),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFFFEA00),
                                          Color(0xFFFF6B00),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFFFF9100,
                                          ).withAlpha(150),
                                          blurRadius: 8,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Status Text
                      Text(
                        _statusText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withAlpha(140),
                          letterSpacing: 1.8,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Version Caption
                      Text(
                        "v${AppInfo.displayVersion}",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          color: Colors.white.withAlpha(60),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
