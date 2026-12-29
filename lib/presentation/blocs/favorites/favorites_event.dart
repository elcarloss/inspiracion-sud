part of 'favorites_bloc.dart';

sealed class FavoritesEvent extends Equatable {
  const FavoritesEvent();
  @override
  List<Object?> get props => const [];
}

class FavoritesStarted extends FavoritesEvent {
  const FavoritesStarted();
}

class FavoriteToggled extends FavoritesEvent {
  const FavoriteToggled(this.inspirationId);
  final String inspirationId;
  @override
  List<Object?> get props => [inspirationId];
}

class FavoritesUpdated extends FavoritesEvent {
  const FavoritesUpdated(this.ids);
  final Set<String> ids;
  @override
  List<Object?> get props => [ids];
}