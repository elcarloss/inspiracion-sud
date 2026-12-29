import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Image;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../storage/share_file_cache.dart';
import '../../domain/entities/inspiration.dart';
import '../utils/logger.dart';

/// Genera un PNG compartible para una [Inspiration].
///
/// Renderiza **directo sobre `Canvas`** (sin widgets offscreen) usando
/// `PictureRecorder` + `TextPainter`. Esto elimina los problemas de
/// timing del enfoque anterior (overlay + RepaintBoundary +
/// precacheImage) y hace el resultado determinista.
///
/// La imagen de fondo se toma de [ShareFileCache]: si la inspiración
/// ya se mostró en pantalla, su imagen YA está descargada en
/// `cache/share_images/`, así que el render es instantáneo y offline.
class ShareImageBuilder {
  const ShareImageBuilder._();

  static const String _tag = 'ShareImageBuilder';

  /// Tamaño físico del PNG generado (1:1).
  static const double _outputSize = 1080.0;

  /// Genera el PNG y devuelve el [XFile] listo para adjuntar a
  /// [ShareParams]. Si la imagen de fondo no se puede obtener, igual
  /// genera un PNG con gradiente + texto (sigue siendo compartible).
  /// Si TODO falla (incluso el render base), devuelve `null` para que
  /// el caller decida el fallback.
  static Future<XFile?> buildAndSave(
    BuildContext context, {
    required Inspiration inspiration,
    bool includeBranding = true,
  }) async {
    final done = Log.t(_tag, 'buildAndSave id=${inspiration.id}');
    try {
      // 1) Imagen de fondo: cache local primero, descarga si no está.
      final cachedFile = await ShareFileCache.ensureDownloaded(inspiration);
      Uint8List? imageBytes;
      if (cachedFile != null) {
        imageBytes = await cachedFile.readAsBytes();
        Log.d(
          _tag,
          'step 1 background → cache hit ${imageBytes.length} bytes',
        );
      } else {
        Log.d(_tag, 'step 1 background → null, se usará solo gradiente');
      }

      // 2) Render determinista sobre Canvas.
      final pngBytes = await _render(
        inspiration: inspiration,
        imageBytes: imageBytes,
        includeBranding: includeBranding,
      );
      Log.d(_tag, 'step 2 render → ${pngBytes.length} bytes PNG');

      // 3) Persistir en `cache/share/` (share_plus lo copiará a
      //    `cache/share_plus/` antes de pasárselo al FileProvider).
      final file = _writeTempFile(pngBytes, inspiration.id);
      done('ok');
      return file;
    } catch (e, st) {
      done('fail');
      Log.e(_tag, 'buildAndSave lanzó', e, st);
      return null;
    }
  }

  /// Dibuja toda la tarjeta y devuelve los bytes PNG.
  static Future<Uint8List> _render({
    required Inspiration inspiration,
    required Uint8List? imageBytes,
    required bool includeBranding,
  }) async {
    ui.Image? backgroundImage;
    try {
      if (imageBytes != null && imageBytes.isNotEmpty) {
        final codec = await ui.instantiateImageCodec(imageBytes);
        final frame = await codec.getNextFrame();
        backgroundImage = frame.image;
        codec.dispose();
        Log.d(
          _tag,
          '_render decode → ${backgroundImage.width}x${backgroundImage.height}',
        );
      }
    } catch (e, st) {
      Log.e(_tag, '_render: no se pudo decodificar imagen', e, st);
    }

    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
        recorder,
        const Rect.fromLTWH(0, 0, _outputSize, _outputSize),
      );

      _drawBackground(canvas, inspiration);
      if (backgroundImage != null) {
        _drawCoverImage(canvas, backgroundImage);
      }
      _drawText(canvas, includeBranding: includeBranding);

      final picture = recorder.endRecording();
      final rendered =
          await picture.toImage(_outputSize.toInt(), _outputSize.toInt());
      picture.dispose();
      final byteData =
          await rendered.toByteData(format: ui.ImageByteFormat.png);
      rendered.dispose();

      if (byteData == null) {
        throw StateError('No se pudo serializar el PNG.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      backgroundImage?.dispose();
    }
  }

  static void _drawBackground(Canvas canvas, Inspiration inspiration) {
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        const Offset(_outputSize, _outputSize),
        [
          inspiration.category.color.withValues(alpha: 0.95),
          inspiration.category.color.withValues(alpha: 0.75),
        ],
      );
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _outputSize, _outputSize),
      paint,
    );
  }

  static void _drawCoverImage(Canvas canvas, ui.Image image) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    if (imgW <= 0 || imgH <= 0) return;
    final scale = math.min(_outputSize / imgW, _outputSize / imgH);
    final drawW = imgW * scale;
    final drawH = imgH * scale;
    final dx = (_outputSize - drawW) / 2;
    final dy = (_outputSize - drawH) / 2;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, imgW, imgH),
      Rect.fromLTWH(dx, dy, drawW, drawH),
      Paint(),
    );
  }

  static void _drawText(
    Canvas canvas, {
    required bool includeBranding,
  }) {
    // Solo dibujamos el branding "Inspiración SUD" en la esquina
    // inferior. No pintamos título, mensaje, escritura ni badge
    // porque:
    //  - El título de la inspiración ya viaja como nombre del archivo
    //    adjunto que las apps destino (WhatsApp, Telegram) muestran
    //    en la preview.
    //  - El texto del share (en share_helper) lleva la liga de
    //    descarga de la app, no el mensaje.
    //  - El usuario explícitamente pidió "solo la leyenda Inspiración
    //    SUD".
    if (!includeBranding) return;
    final brandingPainter = TextPainter(
      text: const TextSpan(
        text: 'Inspiración SUD',
        style: TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.0,
          shadows: [Shadow(color: Color(0x54000000), blurRadius: 8)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    const padding = 48.0;
    brandingPainter.paint(
      canvas,
      Offset(
        padding,
        _outputSize - padding - brandingPainter.height,
      ),
    );
  }

  static Future<XFile> _writeTempFile(Uint8List bytes, String id) async {
    final tempDir = await getTemporaryDirectory();
    final shareDir = Directory('${tempDir.path}/share');
    if (!await shareDir.exists()) {
      await shareDir.create(recursive: true);
    }
    final safeId = id.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    final file = File('${shareDir.path}/$safeId.png');
    await file.writeAsBytes(bytes, flush: true);
    Log.d(
      _tag,
      '_writeTempFile → ${file.path} (${bytes.length} bytes)',
    );
    return XFile(
      file.path,
      name: '$safeId.png',
      mimeType: 'image/png',
      length: bytes.length,
    );
  }
}