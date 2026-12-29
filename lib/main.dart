import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'app.dart';
import 'core/ads/ad_manager.dart';
import 'core/di/injection.dart';
import 'core/utils/logger.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(_bootstrap, (error, stack) async {
    Log.e('Zone', 'Error no controlado', error, stack);
  });
}

Future<void> _bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  Log.d('BOOT', 'WidgetsFlutterBinding OK');

  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  Log.d('BOOT', 'Orientations set → portrait');

  // ===== Logging verboso para troubleshooting de imágenes =====
  // El flutter_cache_manager tiene su propio logLevel; subirlo a verbose
  // hace que el package imprima cada paso del ciclo de vida del cache
  // (descarga, hit/miss, eviction, errores HTTP). cached_network_image
  // tiene su propio logLevel que muestra eventos de su stream interno.
  CacheManager.logLevel = CacheManagerLogLevel.verbose;
  CachedNetworkImage.logLevel = CacheManagerLogLevel.verbose;
  Log.d(
    'BOOT',
    'flutter_cache_manager.logLevel=verbose '
    'cached_network_image.logLevel=verbose',
  );

  FlutterError.onError = (FlutterErrorDetails details) {
    Log.e('FlutterError', details.exceptionAsString());
    if (details.stack != null) {
      Log.e('FlutterError', 'stack', null, details.stack);
    }
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    Log.e('PlatformError', 'uncaught', error, stack);
    return true;
  };

  Log.d('BOOT', 'setupDependencies → start');
  await setupDependencies();
  Log.d('BOOT', 'setupDependencies → ok');

  try {
    final adManager = sl<AdManager>();
    Log.d('BOOT', 'AdManager.initialize → start');
    await adManager.initialize();
    Log.d('BOOT', 'AdManager.preloadInterstitial → start');
    adManager.preloadInterstitial();
  } catch (e, st) {
    Log.e('BOOT', 'AdManager no inicializado', e, st);
  }

  Log.d('BOOT', 'runApp');
  runApp(const InspiracionSudApp());
}