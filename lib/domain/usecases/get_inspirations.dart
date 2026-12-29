import '../../../core/utils/logger.dart';
import '../entities/inspiration.dart';
import '../repositories/inspiration_repository.dart';

/// Caso de uso: obtener todas las inspiraciones desde el servidor.
///
/// SIEMPRE espera a la sincronización con la red para que el BLoC
/// obtenga las URLs de imagen más recientes.
///
/// Históricamente esto se hacía con un fetch en background y se
/// devolvía primero el caché local ("para minimizar la espera del
/// usuario"), pero eso provocaba un bug sutil: si el servidor había
/// cambiado la URL de una imagen desde la última sincronización, el
/// BLoC leía el `_memoryCache` ANTES de que el fetch en background
/// terminara de actualizarlo, así que el `CachedNetworkImage` recibía
/// URLs obsoletas. Las imágenes con URL actualizada en el servidor
/// aparecían en la galería pero el archivo de imagen no cargaba (404
/// o ruta movida). Esto afectaba por ejemplo a `veanlascosascon`,
/// `mandatodivino`, `escriturame`, etc.
///
/// La espera añade 1-3 segundos al primer arranque (solo si hay
/// conectividad). Es un trade-off aceptable a cambio de URLs siempre
/// frescas.
class GetInspirationsUseCase {
  GetInspirationsUseCase(this._repository);

  static const String _tag = 'GetInspirations';

  final InspirationRepository _repository;

  Future<List<Inspiration>> call({String? overrideUrl}) async {
    final cached = await _repository.getCachedInspirations();
    Log.d(
      _tag,
      'call → cache tiene ${cached.length} items, esperando fetch de red…',
    );
    // SIEMPRE esperamos el fetch para que el `_memoryCache` (y por
    // tanto el dataset que verá el BLoC) tenga las URLs más recientes
    // del servidor.
    final fresh = await _repository.fetchInspirations(overrideUrl: overrideUrl);
    Log.d(
      _tag,
      'call → fetch completado: ${fresh.length} items (cache tenía ${cached.length})',
    );
    return fresh;
  }
}