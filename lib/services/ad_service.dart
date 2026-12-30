import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import 'pro_controller.dart';

/// Banner and full-screen interstitial video ad manager for free users.
/// Automatically disabled when Pro is unlocked.
class AdService {
  AdService._();

  static bool _initialized = false;
  static InterstitialAd? _interstitialAd;
  static bool _isLoadingInterstitial = false;
  static DateTime? _lastInterstitialShownAt;
  static int _saveCountSinceAd = 0;
  static int _analyticsVisitsSinceAd = 0;

  static const Duration minCooldown = Duration(seconds: 60);

  static const String _prodBannerId =
      String.fromEnvironment('ADMOB_BANNER_IOS', defaultValue: '');
  static const String _prodInterstitialId =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS', defaultValue: '');

  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _testIosInterstitialId =
      'ca-app-pub-3940256099942544/5135589807';

  static String get bannerAdUnitId =>
      _prodBannerId.isNotEmpty ? _prodBannerId : _testIosBannerId;

  static String get interstitialAdUnitId =>
      _prodInterstitialId.isNotEmpty ? _prodInterstitialId : _testIosInterstitialId;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      if (Platform.isIOS) {
        final status =
            await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      }
      await MobileAds.instance.initialize();
      _initialized = true;
      preloadInterstitial();
    } catch (_) {
      // Safe no-op in widget tests or non-mobile platforms.
    }
  }

  static void preloadInterstitial() {
    if (kIsWeb || _isLoadingInterstitial || _interstitialAd != null) return;
    try {
      if (!Platform.isIOS) return;
      _isLoadingInterstitial = true;
      InterstitialAd.load(
        adUnitId: interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _isLoadingInterstitial = false;
            _interstitialAd = ad;
          },
          onAdFailedToLoad: (_) {
            _isLoadingInterstitial = false;
            _interstitialAd = null;
          },
        ),
      );
    } catch (_) {
      _isLoadingInterstitial = false;
    }
  }

  static bool _canShowNow() {
    final last = _lastInterstitialShownAt;
    if (last == null) return true;
    return DateTime.now().difference(last) >= minCooldown;
  }

  static Future<bool> _showInterstitial() async {
    if (kIsWeb) return false;
    final ad = _interstitialAd;
    if (ad == null || !_canShowNow()) {
      preloadInterstitial();
      return false;
    }
    _interstitialAd = null;
    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShownAt = DateTime.now();
      },
      onAdDismissedFullScreenContent: (shownAd) {
        shownAd.dispose();
        preloadInterstitial();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (failedAd, _) {
        failedAd.dispose();
        preloadInterstitial();
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    try {
      await ad.show();
      return completer.future.timeout(
        const Duration(seconds: 120),
        onTimeout: () => true,
      );
    } catch (_) {
      ad.dispose();
      preloadInterstitial();
      return false;
    }
  }

  /// Shows a full-screen video ad every 2 saved records (with >=60s cooldown).
  static Future<bool> maybeShowAfterSave({
    required bool isPro,
    required bool enabled,
  }) async {
    if (isPro || !enabled || kIsWeb) return false;
    _saveCountSinceAd += 1;
    if (_saveCountSinceAd < 2) {
      preloadInterstitial();
      return false;
    }
    final shown = await _showInterstitial();
    if (shown) {
      _saveCountSinceAd = 0;
    }
    return shown;
  }

  /// Shows a full-screen video ad every 3 visits to Analytics tab (with >=60s cooldown).
  static Future<bool> maybeShowOnAnalyticsTab({
    required bool isPro,
    required bool enabled,
  }) async {
    if (isPro || !enabled || kIsWeb) return false;
    _analyticsVisitsSinceAd += 1;
    if (_analyticsVisitsSinceAd < 3) {
      preloadInterstitial();
      return false;
    }
    final shown = await _showInterstitial();
    if (shown) {
      _analyticsVisitsSinceAd = 0;
    }
    return shown;
  }
}

class BottomAdBanner extends StatefulWidget {
  const BottomAdBanner({super.key, this.enabled = true});

  final bool enabled;

  @override
  State<BottomAdBanner> createState() => _BottomAdBannerState();
}

class _BottomAdBannerState extends State<BottomAdBanner> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (widget.enabled && !kIsWeb) {
      _loadAd();
    }
  }

  void _loadAd() {
    try {
      if (!Platform.isIOS) return;
      final ad = BannerAd(
        adUnitId: AdService.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
          },
        ),
      );
      ad.load();
      _bannerAd = ad;
    } catch (_) {
      // Ignore in test environments.
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPro = context.watch<ProController>().isPro;
    if (isPro || !widget.enabled || !_loaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: Alignment.center,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
