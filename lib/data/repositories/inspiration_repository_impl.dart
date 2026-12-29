import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/category_constants.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/inspiration.dart';
import '../../domain/entities/inspiration_filter.dart';
import '../../domain/repositories/inspiration_repository.dart';
import '../datasources/asset/inspiration_asset_datasource.dart';
import '../datasources/local/favorites_local_datasource.dart';
import '../datasources/local/inspiration_local_datasource.dart';
import '../datasources/remote/inspiration_remote_datasource.dart';
import '../models/inspiration_model.dart';

/// Tag del log para que `adb logcat` filtre fácil.
const String _repoTag = 'Repo';

/// Implementación concreta del repositorio de inspiraciones.
///
/// Combina la fuente remota (servidor), la fuente local (caché y
/// favoritos) y un fallback empaquetado en assets para garantizar
/// que la app siempre tenga contenido inicial que mostrar.
class InspirationRepositoryImpl implements InspirationRepository {
  InspirationRepositoryImpl({
    required InspirationRemoteDataSource remote,
    required InspirationLocalDataSource local,
    required FavoritesLocalDataSource favorites,
    required InspirationAssetDataSource assetSource,
  })  : _remote = remote,
        _local = local,
        _favorites = favorites,
        _asset = assetSource;

  final InspirationRemoteDataSource _remote;
  final InspirationLocalDataSource _local;
  final FavoritesLocalDataSource _favorites;
  final InspirationAssetDataSource _asset;

  // Caché en memoria (sincronizada con SharedPreferences por [local]).
  List<Inspiration>? _memoryCache;
  Set<String>? _favoritesCache;

  /// Versión síncrona del dataset en memoria.
  ///
  /// Devuelve una lista vacía si [_ensureMemory] aún no se ha ejecutado.
  /// Se usa desde operaciones que necesitan evitar un `await` extra (p.
  /// ej. filtrado instantáneo por categoría en el BLoC).
  List<Inspiration> get _syncCache => _memoryCache ?? const [];

  Future<List<Inspiration>> _ensureMemory() async {
    final cached = _memoryCache;
    if (cached != null) return cached;

    // 1) Leer la caché local (lo que dejó la última sincronización de
    //    red). Puede estar vacía en el primer arranque.
    final cachedModels = await _local.readCache();
    debugPrint('[Repo] cache local: ${cachedModels.length} inspiraciones');

    // 2) Cargar SIEMPRE los assets empaquetados como baseline. Esto
    //    garantiza que en el primer arranque el usuario vea contenido
    //    aunque la red falle o la respuesta de red venga incompleta.
    List<InspirationModel> assetModels = const [];
    try {
      assetModels = await _asset.loadAll();
    } catch (e) {
      debugPrint('[Repo] no se pudo cargar el JSON de assets: $e');
    }
    debugPrint('[Repo] assets: ${assetModels.length} inspiraciones');

    // 3) Merge por ID. Regla de prioridad IMPORTANTE: los assets
    //    pisan al cache para sus propios IDs. Esto garantiza que si
    //    subimos un APK con URLs de assets nuevas, no se queden
    //    atrapadas las URLs viejas cacheadas de la versión anterior.
    //    Para IDs de red que no están en assets, gana el cache (más
    //    reciente).
    final merged = <String, InspirationModel>{
      for (final m in cachedModels) m.id: m,
      for (final m in assetModels) m.id: m,
    };

    // 4) Si la merge añadió items nuevos (caso primer arranque donde
    //    la caché estaba vacía), persistimos para que el siguiente
    //    inicio no tenga que re-procesar assets.
    if (merged.length > cachedModels.length) {
      await _local.writeCache(merged.values.toList(growable: false));
      debugPrint(
        '[Repo] cache escrito con ${merged.length} inspiraciones '
        '(antes ${cachedModels.length})',
      );
    }

    _memoryCache = merged.values.map((m) => m.toEntity()).toList(growable: false);
    debugPrint('[Repo] _memoryCache listo con ${_memoryCache!.length} items');
    return _memoryCache!;
  }

  Future<Set<String>> _ensureFavorites() async {
    final cached = _favoritesCache;
    if (cached != null) return cached;
    _favoritesCache = await _favorites.getAll();
    return _favoritesCache!;
  }

