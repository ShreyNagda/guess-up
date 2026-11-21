import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/services/app_update_service.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/bouncy_game_button.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateDialog extends StatelessWidget {
  final AppUpdateInfo updateInfo;

  const AppUpdateDialog({super.key, required this.updateInfo});

  static Future<void> show(
    BuildContext context, {
    required AppUpdateInfo updateInfo,
  }) async {
    GameAudioEngine().lightImpact();
    await showDialog(
      context: context,
      barrierDismissible: !updateInfo.isForced,
      builder: (dialogCtx) => AppUpdateDialog(updateInfo: updateInfo),
    );
  }

  Future<void> _handleLaunchStore() async {
    GameAudioEngine().extraLightImpact();
    try {
      final marketUri = Uri.parse(
        'market://details?id=com.shreynagda.guess_up',
      );
      if (await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      final webUri = Uri.parse(
        updateInfo.updateUrl.isNotEmpty
            ? updateInfo.updateUrl
            : AppConfig.defaultPlayStoreUrl,
      );
      if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[AppUpdateDialog] Error launching store URL: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;

    return PopScope(
      canPop: !updateInfo.isForced,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1938) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.amberAccent.withAlpha(isDark ? 160 : 200),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? const Color(0xFF0C091A) : Colors.black38,
                offset: const Offset(0, 8),
                blurRadius: 0,
              ),
              BoxShadow(
                color: Colors.amberAccent.withAlpha(isDark ? 50 : 30),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Icon / Emoji
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.amberAccent.withAlpha(isDark ? 30 : 40),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.amberAccent.withAlpha(180),
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text("🚀", style: TextStyle(fontSize: 38)),
                ),
                const SizedBox(height: 14),

                // Title
                Text(
                  updateInfo.title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),

                // Version Badge Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(isDark ? 160 : 20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: primaryColor.withAlpha(100),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    "Current: v${AppConfig.appVersion}  ➔  New: v${updateInfo.latestVersion}",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color:
                          isDark ? Colors.amberAccent : Colors.amber.shade900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Message Text
                Text(
                  updateInfo.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),

                // What's New bullet points (if available)
                if (updateInfo.whatsNew.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? Colors.white.withAlpha(10)
                              : Colors.black.withAlpha(8),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color:
                            isDark
                                ? Colors.white.withAlpha(20)
                                : Colors.black12,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "WHAT'S NEW",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color:
                                isDark
                                    ? Colors.amberAccent
                                    : Colors.amber.shade900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...updateInfo.whatsNew.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "• ",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        isDark
                                            ? Colors.amberAccent
                                            : Colors.amber.shade800,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          isDark
                                              ? Colors.white.withAlpha(220)
                                              : Colors.black87,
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

                const SizedBox(height: 20),

                // Primary CTA: Update Now
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: BouncyGameButton(
                    tooltipMessage: "Update Now",
                    onTap: _handleLaunchStore,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFEA00), Color(0xFFFF9100)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF8E4800),
                            offset: Offset(0, 5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.arrow_down_circle_fill,
                            color: Color(0xFF3E1F00),
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "UPDATE NOW",
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                              color: Color(0xFF3E1F00),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Secondary "LATER" Button (if not forced update)
                if (!updateInfo.isForced) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () {
                      GameAudioEngine().lightImpact();
                      Navigator.of(context).pop();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? Colors.white54 : Colors.black45,
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 16,
                      ),
                    ),
                    child: const Text(
                      "REMIND ME LATER",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
