import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../core/theme/theme_cubit.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/share_helper.dart';
import '../blocs/gallery/gallery_bloc.dart';
import '../widgets/share_app_card.dart';

/// Pantalla de configuración.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const String _tag = 'SettingsPage';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeCubit = context.watch<ThemeCubit>();
    final shareHelper = context.read<ShareHelper>();

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _Section(title: 'Apariencia'),
          RadioGroup<ThemeMode>(
            groupValue: themeCubit.state,
            onChanged: (value) {
              if (value != null) themeCubit.setThemeMode(value);
            },
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: const Text('Seguir el sistema'),
                  value: ThemeMode.system,
                  secondary: const Icon(Icons.brightness_auto_outlined),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Tema claro'),
                  value: ThemeMode.light,
                  secondary: const Icon(Icons.light_mode_outlined),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Tema oscuro'),
                  value: ThemeMode.dark,
                  secondary: const Icon(Icons.dark_mode_outlined),
                ),
              ],
            ),
          ),
          const Divider(),
          _Section(title: 'Aplicación'),
          const ShareAppCard(compact: true),
          ListTile(
            leading: const Icon(Icons.star_rate_outlined),
            title: const Text('Calificar la aplicación'),
            subtitle: const Text('Tu opinión nos ayuda a mejorar.'),
            onTap: () async {
              final launched = await shareHelper.rateApp();
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No se pudo abrir la tienda de aplicaciones.'),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Política de privacidad'),
            onTap: () async {
              final launched = await shareHelper.openPrivacyPolicy();
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No se pudo abrir el enlace.'),
                  ),
                );
              }
            },
          ),
          const Divider(),
          _Section(title: 'Datos'),
          ListTile(
            leading: const Icon(Icons.refresh_outlined),
            title: const Text('Forzar recarga desde servidor'),
            subtitle: const Text(
              'Borra el caché local y vuelve a bajar el catálogo completo. '
              'Útil cuando el servidor agregó imágenes nuevas.',
            ),
            onTap: () => _confirmForceRefresh(context),
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Limpiar caché de imágenes'),
            subtitle: const Text(
              'Borra la caché de imágenes del dispositivo. Útil si una '
              'imagen queda en blanco o en el placeholder para siempre.',
            ),
            onTap: () => _confirmClearImageCache(context),
          ),
          const Divider(),
          _Section(title: 'Acerca de'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Versión'),
            subtitle: const Text('1.0.0'),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Inspiración SUD — Imágenes para fortalecer tu fe cada día.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmForceRefresh(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Forzar recarga'),
        content: const Text(
          'Se borrará el caché local y se bajará el catálogo completo '
          'desde el servidor. La operación puede tardar unos segundos '
          'dependiendo de tu conexión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Recargar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    Log.d(_tag, 'Forzar recarga confirmado → dispatch GalleryForceRefresh');
    final messenger = ScaffoldMessenger.of(context);
    context.read<GalleryBloc>().add(const GalleryForceRefresh());
    messenger.showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 3),
        content: Text('Recargando desde el servidor…'),
      ),
    );
  }

  Future<void> _confirmClearImageCache(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Limpiar caché de imágenes'),
        content: const Text(
          'Se borrará la caché interna de imágenes. Las cards seguirán '
          'mostrando el placeholder unos segundos mientras se vuelven a '
          'descargar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final done = Log.t(_tag, 'DefaultCacheManager.emptyCache');
    try {
      await DefaultCacheManager().emptyCache();
      done('ok');
      messenger.showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 3),
          content: Text('Caché de imágenes borrada'),
        ),
      );
    } catch (e, st) {
      done('fail');
      Log.e(_tag, 'emptyCache falló', e, st);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo limpiar la caché de imágenes'),
        ),
      );
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}