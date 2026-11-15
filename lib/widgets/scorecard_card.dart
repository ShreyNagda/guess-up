import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:guess_up/theme/app_theme.dart';

class ScorecardCard extends StatelessWidget {
  final bool isTeamMode;
  final String teamCyanName;
  final String teamCyanEmoji;
  final int teamCyanScore;
  final String teamMagentaName;
  final String teamMagentaEmoji;
  final int teamMagentaScore;
  final String winnerName;
  final String winnerEmoji;
  final Color? winnerColor;
  final int soloScore;
  final int totalRounds;
  final Map<String, String>? scoreMap;
  final String? deckName;
  final String? gameModeText;
  final bool? isDark;

  const ScorecardCard({
    super.key,
    required this.isTeamMode,
    this.teamCyanName = 'Team Cyan',
    this.teamCyanEmoji = '⚡',
    this.teamCyanScore = 0,
    this.teamMagentaName = 'Team Magenta',
    this.teamMagentaEmoji = '🔥',
    this.teamMagentaScore = 0,
    this.winnerName = 'Team Cyan',
    this.winnerEmoji = '⚡',
    this.winnerColor,
    this.soloScore = 0,
    this.totalRounds = 3,
    this.scoreMap,
    this.deckName,
    this.gameModeText,
    this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIsDark =
        isDark ?? (Theme.of(context).brightness == Brightness.dark);
    final effectiveWinnerColor = winnerColor ?? AppTheme.teamAColor;
    final primaryAccent = effectiveIsDark
        ? AppTheme.darkPrimaryColor
        : const Color(0xFFD97706); // Rich warm amber gold in light mode

    final cardBgColor =
        effectiveIsDark ? const Color(0xFF0B0F19) : const Color(0xFFFAFBFD);

    final cardBorderColor = (isTeamMode ? effectiveWinnerColor : primaryAccent)
        .withAlpha(effectiveIsDark ? 204 : 220);

    final textHighContrast =
        effectiveIsDark ? Colors.white : const Color(0xFF111827);

    final textMuted =
        effectiveIsDark ? Colors.white.withAlpha(180) : const Color(0xFF4B5563);

    final effectiveDeckName = (deckName != null && deckName!.trim().isNotEmpty)
        ? deckName!.trim()
        : 'Corporate Chaos';

    final answeredWords =
        scoreMap?.entries
            .where((e) => e.value == "Correct" || e.value == "Pass")
            .toList() ??
        [];

    return Container(
      width: 360,
      height: 640, // 9:16 aspect ratio (360x640 rendered at 3.0x = 1080x1920 Instagram Story resolution)
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: cardBorderColor,
          width: 2.5,
        ),
      ),
      child: Stack(
        children: [
          // Ambient Glow Spot Top-Center
          Positioned(
            top: -50,
            left: 60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isTeamMode
                            ? effectiveWinnerColor
                            : primaryAccent)
                        .withAlpha(effectiveIsDark ? 64 : 26),
                    blurRadius: 75,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          // Ambient Glow Spot Bottom-Right
          Positioned(
            bottom: -40,
            right: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isTeamMode ? AppTheme.teamBColor : Colors.amber)
                        .withAlpha(effectiveIsDark ? 51 : 22),
                    blurRadius: 65,
                    spreadRadius: 15,
                  ),
                ],
              ),
            ),
          ),

          // Main 9:16 Vertical Content Layout
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 24.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 1. TOP BRANDING HEADER
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveIsDark
                            ? AppTheme.darkPrimaryColor
                            : const Color(0xFFFFC107),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: (effectiveIsDark
                                    ? AppTheme.darkPrimaryColor
                                    : const Color(0xFFFFC107))
                                .withAlpha(effectiveIsDark ? 128 : 80),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Image.asset(
                              'assets/images/bujho-icon.png',
                              width: 18,
                              height: 18,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Text(
                            'BUJHO',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 1.8,
                              fontFamily: AppTheme.fontFamily,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveIsDark
                            ? AppTheme.darkPrimaryColor.withAlpha(25)
                            : Colors.amber.withAlpha(35),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: primaryAccent
                              .withAlpha(effectiveIsDark ? 140 : 160),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🎴 ', style: TextStyle(fontSize: 12)),
                          Flexible(
                            child: Text(
                              effectiveDeckName.toUpperCase(),
                              style: TextStyle(
                                color: primaryAccent,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                                letterSpacing: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (gameModeText != null &&
                              gameModeText!.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Text(
                                '•',
                                style: TextStyle(
                                  color: textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Text(
                              gameModeText!.toUpperCase(),
                              style: TextStyle(
                                color: textMuted,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'INSTAGRAM STORY SCORECARD',
                      style: TextStyle(
                        color: textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                      ),
                    ),
                  ],
                ),

                // 2. HERO DISPLAY (TEAM OR SOLO)
                if (isTeamMode) ...[
                  // TEAM MATCH STORY DISPLAY
                  Column(
                    children: [
                      // Winner Avatar Icon
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: effectiveWinnerColor.withAlpha(64),
                          border: Border.all(
                            color: effectiveWinnerColor,
                            width: 3.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: effectiveWinnerColor.withAlpha(128),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            winnerEmoji,
                            style: const TextStyle(fontSize: 40),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        winnerName.toUpperCase(),
                        style: TextStyle(
                          color: effectiveWinnerColor,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          fontFamily: AppTheme.fontFamily,
                          letterSpacing: 1.0,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: effectiveIsDark
                              ? const Color(0xFF161C2B)
                              : const Color(0xFFF3F5FA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: effectiveWinnerColor.withAlpha(204),
                          ),
                        ),
                        child: Text(
                          'MATCH CHAMPIONS 🏆',
                          style: TextStyle(
                            color: textHighContrast,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Side-by-side Scores Standings Box
                      Builder(
                        builder: (context) {
                          final isCyanWinner = teamCyanScore > teamMagentaScore;
                          final isMagentaWinner =
                              teamMagentaScore > teamCyanScore;

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: effectiveIsDark
                                  ? const Color(0xFF161C2B)
                                  : const Color(0xFFF3F5FA),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: (isCyanWinner
                                        ? AppTheme.teamAColor
                                        : (isMagentaWinner
                                            ? AppTheme.teamBColor
                                            : primaryAccent))
                                    .withAlpha(120),
                                width: 2.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Cyan Team Box
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 6,
                                    ),
                                    decoration:
                                        isCyanWinner
                                            ? BoxDecoration(
                                              color: AppTheme.teamAColor
                                                  .withAlpha(35),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: AppTheme.teamAColor
                                                    .withAlpha(160),
                                                width: 1.5,
                                              ),
                                            )
                                            : null,
                                    child: Column(
                                      children: [
                                        if (isCyanWinner)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              bottom: 4,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.teamAColor,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              '👑 WINNER',
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 9,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                          ),
                                        Text(
                                          '$teamCyanEmoji $teamCyanName',
                                          style: TextStyle(
                                            color:
                                                isCyanWinner
                                                    ? AppTheme.teamAColor
                                                    : textMuted,
                                            fontWeight: FontWeight.w900,
                                            fontSize: isCyanWinner ? 13 : 12,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$teamCyanScore',
                                          style: TextStyle(
                                            color:
                                                isCyanWinner
                                                    ? AppTheme.teamAColor
                                                    : textHighContrast,
                                            fontSize: isCyanWinner ? 36 : 28,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Text(
                                          'POINTS',
                                          style: TextStyle(
                                            color:
                                                isCyanWinner
                                                    ? AppTheme.teamAColor
                                                    : textMuted,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 50,
                                  color: (effectiveIsDark
                                          ? Colors.white
                                          : Colors.black)
                                      .withAlpha(effectiveIsDark ? 77 : 35),
                                ),
                                // Magenta Team Box
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 6,
                                    ),
                                    decoration:
                                        isMagentaWinner
                                            ? BoxDecoration(
                                              color: AppTheme.teamBColor
                                                  .withAlpha(35),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: AppTheme.teamBColor
                                                    .withAlpha(160),
                                                width: 1.5,
                                              ),
                                            )
                                            : null,
                                    child: Column(
                                      children: [
                                        if (isMagentaWinner)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              bottom: 4,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.teamBColor,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              '👑 WINNER',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 9,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                          ),
                                        Text(
                                          '$teamMagentaEmoji $teamMagentaName',
                                          style: TextStyle(
                                            color:
                                                isMagentaWinner
                                                    ? AppTheme.teamBColor
                                                    : textMuted,
                                            fontWeight: FontWeight.w900,
                                            fontSize:
                                                isMagentaWinner ? 13 : 12,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$teamMagentaScore',
                                          style: TextStyle(
                                            color:
                                                isMagentaWinner
                                                    ? AppTheme.teamBColor
                                                    : textHighContrast,
                                            fontSize:
                                                isMagentaWinner ? 36 : 28,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Text(
                                          'POINTS',
                                          style: TextStyle(
                                            color:
                                                isMagentaWinner
                                                    ? AppTheme.teamBColor
                                                    : textMuted,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ] else ...[
                  // SOLO MATCH STORY DISPLAY
                  Column(
                    children: [
                      // Star Rating
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (index) {
                          int stars =
                              soloScore >= 12
                                  ? 3
                                  : (soloScore >= 6 ? 2 : (soloScore >= 1 ? 1 : 0));
                          final isEarned = index < stars;
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3.0,
                            ),
                            child: Icon(
                              CupertinoIcons.star_fill,
                              size: 24,
                              color: isEarned
                                  ? Colors.amber
                                  : (effectiveIsDark
                                      ? const Color(0xFF4A5264)
                                      : const Color(0xFFD1D5DB)),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),

                      // Score Circle
                      Container(
                        width: 114,
                        height: 114,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: primaryAccent.withAlpha(effectiveIsDark ? 46 : 28),
                          border: Border.all(
                            color: primaryAccent,
                            width: 3.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryAccent.withAlpha(effectiveIsDark ? 115 : 35),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$soloScore',
                              style: TextStyle(
                                color: primaryAccent,
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'POINTS',
                              style: TextStyle(
                                color: textHighContrast,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Prominent Deck Context Brag: "13 Points in Corporate Chaos"
                      Text(
                        'IN ${effectiveDeckName.toUpperCase()}',
                        style: TextStyle(
                          color: primaryAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 11.5,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Score Tagline Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: effectiveIsDark
                              ? const Color(0xFF1E1708)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: primaryAccent,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          _getScoreTagline(soloScore),
                          style: TextStyle(
                            color: primaryAccent,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),

                      // Increased vertical spacing to push the word group down
                      const SizedBox(height: 18),

                      // Grouped Answered Words inside a subtle anchored container
                      // Responsive to both dark & light themes
                      if (answeredWords.isNotEmpty) ...[
                        Builder(
                          builder: (context) {
                            final correctEntries =
                                answeredWords
                                    .where((e) => e.value == "Correct")
                                    .toList();
                            final passedEntries =
                                answeredWords
                                    .where((e) => e.value == "Pass")
                                    .toList();

                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: effectiveIsDark
                                    ? const Color(0xFF131826).withAlpha(220)
                                    : const Color(0xFFF3F5FA),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: primaryAccent
                                      .withAlpha(effectiveIsDark ? 65 : 85),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (effectiveIsDark
                                            ? Colors.black
                                            : Colors.black12)
                                        .withAlpha(effectiveIsDark ? 100 : 25),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "WORDS PLAYED",
                                        style: TextStyle(
                                          color: textMuted,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.4,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: primaryAccent.withAlpha(
                                            effectiveIsDark ? 30 : 40,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          "${answeredWords.length} Words",
                                          style: TextStyle(
                                            color: primaryAccent,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 9),
                                  if (correctEntries.isNotEmpty) ...[
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 5,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        ...correctEntries.take(3).map((entry) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: effectiveIsDark
                                                  ? const Color(0xFF0D331E)
                                                  : const Color(0xFFE8F8F0),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: effectiveIsDark
                                                    ? const Color(0xFF00E676)
                                                    : const Color(0xFF00C853),
                                                width: 1.3,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  CupertinoIcons.checkmark_alt,
                                                  size: 12,
                                                  color: effectiveIsDark
                                                      ? const Color(0xFF00E676)
                                                      : const Color(0xFF00C853),
                                                ),
                                                const SizedBox(width: 4),
                                                ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                        maxWidth: 110,
                                                      ),
                                                  child: Text(
                                                    entry.key,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: effectiveIsDark
                                                          ? Colors.white
                                                          : const Color(
                                                            0xFF065F46,
                                                          ),
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 10.5,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                        if (correctEntries.length > 3)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: (effectiveIsDark
                                                      ? const Color(0xFF0D331E)
                                                      : const Color(0xFFE8F8F0))
                                                  .withAlpha(160),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: (effectiveIsDark
                                                        ? const Color(0xFF00E676)
                                                        : const Color(0xFF00C853))
                                                    .withAlpha(180),
                                                width: 1.0,
                                              ),
                                            ),
                                            child: Text(
                                              '+${correctEntries.length - 3} more',
                                              style: TextStyle(
                                                color: effectiveIsDark
                                                    ? const Color(0xFF00E676)
                                                    : const Color(0xFF00C853),
                                                fontWeight: FontWeight.w800,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                  if (correctEntries.isNotEmpty &&
                                      passedEntries.isNotEmpty)
                                    const SizedBox(height: 6),
                                  if (passedEntries.isNotEmpty) ...[
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 5,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        ...passedEntries.take(3).map((entry) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: effectiveIsDark
                                                  ? const Color(0xFF381419)
                                                  : const Color(0xFFFFEDEE),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: effectiveIsDark
                                                    ? const Color(0xFFFF5252)
                                                    : const Color(0xFFE53935),
                                                width: 1.3,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  CupertinoIcons.xmark,
                                                  size: 11,
                                                  color: effectiveIsDark
                                                      ? const Color(0xFFFF5252)
                                                      : const Color(0xFFE53935),
                                                ),
                                                const SizedBox(width: 4),
                                                ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                        maxWidth: 110,
                                                      ),
                                                  child: Text(
                                                    entry.key,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: effectiveIsDark
                                                          ? Colors.white
                                                          : const Color(
                                                            0xFF991B1B,
                                                          ),
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 10.5,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                        if (passedEntries.length > 3)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: (effectiveIsDark
                                                      ? const Color(0xFF381419)
                                                      : const Color(0xFFFFEDEE))
                                                  .withAlpha(160),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: (effectiveIsDark
                                                        ? const Color(0xFFFF5252)
                                                        : const Color(0xFFE53935))
                                                    .withAlpha(180),
                                                width: 1.0,
                                              ),
                                            ),
                                            child: Text(
                                              '+${passedEntries.length - 3} more',
                                              style: TextStyle(
                                                color: effectiveIsDark
                                                    ? const Color(0xFFFF5252)
                                                    : const Color(0xFFE53935),
                                                fontWeight: FontWeight.w800,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ],

                // 3. BOTTOM CALL-TO-ACTION & WATERMARK
                Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveIsDark
                            ? const Color(0xFF161C2B)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: primaryAccent
                              .withAlpha(effectiveIsDark ? 102 : 140),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'CAN YOU BEAT THIS SCORE? 🔥',
                            style: TextStyle(
                              color: primaryAccent,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Play Bujho Party Game on Android',
                            style: TextStyle(
                              color: textHighContrast,
                              fontWeight: FontWeight.w700,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.asset(
                            'assets/images/bujho-icon.png',
                            width: 14,
                            height: 14,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '#BujhoGame • bujho.vercel.app',
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _getScoreTagline(int score) {
    if (score >= 15) return "CHARADES MASTER 👑";
    if (score >= 10) return "PARTY LEGEND 🔥";
    if (score >= 6) return "SHARP GUESSER ⚡";
    if (score >= 3) return "NICE TRY! 🎯";
    if (score >= 1) return "QUICK ROUND 🎲";
    return "ROUND QUIT EARLY 👋";
  }
}
