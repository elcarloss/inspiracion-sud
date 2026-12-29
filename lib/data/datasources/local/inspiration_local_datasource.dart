import 'dart:convert';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/preferences_storage.dart';
import '../../../core/utils/logger.dart';
import '../../models/inspiration_model.dart';

/// DataSource local para almacenar en caché el JSON descargado.
abstract class InspirationLocalDataSource {
  Future<List<InspirationModel>> readCache();
  Future<void> writeCache(List<InspirationModel> items);
  Future<DateTime?> getLastSync();
  Future<void> clear();
}

class InspirationLocalDataSourceImpl implements InspirationLocalDataSource {
  InspirationLocalDataSourceImpl(this._prefs);

  static const String _tag = 'InspirationLocalDS';

  final PreferencesStorage _prefs;

  @override
  Future<List<InspirationModel>> readCache() async {
    final raw = _prefs.getString(AppConstants.cachedContentKey);
    if (raw == null) {
      Log.d(_tag, 'readCache → null (primera ejecución)');
      return const [];
    }
    if (raw.isEmpty) {
      Log.d(_tag, 'readCache → string vacío');
      return const [];
    }
    Log.d(_tag, 'readCache → ${raw.length} chars');

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        Log.d(_tag, 'readCache → decoded no es List, type=${decoded.runtimeType}');
        return const [];
      }

      final list = decoded
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> e) => InspirationModel.fromJson(e))
          .where((m) => m.imageUrl.isNotEmpty)
          .toList(growable: false);
      final skipped = decoded.length - list.length;
      if (skipped > 0) {
        Log.d(_tag, 'readCache → $skipped items descartados por URL vacía');
      }
      Log.d(_tag, 'readCache → ok items=${list.length}');
      return list;
    } on FormatException catch (e) {
      Log.e(_tag, 'readCache → JSON malformado, limpiando caché', e);
      await clear();
      return const [];
    } catch (e, st) {
      Log.e(_tag, 'readCache → excepción inesperada', e, st);
      return const [];
    }
  }

  @override
  Future<void> writeCache(List<InspirationModel> items) async {
    final done = Log.t(_tag, 'writeCache items=${items.length}');
    try {
      final encoded =
          jsonEncode(items.map((InspirationModel e) => e.toJson()).toList());
      await _prefs.setString(AppConstants.cachedContentKey, encoded);
      await _prefs.setInt(
        AppConstants.lastSyncKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      done('ok ${encoded.length} chars');
    } catch (e, st) {
      done('fail');
      Log.e(_tag, 'writeCache falló', e, st);
      rethrow;
    }
  }

  @override
  Future<DateTime?> getLastSync() async {
    final ts = _prefs.getInt(AppConstants.lastSyncKey);
    if (ts == null) {
      Log.d(_tag, 'getLastSync → null');
      return null;
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(ts);
    Log.d(_tag, 'getLastSync → $dt');
    return dt;
  }

  @override
  Future<void> clear() async {
    Log.d(_tag, 'clear → borrando ${AppConstants.cachedContentKey} '
        'y ${AppConstants.lastSyncKey}');
    await _prefs.remove(AppConstants.cachedContentKey);
    await _prefs.remove(AppConstants.lastSyncKey);
  }
}