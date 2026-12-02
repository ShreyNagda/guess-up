import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_up/models/team_match_state.dart';
import 'package:guess_up/screens/onboarding_screen.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/widgets/game_top_bar.dart';
import 'package:guess_up/widgets/team_customization_modal.dart';

Widget _wrapWithMediaQuery({
  required Widget child,
  required Size size,
  double textScale = 1.25,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        viewInsets: viewInsets,
      ),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('GameTopBar renders without overflow at 320dp & 1.25x scale', (
    tester,
  ) async {
    final teamState = TeamMatchState(
      isTeamMode: true,
      isTiebreaker: true,
      teamCyanName: 'Super Long Team Name',
    );

    for (final size in [const Size(320, 568), const Size(568, 320)]) {
      await tester.pumpWidget(
        _wrapWithMediaQuery(
          size: size,
          child: GameTopBar(
            score: 12,
            timerProgress: 0.5,
            remainingTime: 5,
            isGamePaused: false,
            onPauseToggle: () {},
            teamMatchState: teamState,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'TeamCustomizationModal renders without overflow with keyboard at 320dp & 1.25x',
    (tester) async {
      await tester.pumpWidget(
        _wrapWithMediaQuery(
          size: const Size(320, 568),
          viewInsets: const EdgeInsets.only(bottom: 240),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 240),
            child: TeamCustomizationModal(
              currentCyanName: 'Team A',
              currentCyanEmoji: '🔥',
              currentMagentaName: 'Team B',
              currentMagentaEmoji: '⚡',
              onSave: (_, _, _, _) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('OnboardingScreen renders without overflow at 320dp & 1.25x', (
    tester,
  ) async {
    for (final size in [const Size(320, 568), const Size(360, 640)]) {
      await tester.pumpWidget(
        _wrapWithMediaQuery(
          size: size,
          child: const OnboardingScreen(isRevisiting: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
  });
}
