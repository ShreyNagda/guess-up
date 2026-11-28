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
    final primaryAccent =
        effectiveIsDark ? AppTheme.darkPrimaryColor : const Color(0xFFFFB700);

    final bgColor =
        effectiveIsDark ? const Color(0xFF0E0C1C) : const Color(0xFFF4F6FC);
    final cardSurfaceColor =
        effectiveIsDark ? const Color(0xFF1E1938) : Colors.white;
    final cardBorderColor = (isTeamMode ? effectiveWinnerColor : primaryAccent)
        .withAlpha(effectiveIsDark ? 160 : 180);

    final textHighContrast =
        effectiveIsDark ? Colors.white : const Color(0xFF0F0C1C);
    final textMuted =
        effectiveIsDark ? Colors.white.withAlpha(170) : const Color(0xFF5A6072);

    final effectiveDeckName =
        (deckName != null && deckName!.trim().isNotEmpty)
            ? deckName!.trim()
            : 'Bujho';

    final allEntries = scoreMap?.entries.toList() ?? [];
    final correctCount = allEntries.where((e) => e.value == "Correct").length;
    final passedCount = allEntries.length - correctCount;
    final accuracy =
        allEntries.isNotEmpty
            ? ((correctCount / allEntries.length) * 100).round()
            : 0;
    final stars =
        soloScore >= 12 ? 3 : (soloScore >= 6 ? 2 : (soloScore >= 1 ? 1 : 0));

    return Container(
      width: 360,
      height: 640, // 9:16 aspect ratio (1080x1920 at 3.0x)
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: bgColor),
      child: Stack(
        children: [
          // Subtle ambient glow matching ResultScreen
          Positioned(
            top: -60,
            left: 50,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: primaryAccent.withAlpha(effectiveIsDark ? 45 : 30),
                    blurRadius: 90,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              children: [
                // 1. HERO SCORECARD (matches ResultScreen)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: cardSurfaceColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cardBorderColor, width: 2.0),
                    boxShadow: [
                      BoxShadow(
                        color: primaryAccent.withAlpha(
                          effectiveIsDark ? 35 : 22,
                        ),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: List.generate(3, (i) {
                              final earned = i < stars;
                              return Padding(
                                padding: const EdgeInsets.only(right: 2),
                                child: Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color:
                                      earned
                                          ? const Color(0xFFFFC107)
                                          : textMuted.withAlpha(70),
                                ),
                              );
                            }),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.flame_fill,
                                color: Colors.amber,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isTeamMode
                                    ? 'TEAM SCORECARD'
                                    : 'SOLO SCORECARD',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11,
                                  letterSpacing: 1.4,
                                  color: primaryAccent,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            effectiveDeckName.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isTeamMode
                            ? '${teamCyanScore > teamMagentaScore ? teamCyanScore : teamMagentaScore}'
                            : '$soloScore',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          color:
                              effectiveIsDark
                                  ? AppTheme.darkPrimaryColor
                                  : const Color(0xFF0F0C1C),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'POINTS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          color: primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildStatPill(
                            '✓ $correctCount Correct',
                            const Color(0xFF16A34A),
                            effectiveIsDark,
                          ),
                          const SizedBox(width: 8),
                          _buildStatPill(
                            '⇥ $passedCount Passed',
                            const Color(0xFFEF4444),
                            effectiveIsDark,
                          ),
                          const SizedBox(width: 8),
                          _buildStatPill(
                            '$accuracy% Acc',
                            const Color(0xFF0284C7),
                            effectiveIsDark,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 2. SCORECARD BREAKDOWN CARD
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: cardSurfaceColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: cardBorderColor, width: 1.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'SCORECARD BREAKDOWN (${allEntries.length})',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                                color: primaryAccent,
                              ),
                            ),
                            Text(
                              'BUJHO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color: textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: allEntries.length.clamp(0, 7),
                            separatorBuilder:
                                (_, i) => const SizedBox(height: 5),
                            itemBuilder: (context, index) {
                              final entry = allEntries[index];
                              final isCorrect = entry.value == 'Correct';
                              final accent =
                                  isCorrect
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFFEF4444);
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withAlpha(
                                    effectiveIsDark ? 34 : 20,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: accent.withAlpha(
                                      effectiveIsDark ? 120 : 140,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isCorrect ? '✓ +1' : '⇥ PASS',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        entry.key,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: textHighContrast,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        if (allEntries.length > 7) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: Text(
                              '+${allEntries.length - 7} more',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: textMuted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 3. SINGLE CTA: PLAY ON ANDROID
                Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB700),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFB700).withAlpha(90),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.android_rounded,
                        color: Colors.black,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'PLAY ON ANDROID',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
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
  }

  Widget _buildStatPill(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 40 : 22),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: isDark ? Colors.white : color,
        ),
      ),
    );
  }
}
