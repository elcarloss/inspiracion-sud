import 'package:equatable/equatable.dart';

import '../../core/constants/category_constants.dart';

/// Entidad de dominio que representa una imagen inspiradora.
///
/// Es inmutable y se utiliza en toda la app. Los modelos de la capa de
/// datos convierten desde/hacia esta entidad.
class Inspiration extends Equatable {
  const Inspiration({
    required this.id,
    required this.title,
    required this.message,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.category,
    required this.publishedAt,
    this.scriptureReference,
    this.author,
    this.aspectRatio = 1.0,
  });

  final String id;
  final String title;
  final String message;
  final String imageUrl;
  final String thumbnailUrl;
  final InspirationCategory category;
  final DateTime publishedAt;
  final String? scriptureReference;
  final String? author;
  final double aspectRatio;

  @override
  List<Object?> get props => [
        id,
        title,
        message,
        imageUrl,
        thumbnailUrl,
        category,
        publishedAt,
        scriptureReference,
        author,
        aspectRatio,
      ];
}