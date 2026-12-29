import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/inspiration.dart';

/// Cache temporal de archivos de imagen pensado para alimentar al
/// `ShareImageBuilder` y, como fallback, al `ShareHelper`.
///
/// Estrategia:
/// 1. Mientras la inspiración se está mostrando (galería, fullscreen,
///    favoritos) se pre-descarga la imagen a `cache/share_images/`.
/// 2. Cuando el usuario toca compartir, esa imagen YA está en disco,
///    así no dependemos de la red en el momento del share.
/// 3. La carpeta entera se borra cuando la app se cierra (o cuando
///    el sistema reclam espacio, Android borra `getCacheDir()`
///    automáticamente cuando necesita).
///
/// Esto resuelve el problema de que `share_plus` reciba una imagen
/// corrupta/vacía cuando se intenta descargar al mismo tiempo que se
/// renderiza, y elimina la latencia de 8s en el share.
class ShareFileCache {
  ShareFileCache._();

  static const String _folderName = 'share_images';
  static const Duration _downloadTimeout = Duration(seconds: 15);

  /// Devuelve la ruta absoluta del directorio de cache.
  static Future<Directory> _cacheDir() async {
    final base = await getTemporaryDirectory();
    final dir = Directory('${base.path}/$_folderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Nombre de archivo estable derivado del id y la URL. Usamos el
  /// id como nombre y la extensión inferida de la URL para que el
  /// MIME type detectado por `share_plus` sea el correcto.
  static String _fileName(Inspiration i) {
    final safeId = i.id.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    final ext = _extensionFromUrl(i.imageUrl);
    return '$safeId$ext';
  }

  static String _extensionFromUrl(String url) {
    if (url.isEmpty) return '.jpg';
    final noQuery = url.split('?').first.split('#').first;
    final dot = noQuery.lastIndexOf('.');
    if (dot == -1 || dot == noQuery.length - 1) return '.jpg';
    final ext = noQuery.substring(dot).toLowerCase();
    if (ext.length > 5) return '.jpg';
    return ext;
  }

  /// Devuelve el archivo local si ya está descargado, o `null` si no.
  static Future<File?> getCached(Inspiration i) async {
    if (i.imageUrl.isEmpty) return null;
    final dir = await _cacheDir();
    final file = File('${dir.path}/${_fileName(i)}');
    final exists = await file.exists();
    if (exists) {
      final size = await file.length();
      if (size > 0) {
        debugPrint(
          '[ShareFileCache] cache-hit id=${i.id} size=$size path=${file.path}',
        );
        return file;
      }
    }
    debugPrint(
      '[ShareFileCache] cache-miss id=${i.id} exists=$exists',
    );
    return null;
  }

  /// Descarga (o reutiliza si ya existe) la imagen de la [inspiration].
  /// Devuelve el [File] local listo para usar. Si la red falla, devuelve
  /// el archivo cacheado si existe, o `null` si no hay nada.
  static Future<File?> ensureDownloaded(Inspiration i) async {
    if (i.imageUrl.isEmpty) {
      debugPrint('[ShareFileCache] skip id=${i.id} reason=empty_imageUrl');
      return null;
    }

    // Reutilizar si ya está.
    final existing = await getCached(i);
    if (existing != null) {
      debugPrint('[ShareFileCache] reuse id=${i.id} path=${existing.path}');
      return existing;
    }

    debugPrint(
      '[ShareFileCache] download-start id=${i.id} url=${i.imageUrl}',
    );
    // Descargar.
    try {
      final response = await http
          .get(Uri.parse(i.imageUrl))
          .timeout(_downloadTimeout);
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        debugPrint(
          '[ShareFileCache] download-fail id=${i.id} '
          'status=${response.statusCode} bytes=${response.bodyBytes.length}',
        );
        return null;
      }
      final dir = await _cacheDir();
      final file = File('${dir.path}/${_fileName(i)}');
      await file.writeAsBytes(response.bodyBytes, flush: true);
      debugPrint(
        '[ShareFileCache] download-ok id=${i.id} '
        'bytes=${response.bodyBytes.length} path=${file.path}',
      );
      return file;
    } on TimeoutException {
      debugPrint(
        '[ShareFileCache] download-timeout id=${i.id} url=${i.imageUrl}',
      );
    } catch (e, st) {
      debugPrint(
        '[ShareFileCache] download-error id=${i.id} url=${i.imageUrl} '
        'error=$e\n$st',
      );
    }
    return null;
  }

  /// Borra toda la carpeta de cache de share. Llamar al cierre de la
  /// app (o periódicamente si se desea).
  static Future<void> cleanup() async {
    try {
      final base = await getTemporaryDirectory();
      final dir = Directory('${base.path}/$_folderName');
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('ShareFileCache: cleanup error: $e');
    }
  }
}