  @override
  Future<List<Inspiration>> fetchInspirations({String? overrideUrl}) async {
    try {
      final remoteModels = await _remote.fetchAll(overrideUrl: overrideUrl);
      debugPrint('[$_repoTag] remoto: ${remoteModels.length} inspiraciones');

      // REEMPLAZAR la caché con (assets + network) en vez de mezclarla
      // con la caché vieja. Esto purga automáticamente cualquier item
      // obsoleto que estuviera persistido de una versión anterior
      // del JSON (el servidor cambió IDs/formato y los items viejos
      // apuntaban a URLs que ya no existen — `/normal/10escriturame.jpg`,
      // `/normal/1confe8invprofeta.jpg`, etc., generando 404s en el
      // nginx y "shimmer eterno" en la app).
      final previousIds = (await _local.readCache()).map((m) => m.id).toSet();
      final networkIds = remoteModels.map((m) => m.id).toSet();
      final staleIds = previousIds.difference(networkIds).toList()
        ..sort();
      if (staleIds.isNotEmpty) {
        Log.d(
          _repoTag,
          'fetchInspirations: ${staleIds.length} items obsoletos descartados '
          '(no presentes en el servidor). Ejemplo: ${staleIds.take(5).join(", ")}',
        );
      }

      // Cargamos los assets empaquetados para asegurar que siempre
      // estén disponibles, aunque el servidor no los incluya.
      List<InspirationModel> assetModels = const [];
      try {
        assetModels = await _asset.loadAll();
      } catch (e, st) {
        Log.e(_repoTag, 'loadAll de assets falló en fetch', e, st);
      }

      // La caché se reemplaza con (assets ∪ network). Cualquier id
      // que estuviera antes pero no esté en ninguna de las dos
      // fuentes se descarta — esto es lo que limpia los items
      // obsoletos.
      final merged = <String, InspirationModel>{
        for (final m in assetModels) m.id: m,
        for (final m in remoteModels) m.id: m,
      };

      await _local.writeCache(merged.values.toList(growable: false));
      _memoryCache = merged.values.map((m) => m.toEntity()).toList(growable: false);

      // Resumen prominente para detectar discrepancias con el servidor
      // (p.ej. JSON con menos items que la carpeta /normal/).
      _logDatasetSummary(remote: remoteModels.length, total: _memoryCache!.length);
      return List.unmodifiable(_memoryCache!);
    } on AppException catch (e, st) {
      debugPrint('[$_repoTag] fetchInspirations AppException: $e\n$st');
      rethrow;
    } catch (e, st) {
      debugPrint('[$_repoTag] fetchInspirations UnknownException: $e\n$st');
      throw UnknownException('Error al obtener inspiraciones', e);
    }
  }

  /// Imprime un resumen legible del dataset para que un vistazo a
  /// `adb logcat` confirme si la app está viendo la cantidad esperada
  /// de imágenes. Especialmente útil cuando el servidor cambia el JSON
  /// (p.ej. agrega items a `/normal/` pero el `inspirations.json` no
  /// los refleja todavía).
  void _logDatasetSummary({required int remote, required int total}) {
    if (_memoryCache == null || _memoryCache!.isEmpty) {
      Log.d('Repo', 'dataset vacío después del merge');
      return;
    }
    final byCat = <InspirationCategory, int>{};
    for (final i in _memoryCache!) {
      byCat[i.category] = (byCat[i.category] ?? 0) + 1;
    }
    final breakdown = (byCat.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .map((e) => '${e.key.id}=${e.value}')
        .join(' ');
    Log.d(
      'Repo',
      'fetchInspirations OK → servidor=$remote, total en memoria=$total '
      '[$breakdown]',
    );
  }

  @override
  Future<List<Inspiration>> getCachedInspirations() async {
    final items = await _ensureMemory();
    return List.unmodifiable(items);
  }

  @override
  Future<Inspiration> getFeaturedOfTheDay() async {
    var items = await _ensureMemory();
    if (items.isEmpty) {
      items = await fetchInspirations();
    }
    if (items.isEmpty) {
      throw const NotFoundException('No hay inspiraciones disponibles');
    }

    final today = DateTime.now();
    final dayOfYear = int.parse(
      '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}',
    );
    final index = dayOfYear % items.length;
    return items[index];
  }

  @override
  Future<List<Inspiration>> search(InspirationFilter filter) async {
    final all = await _ensureMemory();
    return _filterSync(filter, all);
  }

  /// Filtra sincrónicamente sobre el dataset en memoria.
  ///
  /// Si el dataset todavía no está en memoria (por ejemplo, antes de la
  /// primera carga), devuelve una lista vacía. Esto permite que el
  /// BLoC aplique cambios de filtro sin disparar un ciclo async.
  List<Inspiration> filterSync(InspirationFilter filter) =>
      _filterSync(filter, _syncCache);

  List<Inspiration> _filterSync(
    InspirationFilter filter,
    List<Inspiration> source,
  ) {
    final query = filter.query?.trim().toLowerCase();
    return source.where((i) {
      if (filter.category != null && i.category != filter.category) {
        return false;
      }
      if (query != null && query.isNotEmpty) {
        final inTitle = i.title.toLowerCase().contains(query);
        final inMessage = i.message.toLowerCase().contains(query);
        final inCategory = i.category.label.toLowerCase().contains(query);
        if (!inTitle && !inMessage && !inCategory) return false;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  List<Inspiration> getLatestByCategory() {
    final source = _syncCache;
    if (source.isEmpty) return const [];

    final byCategory = <InspirationCategory, Inspiration>{};
    for (final item in source) {
      final current = byCategory[item.category];
      if (current == null || item.publishedAt.isAfter(current.publishedAt)) {
        byCategory[item.category] = item;
      }
    }

    // Devuelve sólo las categorías con al menos un elemento, en el orden
    // estable definido por InspirationCategory.all.
    return InspirationCategory.all
        .map((c) => byCategory[c])
        .whereType<Inspiration>()
        .toList(growable: false);
  }

  @override
  Future<Set<String>> getFavoriteIds() async {
    final favs = await _ensureFavorites();
    return Set.unmodifiable(favs);
  }

  @override
  Future<bool> toggleFavorite(String inspirationId) async {
    final favs = await _ensureFavorites();
    final isFavorite = favs.contains(inspirationId);

    if (isFavorite) {
      favs.remove(inspirationId);
    } else {
      favs.add(inspirationId);
    }

    await _favorites.toggle(inspirationId);
    _favoritesCache = favs;
    return !isFavorite;
  }

  @override
  Future<List<Inspiration>> getFavorites() async {
    final all = await _ensureMemory();
    final favs = await _ensureFavorites();
    return all.where((i) => favs.contains(i.id)).toList(growable: false);
  }

  @override
  Future<void> clearCache() async {
    await _local.clear();
    _memoryCache = null;
  }
}