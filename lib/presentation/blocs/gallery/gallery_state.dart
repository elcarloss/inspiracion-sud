part of 'gallery_bloc.dart';

enum GalleryStatus { initial, loading, success, failure, loadingMore }

class GalleryState extends Equatable {
  const GalleryState({
    this.status = GalleryStatus.initial,
    this.items = const [],
    this.byCategory = const [],
    this.filter = const InspirationFilter(),
    this.page = 0,
    this.hasReachedEnd = false,
    this.errorMessage,
  });

  final GalleryStatus status;
  final List<Inspiration> items;

  /// Una inspiración por categoría (la más reciente publicada),
  /// calculada a partir del dataset completo en memoria del BLoC.
  /// Se rellena en cada `emit` y permite a la pantalla de inicio
  /// mostrar una tarjeta por categoría aunque la galería todavía
  /// no haya paginado todos los elementos.
  final List<Inspiration> byCategory;

  final InspirationFilter filter;
  final int page;
  final bool hasReachedEnd;
  final String? errorMessage;

  GalleryState copyWith({
    GalleryStatus? status,
    List<Inspiration>? items,
    List<Inspiration>? byCategory,
    InspirationFilter? filter,
    int? page,
    bool? hasReachedEnd,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GalleryState(
      status: status ?? this.status,
      items: items ?? this.items,
      byCategory: byCategory ?? this.byCategory,
      filter: filter ?? this.filter,
      page: page ?? this.page,
      hasReachedEnd: hasReachedEnd ?? this.hasReachedEnd,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        byCategory,
        filter,
        page,
        hasReachedEnd,
        errorMessage,
      ];
}