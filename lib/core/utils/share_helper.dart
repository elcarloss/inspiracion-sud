import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/inspiration.dart';
import '../constants/app_constants.dart';
import '../storage/share_file_cache.dart';
import '../utils/logger.dart';
import 'share_image_builder.dart';

/// Helpers para abrir URLs externas, compartir contenido y
/// mostrar la pantalla de calificación de la tienda.
class ShareHelper {
  const ShareHelper();

  static const String _tag = 'ShareHelper';

  /// Texto que acompaña a la imagen al compartir.
  ///
  /// Contiene únicamente la leyenda que aparece dibujada bajo la imagen
  /// ("Inspiración SUD"), NO la URL de descarga de la app, para evitar
  /// duplicar el caption que WhatsApp/Telegram muestran junto a la foto.
  String _shareText() => 'Inspiración SUD';

  /// Comparte una [inspiration] como **imagen real**.
  ///
  /// Estrategia de fallback en cascada (cada paso se intenta solo si
  /// el anterior falla):
  /// 1. Render del PNG card con la imagen de fondo + branding,
  ///    usando [ShareFileCache] para tomar la imagen ya descargada.
  /// 2. Compartir el archivo de imagen ORIGINAL (descargado por
  ///    [ShareFileCache]) tal cual, sin el card generado.
  /// 3. Compartir solo el texto (con la liga de descarga).
  ///
  /// En cada paso se muestra un [SnackBar] si la acción se degrada
  /// para que el usuario sepa qué pasó.
  Future<void> shareInspiration({
    required BuildContext context,
    required Inspiration inspiration,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = _shareText();
    final done = Log.t(_tag, 'shareInspiration id=${inspiration.id}');

    // 1) Intentar el PNG card.
    XFile? attachment;
    try {
      attachment = await ShareImageBuilder.buildAndSave(
        context,
        inspiration: inspiration,
      );
      Log.d(
        _tag,
        'step 1 (PNG card) → ${attachment == null ? "null" : "ok ${attachment.path}"}',
      );
    } catch (e, st) {
      Log.e(_tag, 'step 1 (PNG card) lanzó excepción', e, st);
    }

    // 2) Si el PNG falló, intentar con la imagen original cacheada.
    if (attachment == null) {
      Log.d(_tag, 'step 1 falló → probando imagen original');
      try {
        final cached = await ShareFileCache.ensureDownloaded(inspiration);
        if (cached != null) {
          final size = await cached.length();
          attachment = XFile(
            cached.path,
            name: cached.uri.pathSegments.last,
            mimeType: _mimeFromPath(cached.path),
            length: size,
          );
          Log.d(
            _tag,
            'step 2 (imagen original) → ok ${cached.path} (${size}B)',
          );
        } else {
          Log.d(_tag, 'step 2 (imagen original) → null');
        }
      } catch (e, st) {
        Log.e(_tag, 'step 2 (imagen original) lanzó excepción', e, st);
      }
    }

    // 3) Si tampoco hay imagen, solo texto.
    final hasImage = attachment != null;
    if (!hasImage) {
      Log.d(_tag, 'step 3 → share solo texto (sin imagen)');
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: const Text(
            'No se pudo preparar la imagen. Se compartirá solo el texto.',
          ),
          action: SnackBarAction(
            label: 'OK',
            onPressed: messenger.hideCurrentSnackBar,
          ),
        ),
      );
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'Inspiración SUD',
          title: 'Inspiración SUD',
          files: hasImage ? [attachment] : null,
        ),
      );
      done('ok hasImage=$hasImage');
    } catch (e, st) {
      Log.e(_tag, 'SharePlus con imagen lanzó, probando fallback texto', e, st);
      try {
        await SharePlus.instance.share(
          ShareParams(
            text: text,
            subject: 'Inspiración SUD',
            title: 'Inspiración SUD',
          ),
        );
        done('fallback texto ok');
      } catch (e2, st2) {
        done('fail total');
        Log.e(_tag, 'fallback de texto también falló', e2, st2);
        rethrow;
      }
    }
  }

  /// Comparte un enlace genérico (por ejemplo, la propia aplicación).
  Future<void> shareApp() async {
    final link = Platform.isIOS
        ? 'https://apps.apple.com/app/id${AppConstants.iosAppStoreId}'
        : 'https://play.google.com/store/apps/details?id=${AppConstants.androidPackageName}';

    Log.d(_tag, 'shareApp platform=${Platform.isIOS ? "ios" : "android"}');
    await SharePlus.instance.share(
      ShareParams(
        text: '¡Descubre Inspiración SUD! Imágenes inspiradoras para tu día a día.\n$link',
        subject: AppConstants.appName,
      ),
    );
  }

  /// Abre la URL de la política de privacidad.
  Future<bool> openPrivacyPolicy() async {
    final uri = Uri.parse(AppConstants.privacyPolicyUrl);
    Log.d(_tag, 'openPrivacyPolicy url=${uri.toString()}');
    return _launch(uri);
  }

  /// Abre la pantalla de calificación de la tienda correspondiente.
  Future<bool> rateApp() async {
    final uri = Platform.isIOS
        ? Uri.parse(
            'https://apps.apple.com/app/id${AppConstants.iosAppStoreId}'
            '?action=write-review',
          )
        : Uri.parse('market://details?id=${AppConstants.androidPackageName}');
    Log.d(_tag, 'rateApp platform=${Platform.isIOS ? "ios" : "android"}');
    return _launch(uri);
  }

  Future<bool> _launch(Uri uri) async {
    if (!await canLaunchUrl(uri)) {
      Log.e(_tag, '_launch canLaunchUrl=false url=${uri.toString()}');
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _mimeFromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }
}