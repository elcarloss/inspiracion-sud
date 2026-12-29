import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/category_constants.dart';
import '../../domain/entities/inspiration.dart';
import '../../domain/entities/inspiration_filter.dart';
import '../blocs/gallery/gallery_bloc.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/category_chip.dart';
import '../widgets/empty_state.dart';
import '../widgets/inspiration_card.dart';

/// Página de galería con scroll, filtros y banner de AdMob.
class GalleryPage extends StatelessWidget {
  const GalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Galería'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: BlocBuilder<GalleryBloc, GalleryState>(
            buildWhen: (a, b) => a.filter.category != b.filter.category,
            builder: (context, state) {
              return CategoryFilterBar(
                selected: state.filter.category,
                onCategoryChanged: (category) {
                  context
                      .read<GalleryBloc>()
                      .add(GalleryCategoryChanged(category));
                },
              );
            },
          ),
        ),
      ),
      body: BlocBuilder<GalleryBloc, GalleryState>(
        buildWhen: (a, b) =>
            a.items != b.items ||
            a.filter != b.filter ||
            a.status != b.status ||
            a.errorMessage != b.errorMessage,
        builder: (context, state) {
          if (state.status == GalleryStatus.loading &&
              state.items.isEmpty &&
              state.byCategory.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == GalleryStatus.failure && state.items.isEmpty) {
            return EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Sin conexión',
              message: state.errorMessage ??
                  'No se pudo cargar la galería. Verifica tu conexión.',
              action: FilledButton.icon(
                onPressed: () => context
                    .read<GalleryBloc>()
                    .add(const GalleryStarted()),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            );
          }
          if (state.items.isEmpty) {
            return EmptyState(
              icon: Icons.filter_alt_off_outlined,
              title: 'Sin resultados',
              message: state.filter.isEmpty
                  ? 'Aún no hay imágenes disponibles.'
                  : 'Prueba con otra categoría o búsqueda.',
              action: TextButton.icon(
                onPressed: () => context
                    .read<GalleryBloc>()
                    .add(const GalleryFiltersCleared()),
                icon: const Icon(Icons.clear_all),
                label: const Text('Limpiar filtros'),
              ),
            );
          }

          return _GalleryBody(
            items: state.items,
            hasReachedEnd: state.hasReachedEnd,
            status: state.status,
            filter: state.filter,
          );
        },
      ),
    );
  }
}

/// Cuerpo de la galería. Es `StatefulWidget` para tener su propio
/// [ScrollController] y poder escuchar cambios de filtro y resetear
/// el scroll sin acoplar el listener a la página padre.
class _GalleryBody extends StatefulWidget {
  const _GalleryBody({
    required this.items,
    required this.hasReachedEnd,
    required this.status,
    required this.filter,
  });

  final List<Inspiration> items;
  final bool hasReachedEnd;
  final GalleryStatus status;
  final InspirationFilter filter;

  @override
  State<_GalleryBody> createState() => _GalleryBodyState();
}

class _GalleryBodyState extends State<_GalleryBody> {
  final ScrollController _scrollController = ScrollController();

  /// Última categoría renderizada. Se compara en [didUpdateWidget]
  /// para resetear el scroll al cambiar de filtro sin provocar
  /// reconstrucciones adicionales.
  InspirationCategory? _lastCategory;
  String? _lastQuery;

  @override
  void initState() {
    super.initState();
    _lastCategory = widget.filter.category;
    _lastQuery = widget.filter.query;
  }

  @override
  void didUpdateWidget(covariant _GalleryBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final filterChanged =
        _lastCategory != widget.filter.category ||
            _lastQuery != widget.filter.query;
    if (filterChanged) {
      _lastCategory = widget.filter.category;
      _lastQuery = widget.filter.query;
      _resetScrollToTop();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _resetScrollToTop() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_scrollController.hasClients) return;
      if (_scrollController.position.pixels != 0) {
        _scrollController.jumpTo(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () async {
        context.read<GalleryBloc>().add(const GalleryStarted());
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // Banner de AdMob **siempre** visible en la parte superior
          // de la galería, justo debajo del `CategoryFilterBar`.
          const SliverToBoxAdapter(child: BannerAdWidget()),
          SliverPadding(
            padding: const EdgeInsets.only(top: 12, bottom: 24),
            sliver: SliverList.builder(
              itemCount: widget.items.length,
              itemBuilder: (context, index) {
                final inspiration = widget.items[index];
                return InspirationCard(
                  key: ValueKey('gallery-${inspiration.id}'),
                  inspiration: inspiration,
                  heroPrefix: 'gallery',
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: widget.hasReachedEnd
                    ? Text(
                        'Has llegado al final ✨',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : widget.status == GalleryStatus.loadingMore
                        ? const CircularProgressIndicator()
                        : FilledButton.tonalIcon(
                            onPressed: () => context
                                .read<GalleryBloc>()
                                .add(const GalleryNextPageRequested()),
                            icon: const Icon(Icons.expand_more),
                            label: const Text('Cargar más'),
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}