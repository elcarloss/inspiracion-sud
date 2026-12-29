part of 'favorites_bloc.dart';

enum FavoritesStatus { initial, loading, success, failure }

class FavoritesState extends Equatable {
  const FavoritesState({
    this.status = FavoritesStatus.initial,
    this.items = const [],
    this.favoriteIds = const {},
    this.errorMessage,
  });

  final FavoritesStatus status;
  final List<Inspiration> items;
  final Set<String> favoriteIds;
  final String? errorMessage;

  bool isFavorite(String id) => favoriteIds.contains(id);

  FavoritesState copyWith({
    FavoritesStatus? status,
    List<Inspiration>? items,
    Set<String>? favoriteIds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FavoritesState(
      status: status ?? this.status,
      items: items ?? this.items,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, items, favoriteIds, errorMessage];
}