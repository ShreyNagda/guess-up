import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/models/team_match_state.dart';
import 'package:guess_up/screens/game_screen.dart';
import 'package:guess_up/screens/home_screen.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/widgets/ambient_background.dart';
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
        AssetImage('assets/images/onboaring/$folder/$i.png'),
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
        badgeText: "DECK & GAME MODES",
        title: "CHOOSE YOUR FAVORITE DECK",
        description:
            "Select from dozens of hilarious party decks or build your own custom deck! Play Solo or launch intense Team Battles.",
      ),
      _OnboardingPageData(
        stepNumber: 2,
        badgeText: "GAME MECHANICS",
        title: "PLACE PHONE ON FOREHEAD",
        description:
            "Hold your phone vertically against your forehead with the screen facing your friends so they can see the word!",
      ),
      _OnboardingPageData(
        stepNumber: 3,
        badgeText: "FRIENDS CLUES",
        title: "FRIENDS SHOUT & ACT CLUES",
        description:
            "Your friends act out, mime, dance, or shout clues without saying the hidden word before the timer runs out!",
      ),
      _OnboardingPageData(
        stepNumber: 4,
        badgeText: "TILT & TAP CONTROLS",
        title: "CHOOSE TILT OR TAP TO PLAY",
        description:
            "Play with Motion or Touch! Change the control mode and tilt sensitivity in Settings.",
      ),
      _OnboardingPageData(
        stepNumber: 5,
        badgeText: "SHARE SCORECARD",
        title: "SCORE STREAKS & SHARE RESULTS",
        description:
            "Rack up 3+ correct answers for Hot Streaks! Share your scorecard directly from the game.",
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pages = _getPages(isDark);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: AmbientBackground(
        ambientColor: _accentColor,
        child: SafeArea(
          child: Column(
            children: [
              // 1. TOP BAR CONTROL HEADER
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (widget.isRevisiting)
                      BouncyGameButton(
                        onTap: _handleStartGame,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isDark
                                    ? Colors.white.withAlpha(20)
                                    : Colors.black.withAlpha(15),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color:
                                  isDark
                                      ? Colors.white.withAlpha(40)
                                      : Colors.black26,
                            ),
                          ),
                          child: Text(
                            "SKIP",
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: isDark ? Colors.white70 : Colors.black87,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _accentColor.withAlpha(isDark ? 50 : 35),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _accentColor.withAlpha(180),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          "STEP ${_currentPage + 1} OF ${pages.length}",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                            color: isDark ? Colors.white : Colors.black,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),

                    // SKIP BUTTON
                    if (!widget.isRevisiting)
                      BouncyGameButton(
                        onTap: _handleStartGame,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isDark
                                    ? Colors.white.withAlpha(20)
                                    : Colors.black.withAlpha(15),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color:
                                  isDark
                                      ? Colors.white.withAlpha(40)
                                      : Colors.black26,
                            ),
                          ),
                          child: Text(
                            "SKIP",
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: isDark ? Colors.white70 : Colors.black87,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // 2. PAGEVIEW SLIDER CONTENT
              Expanded(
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
                    return _buildOnboardingPageCard(
                      context,
                      pages[index],
                      isDark,
                    );
                  },
                ),
              ),

              // 3. BOTTOM NAVIGATION BAR (DOTS & BUTTONS)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // PREV BUTTON
                    SizedBox(
                      width: 80,
                      child:
                          _currentPage > 0
                              ? BouncyGameButton(
                                onTap: () {
                                  _pageController.previousPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOutCubic,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        isDark
                                            ? const Color(0xFF1E1938)
                                            : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color:
                                          isDark
                                              ? Colors.white24
                                              : Colors.black12,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      "BACK",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                        color:
                                            isDark
                                                ? Colors.white
                                                : Colors.black,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              : const SizedBox.shrink(),
                    ),

                    // PAGE INDICATOR DOTS
                    Row(
                      children: List.generate(pages.length, (dotIndex) {
                        final isSelected = dotIndex == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 9,
                          width: isSelected ? 24 : 9,
                          decoration: BoxDecoration(
                            color:
                                isSelected
                                    ? _accentColor
                                    : (isDark
                                        ? Colors.white.withAlpha(50)
                                        : Colors.black.withAlpha(40)),
                            borderRadius: BorderRadius.circular(5),
                            boxShadow:
                                isSelected
                                    ? [
                                      BoxShadow(
                                        color: _accentColor.withAlpha(160),
                                        blurRadius: 8,
                                      ),
                                    ]
                                    : null,
                          ),
                        );
                      }),
                    ),

                    // NEXT / START GAME BUTTON
                    SizedBox(
                      width: 110,
                      child: BouncyGameButton(
                        onTap: () {
                          if (_currentPage < pages.length - 1) {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                            );
                          } else {
                            _handleStartGame();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors:
                                  _currentPage == pages.length - 1
                                      ? [
                                        const Color(0xFFFFEA00),
                                        const Color(0xFFFF9100),
                                      ]
                                      : [
                                        _accentColor,
                                        _accentColor.withAlpha(200),
                                      ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: _accentColor.withAlpha(120),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _currentPage == pages.length - 1
                                    ? (widget.isFirstAppLaunch
                                        ? "GET STARTED"
                                        : (widget.isRevisiting
                                            ? "GOT IT!"
                                            : "LET'S PLAY!"))
                                    : "NEXT",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  color: Colors.black,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOnboardingPageCard(
    BuildContext context,
    _OnboardingPageData data,
    bool isDark,
  ) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Badge Pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _accentColor.withAlpha(isDark ? 55 : 35),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _accentColor.withAlpha(200),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _accentColor.withAlpha(90),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Text(
                  data.badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF1E1938),
                    letterSpacing: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Hero Graphic / Illustration
              _buildHeroIllustration(context, data, isDark),

              const SizedBox(height: 24),

              // Headline Title
              Text(
                data.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF0F0C1C),
                  letterSpacing: 1.0,
                  height: 1.25,
                  shadows: [
                    Shadow(
                      color: isDark ? Colors.black54 : Colors.black12,
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Description
              Text(
                data.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : const Color(0xFF332F4C),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroIllustration(
    BuildContext context,
    _OnboardingPageData data,
    bool isDark,
  ) {
    // if (data.customGraphic != null) {
    //   return data.customGraphic!;
    // }

    final screenHeight = MediaQuery.sizeOf(context).height;
    final illustrationHeight = (screenHeight * 0.28).clamp(180.0, 260.0);
    final folder = isDark ? 'dark' : 'light';
    final imagePath = 'assets/images/onboaring/$folder/${data.stepNumber}.webp';

    return Container(
      height: illustrationHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              isDark ? Colors.white.withAlpha(45) : Colors.black.withAlpha(25),
          width: 2.0,
        ),
        boxShadow: [
          // 3D bottom bevel shadow
          BoxShadow(
            color: isDark ? const Color(0xFF0C091A) : Colors.black26,
            offset: const Offset(0, 8),
            blurRadius: 0,
          ),
          // Ambient theme glow
          BoxShadow(
            color: _accentColor.withAlpha(isDark ? 60 : 40),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.asset(
          imagePath,
          fit: BoxFit.contain,
          cacheWidth: 800,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: _accentColor.withAlpha(isDark ? 45 : 35),
                shape: BoxShape.circle,
                border: Border.all(color: _accentColor, width: 3.0),
              ),
              child: Center(
                child: Text("🎴", style: const TextStyle(fontSize: 60)),
              ),
            );
          },
        ),
      ),
    );
  }
}

const Color _accentColor = Color(0xFFFFEA00);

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
