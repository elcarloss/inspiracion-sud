import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import '../errors/app_exceptions.dart';

/// Cliente HTTP simple basado en el paquete `http`.
///
/// Permite descargar el JSON de inspiraciones alojado en un servidor web.
/// Está pensado para entornos con bajo consumo de memoria.
class ApiClient {
  ApiClient({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }

  /// Descarga el JSON de inspiraciones desde la URL configurada.
  ///
  /// Lanza [NetworkException] o [ServerException] en caso de error.
  Future<List<dynamic>> getInspirations({String? overrideUrl}) async {
    final url = overrideUrl ?? AppConstants.defaultContentUrl;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      throw const ServerException('URL de contenido inválida');
    }

    debugPrint('[ApiClient] GET $url');
    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Accept-Encoding': 'gzip',
            },
          )
          .timeout(const Duration(seconds: AppConstants.connectionTimeout));
      debugPrint(
        '[ApiClient] ← ${response.statusCode} '
        'bytes=${response.bodyBytes.length} ctype=${response.headers['content-type']}',
      );

      if (response.statusCode == HttpStatus.notFound) {
        throw const NotFoundException('Contenido no encontrado en el servidor');
      }
      if (response.statusCode >= 400) {
        throw ServerException(
          'Error del servidor: ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);

      // Acepta: { "data": [...] }  ó  [...]  ó  un objeto suelto.
      if (decoded is Map<String, dynamic>) {
        final data = decoded['data'];
        if (data is List) return data;

        final items = decoded['items'];
        if (items is List) return items;

        // Objeto suelto → lo envolvemos como lista de un elemento
        // si parece una inspiración válida (tiene id y title).
        if (decoded.containsKey('id') &&
            (decoded.containsKey('title') || decoded.containsKey('message'))) {
          return <dynamic>[decoded];
        }
      }

      if (decoded is List) {
        debugPrint('[ApiClient] lista con ${decoded.length} elementos');
        return decoded;
      }

      throw const ParseException('Formato JSON inesperado');
    } on SocketException catch (e) {
      debugPrint('[ApiClient] SocketException: $e');
      throw NetworkException('Sin conexión a internet', e);
    } on TimeoutException catch (e) {
      debugPrint('[ApiClient] TimeoutException: $e');
      throw NetworkException('Tiempo de espera agotado', e);
    } on FormatException catch (e) {
      debugPrint('[ApiClient] FormatException: $e');
      throw ParseException('JSON malformado', e);
    } on http.ClientException catch (e) {
      debugPrint('[ApiClient] ClientException: $e');
      throw NetworkException('Error de cliente HTTP', e);
    }
  }
}