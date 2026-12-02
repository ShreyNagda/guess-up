import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/services/team_generator_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/bouncy_game_button.dart';

class TeamCustomizationModal extends StatefulWidget {
  final String currentCyanName;
  final String currentCyanEmoji;
  final String currentMagentaName;
  final String currentMagentaEmoji;
  final Function(
    String cyanName,
    String cyanEmoji,
    String magentaName,
    String magentaEmoji,
  )
  onSave;

  const TeamCustomizationModal({
    super.key,
    required this.currentCyanName,
    required this.currentCyanEmoji,
    required this.currentMagentaName,
    required this.currentMagentaEmoji,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required String currentCyanName,
    required String currentCyanEmoji,
    required String currentMagentaName,
    required String currentMagentaEmoji,
    required Function(
      String cyanName,
      String cyanEmoji,
      String magentaName,
      String magentaEmoji,
    )
    onSave,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: TeamCustomizationModal(
              currentCyanName: currentCyanName,
              currentCyanEmoji: currentCyanEmoji,
              currentMagentaName: currentMagentaName,
              currentMagentaEmoji: currentMagentaEmoji,
              onSave: onSave,
            ),
          ),
    );
  }

  @override
  State<TeamCustomizationModal> createState() => _TeamCustomizationModalState();
}

class _TeamCustomizationModalState extends State<TeamCustomizationModal> {
  late TextEditingController _cyanNameController;
  late TextEditingController _magentaNameController;

  late String _selectedCyanEmoji;
  late String _selectedMagentaEmoji;

  // Exactly 8 curated emojis for team identities
  static const List<String> _poolOf8Emojis = [
    '⚡', // Electric
    '🔥', // Flame
    '🐺', // Wolf
    '🦁', // Lion
    '👑', // Crown
    '🚀', // Rocket
    '🎯', // Target
    '🥊', // Boxing Glove
  ];

  @override
  void initState() {
    super.initState();
    _cyanNameController = TextEditingController(text: widget.currentCyanName);
    _magentaNameController = TextEditingController(
      text: widget.currentMagentaName,
    );

    _selectedCyanEmoji =
        _poolOf8Emojis.contains(widget.currentCyanEmoji)
            ? widget.currentCyanEmoji
            : _poolOf8Emojis[0];

    _selectedMagentaEmoji =
        _poolOf8Emojis.contains(widget.currentMagentaEmoji)
            ? widget.currentMagentaEmoji
            : _poolOf8Emojis[1];

    if (_selectedCyanEmoji == _selectedMagentaEmoji) {
      _selectedMagentaEmoji = _poolOf8Emojis.firstWhere(
        (e) => e != _selectedCyanEmoji,
        orElse: () => _poolOf8Emojis[1],
      );
    }
  }

  @override
  void dispose() {
    _cyanNameController.dispose();
    _magentaNameController.dispose();
    super.dispose();
  }

  String _getRandomEmoji({required String exclude}) {
    final available = _poolOf8Emojis.where((e) => e != exclude).toList();
    if (available.isEmpty) return _poolOf8Emojis[0];
    final random = Random();
    return available[random.nextInt(available.length)];
  }

  void _randomizeCyanTeam() {
    GameAudioEngine().lightImpact();
    final team = TeamGeneratorService.getRandomTeam(
      excludeName: _magentaNameController.text.trim(),
      excludeEmoji: _selectedMagentaEmoji,
    );
    setState(() {
      _cyanNameController.text = team.name;
      _selectedCyanEmoji = _getRandomEmoji(exclude: _selectedMagentaEmoji);
    });
  }

  void _randomizeMagentaTeam() {
    GameAudioEngine().lightImpact();
    final team = TeamGeneratorService.getRandomTeam(
      excludeName: _cyanNameController.text.trim(),
      excludeEmoji: _selectedCyanEmoji,
    );
    setState(() {
      _magentaNameController.text = team.name;
      _selectedMagentaEmoji = _getRandomEmoji(exclude: _selectedCyanEmoji);
    });
  }

