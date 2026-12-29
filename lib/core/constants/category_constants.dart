import 'package:flutter/material.dart';

/// Categorías oficiales de la aplicación.
enum InspirationCategory {
  faith('fe', 'Fe', Icons.favorite_outline, Color(0xFFE53935)),
  hope('esperanza', 'Esperanza', Icons.lightbulb_outline, Color(0xFFFB8C00)),
  jesusChrist('jesucristo', 'Jesucristo', Icons.auto_awesome, Color(0xFF8E24AA)),
  family('familia', 'Familia', Icons.family_restroom, Color(0xFF43A047)),
  prayer('oracion', 'Oración', Icons.spa_outlined, Color(0xFF1E88E5)),
  scriptures('escrituras', 'Escrituras', Icons.menu_book_outlined, Color(0xFF6D4C41)),
  service('servicio', 'Servicio', Icons.volunteer_activism_outlined, Color(0xFF00897B)),
  temple('templo', 'Templos', Icons.temple_hindu, Color(0xFFD81B60));

  const InspirationCategory(this.id, this.label, this.icon, this.color);

  final String id;
  final String label;
  final IconData icon;
  final Color color;

  /// Aliases para ids que llegan del servidor pero no forman parte del
  /// enum oficial. Permite que categorías equivalentes (o con pequeños
  /// cambios de plural/typo) caigan en una categoría visible para el
  /// usuario en lugar de agruparse silenciosamente en "fe" como fallback.
  static const Map<String, InspirationCategory> _aliases = {
    'conferencia': InspirationCategory.faith,
    'inspiracion': InspirationCategory.hope,
    'felicidad': InspirationCategory.hope,
    'amor': InspirationCategory.family,
    'navidad': InspirationCategory.jesusChrist,
    'templos': InspirationCategory.temple,
    'escritura': InspirationCategory.scriptures,
    'servir': InspirationCategory.service,
    'oraciones': InspirationCategory.prayer,
  };

  static InspirationCategory fromId(String? id) {
    if (id == null || id.isEmpty) return InspirationCategory.faith;
    final lowered = id.toLowerCase().trim();
    for (final c in InspirationCategory.values) {
      if (c.id == lowered) return c;
    }
    return _aliases[lowered] ?? InspirationCategory.faith;
  }

  static List<InspirationCategory> get all => InspirationCategory.values;
}