import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/ads/ad_manager.dart';
import '../../core/utils/logger.dart';

/// Widget que muestra un banner de AdMob.
///
/// El banner se crea y se carga de forma perezosa para evitar
/// afectar al rendimiento de scroll de la galería.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key, this.height = 60});

  final double height;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  static const String _tag = 'BannerAdWidget';

  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bannerAd != null) return;
    final adManager = AdManagerScope.of(context);
    Log.d(_tag, 'didChangeDependencies → creando banner lazy');
    _bannerAd = adManager.createBanner(
      onLoaded: () {
        Log.d(_tag, 'onLoaded → state=loaded');
        if (mounted) setState(() => _isLoaded = true);
      },
      onFailed: () {
        Log.d(_tag, 'onFailed → state=failed (se oculta)');
        if (mounted) setState(() => _failed = true);
      },
    );
    _bannerAd!.load();
  }

  @override
  void dispose() {
    Log.d(_tag, 'dispose → banner.dispose()');
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    if (!_isLoaded || _bannerAd == null) {
      return SizedBox(
        height: widget.height,
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return SizedBox(
      height: widget.height,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

/// InheritedWidget para exponer [AdManager] a los descendientes.
class AdManagerScope extends InheritedWidget {
  const AdManagerScope({
    required this.adManager,
    required super.child,
    super.key,
  });

  final AdManager adManager;

  static AdManager of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AdManagerScope>();
    assert(scope != null, 'AdManagerScope no encontrado en el árbol de widgets');
    return scope!.adManager;
  }

  @override
  bool updateShouldNotify(AdManagerScope oldWidget) =>
      adManager != oldWidget.adManager;
}