import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/category_constants.dart';
import '../../../core/utils/logger.dart';
import '../../../domain/entities/inspiration.dart';
import '../../../domain/entities/inspiration_filter.dart';
import '../../../domain/repositories/inspiration_repository.dart';
import '../../../domain/usecases/get_inspirations.dart';
import '../../../domain/usecases/search_inspirations.dart';

part 'gallery_event.dart';
part 'gallery_state.dart';

/// BLoC que gestiona el estado de la galería: carga inicial, filtros,
/// búsqueda y paginación.
///
/// Para evitar los ciclos "spinner → contenido → spinner" al cambiar
/// de categoría, el BLoC guarda el dataset completo en memoria y aplica
/// los filtros de forma **síncrona**. De esta forma el cambio de
/// categoría es instantáneo y no se cancela nada.
class GalleryBloc extends Bloc<GalleryEvent, GalleryState> {
  GalleryBloc({
    required GetInspirationsUseCase getInspirations,
    required SearchInspirationsUseCase searchInspirations,
    required InspirationRepository repository,
  })  : _getInspirations = getInspirations,
        _searchInspirations = searchInspirations,
        _repository = repository,
        super(const GalleryState()) {
    on<GalleryStarted>(_onStarted);
    on<GalleryNextPageRequested>(_onNextPageRequested);
    on<GalleryCategoryChanged>(_onCategoryChanged);
    on<GallerySearchChanged>(_onSearchChanged);
    on<GalleryFiltersCleared>(_onFiltersCleared);
    on<GalleryForceRefresh>(_onForceRefresh);
  }

  static const String _tag = 'GalleryBloc';

  final GetInspirationsUseCase _getInspirations;
  // Lo conservamos para usos puntuales (e.g. tests); no se llama en los
  // handlers síncronos.
  // ignore: unused_field
  final SearchInspirationsUseCase _searchInspirations;
  final InspirationRepository _repository;

  /// Dataset completo cargado en memoria. Cualquier filtro opera sobre
  /// esta referencia sin necesidad de llamadas async.
  List<Inspiration> _allItems = const [];

  /// Orden aleatorio del dataset cacheado para la galería principal.
  /// Se regenera en cada carga inicial (o recarga explícita) para que
  /// el usuario vea contenido distinto cada vez que abre la app.
  List<Inspiration> _shuffledItems = const [];

  /// RNG propio del BLoC. Sin semilla: el orden varía entre sesiones.
  final Random _random = Random();

  // ---------------------------------------------------------------------------
  // Manejadores
  // ---------------------------------------------------------------------------

  Future<void> _onStarted(
    GalleryStarted event,
    Emitter<GalleryState> emit,
  ) async {
    if (_allItems.isEmpty) {
      emit(state.copyWith(status: GalleryStatus.loading, clearError: true));
      debugPrint('[GalleryBloc] _onStarted (primera carga)');
      try {
        await _getInspirations(overrideUrl: event.overrideUrl);
        // Re-leemos la caché tras la carga inicial usando el caso de uso
        // de búsqueda (necesario para que el repositorio exponga su
        // memoria interna al BLoC). Una vez capturado, todo es síncrono.
        _allItems = await _searchInspirations(const InspirationFilter());
        _shuffledItems = _shuffle(_allItems);
        debugPrint(
          '[GalleryBloc] dataset=${_allItems.length} shuffled=${_shuffledItems.length}',
        );
      } catch (e, st) {
        debugPrint('[GalleryBloc] error en _onStarted: $e\n$st');
        emit(state.copyWith(
          status: GalleryStatus.failure,
          errorMessage: e.toString(),
        ));
        return;
      }
    } else {
      // Recarga manual (pull-to-refresh): re-bajamos datos del servidor
      // para traer URLs actualizadas y luego re-barajamos. Sin el fetch
      // remoto, una imagen cuya URL cambió en el servidor seguiría
      // mostrando la URL vieja cacheada y el `CachedNetworkImage`
      // nunca la bajaría.
      debugPrint('[GalleryBloc] pull-to-refresh → re-fetch desde red');
      emit(state.copyWith(status: GalleryStatus.loading, clearError: true));
      try {
        await _getInspirations(overrideUrl: event.overrideUrl);
        _allItems = await _searchInspirations(const InspirationFilter());
        _shuffledItems = _shuffle(_allItems);
        debugPrint(
          '[GalleryBloc] pull-to-refresh → dataset=${_allItems.length} re-shuffled=${_shuffledItems.length}',
        );
      } catch (e, st) {
        debugPrint('[GalleryBloc] error en pull-to-refresh: $e\n$st');
        emit(state.copyWith(
          status: GalleryStatus.failure,
          errorMessage: e.toString(),
        ));
        return;
      }
    }
    _emitFilteredPage(emit, page: 1);
  }

  void _onNextPageRequested(
    GalleryNextPageRequested event,
    Emitter<GalleryState> emit,
  ) {
    if (state.hasReachedEnd || state.status == GalleryStatus.loadingMore) {
      return;
    }
    final filtered = _runFilter();
    if (filtered.isEmpty) {
      emit(state.copyWith(
        hasReachedEnd: true,
        byCategory: _latestByCategory(),
      ));
      return;
    }
    emit(state.copyWith(
      status: GalleryStatus.loadingMore,
      byCategory: _latestByCategory(),
    ));
    _emitFilteredPage(emit, page: state.page + 1);
  }

  void _onCategoryChanged(
    GalleryCategoryChanged event,
    Emitter<GalleryState> emit,
  ) {
    final newFilter = state.filter.copyWith(
      category: event.category,
      clearCategory: event.category == null,
    );
    if (newFilter == state.filter) return;
    // Filtrado síncrono: emitimos el estado final sin pasar por
    // un `loading` intermedio (evita parpadeo al cambiar de filtro).
    _emitFilteredPageWith(emit, page: 1, filter: newFilter);
  }

