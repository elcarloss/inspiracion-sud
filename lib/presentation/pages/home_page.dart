import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../blocs/gallery/gallery_bloc.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/empty_state.dart';
import '../widgets/inspiration_card.dart';
import '../widgets/share_app_card.dart';
import 'search_page.dart';

/// Pantalla principal: una tarjeta por categoría.
///
/// Cada categoría presente en el dataset expone su inspiración más
/// reciente. Esto da al usuario una visión general inmediata del
/// contenido disponible sin tener que navegar a la pestaña de galería.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<GalleryBloc>().add(const GalleryStarted());
        },
        child: BlocBuilder<GalleryBloc, GalleryState>(
          buildWhen: (a, b) =>
              a.byCategory != b.byCategory ||
              a.items != b.items ||
              a.status != b.status ||
              a.errorMessage != b.errorMessage,
          builder: (context, state) {
            // 1) Loader inicial sin datos ni error.
            if (state.status == GalleryStatus.loading &&
                state.byCategory.isEmpty && state.items.isEmpty) {
              return const _SliverScaffold(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                ],
              );
            }

            // 2) Estado de error sin caché previa.
            if (state.status == GalleryStatus.failure &&
                state.byCategory.isEmpty && state.items.isEmpty) {
              return _SliverScaffold(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Sin conexión',
                      message: state.errorMessage ??
                          'No se pudo cargar el contenido.',
                      action: FilledButton.icon(
                        onPressed: () => context
                            .read<GalleryBloc>()
                            .add(const GalleryStarted()),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ),
                  ),
                ],
              );
            }

            // 3) Sin contenido en absoluto.
            if (state.byCategory.isEmpty && state.items.isEmpty) {
              return const _SliverScaffold(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.image_not_supported_outlined,
                      title: 'Sin contenido',
                      message: 'Aún no hay imágenes disponibles.',
                    ),
                  ),
                ],
              );
            }

            // 4) Una tarjeta por categoría (la más reciente de cada una).
            // Usamos `state.byCategory` (calculado en el BLoC sobre el
            // dataset completo) para que se muestren TODAS las
            // categorías aunque la galería aún no haya paginado.
            final perCategory = state.byCategory;

            return _SliverScaffold(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: 24),
                  sliver: SliverList.builder(
                    itemCount: perCategory.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return const SectionHeader(
                          title: 'Explora por categoría',
                          subtitle:
                              'Una imagen inspiradora para cada área de tu día',
                        );
                      }
                      final inspiration = perCategory[index - 1];
                      return Column(
                        children: [
                          InspirationCard(
                            key: ValueKey('home-${inspiration.id}'),
                            inspiration: inspiration,
                            heroPrefix: 'home',
                          ),
                          // Banner de AdMob intercalado cada N elementos
                          // (después del primero para no solaparse con el
                          // encabezado de la sección).
                          if (index %
                              AppConstants.galleryBannerFrequency ==
                              0)
                            const Padding(
                              padding:
                                  EdgeInsets.symmetric(vertical: 8),
                              child: BannerAdWidget(),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: ShareAppCard()),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// `SliverAppBar.large` común a todas las pantallas de la pestaña Inicio.
class _SliverScaffold extends StatelessWidget {
  const _SliverScaffold({required this.slivers});

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          floating: true,
          snap: true,
          title: const Text('Inspiración SUD'),
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Buscar',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SearchPage(),
                  ),
                );
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
        ...slivers,
      ],
    );
  }
}