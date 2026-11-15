import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_up/blocs/deck/deck_state.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/data/sync/deck_sync_service.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';

class DeckCubit extends Cubit<DeckState> {
  final GameStorageService storageService;
  final DeckSyncService syncService;

  Box<DeckHive>? _decksBox;
  StreamSubscription<BoxEvent>? _boxSubscription;

  DeckCubit({
    required this.storageService,
    DeckSyncService? syncService,
  })  : syncService = syncService ?? DeckSyncService(),
        super(DeckLoadingState());

  Future<void> loadDecks() async {
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);

    final decks = _getSortedDecksFromBox();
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

    emit(DeckLoadedState(
      decks: decks,
      selectedDeckIds: selectedDeckIds,
      focusedIndex: 0,
      syncStatus: SyncStatus.idle,
    ));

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

      emit(current.copyWith(
        decks: decks,
        selectedDeckIds: updatedSelected,
        focusedIndex: safeFocusedIndex,
      ));
    }
  }

  List<Deck> _getSortedDecksFromBox() {
    if (_decksBox == null || !_decksBox!.isOpen) return [];

    final list = _decksBox!.values
        .where((hive) => hive.isAvailable)
        .map((hive) => DeckMapper.fromHive(hive))
        .toList();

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

    final result = await syncService.checkForUpdates(force: force);

    if (result.error != null) {
      emit(current.copyWith(
        syncStatus: SyncStatus.error,
        errorMessage: result.error,
      ));
      return;
    }

    final isOffline = await _isNetworkOffline();

    if (result.skipped) {
      if (isOffline) {
        emit(current.copyWith(syncStatus: SyncStatus.offline));
      } else {
        emit(current.copyWith(
          syncStatus: SyncStatus.upToDate,
          lastCheckedAt: DateTime.now(),
        ));
      }
      return;
    }

    if (result.decksAdded > 0 || result.decksUpdated > 0) {
      final refreshedDecks = _getSortedDecksFromBox();
      final totalUpdated = result.decksAdded + result.decksUpdated;
      emit(current.copyWith(
        decks: refreshedDecks,
        syncStatus: SyncStatus.updated,
        decksUpdatedCount: totalUpdated,
        lastCheckedAt: DateTime.now(),
      ));
    } else {
      emit(current.copyWith(
        syncStatus: SyncStatus.upToDate,
        lastCheckedAt: DateTime.now(),
      ));
    }
  }

  Future<bool> _isNetworkOffline() async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      return connectivity.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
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
