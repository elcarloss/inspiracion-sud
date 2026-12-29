import '../entities/inspiration.dart';
import '../entities/inspiration_filter.dart';
import '../repositories/inspiration_repository.dart';

/// Caso de uso: búsqueda por título y/o categoría.
class SearchInspirationsUseCase {
  SearchInspirationsUseCase(this._repository);

  final InspirationRepository _repository;

  Future<List<Inspiration>> call(InspirationFilter filter) =>
      _repository.search(filter);
}