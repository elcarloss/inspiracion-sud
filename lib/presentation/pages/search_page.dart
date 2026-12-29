import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/logger.dart';
import '../blocs/gallery/gallery_bloc.dart';
import '../widgets/empty_state.dart';
import '../widgets/inspiration_card.dart';

/// Pantalla de búsqueda con debounce y filtros en vivo.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

void _onChanged(String value) {
    setState(() {}); // Muestra/oculta el botón de limpiar.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      Log.d('SearchPage', 'debounced → query="${value.trim()}"');
      context.read<GalleryBloc>().add(GallerySearchChanged(value));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          focusNode: _focusNode,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Buscar por título o categoría...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.zero,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      _onChanged('');
                    },
                  ),
          ),
          style: theme.textTheme.bodyLarge,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: BlocBuilder<GalleryBloc, GalleryState>(
        builder: (context, state) {
          if (_controller.text.isEmpty && state.items.isEmpty) {
            return const EmptyState(
              icon: Icons.search,
              title: 'Empieza a escribir',
              message: 'Busca por palabra clave o nombre de categoría.',
            );
          }
          if (state.items.isEmpty) {
            return EmptyState(
              icon: Icons.search_off,
              title: 'Sin resultados',
              message: 'No encontramos inspiraciones que coincidan con "${_controller.text}".',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              final inspiration = state.items[index];
              return InspirationCard(
                key: ValueKey('search-${inspiration.id}'),
                inspiration: inspiration,
                heroPrefix: 'search',
              );
            },
          );
        },
      ),
    );
  }
}