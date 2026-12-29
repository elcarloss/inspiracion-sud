import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/logger.dart';
import '../../../domain/entities/inspiration.dart';
import '../../../domain/usecases/get_favorites.dart';
import '../../../domain/usecases/get_inspirations.dart';
import '../../../domain/usecases/toggle_favorite.dart';

part 'favorites_event.dart';
part 'favorites_state.dart';

/// BLoC responsable del sistema de favoritos.
class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  FavoritesBloc({
    required ToggleFavoriteUseCase toggleFavorite,
    required GetFavoritesUseCase getFavorites,
    required GetInspirationsUseCase getInspirations,
  })  : _toggleFavorite = toggleFavorite,
        _getFavorites = getFavorites,
        _getInspirations = getInspirations,
        super(const FavoritesState()) {
    on<FavoritesStarted>(_onStarted);
    on<FavoriteToggled>(_onToggled);
    on<FavoritesUpdated>(_onUpdated);
  }

  static const String _tag = 'FavoritesBloc';

  final ToggleFavoriteUseCase _toggleFavorite;
  final GetFavoritesUseCase _getFavorites;
  final GetInspirationsUseCase _getInspirations;

  Future<void> _onStarted(
    FavoritesStarted event,
    Emitter<FavoritesState> emit,
  ) async {
    emit(state.copyWith(status: FavoritesStatus.loading, clearError: true));
    Log.d(_tag, '_onStarted → loading');
    try {
      // Aseguramos tener las inspiraciones cargadas.
      await _getInspirations();
      final favorites = await _getFavorites();
      final ids = favorites.map((e) => e.id).toSet();
      Log.d(
        _tag,
        '_onStarted → ok items=${favorites.length} ids=${ids.length}',
      );
      emit(state.copyWith(
        status: FavoritesStatus.success,
        items: favorites,
        favoriteIds: ids,
      ));
    } catch (e, st) {
      Log.e(_tag, '_onStarted falló', e, st);
      emit(state.copyWith(
        status: FavoritesStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onToggled(
    FavoriteToggled event,
    Emitter<FavoritesState> emit,
  ) async {
    final id = event.inspirationId;
    Log.d(_tag, '_onToggled id=$id currentIsFav=${state.isFavorite(id)}');
    try {
      final nowFavorite = await _toggleFavorite(id);
      Log.d(_tag, '_onToggled id=$id → nowFavorite=$nowFavorite');
      final favorites = await _getFavorites();
      final ids = favorites.map((e) => e.id).toSet();
      emit(state.copyWith(
        items: favorites,
        favoriteIds: ids,
        status: FavoritesStatus.success,
      ));
    } catch (e, st) {
      Log.e(_tag, '_onToggled id=$id falló', e, st);
      emit(state.copyWith(
        status: FavoritesStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onUpdated(
    FavoritesUpdated event,
    Emitter<FavoritesState> emit,
  ) async {
    final ids = event.ids;
    final filtered = state.items.where((i) => ids.contains(i.id)).toList();
    Log.d(
      _tag,
      '_onUpdated ids=${ids.length} itemsAfterFilter=${filtered.length}',
    );
    emit(state.copyWith(items: filtered, favoriteIds: ids));
  }
}