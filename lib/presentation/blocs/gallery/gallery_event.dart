part of 'gallery_bloc.dart';

/// Eventos del [GalleryBloc].
sealed class GalleryEvent extends Equatable {
  const GalleryEvent();
  @override
  List<Object?> get props => const [];
}

/// Carga inicial (o recarga) de la galería.
class GalleryStarted extends GalleryEvent {
  const GalleryStarted({this.overrideUrl});
  final String? overrideUrl;
  @override
  List<Object?> get props => [overrideUrl];
}

/// Pide cargar la siguiente página de elementos (scroll infinito).
class GalleryNextPageRequested extends GalleryEvent {
  const GalleryNextPageRequested();
}

/// Cambia la categoría activa.
class GalleryCategoryChanged extends GalleryEvent {
  const GalleryCategoryChanged(this.category);
  final InspirationCategory? category;
  @override
  List<Object?> get props => [category];
}

/// Cambia el texto de búsqueda.
class GallerySearchChanged extends GalleryEvent {
  const GallerySearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

/// Limpia los filtros activos.
class GalleryFiltersCleared extends GalleryEvent {
  const GalleryFiltersCleared();
}

/// Recarga "dura" desde el servidor: descarta el caché local y la
/// memoria del repositorio, y vuelve a fetchar + parsear todo.
///
/// Pensado para cuando el servidor cambió el JSON (p. ej. se
/// regeneró con más imágenes) o cuando los datos en disco se
/// sospecha que están corruptos / desactualizados.
class GalleryForceRefresh extends GalleryEvent {
  const GalleryForceRefresh();
}