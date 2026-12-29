/// Constantes globales de la aplicación.
class AppConstants {
  AppConstants._();

  /// Información de la aplicación
  static const String appName = 'Inspiración SUD';
  static const String appVersion = '1.0.0';

  /// URLs del servidor
  static const String defaultContentUrl =
      'https://trivialm.elnodo.cc/inspirations.json';

  /// Límites y paginación
  static const int defaultPageSize = 20;
  static const int maxCacheAgeDays = 7;
  static const int maxCacheSizeMB = 100;

  /// Anuncios
  static const int interstitialFrequency = 16;
  static const int galleryBannerFrequency = 12;

  // IDs de PRODUCCIÓN de la cuenta del publicador. Se usan en builds
  // release. En debug (o si la cuenta no las tiene aprobadas) la app
  // recurre a los IDs de TEST de Google para que los anuncios se vean
  // y se pueda verificar la integración.
  static const String androidBannerAdUnitId =
      'ca-app-pub-7207120896055775/6102803099';
  static const String androidInterstitialAdUnitId =
      'ca-app-pub-7207120896055775/8403744364';
  static const String iosBannerAdUnitId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/4411468910';

  // IDs de TEST de Google (ofrecen anuncios "Test Ad" garantizados).
  // https://developers.google.com/admob/flutter/test-ads
  static const String androidTestBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String androidTestInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String iosTestBannerAdUnitId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String iosTestInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/4411468910';

  /// Timeouts de red (en segundos)
  static const int connectionTimeout = 5;
  static const int receiveTimeout = 10;

  /// Storage keys
  static const String favoritesKey = 'favorites_ids';
  static const String firstSessionKey = 'is_first_session';
  static const String themeModeKey = 'theme_mode';
  static const String localeKey = 'app_locale';
  static const String lastSyncKey = 'last_sync_timestamp';
  static const String cachedContentKey = 'cached_inspirations';

  /// URL externas
  /// Política de privacidad servida desde el mismo dominio que el
  /// catálogo. El archivo HTML se encuentra en `docs/privacy-policy.html`
  /// y debe subirse a `/usr/share/nginx/html/privacy-policy.html` en
  /// el servidor (ver `docs/README.md` para instrucciones).
  static const String privacyPolicyUrl =
      'https://trivialm.elnodo.cc/privacy-policy.html';
  static const String androidPackageName = 'com.inspiracionsud.inspiracion_sud';
  static const String iosAppStoreId = '000000000';

  /// Animaciones
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 350);
  static const Duration longAnimation = Duration(milliseconds: 500);
}