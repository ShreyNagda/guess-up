import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/ambient_background.dart';

class FoundingTesterItem {
  final String name;
  final String role;
  final String badge;
  final String favoriteDeck;
  final List<Color> gradient;

  const FoundingTesterItem({
    required this.name,
    required this.role,
    required this.badge,
    required this.favoriteDeck,
    required this.gradient,
  });
}

const List<FoundingTesterItem> foundingTesters = [
  FoundingTesterItem(
    name: "Atharva Patil",
    role: "Founding Tester #01",
    badge: "The Game breaker",
    favoriteDeck: "🏏 Cricket Fever",
    gradient: [Color(0xFFFF4081), Color(0xFFFF9100)],
  ),
  FoundingTesterItem(
    name: "Harsh Nagda",
    role: "Founding Tester #02",
    badge: "Lead Bug Breaker",
    favoriteDeck: "🎬 Bollywood Buff",
    gradient: [Color(0xFF00E5FF), Color(0xFF3D5AFE)],
  ),
  FoundingTesterItem(
    name: "Siddharth Jain",
    role: "Founding Tester #03",
    badge: "Clue Master",
    favoriteDeck: "🤡 Meme Central",
    gradient: [Color(0xFFAA00FF), Color(0xFFFF4081)],
  ),
  FoundingTesterItem(
    name: "Shreshth Vora",
    role: "Founding Tester #04",
    badge: "Precision Tilter",
    favoriteDeck: "🎒 Campus Life",
    gradient: [Color(0xFF2979FF), Color(0xFFFF9100)],
  ),
  FoundingTesterItem(
    name: "Kunal Chaudari",
    role: "Founding Tester #05",
    badge: "Chaos Specialist",
    favoriteDeck: "🌶️ Sweet & Spicy",
    gradient: [Color(0xFF00E676), Color(0xFF00E5FF)],
  ),
];

class FoundingTestersScreen extends StatelessWidget {
  const FoundingTestersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;
    final textColor = isDark ? Colors.white : const Color(0xFF0F0C1C);
    final subtextColor = isDark ? Colors.white.withAlpha(220) : const Color(0xFF424242);
    final surfaceColor = isDark ? const Color(0xFF1E1938) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withAlpha(35) : Colors.black.withAlpha(25);

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0E0C1C) : const Color(0xFFF4F6FC),
      body: AmbientBackground(
        ambientColor: primaryColor,
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        CupertinoIcons.back,
                        color: textColor,
                        size: 26,
                      ),
                      onPressed: () {
                        GameAudioEngine().lightImpact();
                        Navigator.of(context).pop();
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "FOUNDING TESTERS",
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: textColor,
                        ),
                      ),
                    ),
                    const Text("👑", style: TextStyle(fontSize: 26)),
                  ],
                ),
              ),

              // Scrollable Content
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    // Hero Intro Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            primaryColor.withAlpha(isDark ? 50 : 40),
                            Colors.purple.withAlpha(isDark ? 50 : 30),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: primaryColor.withAlpha(isDark ? 160 : 200),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: primaryColor.withAlpha(isDark ? 50 : 40),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Text("🏆", style: TextStyle(fontSize: 24)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "HALL OF FAME",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    letterSpacing: 1.2,
                                    color: isDark ? primaryColor : Colors.amber.shade900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Honoring the original squad who playtested, broke, and helped refine Bujho into an arcade powerhouse.",
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: subtextColor,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // List of Testers
                    Container(
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: borderColor, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(isDark ? 80 : 20),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: foundingTesters.length,
                        separatorBuilder: (context, index) => Divider(
                          color: borderColor,
                          height: 1,
                          indent: 72,
                          endIndent: 16,
                        ),
                        itemBuilder: (context, index) {
                          final tester = foundingTesters[index];
                          final initials = tester.name
                              .split(' ')
                              .take(2)
                              .map((w) => w.isNotEmpty ? w[0] : '')
                              .join();

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                // Avatar with Gradient
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: tester.gradient,
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withAlpha(160),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: tester.gradient.first.withAlpha(80),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              tester.name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 15,
                                                color: textColor,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: primaryColor.withAlpha(
                                                isDark ? 45 : 30,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              tester.role,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 9,
                                                color: isDark
                                                    ? primaryColor
                                                    : Colors.amber.shade900,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.purple.withAlpha(
                                                isDark ? 40 : 25,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  CupertinoIcons.sparkles,
                                                  size: 11,
                                                  color: Colors.purpleAccent,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  tester.badge,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: isDark
                                                        ? Colors.purpleAccent
                                                        : Colors.purple.shade700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: textColor.withAlpha(
                                                isDark ? 25 : 15,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              tester.favoriteDeck,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: subtextColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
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
}
