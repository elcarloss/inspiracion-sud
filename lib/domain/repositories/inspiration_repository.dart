import '../entities/inspiration.dart';
import '../entities/inspiration_filter.dart';

/// Contrato del repositorio de inspiraciones.
///
/// La capa de presentación depende únicamente de esta interfaz,
/// cumpliendo con Clean Architecture (inversión de dependencias).
abstract class InspirationRepository {
  /// Descarga la lista completa desde el servidor remoto.
  Future<List<Inspiration>> fetchInspirations({String? overrideUrl});

  /// Devuelve la lista cacheada de inspiraciones (puede estar vacía).
  Future<List<Inspiration>> getCachedInspirations();

  /// Obtiene la "imagen del día" según la fecha actual.
  Future<Inspiration> getFeaturedOfTheDay();

  /// Aplica un filtro sobre la lista en memoria.
  Future<List<Inspiration>> search(InspirationFilter filter);

  /// Lista de IDs marcados como favoritos.
  Future<Set<String>> getFavoriteIds();

  /// Marca o desmarca una inspiración como favorita.
  Future<bool> toggleFavorite(String inspirationId);

  /// Devuelve todas las inspiraciones marcadas como favoritas.
  Future<List<Inspiration>> getFavorites();

  /// Devuelve, por cada categoría presente en el dataset en memoria,
  /// la inspiración más reciente (`publishedAt`). El orden de la lista
  /// resultante es estable y sigue el orden de [InspirationCategory.all].
  List<Inspiration> getLatestByCategory();

  /// Limpia la caché local.
  Future<void> clearCache();
}
