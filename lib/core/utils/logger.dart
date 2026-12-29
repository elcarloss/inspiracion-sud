import 'package:flutter/foundation.dart';

/// Helper centralizado de logging para troubleshooting.
///
/// Ventajas frente a [debugPrint] directo:
/// * Prefijo de timestamp `HH:mm:ss.SSS` (formato compacto, fácil de
///   ordenar en `adb logcat`).
/// * Tag normalizado entre corchetes: `[12:34:56.789][Tag] mensaje`.
/// * [e] adjunta `error=` y el stack trace completo cuando se
///   proporciona, replicando el patrón usado a mano en el código
///   previo (`'[Foo] mensaje: $e\n$stack'`).
/// * [t] mide milisegundos entre el inicio y el fin de una operación
///   para localizar cuellos de botella.
///
/// Todo el output va por [debugPrint], por lo que se puede seguir
/// viendo con `flutter logs` y se compila también en release.
class Log {
  const Log._();

  /// Log informativo. Usar para trazar el ciclo de vida de una
  /// operación y reportar tamaños / ids / decisiones de branching.
  static void d(String tag, String message) {
    debugPrint('${_ts()}[$tag] $message');
  }

  /// Log de error. Acepta un [error] opcional y un [stack] opcional;
  /// si están presentes se añaden al final del mensaje.
  static void e(
    String tag,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    final buffer = StringBuffer('${_ts()}[$tag] $message');
    if (error != null) {
      buffer.write(' | error=$error');
    }
    if (stack != null) {
      buffer.write('\n$stack');
    }
    debugPrint(buffer.toString());
  }

  /// Traza de inicio/fin con duración en milisegundos.
  ///
  /// Devuelve una función que, al llamarse, emite el log de cierre
  /// con el tiempo transcurrido desde `start`. Ejemplo:
  ///
  /// ```dart
  /// final done = Log.t('Share', 'descargando id=$id');
  /// // ... hacer trabajo ...
  /// done('ok'); // -> [12:00:00.000][Share] descargando id=foo (12 ms): ok
  /// ```
  static void Function([String? result]) t(String tag, String message) {
    final start = DateTime.now();
    debugPrint('${_ts()}[$tag] $message …');
    return ([String? result]) {
      final elapsed = DateTime.now().difference(start).inMilliseconds;
      final suffix = result == null ? '' : ': $result';
      debugPrint('${_ts()}[$tag] $message ($elapsed ms)$suffix');
    };
  }

  static String _ts() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final ms = now.millisecond.toString().padLeft(3, '0');
    return '[$h:$m:$s.$ms]';
  }
}