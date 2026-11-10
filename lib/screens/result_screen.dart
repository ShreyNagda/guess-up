import 'dart:io';
import 'dart:ui' as ui;
import 'package:confetti/confetti.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/models/category.dart';
import 'package:guess_up/models/team_match_state.dart';
import 'package:guess_up/screens/game_screen.dart';
import 'package:guess_up/screens/home_screen.dart';
import 'package:guess_up/screens/team_winner_screen.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/ambient_background.dart';
import 'package:guess_up/widgets/scorecard_card.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ResultScreen extends StatefulWidget {
  final int score;
  final int time;
  final Map<String, String> scoreMap;
  final List<Category>? selectedCategories;
  final TeamMatchState? teamMatchState;

  const ResultScreen({
    super.key,
    required this.score,
    required this.time,
    required this.scoreMap,
    this.selectedCategories,
    this.teamMatchState,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late ConfettiController _confettiController;
  late Map<String, String> _editableScoreMap;
  late int _currentScore;
  bool _hasRecordedTeamTurn = false;
  final GlobalKey _scorecardKey = GlobalKey();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _setPortraitOrientation();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 4),
    );

    _editableScoreMap = Map<String, String>.from(widget.scoreMap);
    _currentScore = widget.score;

    _calculateStatsAndSaveHistory();

    final isTeam = widget.teamMatchState != null;
    final shouldPlayConfetti =
        isTeam
            ? (widget.teamMatchState!.isMatchFinished)
            : (_currentScore >= 3);

    if (shouldPlayConfetti) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 250), () {
          if (mounted) {
            _confettiController.play();
          }
        });
      });
    }
  }

  void _calculateStatsAndSaveHistory() {
    final List<String> shownWords = [];

    _editableScoreMap.forEach((key, value) {
      shownWords.add(key);
    });

    if (widget.selectedCategories != null && shownWords.isNotEmpty) {
      for (final cat in widget.selectedCategories!) {
        final relevantWords =
            shownWords.where((w) => cat.words.contains(w)).toList();
        if (relevantWords.isNotEmpty) {
          final existing = GameStorageService().getWordCooldown(cat.id);
          final updated = List<String>.from(existing)..addAll(relevantWords);
          final maxCapacity = (cat.words.length * 0.65).ceil().clamp(
            1,
            cat.words.length,
          );
          if (updated.length > maxCapacity) {
            updated.removeRange(0, updated.length - maxCapacity);
          }
          GameStorageService().saveWordCooldown(cat.id, updated);
        }
      }
    }

    if (widget.teamMatchState != null && !_hasRecordedTeamTurn) {
      _hasRecordedTeamTurn = true;
      widget.teamMatchState!.recordRoundScore(_currentScore);
      widget.teamMatchState!.advanceTurn();
    }

    final teamState = widget.teamMatchState;
    final teamName =
        teamState != null ? teamState.currentTeamOnlyName : "Solo Player";
    final emoji = teamState != null ? teamState.currentTeamOnlyEmoji : "🏆";
    String tagline = "NEEDS PRACTICE 🦥";
    if (_currentScore >= 40) {
      tagline = "LEGEND STATUS 👑";
    } else if (_currentScore >= 25) {
      tagline = "PARTY STARTERS 🔥";
    } else if (_currentScore >= 15) {
      tagline = "CHARADES PROS ⚡";
    } else if (_currentScore >= 5) {
      tagline = "WARMUP MODE ☕";
    }

    GameStorageService().saveHallOfFameScore(
      score: _currentScore,
      teamName: teamName,
      emoji: emoji,
      tagline: tagline,
    );
  }

  void _toggleWordStatus(String word) {
    HapticFeedback.selectionClick();
    final currentVal = _editableScoreMap[word];
    final newVal = (currentVal == "Correct") ? "Pass" : "Correct";

    final scoreDiff = (newVal == "Correct") ? 1 : -1;

    setState(() {
      _editableScoreMap[word] = newVal;
      _currentScore = (_currentScore + scoreDiff).clamp(0, 9999);
    });

    if (widget.teamMatchState != null) {
      widget.teamMatchState!.adjustLastTeamScore(scoreDiff);
    }
  }

  Future<void> _handleShareScorecard() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    GameAudioEngine().lightImpact();

    try {
      // Wait one frame so the RepaintBoundary reflects any recent score changes
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      final boundary =
          _scorecardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        debugPrint("Share: RepaintBoundary not found");
        return;
      }

      // Capture screenshot at 3.0x resolution for native 1080x1920 Instagram Story export
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final pngBytes = byteData.buffer.asUint8List();
        final tempDir = await getTemporaryDirectory();
        final file =
            await File(
              '${tempDir.path}/bujho_scorecard_${DateTime.now().millisecondsSinceEpoch}.png',
            ).create();
        await file.writeAsBytes(pngBytes);
        final xFile = XFile(file.path);
        await SharePlus.instance.share(
          ShareParams(
            files: [xFile],
            text: '🎉 Scored $_currentScore pts in Bujho!',
          ),
        );
      }
    } catch (e) {
      debugPrint("Error sharing scorecard: $e");
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _setLandscapeOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _setPortraitOrientation() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  void dispose() {
    _confettiController.dispose();

    super.dispose();
  }

  void _handleShowWinnerScreen() {
    final teamState = widget.teamMatchState;
    if (teamState == null) return;
    _setPortraitOrientation();
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute(
        builder:
            (_) => TeamWinnerScreen(
              teamState: teamState,
              selectedCategories: widget.selectedCategories ?? [],
              time: widget.time,
              lastRoundScoreMap: _editableScoreMap,
              lastRoundScore: _currentScore,
            ),
      ),
    );
  }

  void _handleNextAction() {
    final teamState = widget.teamMatchState;

    if (teamState != null) {
      if (teamState.isMatchFinished) {
        _handleShowWinnerScreen();
      } else {
        _setLandscapeOrientation();
        Navigator.of(context).pushReplacement(
          CupertinoPageRoute(
            builder:
                (_) => GameScreen(
                  time: widget.time,
                  selectedCategories: widget.selectedCategories ?? [],
                  teamMatchState: teamState,
                ),
          ),
        );
      }
    } else {
      _setLandscapeOrientation();
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute(
          builder:
              (_) => GameScreen(
                time: widget.time,
                selectedCategories: widget.selectedCategories ?? [],
                teamMatchState: null,
              ),
        ),
      );
    }
  }

  Future<void> _handleHomePressed() async {
    final teamState = widget.teamMatchState;
    if (teamState != null && !teamState.isMatchFinished) {
      GameAudioEngine().lightImpact();
      final bool? shouldExit = await _showTeamMatchExitDialog(teamState);
      if (shouldExit == true) {
        _setPortraitOrientation();
        if (mounted) {
          Navigator.of(context).pushReplacement(
            CupertinoPageRoute(builder: (_) => const HomeScreen()),
          );
        }
      }
    } else {
      _setPortraitOrientation();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          CupertinoPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    }
  }

  Future<bool?> _showTeamMatchExitDialog(TeamMatchState teamState) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final int cyanPlayed =
        teamState.currentTeam == TeamColor.cyan
            ? teamState.currentRound - 1
            : teamState.currentRound;
    final int cyanRemaining =
        teamState.isMatchFinished
            ? 0
            : (teamState.maxRounds - cyanPlayed).clamp(0, teamState.maxRounds);

    final int magentaPlayed = teamState.currentRound - 1;
    final int magentaRemaining =
        teamState.isMatchFinished
            ? 0
            : (teamState.maxRounds - magentaPlayed).clamp(
              0,
              teamState.maxRounds,
            );

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: isDark ? AppTheme.darkSurfaceColor : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: teamState.currentTeamColor.withAlpha(100),
              width: 2,
            ),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.exclamationmark_triangle_fill,
                  color: Colors.redAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "Exit Team Match?",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Match progress will be lost if you return to the home screen.",
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white70 : Colors.black87,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                // 1. Current Team Turn Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: teamState.currentTeamColor.withAlpha(
                      isDark ? 35 : 20,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: teamState.currentTeamColor.withAlpha(120),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Icon(
                      //   CupertinoIcons.arrow_right_circle_fill,
                      //   color: teamState.currentTeamColor,
                      //   size: 22,
                      // ),
                      // const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "CURRENT TURN",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color: teamState.currentTeamColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              teamState.currentTeamName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Match Scoreboard Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? Colors.white.withAlpha(10)
                            : Colors.black.withAlpha(6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.dividerColor.withAlpha(40)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "CURRENT SCORE",
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontSize: 10,
                          color: theme.hintColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          // Team Cyan
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.teamAColor.withAlpha(25),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      teamState.currentTeam == TeamColor.cyan
                                          ? AppTheme.teamAColor
                                          : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    teamState.teamCyanDisplayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "${teamState.teamCyanScore} pts",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: AppTheme.teamAColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    teamState.isTiebreaker
                                        ? (cyanRemaining == 0
                                            ? "Turn completed"
                                            : "1 turn left")
                                        : "$cyanRemaining ${cyanRemaining == 1 ? 'round' : 'rounds'} left",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                      color: AppTheme.teamAColor.withAlpha(210),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              "VS",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                          // Team Magenta
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.teamBColor.withAlpha(25),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      teamState.currentTeam == TeamColor.magenta
                                          ? AppTheme.teamBColor
                                          : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    teamState.teamMagentaDisplayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "${teamState.teamMagentaScore} pts",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: AppTheme.teamBColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    teamState.isTiebreaker
                                        ? (magentaRemaining == 0
                                            ? "Turn completed"
                                            : "1 turn left")
                                        : "$magentaRemaining ${magentaRemaining == 1 ? 'round' : 'rounds'} left",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                      color: AppTheme.teamBColor.withAlpha(210),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3. Rounds Remaining Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? Colors.white.withAlpha(10)
                            : Colors.black.withAlpha(6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.dividerColor.withAlpha(40)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "ROUNDS REMAINING (${teamState.currentRound} of ${teamState.maxRounds})",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color:
                                    isDark
                                        ? Colors.amberAccent
                                        : Colors.amber.shade800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              teamState.isTiebreaker
                                  ? "Sudden Death Tiebreaker: ${teamState.currentTeamName}'s turn"
                                  : "${teamState.teamCyanDisplayName}: $cyanRemaining left \n${teamState.teamMagentaDisplayName}: $magentaRemaining left",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () {
                        GameAudioEngine().lightImpact();
                        Navigator.of(dialogCtx).pop(false);
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: theme.dividerColor.withAlpha(80),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          "KEEP PLAYING",
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        GameAudioEngine().mediumImpact();
                        Navigator.of(dialogCtx).pop(true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          "EXIT TO HOME",
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teamState = widget.teamMatchState;
    final isTeamMatchComplete = teamState?.isMatchFinished == true;

    final displayedWords = _editableScoreMap.entries.toList();
    final correctCount =
        _editableScoreMap.values.where((v) => v == "Correct").length;
    final passedCount =
        _editableScoreMap.values.where((v) => v == "Pass").length;
    final answeredCount = correctCount + passedCount;
    final accuracyPercent =
        answeredCount > 0 ? ((correctCount / answeredCount) * 100).round() : 0;

    final String lastPlayingTeamName =
        teamState?.lastPlayingTeam == TeamColor.cyan
            ? (teamState?.teamCyanName ?? 'Team A')
            : (teamState?.teamMagentaName ?? 'Team B');

    // String titleText = "GAME OVER";
    // if (teamState != null) {
    //   if (isTeamMatchComplete) {
    //     titleText = "MATCH COMPLETE!";
    //   } else {
    //     titleText = "${lastPlayingTeamName.toUpperCase()}'S TURN!";
    //   }
    // }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleHomePressed();
      },
      child: Scaffold(
        body: AmbientBackground(
          ambientColor: isDark ? Colors.amber : theme.colorScheme.primary,
          child: Stack(
            children: [
              // Hidden RepaintBoundary for solo scorecard export (9:16 Instagram Story format)
              // Positioned off-screen (not Offstage) so it still gets painted
              // and toImage() can capture the rendered layer.
              Positioned(
                left: -9999,
                top: -9999,
                child: Material(
                  color: Colors.transparent,
                  child: RepaintBoundary(
                    key: _scorecardKey,
                    child: ScorecardCard(
                      isTeamMode: widget.teamMatchState != null,
                      teamCyanName:
                          widget.teamMatchState?.teamCyanName ?? 'Team Cyan',
                      teamCyanEmoji:
                          widget.teamMatchState?.teamCyanEmoji ?? '⚡',
                      teamCyanScore: widget.teamMatchState?.teamCyanScore ?? 0,
                      teamMagentaName:
                          widget.teamMatchState?.teamMagentaName ??
                          'Team Magenta',
                      teamMagentaEmoji:
                          widget.teamMatchState?.teamMagentaEmoji ?? '🔥',
                      teamMagentaScore:
                          widget.teamMatchState?.teamMagentaScore ?? 0,
                      soloScore: _currentScore,
                      scoreMap: _editableScoreMap,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 12.0,
                  ),
                  child: Column(
                    children: [
                      // ==========================================
                      // 1. HERO SCORE HIGHLIGHT DISPLAY
                      // ==========================================
                      if (teamState == null) ...[
                        // --- SOLO MODE HERO SCORECARD ---
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: theme.cardColor.withAlpha(
                              isDark ? 210 : 240,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: (isDark
                                      ? Colors.amber
                                      : theme.colorScheme.primary)
                                  .withAlpha(140),
                              width: 2.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (isDark
                                        ? Colors.amber
                                        : theme.colorScheme.primary)
                                    .withAlpha(35),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Top row: title & star rating
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        CupertinoIcons.flame_fill,
                                        color: Colors.amber,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "SOLO SCORECARD",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                          letterSpacing: 1.5,
                                          color:
                                              isDark
                                                  ? Colors.amber
                                                  : theme.colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: List.generate(3, (index) {
                                      int stars =
                                          _currentScore >= 12
                                              ? 3
                                              : (_currentScore >= 6
                                                  ? 2
                                                  : (_currentScore >= 1
                                                      ? 1
                                                      : 0));
                                      final isEarned = index < stars;
                                      return TweenAnimationBuilder<double>(
                                        tween: Tween(
                                          begin: 0.0,
                                          end: isEarned ? 1.0 : 0.4,
                                        ),
                                        duration: Duration(
                                          milliseconds: 300 + (index * 150),
                                        ),
                                        curve: Curves.elasticOut,
                                        builder: (context, scale, child) {
                                          return Transform.scale(
                                            scale: scale,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 1.5,
                                                  ),
                                              child: Icon(
                                                CupertinoIcons.star_fill,
                                                size: 16,
                                                color:
                                                    isEarned
                                                        ? Colors.amber
                                                        : Colors.white24,
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    }),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // HERO HIGHLIGHT: Big solo score number!
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    "$_currentScore",
                                    style: TextStyle(
                                      fontSize: 54,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.0,
                                      color:
                                          isDark
                                              ? Colors.amber
                                              : const Color(0xFF0F0C1C),
                                      height: 1.0,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "POINTS",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2.0,
                                      color: (isDark
                                              ? Colors.amber
                                              : theme.colorScheme.primary)
                                          .withAlpha(190),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),

                              // Dynamic Rank Tagline Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: (isDark
                                          ? Colors.amber
                                          : theme.colorScheme.primary)
                                      .withAlpha(30),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: (isDark
                                            ? Colors.amber
                                            : theme.colorScheme.primary)
                                        .withAlpha(100),
                                  ),
                                ),
                                child: Text(
                                  _currentScore >= 20
                                      ? "🔥 CHARADES MASTER"
                                      : (_currentScore >= 12
                                          ? "⚡ PARTY STARTER"
                                          : (_currentScore >= 6
                                              ? "👏 SOLID GUESSER"
                                              : "☕ WARMUP MODE")),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    color:
                                        isDark
                                            ? Colors.amber
                                            : theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Quick Stat Chips: Correct, Passed, Accuracy
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withAlpha(
                                        isDark ? 35 : 25,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          CupertinoIcons.checkmark_alt,
                                          size: 12,
                                          color: Colors.greenAccent,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "$correctCount Correct",
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.greenAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withAlpha(
                                        isDark ? 35 : 25,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          CupertinoIcons.arrow_right_to_line,
                                          size: 11,
                                          color: Colors.redAccent,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "$passedCount Passed",
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.cyan.withAlpha(
                                        isDark ? 35 : 25,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "$accuracyPercent% Acc",
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.cyanAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        // --- TEAM MODE HERO: HIGHLIGHT WINNING TEAM SCORE ---
                        Builder(
                          builder: (context) {
                            final isCyanWinning =
                                teamState.teamCyanScore >
                                teamState.teamMagentaScore;
                            final isMagentaWinning =
                                teamState.teamMagentaScore >
                                teamState.teamCyanScore;
                            final isTied =
                                teamState.teamCyanScore ==
                                teamState.teamMagentaScore;

                            final String winningTeamName =
                                isCyanWinning
                                    ? teamState.teamCyanName
                                    : (isMagentaWinning
                                        ? teamState.teamMagentaName
                                        : "Both Teams");
                            final String winningTeamEmoji =
                                isCyanWinning
                                    ? teamState.teamCyanEmoji
                                    : (isMagentaWinning
                                        ? teamState.teamMagentaEmoji
                                        : "⚔️");
                            final Color winningTeamColor =
                                isCyanWinning
                                    ? AppTheme.teamAColor
                                    : (isMagentaWinning
                                        ? AppTheme.teamBColor
                                        : Colors.amber);
                            final int winningScore =
                                isCyanWinning
                                    ? teamState.teamCyanScore
                                    : (isMagentaWinning
                                        ? teamState.teamMagentaScore
                                        : teamState.teamCyanScore);

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: theme.cardColor.withAlpha(
                                  isDark ? 210 : 240,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: winningTeamColor.withAlpha(180),
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: winningTeamColor.withAlpha(50),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Winning Team Status Banner
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: winningTeamColor.withAlpha(45),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: winningTeamColor.withAlpha(160),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          isTied
                                              ? "⚔️ TIED MATCH"
                                              : (isTeamMatchComplete
                                                  ? "🏆 MATCH CHAMPION"
                                                  : "👑 CURRENT LEADER"),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 11,
                                            letterSpacing: 1.2,
                                            color: winningTeamColor,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isTied
                                              ? "DEAD HEAT!"
                                              : "$winningTeamEmoji ${winningTeamName.toUpperCase()}",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            color:
                                                isDark
                                                    ? Colors.white
                                                    : const Color(0xFF0F0C1C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),

                                  // HERO HIGHLIGHT: The Winning Team's Score!
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        "$winningScore",
                                        style: TextStyle(
                                          fontSize: 54,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -1.0,
                                          color: winningTeamColor,
                                          height: 1.0,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        isTied ? "PTS EACH" : "WINNING PTS",
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 2.0,
                                          color: winningTeamColor.withAlpha(
                                            210,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),

                                  // Turn Context Subtitle
                                  Text(
                                    "Round ${teamState.currentRound}/${teamState.maxRounds} • +$_currentScore pts by $lastPlayingTeamName this turn",
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: theme.hintColor,
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Side-by-side Standings comparison
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withAlpha(
                                        isDark ? 80 : 25,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: theme.dividerColor.withAlpha(40),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        // Cyan Team
                                        Expanded(
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              if (isCyanWinning)
                                                const Text(
                                                  "👑 ",
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              Flexible(
                                                child: Text(
                                                  "${teamState.teamCyanEmoji} ${teamState.teamCyanName}: ",
                                                  style: TextStyle(
                                                    fontWeight:
                                                        isCyanWinning
                                                            ? FontWeight.w900
                                                            : FontWeight.w700,
                                                    fontSize: 11,
                                                    color:
                                                        isCyanWinning
                                                            ? AppTheme
                                                                .teamAColor
                                                            : (isDark
                                                                ? Colors.white70
                                                                : Colors
                                                                    .black54),
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Text(
                                                "${teamState.teamCyanScore} pts",
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 13,
                                                  color: AppTheme.teamAColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 18,
                                          color: theme.dividerColor.withAlpha(
                                            80,
                                          ),
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                        ),
                                        // Magenta Team
                                        Expanded(
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              if (isMagentaWinning)
                                                const Text(
                                                  "👑 ",
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              Flexible(
                                                child: Text(
                                                  "${teamState.teamMagentaEmoji} ${teamState.teamMagentaName}: ",
                                                  style: TextStyle(
                                                    fontWeight:
                                                        isMagentaWinning
                                                            ? FontWeight.w900
                                                            : FontWeight.w700,
                                                    fontSize: 11,
                                                    color:
                                                        isMagentaWinning
                                                            ? AppTheme
                                                                .teamBColor
                                                            : (isDark
                                                                ? Colors.white70
                                                                : Colors
                                                                    .black54),
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Text(
                                                "${teamState.teamMagentaScore} pts",
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 13,
                                                  color: AppTheme.teamBColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],

                      const SizedBox(height: 12),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: theme.cardColor.withAlpha(
                              isDark ? 100 : 200,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: theme.dividerColor.withAlpha(50),
                              width: 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 4.0,
                                      bottom: 10.0,
                                    ),
                                    child: Text(
                                      "SCORECARD BREAKDOWN (${displayedWords.length})",
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.6,
                                            fontSize: 11,
                                            color: theme.hintColor,
                                          ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: 4.0,
                                      bottom: 10.0,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.arrow_2_circlepath,
                                          size: 11,
                                          color: (isDark
                                                  ? Colors.amber
                                                  : theme.colorScheme.primary)
                                              .withAlpha(180),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "Tap to flip result",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11,
                                            color: (isDark
                                                    ? Colors.amber
                                                    : theme.colorScheme.primary)
                                                .withAlpha(180),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Expanded(
                                child:
                                    displayedWords.isEmpty
                                        ? const Center(
                                          child: Text(
                                            "No words answered",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        )
                                        : ListView.separated(
                                          physics:
                                              const BouncingScrollPhysics(),
                                          itemCount: displayedWords.length,
                                          separatorBuilder:
                                              (context, index) =>
                                                  const SizedBox(height: 10),
                                          itemBuilder: (context, index) {
                                            final entry = displayedWords[index];
                                            final word = entry.key;
                                            final isCorrect =
                                                entry.value == "Correct";
                                            final isPass =
                                                entry.value == "Pass";
                                            final isUnanswered =
                                                !isCorrect && !isPass;

                                            final Color itemBgColor;
                                            final Color itemBorderColor;
                                            final Color pillBgColor;
                                            final Color pillTextColor;
                                            final IconData pillIcon;
                                            final String pillText;
                                            final Color wordTextColor;

                                            if (isCorrect) {
                                              itemBgColor =
                                                  isDark
                                                      ? Colors.green.withAlpha(
                                                        45,
                                                      )
                                                      : Colors.green.shade50;
                                              itemBorderColor =
                                                  isDark
                                                      ? Colors.greenAccent
                                                          .withAlpha(160)
                                                      : Colors.green.shade600;
                                              pillBgColor = Colors.green;
                                              pillTextColor = Colors.white;
                                              pillIcon =
                                                  CupertinoIcons.checkmark_alt;
                                              pillText = "+1";
                                              wordTextColor =
                                                  isDark
                                                      ? Colors.white
                                                      : Colors.black87;
                                            } else if (isPass) {
                                              itemBgColor =
                                                  isDark
                                                      ? Colors.red.withAlpha(45)
                                                      : Colors.red.shade50;
                                              itemBorderColor =
                                                  isDark
                                                      ? Colors.redAccent
                                                          .withAlpha(160)
                                                      : Colors.red.shade600;
                                              pillBgColor = Colors.redAccent;
                                              pillTextColor = Colors.white;
                                              pillIcon =
                                                  CupertinoIcons
                                                      .arrow_right_to_line;
                                              pillText = "PASS";
                                              wordTextColor =
                                                  isDark
                                                      ? Colors.white
                                                      : Colors.black87;
                                            } else {
                                              // Greyed out / Not answered
                                              itemBgColor =
                                                  isDark
                                                      ? Colors.white.withAlpha(
                                                        8,
                                                      )
                                                      : Colors.black.withAlpha(
                                                        5,
                                                      );
                                              itemBorderColor =
                                                  isDark
                                                      ? Colors.white24
                                                      : Colors.black12;
                                              pillBgColor =
                                                  isDark
                                                      ? Colors.white.withAlpha(
                                                        25,
                                                      )
                                                      : Colors.black.withAlpha(
                                                        20,
                                                      );
                                              pillTextColor =
                                                  isDark
                                                      ? Colors.white54
                                                      : Colors.black45;
                                              pillIcon = CupertinoIcons.clock;
                                              pillText = "NOT ANSWERED";
                                              wordTextColor =
                                                  isDark
                                                      ? Colors.white38
                                                      : Colors.black38;
                                            }

                                            return GestureDetector(
                                              onTap:
                                                  () => _toggleWordStatus(word),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 10,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: itemBgColor,
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  border: Border.all(
                                                    color: itemBorderColor,
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    // Status Pill
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: pillBgColor,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            pillIcon,
                                                            size: 11,
                                                            color:
                                                                pillTextColor,
                                                          ),
                                                          const SizedBox(
                                                            width: 4,
                                                          ),
                                                          Text(
                                                            pillText,
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              fontSize: 10,
                                                              color:
                                                                  pillTextColor,
                                                              letterSpacing:
                                                                  0.5,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Text(
                                                        word,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              isUnanswered
                                                                  ? FontWeight
                                                                      .w700
                                                                  : FontWeight
                                                                      .w900,
                                                          fontSize: 15,
                                                          letterSpacing: 0.3,
                                                          color: wordTextColor,
                                                        ),
                                                      ),
                                                    ),
                                                    Icon(
                                                      Icons.swap_horiz_rounded,
                                                      size: 18,
                                                      color:
                                                          isDark
                                                              ? Colors.white38
                                                              : Colors.black26,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ==========================================
                      // 3. BOTTOM PART: Action Buttons & Controls
                      // ==========================================

                      // Solo mode: Share Scorecard Button
                      if (teamState == null) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed:
                                _isSharing ? null : _handleShareScorecard,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C5CE7),
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon:
                                _isSharing
                                    ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                    : const Icon(
                                      CupertinoIcons.share,
                                      size: 20,
                                    ),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _isSharing
                                    ? "GENERATING CARD..."
                                    : "SHARE SCORECARD",
                                maxLines: 1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      Row(
                        children: [
                          // PRIMARY BUTTON: PASS PHONE / PLAY AGAIN / ANNOUNCE WINNER
                          Expanded(
                            child: SizedBox(
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: _handleNextAction,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      isTeamMatchComplete && teamState != null
                                          ? (teamState.isTie
                                              ? Colors.deepOrangeAccent
                                              : (teamState.winningTeam ==
                                                      TeamColor.cyan
                                                  ? AppTheme.teamAColor
                                                  : AppTheme.teamBColor))
                                          : (teamState != null &&
                                                  !teamState.isMatchFinished
                                              ? teamState.currentTeamColor
                                              : (isDark
                                                  ? Colors.amber
                                                  : theme.colorScheme.primary)),
                                  foregroundColor:
                                      isTeamMatchComplete && teamState != null
                                          ? (teamState.isTie
                                              ? Colors.white
                                              : Colors.black87)
                                          : (teamState != null &&
                                                  !teamState.isMatchFinished
                                              ? Colors.white
                                              : (isDark
                                                  ? Colors.black
                                                  : Colors.white)),
                                  elevation:
                                      teamState != null &&
                                              !teamState.isMatchFinished
                                          ? 4
                                          : 2,
                                  shadowColor:
                                      teamState != null &&
                                              !teamState.isMatchFinished
                                          ? teamState.currentTeamColor
                                              .withAlpha(150)
                                          : null,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: Icon(
                                  isTeamMatchComplete
                                      ? CupertinoIcons.star_fill
                                      : (teamState != null &&
                                              !teamState.isMatchFinished
                                          ? CupertinoIcons.device_phone_portrait
                                          : CupertinoIcons.repeat),
                                  size: 22,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    isTeamMatchComplete
                                        ? "ANNOUNCE WINNER"
                                        : (teamState != null &&
                                                !teamState.isMatchFinished
                                            ? "PASS PHONE"
                                            : "PLAY AGAIN"),
                                    maxLines: 1,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // SECONDARY BUTTON: HOME BUTTON
                          SizedBox(
                            height: 54,
                            width: 54,
                            child: OutlinedButton(
                              onPressed: _handleHomePressed,
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                backgroundColor:
                                    isDark
                                        ? Colors.white.withAlpha(12)
                                        : Colors.black.withAlpha(8),
                                side: BorderSide(
                                  color: theme.dividerColor.withAlpha(60),
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Icon(
                                CupertinoIcons.house_fill,
                                size: 22,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // --- Confetti Celebration Overlay ---
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  numberOfParticles: 30,
                  gravity: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
