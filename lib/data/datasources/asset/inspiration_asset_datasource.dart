import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../models/inspiration_model.dart';

/// DataSource que carga el JSON de inspiraciones empaquetado en
/// `assets/data/inspirations_sample.json`.
///
/// Sirve como fallback cuando la red no está disponible y no hay
/// caché previa, para que la app siempre tenga contenido inicial
/// que mostrar.
class InspirationAssetDataSource {
  InspirationAssetDataSource();

  static const String _path = 'assets/data/inspirations_sample.json';

  Future<List<InspirationModel>> loadAll() async {
    final raw = await rootBundle.loadString(_path);
    debugPrint('[AssetDS] cargó $_path (${raw.length} chars)');
    final decoded = jsonDecode(raw);
    final data = decoded is Map<String, dynamic> ? decoded['data'] : decoded;
    if (data is! List) {
      debugPrint('[AssetDS] formato inesperado, data no es List');
      return const [];
    }
    final list = data
        .whereType<Map<String, dynamic>>()
        .map(InspirationModel.fromJson)
        .toList(growable: false);
    debugPrint('[AssetDS] parseó ${list.length} inspiraciones');
    return list;
  }
}