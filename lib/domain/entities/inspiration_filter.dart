import 'package:equatable/equatable.dart';

import '../../core/constants/category_constants.dart';

/// Filtros aplicables a la galería.
class InspirationFilter extends Equatable {
  const InspirationFilter({this.category, this.query});

  final InspirationCategory? category;
  final String? query;

  bool get isEmpty => category == null && (query == null || query!.isEmpty);

  InspirationFilter copyWith({
    InspirationCategory? category,
    String? query,
    bool clearCategory = false,
    bool clearQuery = false,
  }) {
    return InspirationFilter(
      category: clearCategory ? null : (category ?? this.category),
      query: clearQuery ? null : (query ?? this.query),
    );
  }

  @override
  List<Object?> get props => [category, query];
}