import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/models/team_match_state.dart';
import 'package:guess_up/screens/game_screen.dart';
import 'package:guess_up/screens/home_screen.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/widgets/bouncy_game_button.dart';

/// 5-Page Arcade Onboarding & Game Tutorial Slider
class OnboardingScreen extends StatefulWidget {
  final bool isRevisiting;
  final bool isFirstAppLaunch;
  final List<Deck>? selectedDecks;
  final int? gameTime;
  final TeamMatchState? teamMatchState;

  const OnboardingScreen({
    super.key,
    this.isRevisiting = false,
    this.isFirstAppLaunch = false,
    this.selectedDecks,
    this.gameTime,
    this.teamMatchState,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final GameStorageService _storageService = GameStorageService();
  final GameAudioEngine _audioEngine = GameAudioEngine();

  late PageController _pageController;
  int _currentPage = 0;
  bool _hasPrecachedImages = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _setPortraitOnly();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasPrecachedImages) {
      _hasPrecachedImages = true;
      _precacheOnboardingImages();
    }
  }

  void _precacheOnboardingImages() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final folder = isDark ? 'dark' : 'light';
    for (int i = 1; i <= 5; i++) {
      precacheImage(
        AssetImage('assets/images/onboaring/$folder/$i.webp'),
        context,
      );
    }
  }

  void _setPortraitOnly() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleStartGame() async {
    _audioEngine.mediumImpact();
    await _storageService.setDontShowHowToPlay(true);
    await _storageService.setOnboardingSeen(true);

    if (!mounted) return;

    if (widget.isFirstAppLaunch) {
      Navigator.of(
        context,
      ).pushReplacement(CupertinoPageRoute(builder: (_) => const HomeScreen()));
      return;
    }

    if (widget.selectedDecks != null && widget.selectedDecks!.isNotEmpty) {
      final time = widget.gameTime ?? _storageService.gameDuration;
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute(
          builder:
              (_) => GameScreen(
                time: time,
                selectedDecks: widget.selectedDecks!,
                teamMatchState: widget.teamMatchState,
              ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  List<_OnboardingPageData> _getPages(bool isDark) {
    return [
      _OnboardingPageData(
        stepNumber: 1,
        badgeText: "PICK YOUR VIBE",
        title: "CHOOSE YOUR FAVORITE DECK",
        description:
            "Bollywood, Cricket, Food, and more—pick any fun deck or create your own! Play 1 vs All or start a Team battle.",
      ),
      _OnboardingPageData(
        stepNumber: 2,
        badgeText: "HOW TO HOLD",
        title: "KEEP PHONE ON YOUR FOREHEAD",
        description:
            "Hold your phone sideways (horizontally) on your forehead with the screen facing everyone else—no peeking!",
      ),
      _OnboardingPageData(
        stepNumber: 3,
        badgeText: "FULL MASTI",
        title: "FRIENDS ACT & SHOUT HINTS",
        description:
            "Your gang acts, dances, or gives clues without saying the word on screen. Guess fast before the timer ends!",
      ),
      _OnboardingPageData(
        stepNumber: 4,
        badgeText: "EASY CONTROLS",
        title: "TILT TO SCORE OR PASS",
        description:
            "Tilt down when you guess right, tilt up to pass. Want to tap instead? You can switch between Tilt and Tap anytime in Settings.",
      ),
      _OnboardingPageData(
        stepNumber: 5,
        badgeText: "FLEX YOUR SCORE",
        title: "SCORE STREAKS & SHARE",
        description:
            "Hit 3+ right answers in a row for a Hot Streak! Share your scorecard straight to WhatsApp or Instagram.",
      ),
    ];
  }

  void _goToPage(int index) {
    _audioEngine.extraLightImpact();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pages = _getPages(isDark);
    final isLastPage = _currentPage == pages.length - 1;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F0C1C) : const Color(0xFF1A162B),
      body: Stack(
        children: [
          // 1. FULL-BLEED PAGEVIEW SLIDER (Image fills the entire screen)
          Positioned.fill(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                _audioEngine.extraLightImpact();
                setState(() {
                  _currentPage = index;
                });
              },
              itemCount: pages.length,
              itemBuilder: (context, index) {
                return _buildFullScreenPage(context, pages[index], isDark);
              },
            ),
          ),

          // 2. TOP STORY-STYLE SEGMENTED PROGRESS & CLOSE (when revisiting)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: List.generate(pages.length, (index) {
                        final isCompleted = index < _currentPage;
                        final isCurrent = index == _currentPage;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _goToPage(index),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 6,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                height: isCurrent ? 5 : 4,
                                decoration: BoxDecoration(
                                  color:
                                      isCurrent || isCompleted
                                          ? _accentColor
                                          : Colors.white.withAlpha(75),
                                  borderRadius: BorderRadius.circular(4),
                                  boxShadow:
                                      isCurrent
                                          ? [
                                            BoxShadow(
                                              color: _accentColor.withAlpha(
                                                180,
                                              ),
                                              blurRadius: 8,
                                            ),
                                          ]
                                          : null,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (widget.isRevisiting) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: BouncyGameButton(
                          onTap: _handleStartGame,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.black.withAlpha(110),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withAlpha(65),
                                width: 1.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // 3. BOTTOM OVERLAID TUTORIAL TEXT + NAVIGATION CONTROLS
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: false,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Animated Step Badge + Title + Description on top of image
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.08),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: _buildTextOverlay(
                          pages[_currentPage],
                          pages.length,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Interactive Navigation Row
                      Row(
                        children: [
                          if (_currentPage > 0) ...[
                            BouncyGameButton(
                              onTap: () => _goToPage(_currentPage - 1),
                              child: Container(
                                height: 50,
                                width: 54,
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(30),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withAlpha(70),
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: BouncyGameButton(
                              onTap: () {
                                if (!isLastPage) {
                                  _goToPage(_currentPage + 1);
                                } else {
                                  _handleStartGame();
                                }
                              },
                              child: Container(
                                height: 50,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors:
                                        isLastPage
                                            ? const [
                                              Color(0xFFFFEA00),
                                              Color(0xFFFF9100),
                                            ]
                                            : [
                                              _accentColor,
                                              _accentColor.withAlpha(220),
                                            ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _accentColor.withAlpha(110),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      isLastPage
                                          ? (widget.isFirstAppLaunch
                                              ? "GET STARTED"
                                              : (widget.isRevisiting
                                                  ? "GOT IT!"
                                                  : "LET'S PLAY!"))
                                          : "NEXT",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                        color: Colors.black,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      isLastPage
                                          ? Icons.play_arrow_rounded
                                          : Icons.arrow_forward_rounded,
                                      color: Colors.black,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextOverlay(_OnboardingPageData data, int totalSteps) {
    return Column(
      key: ValueKey<int>(data.stepNumber),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step Pill + Badge
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _accentColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: _accentColor.withAlpha(120),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    "STEP ${data.stepNumber}/$totalSteps  •  ${data.badgeText}",
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Headline Title
        Text(
          data.title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 0.6,
            height: 1.18,
            shadows: [
              Shadow(
                color: Colors.black87,
                blurRadius: 12,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Description (min 3-line height so text above rarely shifts, expands on scaled text)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Text(
            data.description,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withAlpha(235),
              height: 1.4,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 8,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFullScreenPage(
    BuildContext context,
    _OnboardingPageData data,
    bool isDark,
  ) {
    final folder = isDark ? 'dark' : 'light';
    final imagePath = 'assets/images/onboaring/$folder/${data.stepNumber}.webp';

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Scaled & blurred background of the same image
        Transform.scale(
          scale: 1.2,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Image.asset(imagePath, fit: BoxFit.cover),
          ),
        ),

        // 2. Sharp 3:4 image with feathered top & bottom edges (BlendMode.dstIn)
        Align(
          alignment: const Alignment(0, -0.18),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (Rect bounds) {
              return const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.12, 0.85, 1.0],
                colors: [
                  Colors.transparent, // fades out top edge
                  Colors.white, // fully opaque middle
                  Colors.white, // fully opaque middle
                  Colors.transparent, // fades out bottom edge
                ],
              ).createShader(bounds);
            },
            child: SizedBox(
              width: double.infinity,
              child: Image.asset(imagePath, fit: BoxFit.fitWidth),
            ),
          ),
        ),
      ],
    );
  }
}

const Color _accentColor = Color(0xFFFFD600);

class _OnboardingPageData {
  final int stepNumber;
  final String badgeText;
  final String title;
  final String description;

  const _OnboardingPageData({
    required this.stepNumber,
    required this.badgeText,
    required this.title,
    required this.description,
  });
}
