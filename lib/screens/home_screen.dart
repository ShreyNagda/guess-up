import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/data/repositories/deck_repository.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/models/team_match_state.dart';
import 'package:guess_up/screens/create_custom_deck_screen.dart';
import 'package:guess_up/screens/game_screen.dart';
import 'package:guess_up/screens/onboarding_screen.dart';
import 'package:guess_up/services/app_update_service.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/deck_randomizer.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/ambient_background.dart';
import 'package:guess_up/widgets/app_update_dialog.dart';
import 'package:guess_up/widgets/custom_page_route.dart';
import 'package:guess_up/widgets/bouncy_game_button.dart';
import 'package:guess_up/widgets/quick_settings_modal.dart';
import 'package:guess_up/widgets/team_customization_modal.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum DeckSortFilter { all, trending, favorites }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GameStorageService _storageService = GameStorageService();
  final GameAudioEngine _audioEngine = GameAudioEngine();
  final DeckRepository _deckRepository = DeckRepository();

  List<Deck> _decks = [];
  Set<String> _selectedDeckIds = {};
  bool _isLoading = true;
  StreamSubscription<BoxEvent>? _decksSubscription;
  Box<DeckHive>? _decksBox;

  // Sorting & Favorites States
  DeckSortFilter _activeFilter = DeckSortFilter.all;
  Set<String> _favoriteDeckIds = <String>{};

  // HUD Config States
  late bool _isTeamMode;
  late int _gameDuration;
  late int _teamRounds;

  final List<int> _timeOptions = [30, 60, 90, 120];
  final List<int> _roundOptions = [1, 2, 3, 4, 5];

  bool _isLightGradient(Deck deck) {
    if (deck.gradient.colors.isEmpty) return false;
    double totalLum = 0;
    for (final c in deck.gradient.colors) {
      totalLum += Color(c).computeLuminance();
    }
    final avgLum = totalLum / deck.gradient.colors.length;
    final firstLum = Color(deck.gradient.colors.first).computeLuminance();
    return avgLum > 0.45 || firstLum > 0.6;
  }

  List<Deck> get _filteredDecks {
    List<Deck> list = List<Deck>.from(_decks);

    // 1. Filter by favorites or trending
    if (_activeFilter == DeckSortFilter.favorites) {
      list = list.where((d) => _favoriteDeckIds.contains(d.id)).toList();
    } else if (_activeFilter == DeckSortFilter.trending) {
      list = list.where((d) => d.isTrending).toList();
    }

    return list;
  }

  Future<void> _toggleFavorite(Deck deck) async {
    await _storageService.toggleFavoriteDeck(deck.id);
    setState(() {
      if (_favoriteDeckIds.contains(deck.id)) {
        _favoriteDeckIds.remove(deck.id);
      } else {
        _favoriteDeckIds.add(deck.id);
      }
    });
    _audioEngine.lightImpact();
  }

  @override
  void initState() {
    super.initState();
    _setPortraitOnly();
    _audioEngine.startBgm();

    // 1. Load persisted game preferences
    _isTeamMode = _storageService.isTeamMode;
    _gameDuration = _storageService.gameDuration;
    if (!_timeOptions.contains(_gameDuration)) {
      _gameDuration = 60;
    }
    _teamRounds = _storageService.teamRounds;
    if (!_roundOptions.contains(_teamRounds)) {
      _teamRounds = 3;
    }

    // 2. Load Decks & Listen to local Hive box updates
    _subscribeToDecks();

    // 3. Check for remote app updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForAppUpdate();
    });
  }

  Future<void> _checkForAppUpdate() async {
    try {
      final updateInfo = await AppUpdateService().checkForUpdate();
      if (updateInfo != null && mounted) {
        await AppUpdateService().recordPromptShown();
        if (mounted) {
          AppUpdateDialog.show(context, updateInfo: updateInfo);
        }
      }
    } catch (e) {
      debugPrint('[HomeScreen] App update check failed: $e');
    }
  }

  void _setPortraitOnly() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  Future<void> _subscribeToDecks() async {
    _decksBox = await Hive.openBox<DeckHive>(HiveBoxes.decks);

    // Initial pipeline: Check internet -> Check Hive -> Use JSON fallback
    final initialDecks = await _deckRepository.loadDecks();
    _applyDecks(initialDecks);

    _decksSubscription = _decksBox!.watch().listen((_) async {
      if (!mounted) return;
      await _reloadDecksFromBox();
    });
  }

  Future<void> _reloadDecksFromBox() async {
    if (_decksBox == null || !_decksBox!.isOpen) return;

    List<Deck> list =
        _decksBox!.values
            .where((hive) => hive.isAvailable)
            .map((hive) => DeckMapper.fromHive(hive))
            .toList();

    // If Hive has no regular decks (e.g. offline first launch), use JSON fallback in memory
    if (list.isEmpty) {
      list = await _deckRepository.loadBundledJsonDecks();
    }

    _applyDecks(list);
  }

  void _applyDecks(List<Deck> list) {
    final favIds = _storageService.getFavoriteDeckIds().toSet();
    final sorted = List<Deck>.from(list);
    sorted.sort((a, b) {
      if (a.isTrending != b.isTrending) return a.isTrending ? -1 : 1;
      if (a.sortOrder != b.sortOrder) return a.sortOrder.compareTo(b.sortOrder);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    final persistedDeckIds = _storageService.getLastDeckIds();
    String targetId = sorted.isNotEmpty ? sorted.first.id : "";

    if (persistedDeckIds.isNotEmpty) {
      for (final id in persistedDeckIds) {
        if (sorted.any((d) => d.id == id)) {
          targetId = id;
          break;
        }
      }
    }

    if (mounted) {
      setState(() {
        _decks = sorted;
        _favoriteDeckIds = favIds;
        if (!_selectedDeckIds.any((id) => sorted.any((d) => d.id == id))) {
          _selectedDeckIds =
              targetId.isNotEmpty
                  ? {targetId}
                  : (sorted.isNotEmpty ? {sorted.first.id} : {});
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _handlePullToRefresh() async {
    await _handleRefreshDecks();
  }

  @override
  void dispose() {
    _decksSubscription?.cancel();
    super.dispose();
  }

  Deck get _activeDeck {
    if (_decks.isEmpty) {
      return Deck(
        id: "fallback",
        name: "Party Charades",
        description: "Party Game",
        icon: "👑",
        gradient: DeckGradient(colors: [0xFFFF6B6B, 0xFF4ECDC4]),
        isAvailable: true,
        isTrending: false,
        sortOrder: 0,
        words: const ["Bujho", "Charades", "Party Time"],
        version: 1,
      );
    }
    final selected =
        _decks.where((d) => _selectedDeckIds.contains(d.id)).toList();
    if (selected.isNotEmpty) return selected.first;
    return _decks.first;
  }

  List<Deck> get _selectedDecks {
    return [_activeDeck];
  }

  void _selectDeck(Deck deck) {
    _audioEngine.extraLightImpact();
    HapticFeedback.lightImpact();
    setState(() {
      _selectedDeckIds = {deck.id};
    });
    _storageService.setLastDeckId(deck.id);
  }

  void _handleShuffleDeck() {
    if (_decks.isEmpty) return;
    _audioEngine.mediumImpact();
    HapticFeedback.mediumImpact();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder:
          (dialogCtx) => _SurpriseMeDialog(
            decks: _decks,
            audioEngine: _audioEngine,
            onSelectDeck: (deck) {
              _selectDeck(deck);
            },
            onPlayDeck: (deck) {
              _selectDeck(deck);
              Navigator.of(dialogCtx).pop();
              _handleStartGame();
            },
          ),
    );
  }

  void _showDeckDescriptionModal(Deck deck) {
    _audioEngine.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (modalCtx) {
        final theme = Theme.of(modalCtx);
        final isDark = theme.brightness == Brightness.dark;
        final deckColor = deck.themeColor;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 24.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.dividerColor.withAlpha(100),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: deckColor.withAlpha(isDark ? 50 : 35),
                        shape: BoxShape.circle,
                        border: Border.all(color: deckColor, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          deck.icon.isNotEmpty ? deck.icon : "🎴",
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  deck.name.toUpperCase(),
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              if (deck.isCustom)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withAlpha(40),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.amber,
                                      width: 1,
                                    ),
                                  ),
                                  child: const Text(
                                    "CUSTOM",
                                    style: TextStyle(
                                      color: Colors.amberAccent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${deck.words.length} Words",
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.hintColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (deck.description.isNotEmpty)
                  Text(
                    deck.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.4,
                      color: theme.textTheme.bodyMedium?.color?.withAlpha(210),
                    ),
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(modalCtx).pop();
                      _selectDeck(deck);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: deckColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      "SELECT THIS DECK",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                if (deck.isCustom) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // EDIT BUTTON
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              Navigator.of(modalCtx).pop();
                              final updated = await Navigator.push<bool>(
                                context,
                                CupertinoPageRoute(
                                  builder:
                                      (_) => CreateCustomDeckScreen(
                                        existingDeck: deck,
                                      ),
                                ),
                              );
                              if (updated == true) {
                                _reloadDecks();
                              }
                            },
                            icon: const Icon(CupertinoIcons.pen, size: 16),
                            label: const Text(
                              "EDIT DECK",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: deckColor,
                              side: BorderSide(color: deckColor, width: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // DELETE BUTTON
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed:
                                () => _confirmDeleteCustomDeck(modalCtx, deck),
                            icon: const Icon(
                              CupertinoIcons.trash_fill,
                              size: 16,
                            ),
                            label: const Text(
                              "DELETE",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE53935),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _reloadDecks() {
    _reloadDecksFromBox();
  }

  Future<void> _confirmDeleteCustomDeck(
    BuildContext dialogContext,
    Deck deck,
  ) async {
    _audioEngine.heavyImpact();
    HapticFeedback.vibrate();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (confirmCtx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1938),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            "Delete Custom Deck?",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          content: Text(
            "Are you sure you want to permanently delete \"${deck.name}\"? This action cannot be undone.",
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(confirmCtx).pop(false),
              child: const Text(
                "CANCEL",
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(confirmCtx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                foregroundColor: Colors.white,
              ),
              child: const Text(
                "DELETE",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
      final box = await Hive.openBox<DeckHive>(HiveBoxes.decks);
      await box.delete(deck.id);
      _selectedDeckIds.remove(deck.id);
      _reloadDecksFromBox();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Deleted custom deck \"${deck.name}\""),
          backgroundColor: const Color(0xFFE53935),
          duration: const Duration(milliseconds: 300),
        ),
      );
    }
  }

  void _switchGameMode(bool isTeam) {
    _audioEngine.extraLightImpact();
    HapticFeedback.lightImpact();
    setState(() {
      _isTeamMode = isTeam;
    });
    _storageService.setTeamMode(isTeam);
    // if (isTeam) {
    //   _openTeamCustomization();
    // }
  }

  void _openTeamCustomization() {
    _audioEngine.lightImpact();
    TeamCustomizationModal.show(
      context,
      currentCyanName: _storageService.teamCyanName,
      currentCyanEmoji: _storageService.teamCyanEmoji,
      currentMagentaName: _storageService.teamMagentaName,
      currentMagentaEmoji: _storageService.teamMagentaEmoji,
      onSave: (cyanName, cyanEmoji, magentaName, magentaEmoji) {
        setState(() {});
      },
    );
  }

  void _handleStartGame() {
    final selected = _selectedDecks;
    if (selected.isEmpty) return;

    // Pop any open dialogs/modals (like TrendingDeckModal) so dialog is removed from stack before pushing GameScreen
    Navigator.of(context).popUntil((route) => route.isFirst);

    _audioEngine.extraLightImpact();

    _storageService.recordDeckPlayed(selected.first.id);
    _storageService.setLastDeckId(selected.first.id);
    _storageService.setGameDuration(_gameDuration);
    _storageService.setTeamMode(_isTeamMode);
    _storageService.setTeamRounds(_teamRounds);

    final teamState =
        _isTeamMode
            ? TeamMatchState(
              isTeamMode: true,
              maxRounds: _teamRounds,
              teamCyanName: _storageService.teamCyanName,
              teamCyanEmoji: _storageService.teamCyanEmoji,
              teamMagentaName: _storageService.teamMagentaName,
              teamMagentaEmoji: _storageService.teamMagentaEmoji,
            )
            : null;

    if (_storageService.dontShowHowToPlay) {
      Navigator.of(context).push(
        CustomPageRoute(
          builder:
              (_) => GameScreen(
                time: _gameDuration,
                selectedDecks: selected,
                teamMatchState: teamState,
              ),
        ),
      );
    } else {
      Navigator.of(context).push(
        CustomPageRoute(
          builder:
              (_) => OnboardingScreen(
                selectedDecks: selected,
                gameTime: _gameDuration,
                teamMatchState: teamState,
              ),
        ),
      );
    }
  }

  Future<void> _showExitConfirmationDialog() async {
    _audioEngine.lightImpact();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;

    final bool? shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: isDark ? AppTheme.darkSurfaceColor : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: primaryColor.withAlpha(80), width: 2),
          ),
          title: Row(
            children: [
              Icon(
                CupertinoIcons.xmark_circle_fill,
                color: primaryColor,
                size: 28,
              ),
              const SizedBox(width: 10),
              Text(
                "EXIT BUJHO?",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: 1,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
          content: Text(
            "Are you sure you want to close the game?",
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black87,
              fontSize: 14,
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _audioEngine.lightImpact();
                      Navigator.of(dialogCtx).pop(false);
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: primaryColor.withAlpha(100),
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      "CANCEL",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      _audioEngine.mediumImpact();
                      Navigator.of(dialogCtx).pop(true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      "EXIT",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 0.5,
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

    if (shouldExit == true) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeDeck = _activeDeck;
    final activeColor = activeDeck.themeColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        _showExitConfirmationDialog();
      },
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF121212) : const Color(0xFFF6F7FA),
        body: AmbientBackground(
          ambientColor: activeColor,
          child: SafeArea(
            child: Column(
              children: [
                // 1. TOP BAR (Settings gear on left, BUJHO in center, Add Deck icon on right)
                _buildTopBar(isDark),
                const SizedBox(height: 6),

                // 2. FILTER & SORT BAR
                if (!_isLoading) _buildFilterBar(isDark),
                const SizedBox(height: 6),

                // 3. ARCADE MOSAIC CARD MATRIX SHOWCASE
                Expanded(
                  child:
                      _isLoading
                          ? Center(
                            child: CircularProgressIndicator(
                              color:
                                  isDark
                                      ? AppTheme.darkPrimaryColor
                                      : AppTheme.lightPrimaryColor,
                              strokeWidth: 3,
                            ),
                          )
                          : RefreshIndicator(
                            onRefresh: _handlePullToRefresh,
                            color:
                                isDark
                                    ? AppTheme.darkPrimaryColor
                                    : AppTheme.lightPrimaryColor,
                            backgroundColor:
                                isDark ? const Color(0xFF1E1938) : Colors.white,
                            child: _buildGridView(isDark),
                          ),
                ),

                const SizedBox(height: 6),

                // 4. STICKY ACTION HUD WITH DROPDOWNS & HERO PLAY BUTTON
                _buildStickyActionHUD(isDark),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isDark) {
    final iconColor = isDark ? Colors.amberAccent : Colors.black;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          BouncyGameButton(
            onTap: () => QuickSettingsModal.show(context),
            tooltipMessage: "Quick Settings",
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF261F47) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      isDark
                          ? Colors.amberAccent.withAlpha(120)
                          : Colors.black12,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                CupertinoIcons.gear_alt_fill,
                size: 22,
                color: iconColor,
              ),
            ),
          ),

          // 3D Arcade Title Text Header
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _buildArcadeTitleText(isDark),
              ),
            ),
          ),

          // Top Right Add Deck Icon Button (Demoted from top action row to small icon)
          BouncyGameButton(
            onTap: _handleCreateCustomDeck,
            tooltipMessage: "Create Custom Deck",
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF261F47) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      isDark
                          ? Colors.amberAccent.withAlpha(120)
                          : Colors.black12,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(CupertinoIcons.add, size: 22, color: iconColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArcadeTitleText(bool isDark) {
    final glowColor =
        isDark ? Colors.amber.withAlpha(160) : Colors.amber.withAlpha(80);
    final strokeShadowColor = isDark ? const Color(0xFF0C091A) : Colors.black26;

    return Stack(
      alignment: Alignment.center,
      children: [
        // 3D Shadow Layer (Bottom Bevel Offset)
        Text(
          "BUJHO",
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 3.0,
            color: strokeShadowColor,
            shadows: [
              Shadow(
                color: strokeShadowColor,
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
              Shadow(
                color: glowColor,
                offset: const Offset(0, 2),
                blurRadius: 14,
              ),
            ],
          ),
        ),

        // Gradient Main Text Layer
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors:
                  isDark
                      ? const [Color(0xFFFFF59D), Color(0xFFFFB300)]
                      : const [Color(0xFF0F0C1C), Color(0xFF2A2359)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(bounds);
          },
          child: const Text(
            "BUJHO",
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 3.0,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleCreateCustomDeck() async {
    _audioEngine.lightImpact();
    final created = await Navigator.of(context).push<bool>(
      CustomPageRoute(builder: (_) => const CreateCustomDeckScreen()),
    );
    if (created == true) {
      _reloadDecks();
    }
  }

  Widget _buildFilterBar(bool isDark) {
    final filters = [
      (DeckSortFilter.all, "All", null),
      (DeckSortFilter.trending, "Trending", "🔥"),
      (
        DeckSortFilter.favorites,
        _favoriteDeckIds.isEmpty
            ? "Favorites"
            : "Favorites (${_favoriteDeckIds.length})",
        "❤️",
      ),
    ];

    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 10,
        children: [
          ...filters.map((filter) {
            final isSelected = _activeFilter == filter.$1;
            final primaryColor =
                isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  _audioEngine.lightImpact();
                  HapticFeedback.selectionClick();
                  setState(() {
                    _activeFilter = filter.$1;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? (isDark ? Colors.amberAccent : primaryColor)
                            : (isDark ? const Color(0xFF1E1938) : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          isSelected
                              ? (isDark ? Colors.amberAccent : primaryColor)
                              : (isDark
                                  ? Colors.white.withAlpha(30)
                                  : Colors.black12),
                      width: 1.5,
                    ),
                    boxShadow:
                        isSelected
                            ? [
                              BoxShadow(
                                color: (isDark
                                        ? Colors.amberAccent
                                        : primaryColor)
                                    .withAlpha(90),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                            : [
                              BoxShadow(
                                color: Colors.black.withAlpha(isDark ? 30 : 10),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (filter.$3 != null) ...[
                            Text(
                              filter.$3!,
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            filter.$2,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                              color:
                                  isSelected
                                      ? (isDark ? Colors.black : Colors.white)
                                      : (isDark
                                          ? Colors.white70
                                          : Colors.black87),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      // child: ListView.separated(
      //   padding: const EdgeInsets.symmetric(horizontal: 16),
      //   scrollDirection: Axis.horizontal,
      //   physics: const BouncingScrollPhysics(),
      //   itemCount: filters.length,
      //   separatorBuilder: (ctx, idx) => const SizedBox(width: 8),
      //   itemBuilder: (context, index) {
      //     final item = filters[index];
      //     final isSelected = _activeFilter == item.$1;
      //     final primaryColor =
      //         isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;

      //     return GestureDetector(
      //       onTap: () {
      //         _audioEngine.lightImpact();
      //         HapticFeedback.selectionClick();
      //         setState(() {
      //           _activeFilter = item.$1;
      //         });
      //       },
      //       child: AnimatedContainer(
      //         duration: const Duration(milliseconds: 200),
      //         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      //         decoration: BoxDecoration(
      //           color:
      //               isSelected
      //                   ? (isDark ? Colors.amberAccent : primaryColor)
      //                   : (isDark ? const Color(0xFF1E1938) : Colors.white),
      //           borderRadius: BorderRadius.circular(16),
      //           border: Border.all(
      //             color:
      //                 isSelected
      //                     ? (isDark ? Colors.amberAccent : primaryColor)
      //                     : (isDark
      //                         ? Colors.white.withAlpha(30)
      //                         : Colors.black12),
      //             width: 1.5,
      //           ),
      //           boxShadow:
      //               isSelected
      //                   ? [
      //                     BoxShadow(
      //                       color: (isDark ? Colors.amberAccent : primaryColor)
      //                           .withAlpha(90),
      //                       blurRadius: 8,
      //                       offset: const Offset(0, 2),
      //                     ),
      //                   ]
      //                   : [
      //                     BoxShadow(
      //                       color: Colors.black.withAlpha(isDark ? 30 : 10),
      //                       blurRadius: 4,
      //                       offset: const Offset(0, 1),
      //                     ),
      //                   ],
      //         ),
      //         child: Row(
      //           mainAxisSize: MainAxisSize.min,
      //           children: [
      //             if (item.$3 != null) ...[
      //               Text(item.$3!, style: const TextStyle(fontSize: 13)),
      //               const SizedBox(width: 5),
      //             ],
      //             Text(
      //               item.$2,
      //               style: TextStyle(
      //                 fontSize: 12,
      //                 fontWeight:
      //                     isSelected ? FontWeight.w900 : FontWeight.w700,
      //                 color:
      //                     isSelected
      //                         ? (isDark ? Colors.black : Colors.white)
      //                         : (isDark ? Colors.white70 : Colors.black87),
      //                 letterSpacing: 0.3,
      //               ),
      //             ),
      //           ],
      //         ),
      //       ),
      //     );
      //   },
      // ),
    );
  }

  Widget _buildHeroTrendingDeckCard(Deck deck, bool isDark) {
    final isSelected = _selectedDeckIds.contains(deck.id);
    final isFav = _favoriteDeckIds.contains(deck.id);
    final isLight = _isLightGradient(deck);

    final titleColor = isLight ? const Color(0xFF1E1430) : Colors.white;
    final titleShadow =
        isLight
            ? const [
              Shadow(color: Colors.white, blurRadius: 4, offset: Offset(0, 1)),
            ]
            : const [
              Shadow(
                color: Colors.black87,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ];

    final descColor =
        isLight
            ? const Color(0xFF2E2442).withAlpha(230)
            : Colors.white.withAlpha(220);

    final badgeBg =
        isLight
            ? const Color(0xFF1E1430).withAlpha(230)
            : Colors.black.withAlpha(180);

    final iconBoxBg =
        isLight ? Colors.white.withAlpha(200) : Colors.black.withAlpha(45);
    final iconBoxBorder =
        isLight ? Colors.black.withAlpha(35) : Colors.white.withAlpha(70);

    return BouncyGameButton(
      onTap: () => _selectDeck(deck),
      onLongPress: () => _showDeckDescriptionModal(deck),
      child: Container(
        constraints: const BoxConstraints(minHeight: 156),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: deck.gradient.toFlutterGradient(),
          border:
              isSelected
                  ? Border.all(color: Colors.amberAccent, width: 3.5)
                  : Border.all(
                    color:
                        isLight
                            ? Colors.black.withAlpha(40)
                            : Colors.white.withAlpha(120),
                    width: 2.0,
                  ),
          boxShadow: [
            BoxShadow(
              color: isDark ? const Color(0xFF0C091A) : Colors.black45,
              offset: const Offset(0, 6),
              blurRadius: 0,
            ),
            if (isSelected)
              BoxShadow(
                color: Colors.amberAccent.withAlpha(160),
                blurRadius: 18,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              // Gloss Strip
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withAlpha(isLight ? 80 : 60),
                        Colors.white.withAlpha(0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),

              // Top Left Badges: Selection Checkmark + Trending Now
              Positioned(
                top: 10,
                left: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.all(5),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(200),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.amberAccent,
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black38,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          CupertinoIcons.checkmark_circle_fill,
                          size: 14,
                          color: Colors.amberAccent,
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.amberAccent,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amberAccent.withAlpha(90),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text("🔥", style: TextStyle(fontSize: 12)),
                          SizedBox(width: 4),
                          Text(
                            "TRENDING NOW",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Colors.amberAccent,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Top Right Action (Favourite only)
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () => _toggleFavorite(deck),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(140),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            isFav
                                ? const Color(0xFFFF4081)
                                : Colors.white.withAlpha(100),
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      isFav ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                      color: isFav ? const Color(0xFFFF4081) : Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),

              // Center / Hero Content
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 44, 16, 12),
                child: Row(
                  children: [
                    // Big Icon Box
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: iconBoxBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: iconBoxBorder, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        deck.icon.isNotEmpty ? deck.icon : "🎴",
                        style: const TextStyle(fontSize: 42),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Deck Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            deck.name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: titleColor,
                              letterSpacing: 0.8,
                              shadows: titleShadow,
                            ),
                          ),
                          if (deck.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              deck.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: descColor,
                                height: 1.2,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                        ],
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

  Widget _buildDeckCard(Deck deck, bool isDark) {
    final isSelected = _selectedDeckIds.contains(deck.id);
    final isFav = _favoriteDeckIds.contains(deck.id);
    final isLight = _isLightGradient(deck);

    final titleColor = isLight ? const Color(0xFF1E1430) : Colors.white;
    final titleShadow =
        isLight
            ? const [
              Shadow(color: Colors.white, blurRadius: 4, offset: Offset(0, 1)),
            ]
            : const [
              Shadow(
                color: Colors.black87,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ];

    // final wordChipBg =
    //     isLight
    //         ? const Color(0xFF1E1430).withAlpha(220)
    //         : Colors.black.withAlpha(110);

    return BouncyGameButton(
      onTap: () => _selectDeck(deck),
      onLongPress: () => _showDeckDescriptionModal(deck),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: deck.gradient.toFlutterGradient(),
          border:
              isSelected
                  ? Border.all(color: Colors.amberAccent, width: 3.5)
                  : Border.all(
                    color:
                        isLight
                            ? Colors.black.withAlpha(35)
                            : Colors.white.withAlpha(90),
                    width: 2.0,
                  ),
          boxShadow: [
            // 3D Dark Bottom Bevel Offset (Supercell Style)
            BoxShadow(
              color: isDark ? const Color(0xFF0C091A) : Colors.black45,
              offset: const Offset(0, 6),
              blurRadius: 0,
            ),
            if (isSelected)
              BoxShadow(
                color: Colors.amberAccent.withAlpha(160),
                blurRadius: 18,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              // Top High-Gloss Highlight Reflection Strip
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 36,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withAlpha(isLight ? 75 : 55),
                        Colors.white.withAlpha(0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),

              // Top Left Selection Status Badge
              if (isSelected)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(200),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black38,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: 14,
                      color: Colors.amberAccent,
                    ),
                  ),
                ),

              // Top Right Action (Favourite only)
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () => _toggleFavorite(deck),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(130),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            isFav
                                ? const Color(0xFFFF4081)
                                : Colors.white.withAlpha(90),
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      isFav ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                      color: isFav ? const Color(0xFFFF4081) : Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),

              // Center Content: Emoji & Name
              Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10.0, 26.0, 10.0, 10.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        deck.icon.isNotEmpty ? deck.icon : "🎴",
                        style: const TextStyle(fontSize: 38),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        deck.name.toUpperCase(),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: titleColor,
                          letterSpacing: 0.6,
                          shadows: titleShadow,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleRefreshDecks() async {
    _audioEngine.extraLightImpact();
    final isOnline = await _deckRepository.hasInternetConnection();
    if (!isOnline) {
      if (mounted) {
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

    try {
      final success = await _deckRepository.syncFromFirestore();
      final updated = _deckRepository.getDecksFromHive();
      if (updated.isNotEmpty) {
        _applyDecks(updated);
      }
      if (mounted && success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Decks updated from cloud! 🎉"),
            backgroundColor: Color(0xFF00E676),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('[HomeScreen] Pull-to-refresh error: $e');
    }
  }

  Widget _buildGridView(bool isDark) {
    final filtered = _filteredDecks;
    if (filtered.isEmpty) {
      return RefreshIndicator(
        color: Colors.amberAccent,
        backgroundColor: isDark ? const Color(0xFF1E1938) : Colors.white,
        onRefresh: _handleRefreshDecks,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("🎴", style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 8),
                    Text(
                      "No decks found",
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (_activeFilter != DeckSortFilter.all) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          _audioEngine.lightImpact();
                          setState(() {
                            _activeFilter = DeckSortFilter.all;
                          });
                        },
                        child: const Text("Show All Decks"),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final bool showHero =
        filtered.isNotEmpty &&
        filtered.first.isTrending &&
        (_activeFilter == DeckSortFilter.all ||
            _activeFilter == DeckSortFilter.trending);

    final heroDeck = showHero ? filtered.first : null;
    final gridDecks = showHero ? filtered.sublist(1) : filtered;

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return RefreshIndicator(
      color: Colors.amberAccent,
      backgroundColor: isDark ? const Color(0xFF1E1938) : Colors.white,
      onRefresh: _handleRefreshDecks,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          if (heroDeck != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: _buildHeroTrendingDeckCard(heroDeck, isDark),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: textScale > 1.1 ? 0.80 : 0.88,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final deck = gridDecks[index];
                return _buildDeckCard(deck, isDark);
              }, childCount: gridDecks.length),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 36)),
        ],
      ),
    );
  }

  // --- STICKY ACTION HUD ---
  Widget _buildStickyActionHUD(bool isDark) {
    final activeDeck = _activeDeck;
    final primaryGlowColor =
        isDark ? AppTheme.darkPrimaryColor : AppTheme.lightPrimaryColor;
    final hudSurface = isDark ? const Color(0xFF1A1A1E) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withAlpha(25) : Colors.black.withAlpha(20);

    final deckName =
        activeDeck.name.trim().isNotEmpty
            ? activeDeck.name.trim().toUpperCase()
            : "DECK";

    final isCompactWidth = MediaQuery.sizeOf(context).width < 360;

    final modeToggle = Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF26262B) : const Color(0xFFEFEFEF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: BouncyGameButton(
                onTap: () => _switchGameMode(false),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        !_isTeamMode ? primaryGlowColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        "1 vs ALL",
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color:
                              !_isTeamMode
                                  ? Colors.black
                                  : (isDark
                                      ? Colors.white60
                                      : Colors.black54),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: BouncyGameButton(
                onTap: () => _switchGameMode(true),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _isTeamMode ? Colors.amber : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        "TEAM",
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color:
                              _isTeamMode
                                  ? Colors.black
                                  : (isDark
                                      ? Colors.white60
                                      : Colors.black54),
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
    );

    final timerDropdown = _buildDropdownPill<int>(
      icon: CupertinoIcons.timer_fill,
      value: _gameDuration,
      label: "${_gameDuration}s",
      items:
          _timeOptions.map((sec) {
            return DropdownMenuItem<int>(value: sec, child: Text("${sec}s"));
          }).toList(),
      onChanged: (newTime) {
        if (newTime != null) {
          _audioEngine.extraLightImpact();
          setState(() => _gameDuration = newTime);
          _storageService.setGameDuration(newTime);
        }
      },
      isDark: isDark,
    );

    final roundDropdown =
        _isTeamMode
            ? _buildDropdownPill<int>(
              icon: CupertinoIcons.flag_fill,
              value: _teamRounds,
              label: "$_teamRounds Rds",
              items:
                  _roundOptions.map((rounds) {
                    return DropdownMenuItem<int>(
                      value: rounds,
                      child: Text("$rounds Rds"),
                    );
                  }).toList(),
              onChanged: (newRounds) {
                if (newRounds != null) {
                  _audioEngine.extraLightImpact();
                  setState(() => _teamRounds = newRounds);
                  _storageService.setTeamRounds(newRounds);
                }
              },
              isDark: isDark,
            )
            : null;

    final shuffleButton = BouncyGameButton(
      onTap: _handleShuffleDeck,
      tooltipMessage: "Get Random Deck",
      child: Container(
        height: 42,
        width: 44,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF26262B) : const Color(0xFFEFEFEF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.amberAccent.withAlpha(isDark ? 160 : 200),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.amberAccent.withAlpha(isDark ? 30 : 20),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Text("🎲", style: TextStyle(fontSize: 22)),
      ),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: hudSurface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 90 : 30),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Wraps onto 2 rows on <360dp phones; single row on >=360dp
          if (isCompactWidth) ...[
            Row(
              children: [
                Expanded(child: modeToggle),
                const SizedBox(width: 8),
                shuffleButton,
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: timerDropdown),
                if (roundDropdown != null) ...[
                  const SizedBox(width: 8),
                  Expanded(child: roundDropdown),
                ],
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(flex: 4, child: modeToggle),
                const SizedBox(width: 8),
                Expanded(flex: _isTeamMode ? 3 : 4, child: timerDropdown),
                if (roundDropdown != null) ...[
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: roundDropdown),
                ],
                const SizedBox(width: 8),
                shuffleButton,
              ],
            ),
          if (_isTeamMode) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _openTeamCustomization,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color:
                      isDark
                          ? const Color(0xFF261F47)
                          : Colors.amber.withAlpha(30),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.amber.withAlpha(120),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '${_storageService.teamCyanEmoji} ${_storageService.teamCyanName}',
                            style: TextStyle(
                              color: AppTheme.teamAColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            'vs',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            '${_storageService.teamMagentaEmoji} ${_storageService.teamMagentaName}',
                            style: TextStyle(
                              color: AppTheme.teamBColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    ),
                    const SizedBox(width: 5),
                    BouncyGameButton(
                      onTap: _openTeamCustomization,
                      child: Icon(
                        CupertinoIcons.pencil_circle_fill,
                        size: 20,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Row 2: Massive "PLAY [SELECTED DECK]" Button (Full Width)
          BouncyGameButton(
            onTap: _handleStartGame,
            child: Container(
              height: 62,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFEA00), Color(0xFFFF9100)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [
                  // Solid 3D Dark Bottom Push Bevel
                  BoxShadow(color: Color(0xFF8E4800), offset: Offset(0, 5)),
                  BoxShadow(
                    color: Colors.amberAccent,
                    blurRadius: 16,
                    spreadRadius: -2,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "PLAY $deckName",
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        CupertinoIcons.play_arrow_solid,
                        color: Colors.black,
                        size: 20,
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

  // --- Dropdown Pill Widget ---
  Widget _buildDropdownPill<T>({
    required IconData icon,
    required T value,
    required String label,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    required bool isDark,
  }) {
    final hudSurface = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withAlpha(25) : Colors.black.withAlpha(20);
    final textColor = isDark ? Colors.white : Colors.black;

    return Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: hudSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow:
            isDark
                ? []
                : [
                  BoxShadow(
                    color: Colors.black.withAlpha(10),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          icon: Icon(
            CupertinoIcons.chevron_down,
            color: textColor.withAlpha(220),
            size: 16,
          ),
          dropdownColor: isDark ? const Color(0xFF242424) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          isExpanded: true,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: textColor,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _SurpriseMeDialog extends StatefulWidget {
  final List<Deck> decks;
  final GameAudioEngine audioEngine;
  final ValueChanged<Deck> onSelectDeck;
  final ValueChanged<Deck> onPlayDeck;

  const _SurpriseMeDialog({
    required this.decks,
    required this.audioEngine,
    required this.onSelectDeck,
    required this.onPlayDeck,
  });

  @override
  State<_SurpriseMeDialog> createState() => _SurpriseMeDialogState();
}

class _SurpriseMeDialogState extends State<_SurpriseMeDialog>
    with SingleTickerProviderStateMixin {
  bool _isShuffling = true;
  Deck? _chosenDeck;
  Deck? _displayDeck;
  Timer? _shuffleTimer;
  late AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat();
    _startShuffleAnimation();
  }

  @override
  void dispose() {
    _shuffleTimer?.cancel();
    _spinController.dispose();
    super.dispose();
  }

  void _startShuffleAnimation() {
    if (widget.decks.isEmpty) return;

    setState(() {
      _isShuffling = true;
    });
    widget.audioEngine.extraLightImpact();

    int tickCount = 0;
    const maxTicks = 16;
    final random = Random();

    _shuffleTimer?.cancel();
    _shuffleTimer = Timer.periodic(const Duration(milliseconds: 75), (timer) {
      tickCount++;
      if (!mounted) {
        timer.cancel();
        return;
      }

      final randomIndex = random.nextInt(widget.decks.length);
      setState(() {
        _displayDeck = widget.decks[randomIndex];
      });

      if (tickCount >= maxTicks) {
        timer.cancel();
        final finalDeck = DeckRandomizer.pickWeightedRandomDeck(widget.decks);
        widget.onSelectDeck(finalDeck);

        setState(() {
          _chosenDeck = finalDeck;
          _displayDeck = finalDeck;
          _isShuffling = false;
        });
        widget.audioEngine.lightImpact();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeDeck =
        _displayDeck ?? (widget.decks.isNotEmpty ? widget.decks.first : null);
    final deckColor = activeDeck?.themeColor ?? AppTheme.lightPrimaryColor;

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF191430) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(
          color:
              isDark
                  ? Colors.amberAccent.withAlpha(100)
                  : Colors.amber.shade700,
          width: 2.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withAlpha(40),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 1.5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Surprise Me",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color:
                              isDark ? Colors.white : const Color(0xFF1E1938),
                        ),
                      ),
                      Text(
                        _isShuffling
                            ? "Shuffling deck cards..."
                            : "Deck selected!",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              isDark
                                  ? Colors.amberAccent
                                  : Colors.amber.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    CupertinoIcons.xmark,
                    color: isDark ? Colors.white60 : Colors.black54,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Card Shuffle Preview Container
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    deckColor.withAlpha(isDark ? 90 : 50),
                    deckColor.withAlpha(isDark ? 40 : 20),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                border: Border.all(color: deckColor.withAlpha(180), width: 2.0),
                boxShadow: [
                  BoxShadow(
                    color: deckColor.withAlpha(50),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isShuffling) ...[
                    // Shuffling Animation State
                    RotationTransition(
                      turns: Tween(
                        begin: 0.0,
                        end: 0.0,
                      ).animate(_spinController),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.withAlpha(30),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          activeDeck?.icon.isNotEmpty == true
                              ? activeDeck!.icon
                              : "🎴",
                          style: const TextStyle(fontSize: 48),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      activeDeck?.name.toUpperCase() ?? "SHUFFLING...",
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: isDark ? Colors.white : Colors.black,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color:
                                isDark
                                    ? Colors.amberAccent
                                    : Colors.amber.shade800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Picking a random deck...",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 14),
                    Text(
                      _chosenDeck?.icon.isNotEmpty == true
                          ? _chosenDeck!.icon
                          : "🎴",
                      style: const TextStyle(fontSize: 52),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _chosenDeck?.name.toUpperCase() ?? "",
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: isDark ? Colors.white : const Color(0xFF0F0C1C),
                        letterSpacing: 1.0,
                      ),
                    ),
                    if (_chosenDeck?.description != null &&
                        _chosenDeck!.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        _chosenDeck!.description,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              isDark ? Colors.white70 : const Color(0xFF5A6072),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons: Shuffle Again vs Play
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isShuffling ? null : _startShuffleAnimation,
                    icon: const Icon(CupertinoIcons.refresh, size: 18),
                    label: const Text(
                      "SHUFFLE AGAIN",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? Colors.white : Colors.black,
                      side: BorderSide(
                        color: isDark ? Colors.white38 : Colors.black26,
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        _isShuffling || _chosenDeck == null
                            ? null
                            : () => widget.onPlayDeck(_chosenDeck!),
                    icon: const Icon(CupertinoIcons.play_fill, size: 18),
                    label: const Text(
                      "PLAY",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      elevation: 4,
                      shadowColor: Colors.amber.withAlpha(120),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
