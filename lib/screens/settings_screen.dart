import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_up/blocs/theme/theme_cubit.dart';
import 'package:guess_up/constants/app_info.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/screens/founding_testers_screen.dart';
import 'package:guess_up/screens/onboarding_screen.dart';
import 'package:guess_up/screens/privacy_policy_screen.dart';
import 'package:guess_up/services/app_update_service.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/data/repositories/deck_repository.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/widgets/app_update_dialog.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/ambient_background.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  ThemeMode _selectedThemeMode = ThemeMode.system;
  int _gameDuration = 60;
  int _teamRounds = 3;
  bool isMusicOn = true;
  bool isSfxOn = true;
  bool isHapticsOn = true;
  String _tiltSensitivity = 'Normal';
  String _controlMode = 'tilt';
  bool _isInvertedControls = false;

  static const List<int> _durationOptions = [30, 60, 90, 120];
  static const List<int> _teamRoundOptions = [1, 3, 5, 7];

  int _devTapCount = 0;
  DateTime? _lastSyncCheckTime;
  bool _isCheckingSync = false;
  bool _isCheckingForUpdates = false;

  @override
  void initState() {
    super.initState();
    _setPortraitOnly();
    _loadSettings();
    _loadLastSyncTime();
  }

  void _setPortraitOnly() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _loadLastSyncTime() async {
    final metaBox = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    final lastMs = metaBox.get(AppMetaKeys.lastFullCheckMs) as int?;
    if (lastMs != null && mounted) {
      setState(() {
        _lastSyncCheckTime = DateTime.fromMillisecondsSinceEpoch(lastMs);
      });
    }
  }

  Future<void> _triggerManualSyncCheck() async {
    setState(() => _isCheckingSync = true);
    final repo = DeckRepository();
    final isOnline = await repo.hasInternetConnection();

    if (!isOnline) {
      if (mounted) {
        setState(() => _isCheckingSync = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No internet connection - using offline decks."),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final success = await repo.syncFromFirestore();
    await _loadLastSyncTime();
    if (!mounted) return;
    setState(() => _isCheckingSync = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? "Decks synced from cloud! 🎉" : "All decks are up to date.",
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _handleManualUpdateCheck() async {
    setState(() => _isCheckingForUpdates = true);
    GameAudioEngine().extraLightImpact();

    try {
      final updateService = AppUpdateService();
      final updateInfo = await updateService.checkForUpdate(forcePrompt: true);

      if (!mounted) return;
      setState(() => _isCheckingForUpdates = false);

      if (updateInfo != null) {
        await updateService.recordPromptShown();
        if (mounted) {
          await AppUpdateDialog.show(context, updateInfo: updateInfo);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "You're on the latest version! (v${AppConfig.appVersion}) 🎉",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFF00E676),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCheckingForUpdates = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error checking for updates: $e"),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleVersionTap() {
    _devTapCount++;
    if (_devTapCount >= 7) {
      _devTapCount = 0;
      _showDevReseedDialog();
    }
  }

  void _showDevReseedDialog() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1E1938),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              "Developer Tools",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Developer utilities & update dialog simulation:",
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(CupertinoIcons.arrow_up_circle, size: 16),
                  label: const Text("PREVIEW REGULAR UPDATE"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.amberAccent,
                    side: const BorderSide(color: Colors.amberAccent),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    AppUpdateDialog.show(
                      context,
                      updateInfo: const AppUpdateInfo(
                        isAvailable: true,
                        isForced: false,
                        latestVersion: '2.5.0',
                        latestBuild: 99,
                        title: 'New Update Available! 🚀',
                        message:
                            'A fresh new version of Bujho is available with brand new party decks and smoother controls!',
                        updateUrl: AppConfig.defaultPlayStoreUrl,
                        whatsNew: [
                          '✨ 5 brand new party decks added',
                          '⚡ Improved tilt response on forehead',
                          '🏆 Redesigned scorecard sharing',
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(
                    CupertinoIcons.exclamationmark_triangle,
                    size: 16,
                  ),
                  label: const Text("PREVIEW FORCED UPDATE"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    AppUpdateDialog.show(
                      context,
                      updateInfo: const AppUpdateInfo(
                        isAvailable: true,
                        isForced: true,
                        latestVersion: '3.0.0',
                        latestBuild: 100,
                        title: 'Critical Update Required! ⚠️',
                        message:
                            'This version is no longer supported. Please update Bujho to continue playing party games with your friends!',
                        updateUrl: AppConfig.defaultPlayStoreUrl,
                        whatsNew: [
                          '🚨 Required security & multiplayer updates',
                          '🔥 Completely revamped game engine',
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.darkPrimaryColor,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    final repo = DeckRepository();
                    final success = await repo.syncFromFirestore();
                    await _loadLastSyncTime();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          success
                              ? "Successfully synced decks from cloud!"
                              : "No internet or sync completed.",
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text(
                    "SYNC DECKS FROM CLOUD",
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text(
                  "CLOSE",
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            ],
          ),
    );
  }

  String _formatDate(DateTime dt) {
    return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
  }

  void _loadSettings() {
    final storage = GameStorageService();
    final currentThemeMode = context.read<ThemeCubit>().state.themeMode;

    if (mounted) {
      setState(() {
        _selectedThemeMode = currentThemeMode;
        _gameDuration =
            _durationOptions.contains(storage.gameDuration)
                ? storage.gameDuration
                : 60;
        _teamRounds =
            _teamRoundOptions.contains(storage.teamRounds)
                ? storage.teamRounds
                : 3;
        isMusicOn = storage.isMusicEnabled;
        isSfxOn = storage.isSfxEnabled;
        isHapticsOn = storage.isHapticsEnabled;
        _tiltSensitivity = storage.tiltSensitivity;
        _controlMode = storage.controlMode;
        _isInvertedControls = storage.isInvertedControls;
      });
    }
  }

  Future<void> _updateGameDuration(int seconds) async {
    if (mounted) setState(() => _gameDuration = seconds);
    await GameStorageService().setGameDuration(seconds);
    GameAudioEngine().extraLightImpact();
  }

  Future<void> _updateTeamRounds(int rounds) async {
    if (mounted) setState(() => _teamRounds = rounds);
    await GameStorageService().setTeamRounds(rounds);
    GameAudioEngine().extraLightImpact();
  }

  Future<void> _updateInvertedControls(bool val) async {
    if (mounted) setState(() => _isInvertedControls = val);
    await GameStorageService().setInvertedControls(val);
    GameAudioEngine().extraLightImpact();
  }

  Future<void> _updateControlMode(String mode) async {
    if (mode == 'tilt' && !GameStorageService().isAccelerometerSupported) {
      return;
    }
    if (mounted) setState(() => _controlMode = mode);
    await GameStorageService().setControlMode(mode);
    GameAudioEngine().extraLightImpact();
  }

  Future<void> _updateTiltSensitivity(String mode) async {
    if (mounted) setState(() => _tiltSensitivity = mode);
    await GameStorageService().setTiltSensitivity(mode);
    GameAudioEngine().extraLightImpact();
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint("Could not launch $url: $e");
    }
  }

  void _updateTheme(ThemeMode newMode) {
    if (mounted) setState(() => _selectedThemeMode = newMode);
    context.read<ThemeCubit>().setThemeMode(newMode);
    GameStorageService().setThemeMode(newMode);
    GameAudioEngine().extraLightImpact();
  }

  Future<void> _toggleMusic() async {
    final newValue = !isMusicOn;
    if (mounted) setState(() => isMusicOn = newValue);
    final storage = GameStorageService();
    await storage.setMusicEnabled(newValue);
    if (newValue) {
      await GameAudioEngine().startBgm();
    } else {
      await GameAudioEngine().stopBgm();
    }
  }

  Future<void> _toggleSfx() async {
    final newValue = !isSfxOn;
    if (mounted) setState(() => isSfxOn = newValue);
    final storage = GameStorageService();
    await storage.setSfxEnabled(newValue);
    if (newValue) GameAudioEngine().playCorrectSfx();
  }

  Future<void> _toggleHaptics() async {
    final newValue = !isHapticsOn;
    if (mounted) setState(() => isHapticsOn = newValue);
    final storage = GameStorageService();
    await storage.setHapticsEnabled(newValue);
    if (newValue) GameAudioEngine().mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final primaryColor =
        isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;
    final accentColor =
        isDark ? AppTheme.darkAccentColor : AppTheme.lightAccentColor;
    final textColor =
        isDark ? AppTheme.darkTextColor : AppTheme.lightAccentColor;
    final borderColor =
        isDark ? primaryColor.withAlpha(77) : accentColor.withAlpha(26);

    const String alexMorganUrl =
        "https://pixabay.com/users/alex-morgan-54692529/?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=573931";
    const String pixabayUrl =
        "https://pixabay.com/music//?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=573931";

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        title: Text(
          "SETTINGS",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            fontSize: 20,
            color: textColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.chevron_back, color: textColor),
          onPressed: () {
            GameAudioEngine().lightImpact();
            Navigator.of(context).pop();
          },
        ),
      ),
      body: AmbientBackground(
        ambientColor: primaryColor,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            children: [
              // --- 1. Match Setup Section ---
              _buildSectionTitle("MATCH SETUP", textColor),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurfaceColor : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSegmentedSelector<int>(
                      icon: CupertinoIcons.timer_fill,
                      label: "Round Duration",
                      options: _durationOptions,
                      selectedValue: _gameDuration,
                      labelBuilder: (sec) => "${sec}s",
                      onSelect: _updateGameDuration,
                      primaryColor: primaryColor,
                      textColor: textColor,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    _buildSegmentedSelector<int>(
                      icon: CupertinoIcons.flag_fill,
                      label: "Team Rounds",
                      options: _teamRoundOptions,
                      selectedValue: _teamRounds,
                      labelBuilder: (rounds) => "$rounds",
                      onSelect: _updateTeamRounds,
                      primaryColor: primaryColor,
                      textColor: textColor,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // --- 2. Theme Section ---
              _buildSectionTitle("THEME", textColor),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurfaceColor : Colors.white,
                  border: Border.all(color: borderColor, width: 1.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildThemeButton(
                        ThemeMode.light,
                        "Light",
                        CupertinoIcons.sun_max_fill,
                        isDark,
                      ),
                    ),
                    Expanded(
                      child: _buildThemeButton(
                        ThemeMode.dark,
                        "Dark",
                        CupertinoIcons.moon_stars_fill,
                        isDark,
                      ),
                    ),
                    Expanded(
                      child: _buildThemeButton(
                        ThemeMode.system,
                        "System",
                        CupertinoIcons.device_desktop,
                        isDark,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // --- 3. Audio & Haptics Section ---
              _buildSectionTitle("AUDIO & HAPTICS", textColor),
              Row(
                children: [
                  Expanded(
                    child: _buildToggleButton(
                      "Music",
                      isMusicOn
                          ? CupertinoIcons.music_note
                          : CupertinoIcons.speaker_slash_fill,
                      isMusicOn,
                      _toggleMusic,
                      primaryColor,
                      accentColor,
                      isDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildToggleButton(
                      "Sounds",
                      isSfxOn
                          ? CupertinoIcons.volume_up
                          : CupertinoIcons.volume_off,
                      isSfxOn,
                      _toggleSfx,
                      primaryColor,
                      accentColor,
                      isDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildToggleButton(
                      "Haptics",
                      isHapticsOn
                          ? CupertinoIcons.device_phone_portrait
                          : CupertinoIcons.device_phone_portrait,
                      isHapticsOn,
                      _toggleHaptics,
                      primaryColor,
                      accentColor,
                      isDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // --- 3. Gameplay & Motion Section ---
              _buildSectionTitle("GAMEPLAY & MOTION", textColor),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurfaceColor : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Control Mode Row
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.hand_point_right_fill,
                          color: primaryColor,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Control Mode",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children:
                          [
                            {'id': 'tilt', 'label': 'Tilt (Motion)'},
                            {'id': 'tap', 'label': 'Tap (Touch)'},
                          ].map((item) {
                            final isSelected = _controlMode == item['id'];
                            final isSupported =
                                item['id'] != 'tilt' ||
                                GameStorageService().isAccelerometerSupported;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.0,
                                ),
                                child: InkWell(
                                  onTap:
                                      isSupported
                                          ? () =>
                                              _updateControlMode(item['id']!)
                                          : null,
                                  borderRadius: BorderRadius.circular(10),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          isSelected
                                              ? primaryColor
                                              : (isDark
                                                  ? Colors.white.withAlpha(15)
                                                  : Colors.black.withAlpha(10)),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(
                                        isSupported
                                            ? item['label']!
                                            : "${item['label']} (N/A)",
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color:
                                              !isSupported
                                                  ? textColor.withAlpha(70)
                                                  : (isSelected
                                                      ? Colors.black
                                                      : textColor.withAlpha(
                                                        180,
                                                      )),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                    if (_controlMode == 'tilt') ...[
                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      _buildSegmentedSelector<String>(
                        icon: CupertinoIcons.device_phone_landscape,
                        label: "Tilt Sensitivity",
                        options: const ['Low', 'Normal', 'High'],
                        selectedValue: _tiltSensitivity,
                        equals: (a, b) => a.toLowerCase() == b.toLowerCase(),
                        labelBuilder: (mode) => mode,
                        onSelect: _updateTiltSensitivity,
                        primaryColor: primaryColor,
                        textColor: textColor,
                        isDark: isDark,
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    // Invert Controls Switch
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.arrow_2_squarepath,
                          color: primaryColor,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Invert Controls",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _controlMode == 'tap'
                                    ? (_isInvertedControls
                                        ? "Left = Correct , Right = Pass"
                                        : "Right = Correct , Left = Pass")
                                    : (_isInvertedControls
                                        ? "Tilt Up = Correct , Tilt Down = Pass"
                                        : "Tilt Down = Correct , Tilt Up = Pass"),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isDark
                                          ? Colors.white.withAlpha(220)
                                          : const Color(0xFF424242),
                                ),
                              ),
                            ],
                          ),
                        ),
                        CupertinoSwitch(
                          value: _isInvertedControls,
                          activeTrackColor: primaryColor,
                          onChanged: (val) {
                            _updateInvertedControls(val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () {
                        GameAudioEngine().lightImpact();
                        Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder:
                                (_) =>
                                    const OnboardingScreen(isRevisiting: true),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  CupertinoIcons.question_circle,
                                  color: primaryColor,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "How to Play Tutorial",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              CupertinoIcons.chevron_forward,
                              size: 16,
                              color:
                                  isDark
                                      ? Colors.white.withAlpha(220)
                                      : const Color(0xFF424242),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // --- 4. About & Credits Section ---
              _buildSectionTitle("ABOUT & CREDITS", textColor),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurfaceColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Column(
                  children: [
                    // App Logo
                    Container(
                      width: 68,
                      height: 68,
                      clipBehavior: Clip.hardEdge,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF000000) : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(isDark ? 80 : 20),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/bujho-icon.png',
                        width: 120,
                        height: 120,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      AppInfo.name.toUpperCase(),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        color: textColor,
                      ),
                    ),
                    GestureDetector(
                      onTap: _handleVersionTap,
                      child: Text(
                        "Version ${AppInfo.displayVersion}",
                        style: theme.textTheme.labelMedium?.copyWith(
                          color:
                              isDark
                                  ? Colors.white.withAlpha(220)
                                  : const Color(0xFF424242),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed:
                          _isCheckingForUpdates
                              ? null
                              : _handleManualUpdateCheck,
                      onLongPress: () {
                        // Direct preview trigger for testing AppUpdateDialog
                        AppUpdateDialog.show(
                          context,
                          updateInfo: const AppUpdateInfo(
                            isAvailable: true,
                            isForced: false,
                            latestVersion: '2.5.0',
                            latestBuild: 99,
                            title: 'New Update Available! 🚀',
                            message:
                                'A fresh new version of Bujho is available with brand new party decks and smoother controls!',
                            updateUrl: AppConfig.defaultPlayStoreUrl,
                            whatsNew: [
                              '✨ 5 brand new party decks added',
                              '⚡ Improved tilt response on forehead',
                              '🏆 Redesigned scorecard sharing',
                            ],
                          ),
                        );
                      },
                      icon:
                          _isCheckingForUpdates
                              ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.amberAccent,
                                ),
                              )
                              : const Icon(
                                CupertinoIcons.arrow_2_circlepath,
                                size: 14,
                              ),
                      label: Text(
                        _isCheckingForUpdates
                            ? "CHECKING..."
                            : "CHECK FOR APP UPDATES",
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                          letterSpacing: 0.8,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isDark ? Colors.amberAccent : Colors.amber.shade900,
                        side: BorderSide(
                          color:
                              isDark
                                  ? Colors.amberAccent.withAlpha(140)
                                  : Colors.amber.shade700,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Made with ",
                          style: theme.textTheme.bodySmall?.copyWith(
                            color:
                                isDark
                                    ? Colors.white.withAlpha(220)
                                    : const Color(0xFF424242),
                          ),
                        ),
                        const Icon(
                          Icons.favorite_rounded,
                          size: 13,
                          color: Colors.redAccent,
                        ),
                        Text(
                          " for charades lovers",
                          style: theme.textTheme.bodySmall?.copyWith(
                            color:
                                isDark
                                    ? Colors.white.withAlpha(220)
                                    : const Color(0xFF424242),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? Colors.white.withAlpha(8)
                                : Colors.black.withAlpha(4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              isDark
                                  ? Colors.white.withAlpha(15)
                                  : Colors.black.withAlpha(10),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.cloud_download,
                            color:
                                isDark
                                    ? Colors.amberAccent
                                    : AppTheme.lightPrimaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Deck Library Sync",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: textColor,
                                  ),
                                ),
                                Text(
                                  _lastSyncCheckTime != null
                                      ? "Last checked: ${_formatDate(_lastSyncCheckTime!)}"
                                      : "Last checked: Never",
                                  style: TextStyle(
                                    fontSize: 10,
                                    color:
                                        isDark
                                            ? Colors.white.withAlpha(220)
                                            : const Color(0xFF424242),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed:
                                _isCheckingSync
                                    ? null
                                    : _triggerManualSyncCheck,
                            child:
                                _isCheckingSync
                                    ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : const Text(
                                      "Check Now",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // Privacy Policy
                    InkWell(
                      onTap: () {
                        GameAudioEngine().lightImpact();
                        Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 8.0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Privacy Policy",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_forward,
                              size: 16,
                              color:
                                  isDark
                                      ? Colors.white.withAlpha(220)
                                      : const Color(0xFF424242),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Audio Attribution Credits
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: theme.textTheme.bodySmall?.copyWith(
                            color:
                                isDark
                                    ? Colors.white.withAlpha(220)
                                    : const Color(0xFF424242),
                            fontSize: 11,
                          ),
                          children: [
                            const TextSpan(text: "Music: Game Loop by "),
                            TextSpan(
                              text: "Alex_MakeMusic",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                              recognizer:
                                  TapGestureRecognizer()
                                    ..onTap = () => _launchURL(alexMorganUrl),
                            ),
                            const TextSpan(text: " via "),
                            TextSpan(
                              text: "Pixabay",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                              recognizer:
                                  TapGestureRecognizer()
                                    ..onTap = () => _launchURL(pixabayUrl),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // --- 5. Founding Testers Navigation Tile ---
              _buildSectionTitle("FOUNDING TESTERS", textColor),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurfaceColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(isDark ? 50 : 15),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: InkWell(
                  onTap: () {
                    GameAudioEngine().lightImpact();
                    Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => const FoundingTestersScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 14.0,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD600), Color(0xFFFF9100)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withAlpha(80),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.workspace_premium_rounded,
                            color: Colors.black,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Founding Testers Hall of Fame",
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                "Meet the squad who helped build Bujho",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isDark
                                          ? Colors.white.withAlpha(220)
                                          : const Color(0xFF424242),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 18,
                          color:
                              isDark
                                  ? Colors.white.withAlpha(220)
                                  : const Color(0xFF424242),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentedSelector<T>({
    required IconData icon,
    required String label,
    required List<T> options,
    required T selectedValue,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelect,
    required Color primaryColor,
    required Color textColor,
    required bool isDark,
    bool Function(T, T)? equals,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: primaryColor, size: 22),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children:
              options.map((option) {
                final isSelected =
                    equals != null
                        ? equals(option, selectedValue)
                        : option == selectedValue;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: InkWell(
                      onTap: () => onSelect(option),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? primaryColor
                                  : (isDark
                                      ? Colors.white.withAlpha(15)
                                      : Colors.black.withAlpha(10)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            labelBuilder(option),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color:
                                  isSelected
                                      ? Colors.black
                                      : textColor.withAlpha(180),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0, left: 4.0),
      child: Text(
        title,
        style: TextStyle(
          color: color.withAlpha(220),
          fontWeight: FontWeight.w900,
          fontSize: 12,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildThemeButton(
    ThemeMode mode,
    String label,
    IconData icon,
    bool isDark,
  ) {
    final isSelected = _selectedThemeMode == mode;
    final inactiveColor =
        isDark
            ? AppTheme.darkTextColor.withAlpha(125)
            : AppTheme.lightAccentColor.withAlpha(100);

    return InkWell(
      onTap: () => _updateTheme(mode),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? (isDark
                      ? AppTheme.darkPrimaryColor
                      : AppTheme.lightPrimaryColor)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.black : inactiveColor,
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isSelected ? Colors.black : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleButton(
    String label,
    IconData icon,
    bool isActive,
    VoidCallback onTap,
    Color primaryColor,
    Color accentColor,
    bool isDark,
  ) {
    final bgColor =
        isActive
            ? primaryColor
            : (isDark ? AppTheme.darkSurfaceColor : Colors.white);
    final iconColor =
        isActive
            ? Colors.black
            : (isDark
                ? AppTheme.darkTextColor.withAlpha(100)
                : AppTheme.lightAccentColor.withAlpha(100));
    final textColor =
        isActive
            ? Colors.black
            : (isDark ? AppTheme.darkTextColor : AppTheme.lightAccentColor);

    return InkWell(
      onTap: () {
        GameAudioEngine().lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isActive
                    ? primaryColor
                    : (isDark ? primaryColor.withAlpha(50) : Colors.black12),
            width: 1.5,
          ),
          boxShadow:
              isActive
                  ? [
                    BoxShadow(
                      color: primaryColor.withAlpha(isDark ? 90 : 60),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                  : [],
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
