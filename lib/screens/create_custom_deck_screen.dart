import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/utils/deck_validation.dart';
import 'package:guess_up/widgets/ambient_background.dart';
import 'package:guess_up/widgets/bouncy_game_button.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CreateCustomDeckScreen extends StatefulWidget {
  final Deck? existingDeck;
  const CreateCustomDeckScreen({super.key, this.existingDeck});

  @override
  State<CreateCustomDeckScreen> createState() => _CreateCustomDeckScreenState();
}

class _CreateCustomDeckScreenState extends State<CreateCustomDeckScreen> {
  final GameAudioEngine _audioEngine = GameAudioEngine();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _wordsInputController = TextEditingController();
  final TextEditingController _customEmojiController = TextEditingController();

  String _selectedIcon = '✏️';
  late String _startColorHex;
  late String _endColorHex;
  List<String> _words = [];
  bool _isModified = false;

  final List<Map<String, String>> _gradientPresets = [
    {'name': 'Gold Arcade', 'start': '#FFEA00', 'end': '#FF9100'},
    {'name': 'Emerald Neon', 'start': '#00E676', 'end': '#00897B'},
    {'name': 'Cyber Cyan', 'start': '#00E5FF', 'end': '#00838F'},
    {'name': 'Cosmic Violet', 'start': '#E040FB', 'end': '#4A148C'},
    {'name': 'Crimson Blaze', 'start': '#FF1744', 'end': '#880E4F'},
    {'name': 'Sunset Orange', 'start': '#FF6D00', 'end': '#DD2C00'},
    {'name': 'Electric Indigo', 'start': '#536DFE', 'end': '#1A237E'},
    {'name': 'Midnight Dark', 'start': '#3F51B5', 'end': '#121212'},
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    if (widget.existingDeck != null) {
      _titleController.text = widget.existingDeck!.name;
      _selectedIcon = widget.existingDeck!.icon;
      _startColorHex = widget.existingDeck!.mainColorHex;
      _endColorHex = widget.existingDeck!.gradientEndColorHex;
      _words = List.from(widget.existingDeck!.words);
      _wordsInputController.text = _words.join('\n');
    } else {
      final presets = List<Map<String, String>>.from(_gradientPresets)
        ..shuffle();
      _startColorHex = presets.first['start']!;
      _endColorHex = presets.first['end']!;
    }
    _customEmojiController.text = _selectedIcon;
    _markInitialState();
  }

  void _markInitialState() {
    _isModified = false;
    _titleController.addListener(_onChange);
    _wordsInputController.addListener(_onChange);
    _customEmojiController.addListener(_onChange);
  }

  void _onChange() {
    if (!_isModified) {
      setState(() => _isModified = true);
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_onChange);
    _wordsInputController.removeListener(_onChange);
    _customEmojiController.removeListener(_onChange);
    _titleController.dispose();
    _wordsInputController.dispose();
    _customEmojiController.dispose();
    super.dispose();
  }

