import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants/category_constants.dart';
import '../../core/utils/logger.dart';

/// Chip seleccionable para las categorías.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    required this.category,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final InspirationCategory? category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = category?.label ?? 'Todas';
    final icon = category?.icon ?? Icons.apps_rounded;
    final color = category?.color ?? theme.colorScheme.primary;

    return FilterChip(
      selected: isSelected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 18,
        color: isSelected ? color : theme.colorScheme.onSurfaceVariant,
      ),
      label: Text(label),
      selectedColor: color.withValues(alpha: 0.15),
      side: isSelected
          ? BorderSide(color: color.withValues(alpha: 0.6), width: 1)
          : BorderSide.none,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: isSelected ? color : theme.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

/// Vista horizontal reutilizable de chips.
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    required this.selected,
    required this.onCategoryChanged,
    super.key,
  });

  final InspirationCategory? selected;
  final ValueChanged<InspirationCategory?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          CategoryChip(
            category: null,
            isSelected: selected == null,
            onTap: () => onCategoryChanged(null),
          ),
          const SizedBox(width: 8),
          ...InspirationCategory.values.map(
            (c) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CategoryChip(
                category: c,
                isSelected: selected == c,
                onTap: () => onCategoryChanged(c),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget de marcador de posición mientras se carga una imagen.
class ImagePlaceholder extends StatelessWidget {
  const ImagePlaceholder({super.key, this.aspectRatio = 1.0});
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Shimmer.fromColors(
        baseColor: theme.colorScheme.surfaceContainerHigh,
        highlightColor: theme.colorScheme.surface,
        child: Container(color: theme.colorScheme.surfaceContainerHigh),
      ),
    );
  }
}

/// Imagen con caché y placeholder consistente.
///
/// Usa un `AspectRatio` fijo (o el que pase el llamador). El cambio
/// dinámico de aspect ratio en runtime provocaba que `CachedNetworkImage`
/// se quedara atascado en el placeholder; con un aspect ratio estable
/// la imagen termina de cargar siempre.
class CachedInspirationImage extends StatelessWidget {
  const CachedInspirationImage({
    required this.url,
    this.aspectRatio,
    this.fit = BoxFit.cover,
    super.key,
  });

  final String url;
  final double? aspectRatio;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      placeholder: (_, __) => ImagePlaceholder(aspectRatio: aspectRatio ?? 1.0),
      errorWidget: (_, __, ___) => Container(
        color: theme.colorScheme.surfaceContainerHigh,
        child: Icon(
          Icons.broken_image_outlined,
          color: theme.colorScheme.outline,
          size: 48,
        ),
      ),
      memCacheWidth: 1080,
      errorListener: (error) {
        Log.e('CNI featured', 'error url=$url', error);
      },
    );

    if (aspectRatio != null) {
      return AspectRatio(aspectRatio: aspectRatio!, child: image);
    }
    return image;
  }
}