/// Excepciones personalizadas del dominio de la aplicación.
sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Error de red (timeout, sin conexión, etc.).
class NetworkException extends AppException {
  const NetworkException(super.message, [super.cause]);
}

/// Error al parsear datos del servidor.
class ParseException extends AppException {
  const ParseException(super.message, [super.cause]);
}

/// Error del servidor remoto.
class ServerException extends AppException {
  const ServerException(super.message, {this.statusCode});

  final int? statusCode;
}

/// Recurso no encontrado.
class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

/// Error de caché local.
class CacheException extends AppException {
  const CacheException(super.message, [super.cause]);
}

/// Error genérico/desconocido.
class UnknownException extends AppException {
  const UnknownException(super.message, [super.cause]);
}