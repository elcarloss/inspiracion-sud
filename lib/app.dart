import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/ads/ad_manager.dart';
import 'core/di/injection.dart';
import 'core/storage/preferences_storage.dart';
import 'core/storage/share_file_cache.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'core/utils/logger.dart';
import 'core/utils/share_helper.dart';
import 'presentation/blocs/favorites/favorites_bloc.dart';
import 'presentation/blocs/gallery/gallery_bloc.dart';
import 'presentation/pages/root_shell.dart';
import 'presentation/pages/splash_screen.dart';
import 'presentation/widgets/banner_ad_widget.dart';

class InspiracionSudApp extends StatefulWidget {
  const InspiracionSudApp({super.key});

  @override
  State<InspiracionSudApp> createState() => _InspiracionSudAppState();
}

class _InspiracionSudAppState extends State<InspiracionSudApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Limpieza final: borrar la carpeta temporal de imágenes de
    // share. Si el sistema ya reclama espacio antes, Android borra
    // `getCacheDir()` por su cuenta; esto es por si acaso.
    unawaited(ShareFileCache.cleanup());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    Log.d('App', 'didChangeAppLifecycleState → $state');
    if (state == AppLifecycleState.detached) {
      unawaited(ShareFileCache.cleanup());
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
    );

    final preferences = sl<PreferencesStorage>();
    final adManager = sl<AdManager>();
    final shareHelper = sl<ShareHelper>();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ShareHelper>.value(value: shareHelper),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => ThemeCubit(preferences),
          ),
          BlocProvider(
            create: (_) => FavoritesBloc(
              toggleFavorite: sl(),
              getFavorites: sl(),
              getInspirations: sl(),
            )..add(const FavoritesStarted()),
          ),
          BlocProvider(
            create: (_) => sl<GalleryBloc>()..add(const GalleryStarted()),
          ),
        ],
        child: AdManagerScope(
          adManager: adManager,
          child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) {
              return MaterialApp(
                title: 'Inspiración SUD',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: mode,
                home: const _SplashGate(),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Coordina el momento de transición entre el splash y la UI principal.
///
/// Mantiene el splash visible durante al menos [kMinSplashDuration] para
/// que las animaciones del splash alcancen a ser percibidas por el
/// usuario, y solo deja pasar a la UI principal cuando además el
/// [GalleryBloc] ya tiene contenido en memoria (o terminó en error).
class _SplashGate extends StatefulWidget {
  const _SplashGate();

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  static const Duration kMinSplashDuration = Duration(milliseconds: 1500);

  Timer? _timer;
  bool _minTimeReached = false;

  /// Evita llamar a [AdManager.markSessionCompleted] más de una vez
  /// en la misma vida de la pantalla. Es seguro llamar al método
  /// varias veces (es idempotente), pero filtramos aquí para no
  /// escribir en SharedPreferences en cada rebuild de la galería.
  bool _firstSessionMarked = false;

  @override
  void initState() {
    super.initState();
    Log.d('SplashGate', 'initState → minSplash=${kMinSplashDuration.inMilliseconds}ms');
    _timer = Timer(kMinSplashDuration, () {
      Log.d('SplashGate', 'minSplash elapsed');
      if (mounted) setState(() => _minTimeReached = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GalleryBloc, GalleryState>(
      buildWhen: (a, b) =>
          a.status != b.status ||
          a.items.isEmpty != b.items.isEmpty,
      builder: (context, galleryState) {
        final dataReady = galleryState.items.isNotEmpty ||
            galleryState.status == GalleryStatus.failure;
        if (dataReady && _minTimeReached) {
          // Primera vez que el usuario ve contenido: marcar el fin de
          // la "primera sesión" para que, a partir de ahora, los
          // intersticiales empiecen a contar y puedan mostrarse.
          // Sin este flag, `isFirstSession` se queda en `true` para
          // siempre y `AdManager.onImageOpened` nunca pasa del early
          // return, así que el usuario nunca ve un intersticial.
          if (!_firstSessionMarked) {
            _firstSessionMarked = true;
            Log.d('SplashGate', 'dataReady → markSessionCompleted');
            AdManagerScope.of(context).markSessionCompleted();
          }
          return const RootShell();
        }
        return const SplashScreen();
      },
    );
  }
}