import '../entities/inspiration.dart';
import '../repositories/inspiration_repository.dart';

/// Caso de uso: obtener la lista completa de favoritos.
class GetFavoritesUseCase {
  GetFavoritesUseCase(this._repository);

  final InspirationRepository _repository;

  Future<List<Inspiration>> call() => _repository.getFavorites();
}