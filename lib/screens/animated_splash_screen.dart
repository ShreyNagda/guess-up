import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:guess_up/constants/app_info.dart';
import 'package:guess_up/screens/home_screen.dart';
import 'package:guess_up/screens/onboarding_screen.dart';
import 'package:guess_up/data/repositories/deck_repository.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/ambient_background.dart';
import 'package:guess_up/widgets/custom_page_route.dart';
import 'package:guess_up/widgets/three_dot_loader.dart';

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

  String _statusText = "INITIALIZING...";
  bool _isInitializationComplete = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    // 900ms smooth, physics-inspired entrance animation
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    // Elastic bounce overshoot for playful party vibe
    final bounceCurve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );

    // Smooth cubic curve for fade and slide
    final smoothCurve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );

    // Gentle scale entrance from 0.78 to 1.0
    _scaleAnimation = Tween<double>(begin: 0.78, end: 1.0).animate(bounceCurve);

    // Silky fade in from 0.0 to 1.0
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(smoothCurve);

    // Vertical rise by 24px
    _slideAnimation = Tween<double>(begin: 24.0, end: 0.0).animate(smoothCurve);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
      _animController.forward();
      _startLoadingSequence();
    });
  }

  Future<void> _startLoadingSequence() async {
    final startTime = DateTime.now();

    try {
      final storageService = GameStorageService();
      final deckRepository = DeckRepository();
      final audioEngine = GameAudioEngine();

      // Step 1: Let the entrance animation establish smoothly (350ms)
      await Future.delayed(const Duration(milliseconds: 350));
      _updateStatus("PREPARING DECKS...");

      // Step 2: Initialize game services & verify Hive boxes
      await Future.wait([
        storageService.init(),
        Hive.openBox<DeckHive>(HiveBoxes.decks),
        audioEngine.init(),
      ]);

      // Step 3: Run pipeline: check internet -> check hive -> use json file
      await deckRepository.loadDecks();

      // Step 3: Transition to READY status
      await Future.delayed(const Duration(milliseconds: 350));
      _updateStatus("READY!");

      // Ensure minimum display duration so the splash experience feels deliberate and polished
      final elapsed = DateTime.now().difference(startTime);
      const minDisplayDuration = Duration(milliseconds: 1800);
      if (elapsed < minDisplayDuration) {
        await Future.delayed(minDisplayDuration - elapsed);
      }

      _navigateToHome(storageService);
    } catch (e) {
      debugPrint("Initialization notice: $e");
      _updateStatus("READY!");
      await Future.delayed(const Duration(milliseconds: 400));
      _navigateToHome(GameStorageService());
    }
  }

  void _updateStatus(String status) {
    if (mounted) {
      setState(() {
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

    final scaffoldBg =
        isDark
            ? AppTheme.darkScaffoldBackground
            : AppTheme.lightScaffoldBackground;

    final ambientColor =
        isDark ? const Color(0xFFFFB700) : const Color(0xFFFF9100);

    final dotColor = isDark ? const Color(0xFFFFEA00) : const Color(0xFFD97706);

    final statusTextColor =
        isDark ? Colors.white.withAlpha(210) : const Color(0xFF374151);

    final versionTextColor =
        isDark ? Colors.white.withAlpha(80) : const Color(0xFF9CA3AF);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: AmbientBackground(
          ambientColor: ambientColor,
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
                        // Polished App Emblem
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            gradient: LinearGradient(
                              colors:
                                  isDark
                                      ? const [
                                        Color(0xFFFFEA00),
                                        Color(0xFFFF6B00),
                                      ]
                                      : const [
                                        Color(0xFFFFB700),
                                        Color(0xFFFF6D00),
                                      ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    isDark
                                        ? const Color(0xFFFF9100).withAlpha(120)
                                        : const Color(0xFFFF9100).withAlpha(80),
                                blurRadius: isDark ? 32 : 24,
                                spreadRadius: isDark ? 2 : 1,
                                offset: const Offset(0, 6),
                              ),
                              BoxShadow(
                                color:
                                    isDark
                                        ? Colors.black.withAlpha(120)
                                        : const Color(0xFF1E1938).withAlpha(35),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(3.5),
                          child: Container(
                            decoration: BoxDecoration(),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/images/bujho-icon.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ARCADE TITLE (High contrast in both Light & Dark modes)
                        ShaderMask(
                          shaderCallback:
                              (bounds) => LinearGradient(
                                colors:
                                    isDark
                                        ? const [
                                          Color(0xFFFFFFFF),
                                          Color(0xFFFFEA00),
                                          Color(0xFFFF9100),
                                        ]
                                        : const [
                                          Color(0xFF1E1938), // Charcoal Indigo
                                          Color(
                                            0xFF92400E,
                                          ), // Rich Spicy Russet
                                          Color(
                                            0xFFD97706,
                                          ), // Radiant Amber Gold
                                        ],
                                stops: const [0.0, 0.45, 1.0],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ).createShader(bounds),
                          child: Text(
                            "BUJHO",
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4.0,
                              color: Colors.white, // Masked by ShaderMask
                              height: 1.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Refined Dual-script Subtitle
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "बुझो",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color:
                                    isDark
                                        ? const Color(0xFFFFD600)
                                        : const Color(0xFFB45309),
                                letterSpacing: 1.5,
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    isDark
                                        ? Colors.white38
                                        : const Color(0xFF9CA3AF),
                              ),
                            ),
                            Text(
                              "DESI PARTY CHARADES",
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.8,
                                color:
                                    isDark
                                        ? Colors.white70
                                        : const Color(0xFF4B5563),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // Animated Three-Dot Pulsing Loader with dynamic status label
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Three-Dot Loader pulses continuously without resetting
                        ThreeDotLoader(embedded: true, color: dotColor),
                        const SizedBox(height: 18),

                        // AnimatedSwitcher smoothly cross-fades the status label text only
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.0, 0.25),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            _statusText.toUpperCase(),
                            key: ValueKey<String>(_statusText),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.2,
                              color: statusTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Version Caption
                        Text(
                          "v${AppInfo.displayVersion}",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                            color: versionTextColor,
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
      ),
    );
  }
}
