import 'package:equatable/equatable.dart';
import 'package:guess_up/domain/models/deck.dart';

enum SyncStatus {
  idle,
  checking,
  offline,
  updated,
  upToDate,
  error,
}

abstract class DeckState extends Equatable {
  const DeckState();

  @override
  List<Object?> get props => [];
}

class DeckLoadingState extends DeckState {}

class DeckLoadedState extends DeckState {
  final List<Deck> decks;
  final Set<String> selectedDeckIds;
  final int focusedIndex;
  final SyncStatus syncStatus;
  final int decksUpdatedCount;
  final DateTime? lastCheckedAt;
  final String? errorMessage;

  const DeckLoadedState({
    required this.decks,
    required this.selectedDeckIds,
    this.focusedIndex = 0,
    this.syncStatus = SyncStatus.idle,
    this.decksUpdatedCount = 0,
    this.lastCheckedAt,
    this.errorMessage,
  });

  DeckLoadedState copyWith({
    List<Deck>? decks,
    Set<String>? selectedDeckIds,
    int? focusedIndex,
    SyncStatus? syncStatus,
    int? decksUpdatedCount,
    DateTime? lastCheckedAt,
    String? errorMessage,
  }) {
    return DeckLoadedState(
      decks: decks ?? this.decks,
      selectedDeckIds: selectedDeckIds ?? this.selectedDeckIds,
      focusedIndex: focusedIndex ?? this.focusedIndex,
      syncStatus: syncStatus ?? this.syncStatus,
      decksUpdatedCount: decksUpdatedCount ?? this.decksUpdatedCount,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        decks,
        selectedDeckIds,
        focusedIndex,
        syncStatus,
        decksUpdatedCount,
        lastCheckedAt,
        errorMessage,
      ];
}
