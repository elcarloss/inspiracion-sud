import '../../../core/network/api_client.dart';
import '../../../core/utils/logger.dart';
import '../../models/inspiration_model.dart';

/// DataSource remoto: descarga y deserializa el JSON desde el servidor.
abstract class InspirationRemoteDataSource {
  Future<List<InspirationModel>> fetchAll({String? overrideUrl});
}

class InspirationRemoteDataSourceImpl implements InspirationRemoteDataSource {
  InspirationRemoteDataSourceImpl(this._apiClient);

  static const String _tag = 'InspirationRemoteDS';

  final ApiClient _apiClient;

  @override
  Future<List<InspirationModel>> fetchAll({String? overrideUrl}) async {
    final raw = await _apiClient.getInspirations(overrideUrl: overrideUrl);
    final onlyMaps = raw.whereType<Map<String, dynamic>>().toList();
    final skipped = raw.length - onlyMaps.length;
    if (skipped > 0) {
      Log.d(_tag, 'fetchAll → $skipped elementos descartados (no son Map)');
    }
    final list = onlyMaps
        .map((Map<String, dynamic> e) => InspirationModel.fromJson(e))
        .where((m) => m.imageUrl.isNotEmpty)
        .toList(growable: false);
    final noImage = onlyMaps.length - list.length;
    if (noImage > 0) {
      Log.d(_tag, 'fetchAll → $noImage items descartados por URL vacía');
    }
    Log.d(
      _tag,
      'fetchAll → parseados=${list.length} de ${raw.length} recibidos',
    );
    return list;
  }
}