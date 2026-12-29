import '../entities/inspiration.dart';
import '../repositories/inspiration_repository.dart';

/// Caso de uso: imagen destacada del día.
class GetFeaturedOfTheDayUseCase {
  GetFeaturedOfTheDayUseCase(this._repository);

  final InspirationRepository _repository;

  Future<Inspiration> call() => _repository.getFeaturedOfTheDay();
}