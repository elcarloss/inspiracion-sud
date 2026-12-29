import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../constants/app_constants.dart';
import '../storage/preferences_storage.dart';
import '../utils/logger.dart';

/// Gestor centralizado de Google AdMob.
///
/// Encapsula la inicialización, carga bajo demanda y reglas de frecuencia
/// de los anuncios intersticiales. La primera sesión del usuario
/// no mostrará intersticiales para mejorar la experiencia inicial.
class AdManager {
  AdManager(this._prefs);

  static const String _tag = 'AdManager';
  static const String _kImagesOpenedKey = 'images_opened_counter';

  /// Lista de IDs de dispositivo que se marcarán como "de prueba" en
  /// la configuración de AdMob. En modo debug se usa el ID
  /// `00000000-0000-0000-0000-000000000000`, que es el identificador
  /// que AdMob asigna a los emuladores y al propio binario de debug.
  /// En release la lista va vacía para que AdMob haga el targeting
  /// real de producción.
  static const List<String> _kDebugTestDeviceIds = <String>[
    '00000000-0000-0000-0000-000000000000',
  ];

  final PreferencesStorage _prefs;

  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  bool _initialized = false;

  bool get isFirstSession =>
      _prefs.getBool(AppConstants.firstSessionKey) ?? true;

  int get _imagesOpened => _prefs.getInt(_kImagesOpenedKey) ?? 0;

  Future<void> _setImagesOpened(int value) async {
    await _prefs.setInt(_kImagesOpenedKey, value);
  }

  Future<void> markSessionCompleted() async {
    await _prefs.setBool(AppConstants.firstSessionKey, false);
    Log.d(_tag, 'markSessionCompleted → firstSession=false');
  }

  /// Inicializa el SDK de AdMob.
  ///
  /// Es seguro llamar a este método varias veces (la segunda llamada
  /// es no-op para evitar reinicializar el SDK).
  Future<void> initialize() async {
    if (_initialized) {
      Log.d(_tag, 'initialize() idempotente → skip');
      return;
    }
    _initialized = true;
    final done = Log.t(_tag, 'MobileAds.instance.initialize');
    try {
      await MobileAds.instance.initialize();
      unawaited(
        MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(
            tagForChildDirectedTreatment: TagForChildDirectedTreatment.no,
            tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.no,
            // En debug registramos el ID emulador de AdMob para que
            // reciba el "Test Ad" en vez de la respuesta de "no fill"
            // típica de cuentas no aprobadas. En release la lista va
            // vacía → targeting real de producción.
            testDeviceIds:
                kDebugMode ? _kDebugTestDeviceIds : const <String>[],
          ),
        ),
      );
      done('ok');
    } catch (e, st) {
      done('fail');
      Log.e(_tag, 'initialize falló', e, st);
      rethrow;
    }
  }

  /// ID de AdMob efectivo para banners, según plataforma y modo.
  ///
  /// En `kDebugMode` se usan los IDs de TEST de Google para garantizar
  /// que los banners se vean aunque la cuenta de AdMob no tenga las
  /// unidades de producción aprobadas o la app esté sin revisar por
  /// AdMob. En release se usan las unidades reales del publicador.
  String get _bannerUnitId {
    if (kIsWeb) return '';
    final isIos = Platform.isIOS;
    final id = kDebugMode
        ? (isIos
            ? AppConstants.iosTestBannerAdUnitId
            : AppConstants.androidTestBannerAdUnitId)
        : (isIos
            ? AppConstants.iosBannerAdUnitId
            : AppConstants.androidBannerAdUnitId);
    Log.d(
      _tag,
      'banner unitId (${isIos ? "ios" : "android"}, '
      '${kDebugMode ? "TEST" : "PROD"})=$id',
    );
    return id;
  }

  /// ID de AdMob efectivo para intersticiales (mismo criterio que
  /// `_bannerUnitId`).
  String get _interstitialUnitId {
    if (kIsWeb) return '';
    final isIos = Platform.isIOS;
    final id = kDebugMode
        ? (isIos
            ? AppConstants.iosTestInterstitialAdUnitId
            : AppConstants.androidTestInterstitialAdUnitId)
        : (isIos
            ? AppConstants.iosInterstitialAdUnitId
            : AppConstants.androidInterstitialAdUnitId);
    Log.d(
      _tag,
      'interstitial unitId (${isIos ? "ios" : "android"}, '
      '${kDebugMode ? "TEST" : "PROD"})=$id',
    );
    return id;
  }

  /// Crea un [BannerAd] listo para añadirse a un [AdWidget].
  BannerAd createBanner({
    required VoidCallback onLoaded,
    VoidCallback? onFailed,
  }) {
    final ad = BannerAd(
      adUnitId: _bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          Log.d(_tag, 'banner onAdLoaded unitId=$_bannerUnitId');
          onLoaded();
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          Log.e(
            _tag,
            'banner onAdFailedToLoad unitId=$_bannerUnitId '
            'code=$error.code domain=$error.domain '
            'message=$error.message',
            error,
          );
          ad.dispose();
          onFailed?.call();
        },
      ),
    );
    _bannerAd = ad;
    Log.d(_tag, 'banner creado → load() pendiente');
    return ad;
  }

  /// Precarga un intersticial si no hay uno ya cargado.
  void preloadInterstitial() {
    if (_interstitialAd != null) {
      Log.d(_tag, 'preloadInterstitial → ya hay uno en memoria, skip');
      return;
    }

    final unitId = _interstitialUnitId;
    final done = Log.t(_tag, 'InterstitialAd.load unitId=$unitId');
    InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd = ad;
          done('ok');
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd = null;
          done('fail');
          Log.e(
            _tag,
            'interstitial onAdFailedToLoad unitId=$unitId '
            'code=$error.code domain=$error.domain '
            'message=$error.message',
            error,
          );
        },
      ),
    );
  }

  /// Registra la apertura de una imagen y muestra un intersticial si
  /// corresponde (cada [AppConstants.interstitialFrequency] = 16 imágenes,
  /// salvo en la primera sesión).
  Future<void> onImageOpened() async {
    if (isFirstSession) {
      Log.d(_tag, 'onImageOpened → primera sesión, sin intersticial');
      return;
    }

    final opened = _imagesOpened + 1;
    await _setImagesOpened(opened);
    final freq = AppConstants.interstitialFrequency;
    final shouldShow = opened % freq == 0;
    Log.d(
      _tag,
      'onImageOpened counter=$opened freq=$freq shouldShow=$shouldShow',
    );
    if (shouldShow) {
      await showInterstitial();
    }
  }

  Future<void> showInterstitial() async {
    final ad = _interstitialAd;
    if (ad == null) {
      Log.d(
        _tag,
        'showInterstitial → no hay ad precargado, recargo en background',
      );
      preloadInterstitial();
      return;
    }

    final done = Log.t(_tag, 'interstitial.show');
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (InterstitialAd ad) {
        Log.d(_tag, 'interstitial onAdDismissedFullScreenContent');
        ad.dispose();
        _interstitialAd = null;
        preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
        Log.e(
          _tag,
          'interstitial onAdFailedToShowFullScreenContent '
          'code=$error.code domain=$error.domain '
          'message=$error.message',
          error,
        );
        ad.dispose();
        _interstitialAd = null;
      },
    );
    try {
      await ad.show();
      done('ok');
    } catch (e, st) {
      done('fail');
      Log.e(_tag, 'interstitial.show lanzó', e, st);
    }
  }

  void dispose() {
    Log.d(
      _tag,
      'dispose banner=${_bannerAd != null} interstitial=${_interstitialAd != null}',
    );
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
  }
}