  void _onSearchChanged(
    GallerySearchChanged event,
    Emitter<GalleryState> emit,
  ) {
    final newFilter = state.filter.copyWith(
      query: event.query,
      clearQuery: event.query.isEmpty,
    );
    if (newFilter == state.filter) return;
    _emitFilteredPageWith(emit, page: 1, filter: newFilter);
  }

  void _onFiltersCleared(
    GalleryFiltersCleared event,
    Emitter<GalleryState> emit,
  ) {
    const emptyFilter = InspirationFilter();
    if (state.filter == emptyFilter) return;
    _emitFilteredPageWith(emit, page: 1, filter: emptyFilter);
  }

  Future<void> _onForceRefresh(
    GalleryForceRefresh event,
    Emitter<GalleryState> emit,
  ) async {
    Log.d(_tag, '_onForceRefresh → limpiando caché y re-fetcheando');
    emit(state.copyWith(status: GalleryStatus.loading, clearError: true));
    try {
      // 1) Borrar caché local (SharedPreferences) y la memoria del repo.
      await _repository.clearCache();
      Log.d(_tag, '_onForceRefresh → clearCache() ok');

      // 2) Vaciar el dataset del BLoC para forzar un re-fetch completo.
      _allItems = const [];
      _shuffledItems = const [];

      // 3) Re-fetch desde la red (espera bloqueante, igual que
      //    `_onStarted` primera carga).
      await _getInspirations();
      _allItems = await _searchInspirations(const InspirationFilter());
      _shuffledItems = _shuffle(_allItems);
      Log.d(
        _tag,
        '_onForceRefresh → recargado: dataset=${_allItems.length} '
        'shuffled=${_shuffledItems.length}',
      );

      emit(state.copyWith(
        filter: const InspirationFilter(),
        page: 0,
        hasReachedEnd: false,
      ));
      _emitFilteredPage(emit, page: 1);
    } catch (e, st) {
      Log.e(_tag, '_onForceRefresh falló', e, st);
      emit(state.copyWith(
        status: GalleryStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Aplica el filtro actual de [state] sobre [_allItems] de forma
  /// síncrona. Wrapper sobre [_runFilterWith] para [_onNextPageRequested].
  List<Inspiration> _runFilter() => _runFilterWith(state.filter);

  /// Emite la página [page] del resultado filtrado con el filtro
  /// actual de [state]. Marcar [GalleryState.hasReachedEnd] si ya no
  /// hay más elementos.
  void _emitFilteredPage(Emitter<GalleryState> emit, {required int page}) {
    _emitFilteredPageWith(emit, page: page, filter: state.filter);
  }

  /// Igual que [_emitFilteredPage] pero permite especificar el filtro a
  /// aplicar, evitando un `copyWith` previo que añadiría una emisión
  /// intermedia con `loading`.
  void _emitFilteredPageWith(
    Emitter<GalleryState> emit, {
    required int page,
    required InspirationFilter filter,
  }) {
    final filtered = _runFilterWith(filter);
    final pageSize = AppConstants.defaultPageSize;
    final end = (page * pageSize).clamp(0, filtered.length);
    final slice = filtered.sublist(0, end);

    emit(state.copyWith(
      byCategory: _latestByCategory(),
      filter: filter,
      status: GalleryStatus.success,
      items: slice,
      page: page,
      hasReachedEnd: end >= filtered.length,
    ));
  }

  /// Devuelve una inspiración aleatoria por categoría presente en
  /// [_shuffledItems] (o [_allItems] como fallback). El orden sigue la
  /// declaración de [InspirationCategory.values].
  ///
  /// Se escoge al azar dentro de cada categoría para que el usuario
  /// vea un contenido distinto cada vez que abre la app, en lugar de
  /// siempre el mismo "más reciente".
  List<Inspiration> _latestByCategory() {
    final source = _shuffledItems.isNotEmpty ? _shuffledItems : _allItems;
    if (source.isEmpty) return const [];
    final byCat = <int, List<Inspiration>>{};
    for (final item in source) {
      byCat.putIfAbsent(item.category.index, () => <Inspiration>[]).add(item);
    }
    final picked = <int, Inspiration>{};
    byCat.forEach((idx, list) {
      picked[idx] = list[_random.nextInt(list.length)];
    });
    final sorted = picked.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return sorted.map((e) => e.value).toList(growable: false);
  }

  /// Aplica [filter] sobre [_shuffledItems] (orden aleatorio) de forma
  /// síncrona. Mantiene el orden aleatorio barajado para que cambiar
  /// de categoría no muestre siempre el mismo subconjunto.
  List<Inspiration> _runFilterWith(InspirationFilter filter) {
    final source = _shuffledItems.isNotEmpty ? _shuffledItems : _allItems;
    final query = filter.query?.trim().toLowerCase();
    final category = filter.category;
    if (source.isEmpty) return const [];
    return source.where((i) {
      if (category != null && i.category != category) return false;
      if (query != null && query.isNotEmpty) {
        final inTitle = i.title.toLowerCase().contains(query);
        final inMessage = i.message.toLowerCase().contains(query);
        final inCategory = i.category.label.toLowerCase().contains(query);
        if (!inTitle && !inMessage && !inCategory) return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Devuelve una copia barajada de [source] sin modificar el original.
  List<Inspiration> _shuffle(List<Inspiration> source) {
    if (source.isEmpty) return const [];
    final copy = List<Inspiration>.from(source);
    copy.shuffle(_random);
    return List<Inspiration>.unmodifiable(copy);
  }
}
