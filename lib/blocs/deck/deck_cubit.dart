import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_up/blocs/deck/deck_state.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/data/repositories/deck_repository.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';

class DeckCubit extends Cubit<DeckState> {
  final GameStorageService storageService;
  final DeckRepository _deckRepository;

  Box<DeckHive>? _decksBox;
  StreamSubscription<BoxEvent>? _boxSubscription;

  DeckCubit({required this.storageService, DeckRepository? deckRepository})
    : _deckRepository = deckRepository ?? DeckRepository(),
      super(DeckLoadingState());

  Future<void> loadDecks() async {
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);

    List<Deck> decks = _getSortedDecksFromBox();
    if (decks.isEmpty) {
      decks = _sortDecks(await _deckRepository.loadDecks());
    }

    final persistedIds = storageService.getLastDeckIds().toSet();

    final Set<String> selectedDeckIds = <String>{};
    for (final id in persistedIds) {
      if (decks.any((d) => d.id == id)) {
        selectedDeckIds.add(id);
      }
    }

    if (selectedDeckIds.isEmpty && decks.isNotEmpty) {
      selectedDeckIds.add(decks.first.id);
      await storageService.setLastDeckIds([decks.first.id]);
    }

    emit(
      DeckLoadedState(
        decks: decks,
        selectedDeckIds: selectedDeckIds,
        focusedIndex: 0,
        syncStatus: SyncStatus.idle,
      ),
    );

    _boxSubscription?.cancel();
    _boxSubscription = _decksBox!.watch().listen((_) {
      reloadFromHive();
    });
  }

  void reloadFromHive() {
    if (_decksBox == null || !_decksBox!.isOpen) return;

    final decks = _getSortedDecksFromBox();
    if (state is DeckLoadedState) {
      final current = state as DeckLoadedState;
      final updatedSelected = Set<String>.from(current.selectedDeckIds)
        ..removeWhere((id) => !decks.any((d) => d.id == id));

      if (updatedSelected.isEmpty && decks.isNotEmpty) {
        updatedSelected.add(decks.first.id);
      }

      final safeFocusedIndex = current.focusedIndex.clamp(
        0,
        decks.isNotEmpty ? decks.length - 1 : 0,
      );

      emit(
        current.copyWith(
          decks: decks,
          selectedDeckIds: updatedSelected,
          focusedIndex: safeFocusedIndex,
        ),
      );
    }
  }

  List<Deck> _getSortedDecksFromBox() {
    if (_decksBox == null || !_decksBox!.isOpen) return [];

    final list =
        _decksBox!.values
            .where((hive) => hive.isAvailable)
            .map((hive) => DeckMapper.fromHive(hive))
            .toList();

    return _sortDecks(list);
  }

  List<Deck> _sortDecks(List<Deck> decks) {
    final list = List<Deck>.from(decks);
    list.sort((a, b) {
      if (a.isTrending != b.isTrending) return a.isTrending ? -1 : 1;
      if (a.sortOrder != b.sortOrder) return a.sortOrder.compareTo(b.sortOrder);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  Future<void> syncDecks({bool force = false}) async {
    if (state is! DeckLoadedState) return;

    final current = state as DeckLoadedState;
    emit(current.copyWith(syncStatus: SyncStatus.checking, errorMessage: null));

    final isOnline = await _deckRepository.hasInternetConnection();
    if (!isOnline) {
      emit(current.copyWith(syncStatus: SyncStatus.offline));
      return;
    }

    final synced = await _deckRepository.syncFromFirestore();
    if (!synced) {
      emit(
        current.copyWith(
          syncStatus: SyncStatus.error,
          errorMessage: 'Failed to sync decks',
        ),
      );
      return;
    }

    final refreshedDecks = _getSortedDecksFromBox();
    emit(
      current.copyWith(
        decks: refreshedDecks.isNotEmpty ? refreshedDecks : current.decks,
        syncStatus: SyncStatus.upToDate,
        lastCheckedAt: DateTime.now(),
      ),
    );
  }

  void setFocusedIndex(int index) {
    if (state is DeckLoadedState) {
      final current = state as DeckLoadedState;
      emit(current.copyWith(focusedIndex: index));
    }
  }

  void toggleDeckSelection(String deckId) {
    if (state is DeckLoadedState) {
      final current = state as DeckLoadedState;
      final selected = Set<String>.from(current.selectedDeckIds);

      if (selected.contains(deckId)) {
        if (selected.length > 1) {
          selected.remove(deckId);
        }
      } else {
        selected.add(deckId);
      }

      storageService.setLastDeckIds(selected.toList());

      emit(current.copyWith(selectedDeckIds: selected));
    }
  }

  @override
  Future<void> close() {
    _boxSubscription?.cancel();
    return super.close();
  }
}