  Color _parseColor(String hex, Color fallback) {
    try {
      String clean = hex.replaceAll('#', '').replaceAll('0x', '');
      if (clean.length == 6) clean = 'FF$clean';
      return Color(int.parse(clean, radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  void _syncWordsFromInput(String text) {
    final parsed =
        text
            .split(RegExp(r'[,\n]'))
            .map((w) => w.trim())
            .where((w) => w.isNotEmpty)
            .toList();

    setState(() {
      _words = parsed;
    });
  }

  Future<void> _saveDeck() async {
    final title = _titleController.text.trim();
    final validation = DeckValidation.validateDeck(
      name: title,
      description: "",
      words: _words,
    );
    if (!validation.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation.errors.first),
          duration: const Duration(milliseconds: 300),
        ),
      );
      return;
    }

    final slug = Deck.slugify(title);
    final rawId =
        widget.existingDeck?.id ??
        (slug.isNotEmpty
            ? slug
            : 'deck-${DateTime.now().millisecondsSinceEpoch}');
    final deckId =
        Deck.deckIdPattern.hasMatch(rawId)
            ? rawId
            : 'custom-${DateTime.now().millisecondsSinceEpoch}';

    final deck = Deck(
      id: deckId,
      name: title,
      description: "",
      icon: _selectedIcon.trim().isNotEmpty ? _selectedIcon.trim() : "🎴",
      gradient: DeckGradient(
        type: GradientType.linear,
        begin: 'topLeft',
        end: 'bottomRight',
        colors: [
          DeckMapper.hexToArgb(_startColorHex),
          DeckMapper.hexToArgb(_endColorHex),
        ],
      ),
      isAvailable: true,
      isTrending: false,
      sortOrder: 0,
      words: _words,
      version: widget.existingDeck?.version ?? 1,
    );

    final decksBox = await Hive.openBox<DeckHive>(HiveBoxes.decks);
    await decksBox.put(deck.id, DeckMapper.toHive(deck));
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  String _buildAiPrompt() {
    final topic =
        _titleController.text.trim().isNotEmpty
            ? _titleController.text.trim()
            : '<deck name or topic>';
    return 'Generate a custom deck for the party charades / forehead-guessing game "Bujho" (like Heads Up) on the topic: "$topic".\n\n'
        'Return:\n'
        '1. A single matching emoji for this deck.\n'
        '2. 25 to 30 fun, recognizable, actable/guessable words or short phrases (1-3 words max each), separated by commas or new lines, with no numbering or extra commentary.';
  }

  Future<void> _copyAiPrompt() async {
    _audioEngine.mediumImpact();
    await Clipboard.setData(ClipboardData(text: _buildAiPrompt()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'AI prompt copied! Paste it into ChatGPT, Gemini, or Claude.',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showTutorialDialog(bool isDark, Color textColor) {
    _audioEngine.lightImpact();
    final dialogBg = isDark ? const Color(0xFF1E1938) : Colors.white;
    final borderColor = isDark ? Colors.white24 : Colors.black12;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: dialogBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: AppTheme.goldAccentColor.withAlpha(140),
              width: 1.5,
            ),
          ),
          title: Row(
            children: [
              const Text('✨', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'HOW IT WORKS & AI PROMPT',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    color: textColor,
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
                  '• Saved on your device only (not uploaded to any server). Community deck publishing is coming soon!\n'
                  '• 1. Enter a Deck Title.\n'
                  '• 2. Copy the AI prompt & paste it into ChatGPT, Gemini, or Claude.\n'
                  '• 3. Paste the returned emoji & words and tap Save.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: textColor.withAlpha(210),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? const Color(0xFF130E26)
                            : const Color(0xFFF4F6FC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    _buildAiPrompt(),
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: textColor.withAlpha(215),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: BouncyGameButton(
                    onTap: _copyAiPrompt,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: AppTheme.goldAccentColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.copy_rounded,
                            size: 16,
                            color: Colors.black,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'COPY AI PROMPT',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: Colors.black,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'GOT IT',
                style: TextStyle(
                  color: textColor.withAlpha(180),
                  fontWeight: FontWeight.w900,
                ),
              ),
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

    final startColor = _parseColor(_startColorHex, const Color(0xFFFFC107));
    final endColor = _parseColor(_endColorHex, const Color(0xFFFF8F00));
    final textColor =
        isDark ? AppTheme.darkTextColor : AppTheme.lightAccentColor;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: AmbientBackground(
        ambientColor: const Color(0xFFFFEA00),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 8.0,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BouncyGameButton(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color:
                                isDark ? const Color(0xFF261F47) : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? Colors.white24 : Colors.black12,
                            ),
                          ),
                          child: Icon(
                            CupertinoIcons.chevron_back,
                            size: 18,
                            color: textColor,
                          ),
                        ),
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.existingDeck != null
                                ? "EDIT DECK"
                                : "CREATE DECK",
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.0,
                              color: textColor,
                            ),
                          ),
                        ),
                      ),
                      BouncyGameButton(
                        onTap: () => _showTutorialDialog(isDark, textColor),
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color:
                                isDark ? const Color(0xFF261F47) : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? Colors.white24 : Colors.black12,
                            ),
                          ),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // 1. LIVE 3D DECK CARD PREVIEW BANNER
                      Center(
                        child: Container(
                          width: 170,
                          height: 190,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: LinearGradient(
                              colors: [startColor, endColor],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            border: Border.all(
                              color: AppTheme.goldAccentColor,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    isDark
                                        ? const Color(0xFF0C091A)
                                        : Colors.black45,
                                offset: const Offset(0, 6),
                              ),
                              BoxShadow(
                                color: startColor.withAlpha(120),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(21),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 36,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.white.withAlpha(50),
                                          Colors.white.withAlpha(0),
                                        ],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      ),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _selectedIcon.isNotEmpty
                                              ? _selectedIcon
                                              : "🎴",
                                          style: const TextStyle(fontSize: 42),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _titleController.text.isNotEmpty
                                              ? _titleController.text
                                                  .toUpperCase()
                                              : "NEW DECK",
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            shadows: [
                                              Shadow(
                                                color: Colors.black45,
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 2. DECK TITLE INPUT
                      _buildInputLabel("DECK TITLE", isDark),
                      const SizedBox(height: 6),
                      _buildTextFieldContainer(
                        isDark: isDark,
                        child: TextField(
                          controller: _titleController,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                          decoration: InputDecoration(
                            hintText: "e.g., Family Jokes, Movie Trivia...",
                            hintStyle: TextStyle(
                              color: textColor.withAlpha(120),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 3. KEYBOARD EMOJI INPUT
                      _buildInputLabel(
                        "DECK EMOJI ICON (SINGLE EMOJI)",
                        isDark,
                      ),
                      const SizedBox(height: 6),
                      _buildTextFieldContainer(
                        isDark: isDark,
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _customEmojiController,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                                decoration: InputDecoration(
                                  hintText: "Type any emoji from keyboard...",
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: textColor.withAlpha(120),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  border: InputBorder.none,
                                  counterText: "",
                                ),
                                maxLength: 1,
                                maxLengthEnforcement:
                                    MaxLengthEnforcement.enforced,
                                onChanged: (val) {
                                  if (val.trim().isNotEmpty) {
                                    setState(() {
                                      _selectedIcon = val.trim();
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      const SizedBox(height: 18),

                      // 5. WORDS LIST INPUT (MULTI-LINE TEXT BOX)
                      const SizedBox(height: 6),

                      // 5. WORDS LIST INPUT (MULTI-LINE TEXT BOX)
                      _buildInputLabel(
                        "DECK WORDS (ENTER WORDS SEPARATED BY NEWLINE OR COMMA)",
                        isDark,
                      ),
                      const SizedBox(height: 6),
                      _buildTextFieldContainer(
                        isDark: isDark,
                        child: TextField(
                          controller: _wordsInputController,
                          minLines: 5,
                          maxLines: 10,
                          keyboardType: TextInputType.multiline,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: textColor,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                "Type or paste words here...\n\ne.g.,\nBatman\nSuperman\nIronman",
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: textColor.withAlpha(120),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                          onChanged: _syncWordsFromInput,
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),

                // Save Action Button
                BouncyGameButton(
                  onTap: _saveDeck,
                  child: Container(
                    height: 54,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFEA00), Color(0xFFFF9100)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 2.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF8E4800),
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        "SAVE DECK",
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label, bool isDark) {
    return Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 10,
        letterSpacing: 1.2,
        color: isDark ? Colors.white60 : Colors.black54,
      ),
    );
  }

  Widget _buildTextFieldContainer({
    required bool isDark,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1938) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.black12,
          width: 1.5,
        ),
      ),
      child: child,
    );
  }
}
