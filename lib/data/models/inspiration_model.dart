import '../../core/constants/category_constants.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/inspiration.dart';

/// Ruta canónica en el servidor donde se alojan TODAS las imágenes,
/// tanto las miniaturas de la galería como las que se muestran a
/// resolución completa en el fullscreen y al compartir.
const String _kCanonicalImageUrlPath = '/normal/';

/// Rutas legacy que el servidor ya no publica pero que pueden seguir
/// presentes en cachés locales (SharedPreferences) de versiones
/// anteriores de la app. Se reescriben a [_kCanonicalImageUrlPath] al
/// parsear, de modo que el JSON antiguo siga funcionando sin
/// intervención del backend.
const List<String> _kLegacyImageUrlPaths = <String>[
  '/memesoriginal/',
  '/memes/',
];

/// Reescribe la URL de una imagen si viene con alguna ruta legacy
/// ([_kLegacyImageUrlPaths]). Si ya viene con la ruta canónica
/// ([_kCanonicalImageUrlPath]) u otra ruta distinta, la devuelve sin
/// cambios.
String _normalizeImageUrl(String url) {
  if (url.isEmpty) return url;
  var normalized = url;
  for (final legacy in _kLegacyImageUrlPaths) {
    if (normalized.contains(legacy)) {
      normalized = normalized.replaceAll(legacy, _kCanonicalImageUrlPath);
    }
  }
  return normalized;
}

/// Modelo de datos para deserializar el JSON remoto.
///
/// Se mantiene separado de la entidad de dominio para evitar filtrar
/// detalles de la fuente a la capa de presentación.
class InspirationModel {
  InspirationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.categoryId,
    required this.publishedAt,
    this.scriptureReference,
    this.author,
    this.aspectRatio,
  });

  final String id;
  final String title;
  final String message;
  final String imageUrl;
  final String thumbnailUrl;
  final String categoryId;
  final DateTime publishedAt;
  final String? scriptureReference;
  final String? author;
  final double? aspectRatio;

  factory InspirationModel.fromJson(Map<String, dynamic> json) {
    final image = (json['image'] as Map?)?.cast<String, dynamic>() ?? const {};
    final publishedRaw = json['publishedAt'] ?? json['published_at'];

    // El servidor ya solo publica la URL completa (en `/normal/`).
    // El campo `image.thumbnail` puede omitirse; en ese caso la
    // miniatura es la misma imagen completa.
    final fullUrl =
        (image['url'] ?? json['imageUrl'] ?? json['url'] ?? '').toString();
    final thumbUrl = (image['thumbnail'] ??
            image['url'] ??
            json['thumbnailUrl'] ??
            json['url'] ??
            '')
        .toString();

    final id = (json['id'] ?? '').toString();
    final normalizedFull = _normalizeImageUrl(fullUrl);
    final normalizedThumb = _normalizeImageUrl(thumbUrl);

    // Logging de calidad de datos: detectamos items sin URL o con
    // cambios de normalización que rompan el patrón esperado.
    if (fullUrl.isNotEmpty && normalizedFull != fullUrl) {
      Log.d(
        'InspirationModel',
        'fromJson id=$id url reescrita: "$fullUrl" → "$normalizedFull"',
      );
    }
    if (fullUrl.isEmpty) {
      Log.e('InspirationModel', 'fromJson id=$id sin image.url (item sin imagen)');
    }

    return InspirationModel(
      id: id,
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? json['description'] ?? '').toString(),
      imageUrl: normalizedFull,
      thumbnailUrl: normalizedThumb,
      categoryId: (json['category'] ?? json['categoryId'] ?? 'fe').toString(),
      publishedAt: DateTime.tryParse(publishedRaw?.toString() ?? '') ??
          DateTime.now(),
      scriptureReference: json['scriptureReference']?.toString() ??
          json['scripture']?.toString(),
      author: json['author']?.toString(),
      aspectRatio: (json['aspectRatio'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'imageUrl': imageUrl,
        'thumbnailUrl': thumbnailUrl,
        'category': categoryId,
        'publishedAt': publishedAt.toIso8601String(),
        'scriptureReference': scriptureReference,
        'author': author,
        'aspectRatio': aspectRatio,
      };

  Inspiration toEntity() => Inspiration(
        id: id,
        title: title,
        message: message,
        imageUrl: imageUrl,
        thumbnailUrl: thumbnailUrl,
        category: InspirationCategory.fromId(categoryId),
        publishedAt: publishedAt,
        scriptureReference: scriptureReference,
        author: author,
        aspectRatio: aspectRatio ?? 1.0,
      );
}