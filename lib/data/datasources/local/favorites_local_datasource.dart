import '../../../core/constants/app_constants.dart';
import '../../../core/storage/preferences_storage.dart';
import '../../../core/utils/logger.dart';

/// DataSource local para gestionar los IDs marcados como favoritos.
abstract class FavoritesLocalDataSource {
  Future<Set<String>> getAll();
  Future<bool> toggle(String id);
}

class FavoritesLocalDataSourceImpl implements FavoritesLocalDataSource {
  FavoritesLocalDataSourceImpl(this._prefs);

  static const String _tag = 'FavoritesLocalDS';

  final PreferencesStorage _prefs;

  @override
  Future<Set<String>> getAll() async {
    final list = _prefs.getStringList(AppConstants.favoritesKey);
    final set = list.toSet();
    Log.d(_tag, 'getAll → ${set.length} ids');
    return set;
  }

  @override
  Future<bool> toggle(String id) async {
    final current = _prefs.getStringList(AppConstants.favoritesKey).toSet();
    final isFavorite = current.contains(id);

    if (isFavorite) {
      current.remove(id);
      Log.d(_tag, 'toggle id=$id → remove (era favorito)');
    } else {
      current.add(id);
      Log.d(_tag, 'toggle id=$id → add (no era favorito)');
    }

    await _prefs.setStringList(
      AppConstants.favoritesKey,
      current.toList(growable: false),
    );
    return !isFavorite;
  }
}