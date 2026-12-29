import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/favorites/favorites_bloc.dart';
import '../widgets/empty_state.dart';
import '../widgets/inspiration_card.dart';

/// Pantalla de favoritos.
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos')),
      body: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, state) {
          if (state.status == FavoritesStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == FavoritesStatus.failure) {
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Algo salió mal',
              message: state.errorMessage,
            );
          }
          if (state.items.isEmpty) {
            return const EmptyState(
              icon: Icons.favorite_border,
              title: 'Sin favoritos aún',
              message: 'Toca el corazón en cualquier imagen para guardarla aquí.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              final inspiration = state.items[index];
              return InspirationCard(
                key: ValueKey('favorites-${inspiration.id}'),
                inspiration: inspiration,
                heroPrefix: 'favorites',
              );
            },
          );
        },
      ),
    );
  }
}