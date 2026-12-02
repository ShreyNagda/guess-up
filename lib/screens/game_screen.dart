import 'dart:async';
import 'package:confetti/confetti.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/constants/game_constants.dart';
import 'package:guess_up/data/cooldown/cooldown_store.dart';
import 'package:guess_up/data/game/session_word_tracker.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/models/team_match_state.dart';
import 'package:guess_up/screens/result_screen.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/deck_randomizer.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/game_pause_overlay.dart';
import 'package:guess_up/widgets/game_top_bar.dart';
import 'package:guess_up/widgets/three_dot_loader.dart';
import 'package:guess_up/widgets/tilt_detector.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:timer_controller/timer_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class GameScreen extends StatefulWidget {
  final int time;
  final List<Deck> selectedDecks;
  final TeamMatchState? teamMatchState;

  const GameScreen({
    super.key,
    required this.time,
    required this.selectedDecks,
    this.teamMatchState,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  static const MethodChannel _nativeWakelockChannel = MethodChannel(
    'com.shreynagda.guess_up/native_wakelock',
  );

  Future<void> _enableScreenLock() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
    try {
      await _nativeWakelockChannel.invokeMethod('enable');
    } catch (_) {}
  }

  Future<void> _disableScreenLock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    try {
      await _nativeWakelockChannel.invokeMethod('disable');
    } catch (_) {}
  }

  // --- Game State ---
  late bool _isTapControl;
  late bool _isInvertedControls;
  bool isGamePaused = false;
  bool isGameFinished = false;
  bool isPlacedOnForehead = false;
  bool isCountdownRunning = false;
  bool hasStartTimerEnded = false;
  bool canDetectTilt = true;
  bool isLoadingWords = true;
  bool _isOrientationLoading = true;
  int getReadyCountdown = 3;
  int score = 0;
  int currentIndex = 0;
  int _currentStreak = 0;
  int _consecutivePasses = 0;
  List<String> wordsList = [];
  Map<String, String> scoreMap = {};

  // --- Feedback Overlay State ---
  String? _feedbackMessage;
  Color? _feedbackColor;
  IconData? _feedbackIcon;

  // --- Services & Controllers ---
  final SessionWordTracker _sessionWordTracker = SessionWordTracker();
  final CooldownStore _cooldownStore = CooldownStore();
  StreamSubscription<AccelerometerEvent>? _subscription;
  late TimerController gameTimerController;
  late ConfettiController _streakConfettiController;
  Timer? countdownTimer;
  double lastZ = 0;
  int? _lastSecondBeeped;
  bool _isStartingCountdown = false;

  // --- Start Gameplay Hint Overlay (3s fade) ---
  bool _showStartHint = false;
  double _startHintOpacity = 0.0;
  Timer? _startHintTimer;

  void _triggerStartHint() {
    _startHintTimer?.cancel();
    setState(() {
      _showStartHint = true;
      _startHintOpacity = 1.0;
    });
    _startHintTimer = Timer(const Duration(milliseconds: 3000), () {
      if (mounted) {
        setState(() {
          _startHintOpacity = 0.0;
        });
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            setState(() {
              _showStartHint = false;
            });
          }
        });
      }
    });
  }

  void _dismissStartHintImmediately() {
    if (_showStartHint) {
      _startHintTimer?.cancel();
      setState(() {
        _startHintOpacity = 0.0;
        _showStartHint = false;
      });
    }
  }

  // --- Auto-Orientation Alignment ---
  DeviceOrientation? _currentOrientation;
  DeviceOrientation? _candidateOrientation;
  DateTime? _candidateOrientationStartTime;

  @override
  void initState() {
    super.initState();
    _isTapControl = GameStorageService().isTapControl;
    _isInvertedControls = GameStorageService().isInvertedControls;
    WidgetsBinding.instance.addObserver(this);
    _enableScreenLock();
    gameTimerController = TimerController.seconds(widget.time);
    _streakConfettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
    _startAccelerometerListener();
    _fetchInitialWords();
    _initOrientationFlow();
    GameAudioEngine().setGameActive(true);
  }

  void _startAccelerometerListener() {
    _subscription?.cancel();
    _subscription = accelerometerEventStream().listen(_handleAccelerometer);
  }

  void _stopAccelerometerListener() {
    _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _initOrientationFlow() async {
    _setLandscapeOrientation();
    setState(() {
      _isOrientationLoading = true;
    });

    // Give the OS just enough time to perform the rotation animation
    // while the loader is on screen.
    await Future.delayed(const Duration(milliseconds: 600));

    if (mounted) {
      setState(() {
        _isOrientationLoading = false;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enableScreenLock();
      GameAudioEngine().resumeBgm();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      GameAudioEngine().pauseBgm();
      if (gameTimerController.value.status == TimerStatus.running) {
        gameTimerController.pause();
        if (mounted) {
          setState(() {
            isGamePaused = true;
          });
        }
      }
    }
  }

  void _setLandscapeOrientation() {
    _enableScreenLock();
    if (_currentOrientation != null) {
      SystemChrome.setPreferredOrientations([_currentOrientation!]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _setPortraitOrientation() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _currentOrientation = null;
    _candidateOrientation = null;
    _candidateOrientationStartTime = null;
  }

  Future<void> _fetchInitialWords() async {
    List<String> shuffled = await DeckRandomizer.getShuffledWordsAsync(
      widget.selectedDecks,
      sessionTracker: _sessionWordTracker,
      cooldownStore: _cooldownStore,
    );
    if (shuffled.isEmpty && widget.selectedDecks.isNotEmpty) {
      shuffled = DeckRandomizer.getShuffledWords(widget.selectedDecks);
    }
    if (mounted) {
      setState(() {
        wordsList = shuffled;
        isLoadingWords = false;
      });
    }
  }

  void _checkAutoOrientation(AccelerometerEvent event) {
    if (isGameFinished || !mounted) return;

    final double x = event.x;
    final double y = event.y;
    final double z = event.z;

    // Detect landscape orientation based on gravity along X-axis:
    // 1. |x| > |y|: Device is held in landscape rather than portrait
    // 2. |x| > 3.0 m/s^2: Sufficient gravitational tilt along the short axis
    // 3. |z| < 8.5 m/s^2: Exclude when laying flat on a surface
    if (x.abs() > 3.0 && x.abs() > y.abs() && z.abs() < 8.5) {
      final targetOrientation =
          x > 0
              ? DeviceOrientation.landscapeLeft
              : DeviceOrientation.landscapeRight;

      if (_currentOrientation == null) {
        // Immediate alignment on first detection so user never sees inverted content
        _currentOrientation = targetOrientation;
        _candidateOrientation = null;
        _candidateOrientationStartTime = null;
        SystemChrome.setPreferredOrientations([targetOrientation]);
      } else if (targetOrientation != _currentOrientation) {
        if (_candidateOrientation != targetOrientation) {
          _candidateOrientation = targetOrientation;
          _candidateOrientationStartTime = DateTime.now();
        } else if (_candidateOrientationStartTime != null &&
            DateTime.now().difference(_candidateOrientationStartTime!) >=
                const Duration(milliseconds: 250)) {
          _currentOrientation = targetOrientation;
          _candidateOrientation = null;
          _candidateOrientationStartTime = null;
          SystemChrome.setPreferredOrientations([targetOrientation]);
        }
      } else {
        _candidateOrientation = null;
        _candidateOrientationStartTime = null;
      }
    }
  }

  void _handleAccelerometer(AccelerometerEvent event) {
    _checkAutoOrientation(event);

    lastZ = event.z;
    if (isGamePaused ||
        isGameFinished ||
        gameTimerController.value.status == TimerStatus.running) {
      return;
    }
    final isFlat = lastZ.abs() < GameConstants.tiltFlatThreshold;
    if (isFlat &&
        !isPlacedOnForehead &&
        !isCountdownRunning &&
        !_isStartingCountdown) {
      if (mounted) {
        setState(() {
          isPlacedOnForehead = true;
          isCountdownRunning = true;
          getReadyCountdown = GameConstants.preGameCountdownSeconds;
        });
        _startGetReadyCountdown();
      }
    }
  }

  void _triggerStartCountdown() {
    if (isGamePaused ||
        isGameFinished ||
        isCountdownRunning ||
        _isStartingCountdown ||
        isPlacedOnForehead) {
      return;
    }
    if (mounted) {
      setState(() {
        isPlacedOnForehead = true;
        isCountdownRunning = true;
        getReadyCountdown = GameConstants.preGameCountdownSeconds;
      });
      _startGetReadyCountdown();
    }
  }

  void _startGetReadyCountdown() {
    GameAudioEngine().pauseBgm();
    // Keep accelerometer listener active throughout countdown & game so auto-orientation continues
    if (_isStartingCountdown) return;
    _isStartingCountdown = true;
    GameAudioEngine().playStartBeep();
    GameAudioEngine().lightImpact();

    countdownTimer?.cancel();
    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (getReadyCountdown > 1) {
        setState(() {
          getReadyCountdown--;
        });
        GameAudioEngine().lightImpact();
      } else {
        timer.cancel();
        _isStartingCountdown = false;
        _lastSecondBeeped = null;
        setState(() {
          canDetectTilt = false;
          isCountdownRunning = false;
          hasStartTimerEnded = true;
        });
        _triggerStartHint();
        GameAudioEngine().heavyImpact();
        gameTimerController.start();
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted) {
            setState(() {
              canDetectTilt = true;
            });
          }
        });
      }
    });
  }

  Future<void> _resetTiltDetection() async {
    setState(() {
      canDetectTilt = false;
    });
    await Future.delayed(const Duration(milliseconds: 600));
    await Future.delayed(GameConstants.tiltCooldownDuration);
    if (mounted) {
      setState(() {
        canDetectTilt = true;
      });
    }
  }

  void handleGamePauseToggle() {
    if (isGameFinished || !isPlacedOnForehead || isCountdownRunning) return;
    HapticFeedback.mediumImpact();
    if (isGamePaused) {
      setState(() {
        isGamePaused = false;
      });
      GameAudioEngine().setGameActive(true);
      gameTimerController.start();
    } else {
      gameTimerController.pause();
      setState(() {
        isGamePaused = true;
      });
      GameAudioEngine().setGameActive(false);
    }
  }

  Future<void> _finishOrExitGame({bool endRoundToResults = true}) async {
    if (isGameFinished) return;
    isGameFinished = true;
    gameTimerController.pause();
    GameAudioEngine().setGameActive(false);

    // Capture the last active word on screen when time expired or round ended
    if (currentIndex < wordsList.length &&
        !scoreMap.containsKey(wordsList[currentIndex])) {
      scoreMap[wordsList[currentIndex]] = "Unanswered";
      _sessionWordTracker.add(wordsList[currentIndex]);
    }

    // Step 41: On game end, append session words to cooldown, trim capacity, persist.
    final playedWords = _sessionWordTracker.snapshot();
    for (final deck in widget.selectedDecks) {
      await _cooldownStore.appendSessionWords(deck.id, playedWords);
    }

    if (mounted) {
      setState(() {
        isGamePaused = false;
        _isOrientationLoading = true;
      });
    }

    _setPortraitOrientation();
    // Wait for the rotation to physically finish before moving to the result screen
    await Future.delayed(const Duration(milliseconds: 400));

    if (!mounted) return;

    if (endRoundToResults) {
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute(
          builder:
              (_) => ResultScreen(
                score: score,
                time: widget.time,
                scoreMap: scoreMap,
                selectedDecks: widget.selectedDecks,
                teamMatchState: widget.teamMatchState,
              ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleExitGamePressed() async {
    final bool wasRunning =
        gameTimerController.value.status == TimerStatus.running;
    if (wasRunning) {
      gameTimerController.pause();
    }
    GameAudioEngine().lightImpact();

    final bool? shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text("End Round?"),
            content: const Text(
              "Are you sure you want to end this round early? Your current scorecard results will be displayed.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text("Cancel", maxLines: 1),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    "END ROUND",
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
    if (!mounted) return;
    if (shouldExit == true) {
      if (isGamePaused) {
        setState(() {
          isGamePaused = false;
        });
      }
      _finishOrExitGame(endRoundToResults: true);
    } else {
      if (wasRunning && !isGamePaused) {
        gameTimerController.start();
      }
    }
  }

  Future<void> _processAnswer(String status) async {
    _dismissStartHintImmediately();
    if (currentIndex >= wordsList.length || isGameFinished || !mounted) return;
    final currentWord = wordsList[currentIndex];
    scoreMap[currentWord] = status;
    _sessionWordTracker.add(currentWord);

    int pointsDelta = 0;
    String feedback = "";
    final isCorrect = status == "Correct";

    if (isCorrect) {
      _currentStreak++;
      _consecutivePasses = 0;
      pointsDelta = GameConstants.pointsForCorrect;

      if (_currentStreak % 5 == 0 && _currentStreak > 0) {
        pointsDelta = GameConstants.pointsForStreak5;
        _streakConfettiController.play();
        GameAudioEngine().playStreakSfx();
        feedback = "🔥 5 STREAK! +5s BONUS! 🔥";
        try {
          final currentRem = gameTimerController.value.remaining;
          gameTimerController.dispose();
          gameTimerController = TimerController.seconds(currentRem + 5);
          gameTimerController.start();
        } catch (_) {}
      } else if (_currentStreak >= GameConstants.streakThresholdHot) {
        pointsDelta = GameConstants.pointsForStreak3;
        GameAudioEngine().playStreakSfx();
        feedback = "HOT STREAK! +${GameConstants.pointsForStreak3}";
      } else {
        GameAudioEngine().mediumImpact();
        GameAudioEngine().playCorrectSfx();
        feedback = "CORRECT! +${GameConstants.pointsForCorrect}";
      }
    } else {
      _currentStreak = 0;
      _consecutivePasses++;
      GameAudioEngine().heavyImpact();
      GameAudioEngine().playPassSfx();

      if (_consecutivePasses >= GameConstants.consecutivePassesForPenalty) {
        _consecutivePasses = 0;
        pointsDelta = -GameConstants.penaltyForPassLimit;
        feedback =
            "${GameConstants.consecutivePassesForPenalty} PASSES! -${GameConstants.penaltyForPassLimit}";
      } else {
        feedback = "PASS";
      }
    }

    // Unified single setState for feedback & score update
    if (mounted) {
      setState(() {
        score = (score + pointsDelta).clamp(0, 9999);
        _feedbackMessage = feedback;
        _feedbackColor =
            isCorrect ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);
        _feedbackIcon =
            isCorrect
                ? CupertinoIcons.check_mark_circled_solid
                : CupertinoIcons.xmark_circle_fill;
      });
    }

    // Solid curtain is active — hold next word reveal for feedback duration
    await Future.delayed(GameConstants.feedbackDisplayDuration);

    if (mounted) {
      setState(() {
        currentIndex++;
        _feedbackMessage = null; // Uncover curtain after word changes
      });
    }
    if (currentIndex >= wordsList.length - 3) {
      _fetchMoreWords();
    }
    if (mounted) await _resetTiltDetection();
  }

  Future<void> _fetchMoreWords() async {
    final newWords = await DeckRandomizer.getShuffledWordsAsync(
      widget.selectedDecks,
      sessionTracker: _sessionWordTracker,
      cooldownStore: _cooldownStore,
    );
    final existing = wordsList.toSet();
    final uniqueNew = newWords.where((w) => !existing.contains(w)).toList();
    if (uniqueNew.isNotEmpty && mounted) {
      setState(() {
        wordsList.addAll(uniqueNew);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disableScreenLock();
    _stopAccelerometerListener();
    _streakConfettiController.dispose();
    _startHintTimer?.cancel();
    countdownTimer?.cancel();
    gameTimerController.dispose();
    GameAudioEngine().setGameActive(false);
    _setPortraitOrientation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isOrientationLoading) {
      return const ThreeDotLoader(label: 'Loading Results...');
    }

    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        _handleExitGamePressed();
      },
      child: TimerControllerListener(
        controller: gameTimerController,
        listener: (context, value) {
          final rem = value.remaining;
          if (rem <= 3 &&
              rem > 0 &&
              isPlacedOnForehead &&
              !isGameFinished &&
              !isCountdownRunning) {
            if (_lastSecondBeeped != rem) {
              _lastSecondBeeped = rem;
              GameAudioEngine().lightImpact();
            }
          }
          if (rem == 0 && !isGameFinished) {
            if (!mounted) return;
            GameAudioEngine().playEndBeep();
            GameAudioEngine().heavyImpact();
            _finishOrExitGame(endRoundToResults: true);
          }
        },
        child: TimerControllerBuilder(
          controller: gameTimerController,
          builder: (context, value, child) {
            final timerProgress =
                (widget.time > 0) ? value.remaining / widget.time : 0.0;
            final isTeamMode = widget.teamMatchState?.isTeamMode == true;
            final teamColor =
                widget.teamMatchState?.currentTeamColor ?? AppTheme.teamAColor;

            final isDark = Theme.of(context).brightness == Brightness.dark;
            final bgColor =
                isDark
                    ? const Color(0xFF0F0F14)
                    : AppTheme.lightScaffoldBackground;

            return Scaffold(
              backgroundColor: bgColor,
              body: Container(
                decoration:
                    isTeamMode
                        ? BoxDecoration(
                          border: Border.all(color: teamColor, width: 5),
                          boxShadow: [
                            BoxShadow(
                              color: teamColor.withAlpha(120),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        )
                        : null,
                child: Stack(
                  children: [
                    // 1. Main Game Content
                    RepaintBoundary(
                      child: Center(child: _buildMainContent(theme)),
                    ),

                    if (_isTapControl &&
                        !isGamePaused &&
                        !isGameFinished &&
                        isPlacedOnForehead &&
                        !isCountdownRunning)
                      Positioned.fill(
                        child: Row(
                          children: [
                            // Left Side (Pass by default, Correct if inverted)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () {
                                  if (canDetectTilt) {
                                    _processAnswer(
                                      _isInvertedControls ? "Correct" : "Pass",
                                    );
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color:
                                        _isTapControl
                                            ? (_isInvertedControls
                                                    ? Colors.green
                                                    : Colors.red)
                                                .withAlpha(24)
                                            : Colors.transparent,
                                    border:
                                        _isTapControl
                                            ? Border(
                                              right: BorderSide(
                                                color: Colors.white.withAlpha(
                                                  15,
                                                ),
                                                width: 1,
                                              ),
                                            )
                                            : null,
                                  ),
                                  child:
                                      _isTapControl
                                          ? Align(
                                            alignment: Alignment.bottomLeft,
                                            child: Padding(
                                              padding: const EdgeInsets.only(
                                                left: 20.0,
                                                bottom: 20.0,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withAlpha(
                                                    120,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: (_isInvertedControls
                                                            ? Colors.greenAccent
                                                            : Colors.redAccent)
                                                        .withAlpha(140),
                                                  ),
                                                ),
                                                child: Text(
                                                  _isInvertedControls
                                                      ? "👈 TAP LEFT FOR CORRECT"
                                                      : "👈 TAP LEFT TO PASS",
                                                  style: TextStyle(
                                                    color:
                                                        _isInvertedControls
                                                            ? Colors.greenAccent
                                                            : Colors.redAccent,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 11,
                                                    letterSpacing: 1.0,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                          : null,
                                ),
                              ),
                            ),
                            // Right Side (Correct by default, Pass if inverted)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () {
                                  if (canDetectTilt) {
                                    _processAnswer(
                                      _isInvertedControls ? "Pass" : "Correct",
                                    );
                                  }
                                },
                                child: Container(
                                  color:
                                      _isTapControl
                                          ? (_isInvertedControls
                                                  ? Colors.red
                                                  : Colors.green)
                                              .withAlpha(24)
                                          : Colors.transparent,
                                  child:
                                      _isTapControl
                                          ? Align(
                                            alignment: Alignment.bottomRight,
                                            child: Padding(
                                              padding: const EdgeInsets.only(
                                                right: 20.0,
                                                bottom: 20.0,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withAlpha(
                                                    120,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: (_isInvertedControls
                                                            ? Colors.redAccent
                                                            : Colors
                                                                .greenAccent)
                                                        .withAlpha(140),
                                                  ),
                                                ),
                                                child: Text(
                                                  _isInvertedControls
                                                      ? "TAP RIGHT TO PASS 👉"
                                                      : "TAP RIGHT FOR CORRECT 👉",
                                                  style: TextStyle(
                                                    color:
                                                        _isInvertedControls
                                                            ? Colors.redAccent
                                                            : Colors
                                                                .greenAccent,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 11,
                                                    letterSpacing: 1.0,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                          : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 3. Top Bar (Hidden until start timer has ended)
                    if (hasStartTimerEnded)
                      Positioned(
                        top: 10,
                        left: 20,
                        right: 20,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: GameTopBar(
                            score: score,
                            timerProgress: timerProgress,
                            remainingTime: value.remaining,
                            isGamePaused: isGamePaused,
                            onPauseToggle: handleGamePauseToggle,
                            teamMatchState: widget.teamMatchState,
                          ),
                        ),
                      ),

                    // 3.5 Subtle Start Gameplay Hint Overlay (Fades out after 3 seconds)
                    if (hasStartTimerEnded && _showStartHint)
                      Positioned(
                        top: 72,
                        left: 20,
                        right: 20,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: _startHintOpacity,
                            duration: const Duration(milliseconds: 500),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(210),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.amberAccent.withAlpha(190),
                                    width: 1.5,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black38,
                                      blurRadius: 8,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _isTapControl ? "👆" : "📱",
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _isTapControl
                                            ? (_isInvertedControls
                                                ? "Tap Left: Correct • Tap Right: Pass"
                                                : "Tap Right: Correct • Tap Left: Pass")
                                            : (_isInvertedControls
                                                ? "Tilt Up: Correct  • Tilt Down: Pass"
                                                : "Tilt Down: Correct  •  Tilt Up: Pass"),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Exit button before start timer has ended
                    if (!hasStartTimerEnded && !isCountdownRunning)
                      Positioned(
                        top: 16,
                        left: 20,
                        child: SafeArea(
                          child: IconButton(
                            icon: Icon(
                              CupertinoIcons.chevron_back,
                              color:
                                  isDark
                                      ? Colors.white
                                      : const Color(0xFF0F0C1C),
                              size: 22,
                            ),
                            onPressed: _handleExitGamePressed,
                          ),
                        ),
                      ),

                    // 4. Pause Overlay
                    if (isGamePaused)
                      GamePauseOverlay(
                        onResumePressed: handleGamePauseToggle,
                        onExitPressed: _handleExitGamePressed,
                        score: score,
                      ),

                    // 5. Feedback Overlay (Correct / Pass / Streak Hype)
                    if (_feedbackMessage != null) _buildFeedbackOverlay(),

                    // 6. Confetti Burst for Combo 5 Streaks
                    Align(
                      alignment: Alignment.topCenter,
                      child: ConfettiWidget(
                        confettiController: _streakConfettiController,
                        blastDirectionality: BlastDirectionality.explosive,
                        shouldLoop: false,
                        numberOfParticles: 25,
                        gravity: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFeedbackOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color:
              _feedbackColor ?? Colors.green.shade800, // 100% Solid background
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _feedbackIcon ?? CupertinoIcons.check_mark_circled_solid,
                  color: Colors.white,
                  size: 80,
                ),
                const SizedBox(height: 16),
                Text(
                  _feedbackMessage ?? "",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 2,
                    shadows: [
                      Shadow(
                        color: Colors.black45,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    if (isLoadingWords) {
      return const CircularProgressIndicator();
    }

    final teamState = widget.teamMatchState;
    final isTeamMode = teamState?.isTeamMode == true;
    final teamColor = teamState?.currentTeamColor ?? AppTheme.teamAColor;

    // --- State 1: Place Phone on Forehead Pre-game Screen ---
    if (!isPlacedOnForehead) {
      final isFlat = lastZ.abs() < 2.5;

      return Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isTeamMode) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(160),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: teamColor.withAlpha(180),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.group, color: teamColor, size: 22),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            "${teamState!.currentTeamName.toUpperCase()} PLAYS  •  ROUND ${teamState.currentRound}/${teamState.maxRounds}",
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: Colors.white,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Phone Forehead Graphic & Main Instruction
                Container(
                  constraints: const BoxConstraints(maxWidth: 640),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color:
                          isTeamMode
                              ? teamColor.withAlpha(180)
                              : (isDark
                                  ? Colors.amber.withAlpha(180)
                                  : Colors.amber.shade700),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isTeamMode ? teamColor : Colors.amber)
                            .withAlpha(40),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.device_phone_portrait,
                        size: 48,
                        color: isTeamMode ? Colors.white : Colors.amber,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "PLACE PHONE ON FOREHEAD",
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color:
                              isTeamMode
                                  ? (isDark
                                      ? Colors.white
                                      : const Color(0xFF0F0C1C))
                                  : (isDark
                                      ? Colors.amber
                                      : const Color(0xFFD97700)),
                          letterSpacing: 1.5,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isTapControl
                            ? "Screen facing your friends! Tap the screen to score or pass."
                            : "Screen facing your friends! Countdown starts automatically when held flat.",
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color:
                              isDark ? Colors.white70 : const Color(0xFF5A6072),
                          height: 1.3,
                        ),
                        softWrap: true,
                      ),
                      const SizedBox(height: 16),

                      // Two Prompts based on Control Mode (Tilt or Tap, Normal or Inverted)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // 1. Correct Action Prompt
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withAlpha(isDark ? 45 : 25),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.greenAccent.withAlpha(
                                    isDark ? 180 : 140,
                                  ),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _isTapControl
                                          ? (_isInvertedControls
                                              ? CupertinoIcons.chevron_left
                                              : CupertinoIcons.chevron_right)
                                          : (_isInvertedControls
                                              ? CupertinoIcons.chevron_up
                                              : CupertinoIcons.chevron_down),
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "CORRECT (+1)",
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color:
                                                isDark
                                                    ? Colors.greenAccent
                                                    : Colors.green.shade800,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        Text(
                                          _isTapControl
                                              ? (_isInvertedControls
                                                  ? "👈 Tap Left side"
                                                  : "👉 Tap Right side")
                                              : (_isInvertedControls
                                                  ? "👆 Tilt Up"
                                                  : "👇 Tilt Down"),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color:
                                                isDark
                                                    ? Colors.white
                                                    : const Color(0xFF0F0C1C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // 2. Pass Action Prompt
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withAlpha(isDark ? 45 : 25),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.redAccent.withAlpha(
                                    isDark ? 180 : 140,
                                  ),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Colors.redAccent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _isTapControl
                                          ? (_isInvertedControls
                                              ? Icons.arrow_forward_rounded
                                              : Icons.arrow_back_rounded)
                                          : (_isInvertedControls
                                              ? Icons.arrow_downward_rounded
                                              : Icons.arrow_upward_rounded),
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "PASS (SKIP)",
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color:
                                                isDark
                                                    ? Colors.redAccent
                                                    : Colors.red.shade800,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        Text(
                                          _isTapControl
                                              ? (_isInvertedControls
                                                  ? "👉 Tap Right side"
                                                  : "👈 Tap Left side")
                                              : (_isInvertedControls
                                                  ? "👇 Tilt Down"
                                                  : "👆 Tilt Up"),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color:
                                                isDark
                                                    ? Colors.white
                                                    : const Color(0xFF0F0C1C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Start Ready Indicator / Manual Tap to Start Action
                      GestureDetector(
                        onTap: _triggerStartCountdown,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: (isFlat
                                    ? Colors.amber
                                    : (isTeamMode
                                        ? teamColor
                                        : (isDark
                                            ? Colors.amber
                                            : Colors.amber.shade700)))
                                .withAlpha(isFlat ? 60 : 35),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: (isFlat
                                      ? Colors.amberAccent
                                      : (isTeamMode
                                          ? teamColor
                                          : (isDark
                                              ? Colors.amberAccent
                                              : Colors.amber.shade700)))
                                  .withAlpha(isFlat ? 220 : 140),
                              width: isFlat ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isFlat
                                    ? Icons.check_circle_rounded
                                    : (_isTapControl
                                        ? Icons.touch_app_rounded
                                        : Icons.play_arrow_rounded),
                                size: 16,
                                color:
                                    isFlat
                                        ? Colors.amberAccent
                                        : (isTeamMode
                                            ? teamColor
                                            : (isDark
                                                ? Colors.amberAccent
                                                : Colors.amber.shade800)),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  isFlat
                                      ? "HELD FLAT • STARTING..."
                                      : (_isTapControl
                                          ? "TAP ANYWHERE TO START NOW"
                                          : "HOLD FLAT ON FOREHEAD OR TAP TO START"),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color:
                                        isFlat
                                            ? Colors.amberAccent
                                            : (isTeamMode
                                                ? teamColor
                                                : (isDark
                                                    ? Colors.amberAccent
                                                    : Colors.amber.shade800)),
                                    letterSpacing: 0.8,
                                  ),
                                ),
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
          ),
        ),
      );
    }

    // --- State 2: 3-2-1 Countdown Screen ---
    if (isCountdownRunning) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isTeamMode) ...[
                Text(
                  "${teamState!.currentTeamName.toUpperCase()} GET READY!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: teamColor,
                    letterSpacing: 2,
                    shadows: [
                      Shadow(color: Colors.black.withAlpha(180), blurRadius: 8),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  getReadyCountdown.toString(),
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: 150,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber,
                  ),
                ),
              ),
              Text(
                "GET READY TO GUESS!",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  fontSize: 16,
                  color: isDark ? Colors.white70 : const Color(0xFF332F4C),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (wordsList.isEmpty || currentIndex >= wordsList.length) {
      return const CircularProgressIndicator();
    }

    final currentWord = wordsList[currentIndex];
    final isTimerRunning =
        gameTimerController.value.status == TimerStatus.running;

    // --- State 3: Active Gameplay Word Screen with Animated Word Flip ---
    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      child: TiltDetector(
        isActive:
            !_isTapControl &&
            canDetectTilt &&
            !isGamePaused &&
            !isCountdownRunning &&
            !isGameFinished &&
            isPlacedOnForehead &&
            isTimerRunning,
        onTiltDown: () => _processAnswer("Correct"),
        onTiltUp: () => _processAnswer("Pass"),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 720, maxHeight: 280),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: FittedBox(
                  key: ValueKey<String>(currentWord),
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    currentWord,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 84,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0F0C1C),
                      height: 1.15,
                      letterSpacing: 0.5,
                      shadows: [
                        Shadow(
                          color: isDark ? Colors.black : Colors.black12,
                          blurRadius: isDark ? 16 : 4,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