  void _randomizeBothTeams() {
    GameAudioEngine().mediumImpact();
    final pair = TeamGeneratorService.getRandomPair();
    final shuffled = List<String>.from(_poolOf8Emojis)..shuffle(Random());
    setState(() {
      _cyanNameController.text = pair.teamCyan.name;
      _selectedCyanEmoji = shuffled[0];
      _magentaNameController.text = pair.teamMagenta.name;
      _selectedMagentaEmoji = shuffled[1];
    });
  }

  void _handleSave() {
    final cyanName =
        _cyanNameController.text.trim().isEmpty
            ? 'Team Cyan'
            : _cyanNameController.text.trim();
    final magentaName =
        _magentaNameController.text.trim().isEmpty
            ? 'Team Magenta'
            : _magentaNameController.text.trim();

    final storage = GameStorageService();
    storage.setTeamCyanName(cyanName);
    storage.setTeamCyanEmoji(_selectedCyanEmoji);
    storage.setTeamMagentaName(magentaName);
    storage.setTeamMagentaEmoji(_selectedMagentaEmoji);

    widget.onSave(
      cyanName,
      _selectedCyanEmoji,
      magentaName,
      _selectedMagentaEmoji,
    );
    GameAudioEngine().lightImpact();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkModalColor : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 160 : 60),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Modal Header
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      GameAudioEngine().lightImpact();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                  Expanded(
                    child: Text(
                      'Customize Teams',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : AppTheme.lightTextColor,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                  ),
                  // Global Quick Randomizer Button
                  BouncyGameButton(
                    onTap: _randomizeBothTeams,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.darkPrimaryColor.withAlpha(
                          isDark ? 50 : 35,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.darkPrimaryColor,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '🎲 RANDOMIZE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color:
                                  isDark
                                      ? AppTheme.darkPrimaryColor
                                      : const Color(0xFFB45309),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Team 1 (Cyan Team) Input Card
              _buildTeamCard(
                title: 'Team 1 (Cyan)',
                color: AppTheme.teamAColor,
                nameController: _cyanNameController,
                selectedEmoji: _selectedCyanEmoji,
                onRandomize: _randomizeCyanTeam,
                isDark: isDark,
              ),

              const SizedBox(height: 16),

              // Team 2 (Magenta Team) Input Card
              _buildTeamCard(
                title: 'Team 2 (Magenta)',
                color: AppTheme.teamBColor,
                nameController: _magentaNameController,
                selectedEmoji: _selectedMagentaEmoji,
                onRandomize: _randomizeMagentaTeam,
                isDark: isDark,
              ),

              const SizedBox(height: 24),

              // Save Button
              BouncyGameButton(
                onTap: _handleSave,
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.darkPrimaryColor,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFCCAC00), offset: Offset(0, 4)),
                    ],
                  ),
                  child: const Text(
                    'SAVE TEAMS',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                      letterSpacing: 0.5,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamCard({
    required String title,
    required Color color,
    required TextEditingController nameController,
    required String selectedEmoji,
    required VoidCallback onRandomize,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 25 : 15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(100), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: color,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ],
              ),
              BouncyGameButton(
                onTap: onRandomize,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withAlpha(isDark ? 40 : 25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color.withAlpha(120)),
                  ),
                  child: Text(
                    '🎲 ROLL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: color,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Team Name Input with stable emoji prefix
          TextField(
            controller: nameController,
            style: TextStyle(
              color: isDark ? Colors.white : AppTheme.lightTextColor,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
            decoration: InputDecoration(
              hintText: 'Enter Team Name',
              hintStyle: TextStyle(
                color: isDark ? Colors.grey[500] : Colors.grey[400],
              ),
              prefixIcon: Container(
                width: 44,
                alignment: Alignment.center,
                child: Text(
                  selectedEmoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF1E2538) : Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: color, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
