import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:photo_view/photo_view.dart';

import '../../core/storage/share_file_cache.dart';
import '../../core/utils/share_helper.dart';
import '../../domain/entities/inspiration.dart';
import '../blocs/favorites/favorites_bloc.dart';
import '../widgets/banner_ad_widget.dart';

/// Vista de imagen en pantalla completa con zoom (PhotoView).
///
/// Renderiza la imagen de forma robusta independientemente de si la
/// animación [Hero] de entrada tiene éxito o no: el `PhotoView`
/// siempre obtiene el `ImageProvider` por su cuenta, por lo que la
/// imagen aparece aunque la animación se omita o se rompa.
class FullscreenImagePage extends StatefulWidget {
  const FullscreenImagePage({
    required this.inspiration,
    required this.heroTag,
    super.key,
  });

  final Inspiration inspiration;

  /// Tag compartido entre la miniatura y la página. El llamador es
  /// responsable de garantizar que sea globalmente único (debe incluir
  /// el id de la inspiración para evitar colisiones).
  final String heroTag;

  @override
  State<FullscreenImagePage> createState() => _FullscreenImagePageState();
}

class _FullscreenImagePageState extends State<FullscreenImagePage> {
  late final ImageProvider _imageProvider;

  @override
  void initState() {
    super.initState();
    // Creamos un ImageProvider estable por inspiración. Esto evita
    // que el Provider cambie entre frames (lo que provocaba que
    // PhotoView perdiera la imagen al navegar entre tarjetas).
    _imageProvider = CachedNetworkImageProvider(
      widget.inspiration.imageUrl,
      errorListener: (error) {
        debugPrint(
          '[CNI fullscreen] error '
          'id=${widget.inspiration.id} url=${widget.inspiration.imageUrl} '
          'error=$error',
        );
      },
    );
    debugPrint(
      '[Fullscreen] init id=${widget.inspiration.id} url=${widget.inspiration.imageUrl}',
    );

    // Pre-descargamos la imagen para que esté lista al compartir.
    ShareFileCache.ensureDownloaded(widget.inspiration).then((file) {
      debugPrint(
        '[Fullscreen] ShareFileCache.ensureDownloaded '
        'id=${widget.inspiration.id} result=${file?.path ?? "null"}',
      );
    }).catchError((e, st) {
      debugPrint(
        '[Fullscreen] ShareFileCache.ensureDownloaded threw '
        'id=${widget.inspiration.id} error=$e\n$st',
      );
    });

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
    // Registra apertura para anuncios intersticiales.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AdManagerScope.of(context).onImageOpened();
    });
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  Future<void> _share() async {
    final helper = context.read<ShareHelper>();
    await helper.shareInspiration(
      context: context,
      inspiration: widget.inspiration,
    );
  }

  @override
  Widget build(BuildContext context) {
    final inspiration = widget.inspiration;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Hero(
              tag: widget.heroTag,
              child: PhotoView(
                imageProvider: _imageProvider,
                backgroundDecoration: const BoxDecoration(color: Colors.black),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
                loadingBuilder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorBuilder: (_, error, stack) {
                  debugPrint(
                    '[PhotoView] error '
                    'id=${inspiration.id} url=${inspiration.imageUrl} '
                    'error=$error\n$stack',
                  );
                  return const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 64,
                    ),
                  );
              }),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.4),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  BlocBuilder<FavoritesBloc, FavoritesState>(
                    builder: (context, state) {
                      final isFav = state.isFavorite(inspiration.id);
                      return IconButton(
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.redAccent : Colors.white,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.4),
                        ),
                        onPressed: () => context
                            .read<FavoritesBloc>()
                            .add(FavoriteToggled(inspiration.id)),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.share, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.4),
                    ),
                    tooltip: 'Compartir',
                    onPressed: _share,
                  ),
                ],
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.18,
            minChildSize: 0.05,
            maxChildSize: 0.55,
            builder: (_, controller) {
              return Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 12,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: inspiration.category.color.withValues(alpha: 0.15),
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
                            style: TextStyle(
                              color: inspiration.category.color,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      inspiration.title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      inspiration.message,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        height: 1.4,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (inspiration.scriptureReference != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              inspiration.scriptureReference!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _share,
                        icon: const Icon(Icons.share),
                        label: const Text('Compartir imagen'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const BannerAdWidget(),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
