import '../repositories/inspiration_repository.dart';

/// Caso de uso: alternar el estado de favorito de una inspiración.
class ToggleFavoriteUseCase {
  ToggleFavoriteUseCase(this._repository);

  final InspirationRepository _repository;

  Future<bool> call(String inspirationId) =>
      _repository.toggleFavorite(inspirationId);
}