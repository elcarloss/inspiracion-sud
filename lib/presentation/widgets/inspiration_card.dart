import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/utils/logger.dart';
import '../../core/utils/share_helper.dart';
import '../../domain/entities/inspiration.dart';
import '../blocs/favorites/favorites_bloc.dart';
import '../pages/fullscreen_image_page.dart';

/// Tarjeta utilizada en la galería.
class InspirationCard extends StatelessWidget {
  const InspirationCard({
    required this.inspiration,
    super.key,
    this.heroPrefix = 'card',
  });

  final Inspiration inspiration;

  /// Prefijo que identifica la pantalla de origen (galería, favoritos,
  /// búsqueda, etc.). Se concatena con el id de la inspiración para
  /// construir el [Hero.tag] de forma globalmente única.
  final String heroPrefix;

  String get _heroTag => '$heroPrefix-${inspiration.id}';

  String get _imageUrl => inspiration.thumbnailUrl.isNotEmpty
      ? inspiration.thumbnailUrl
      : inspiration.imageUrl;

  Future<void> _share(BuildContext context) async {
    final helper = context.read<ShareHelper>();
    await helper.shareInspiration(
      context: context,
      inspiration: inspiration,
    );
  }

  void _openFullscreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullscreenImagePage(
          inspiration: inspiration,
          heroTag: _heroTag,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: InkWell(
        onTap: () => _openFullscreen(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // AspectRatio fijo 1.0. Las imágenes del servidor tienen
            // aspect ratios variados (1:1, 4:5, 2:3, 16:10…), por lo
            // que con BoxFit.cover las no cuadradas se cropean un
            // poco. Es preferible a que `CachedNetworkImage` se quede
            // atascado en el placeholder (problema que vimos con un
            // widget que cambiaba el aspect ratio en runtime).
            AspectRatio(
              aspectRatio: inspiration.aspectRatio,
              child: Hero(
                tag: _heroTag,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: _imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Shimmer.fromColors(
                      baseColor: theme.colorScheme.surfaceContainerHigh,
                      highlightColor: theme.colorScheme.surface,
                      child: Container(
                        color: theme.colorScheme.surfaceContainerHigh,
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: theme.colorScheme.surfaceContainerHigh,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            color: theme.colorScheme.outline,
                            size: 40,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Imagen no disponible',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                    memCacheWidth: 1080,
                    imageBuilder: (context, imageProvider) {
                      Log.d(
                        'CNI card',
                        'loaded id=${inspiration.id} url=$_imageUrl',
                      );
                      return Image(
                        image: imageProvider,
                        fit: BoxFit.cover,
                      );
                    },
                    errorListener: (error) {
                      Log.e(
                        'CNI card',
                        'error id=${inspiration.id} url=$_imageUrl',
                        error,
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          inspiration.category.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          inspiration.category.icon,
                          size: 14,
                          color: inspiration.category.color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          inspiration.category.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: inspiration.category.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  BlocBuilder<FavoritesBloc, FavoritesState>(
                    buildWhen: (a, b) =>
                        a.isFavorite(inspiration.id) !=
                        b.isFavorite(inspiration.id),
                    builder: (context, state) {
                      final isFav = state.isFavorite(inspiration.id);
                      return IconButton(
                        tooltip: isFav
                            ? 'Quitar de favoritos'
                            : 'Agregar a favoritos',
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.redAccent : null,
                        ),
                        onPressed: () => context
                            .read<FavoritesBloc>()
                            .add(FavoriteToggled(inspiration.id)),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Compartir',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => _share(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inspiration.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    inspiration.message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
