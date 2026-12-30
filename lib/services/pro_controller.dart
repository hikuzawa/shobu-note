import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ProStatusCode {
  verifyFailed,
  storeUnavailable,
  productNotFound,
  purchaseStartFailed,
  restoreUnavailable,
  restored,
  noPurchaseFound,
  restoreFailed,
  restoredThanks,
  purchasedThanks,
  purchaseError,
  purchaseCanceled,
}

/// Non-consumable one-time Pro upgrade for Shobu Note / PlayLedger:
/// - Permanently removes banner ads
/// - Unlocks CSV backup export, Face ID App Lock, photo attachments
class ProController extends ChangeNotifier {
  ProController({bool enableStoreListener = true})
      : _enableStoreListener = enableStoreListener;

  static const String _configuredProductId =
      String.fromEnvironment('SHOBU_PRO_PRODUCT_ID', defaultValue: '');

  static String get productId => _configuredProductId.isNotEmpty
      ? _configuredProductId
      : 'com.hikuzawa.shobunote.pro';

  static const String fallbackPriceLabelJa = '¥600';
  static const String fallbackPriceLabelEn = '\$3.99';
  static const String _prefKeyPro = 'shobu_note_pro_unlocked';

  final bool _enableStoreListener;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _isPro = false;
  bool _isBusy = false;
  bool _storeAvailable = false;
  ProductDetails? _productDetails;
  ProStatusCode? _statusCode;

  bool get isPro => _isPro;
  bool get isBusy => _isBusy;
  bool get storeAvailable => _storeAvailable;
  ProStatusCode? get statusCode => _statusCode;

  String priceLabelFor({required bool isEnglish}) =>
      _productDetails?.price ??
      (isEnglish ? fallbackPriceLabelEn : fallbackPriceLabelJa);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isPro = prefs.getBool(_prefKeyPro) ?? false;
    notifyListeners();

    if (!_enableStoreListener || kIsWeb) return;
    await _ensureStoreReady();
  }

  Future<bool> _ensureStoreReady() async {
    try {
      final iap = InAppPurchase.instance;
      _storeAvailable = await iap.isAvailable();
      if (!_storeAvailable) {
        notifyListeners();
        return false;
      }
      _subscription ??= iap.purchaseStream.listen(
        _handlePurchases,
        onError: (Object error) {
          _isBusy = false;
          _statusCode = ProStatusCode.verifyFailed;
          notifyListeners();
        },
      );
      if (_productDetails == null) {
        final response = await iap.queryProductDetails({productId});
        if (response.productDetails.isNotEmpty) {
          _productDetails = response.productDetails.first;
        }
      }
      notifyListeners();
      return true;
    } catch (_) {
      _storeAvailable = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> buyPro() async {
    if (_isPro || _isBusy) return;
    if (!_enableStoreListener || kIsWeb) {
      _statusCode = ProStatusCode.storeUnavailable;
      notifyListeners();
      return;
    }
    _isBusy = true;
    _statusCode = null;
    notifyListeners();
    try {
      final ready = await _ensureStoreReady();
      if (!ready) {
        _isBusy = false;
        _statusCode = ProStatusCode.storeUnavailable;
        notifyListeners();
        return;
      }
      final product = _productDetails;
      if (product == null) {
        _isBusy = false;
        _statusCode = ProStatusCode.productNotFound;
        notifyListeners();
        return;
      }
      final started = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _isBusy = false;
        _statusCode = ProStatusCode.purchaseStartFailed;
        notifyListeners();
      }
    } catch (_) {
      _isBusy = false;
      _statusCode = ProStatusCode.purchaseStartFailed;
      notifyListeners();
    }
  }

  Future<void> restorePurchases() async {
    if (_isBusy) return;
    if (!_enableStoreListener || kIsWeb) {
      _statusCode = ProStatusCode.restoreUnavailable;
      notifyListeners();
      return;
    }
    _isBusy = true;
    _statusCode = null;
    notifyListeners();
    try {
      final ready = await _ensureStoreReady();
      if (!ready) {
        _isBusy = false;
        _statusCode = ProStatusCode.restoreUnavailable;
        notifyListeners();
        return;
      }
      await InAppPurchase.instance.restorePurchases();
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (_isBusy) {
          _isBusy = false;
          _statusCode ??= _isPro
              ? ProStatusCode.restored
              : ProStatusCode.noPurchaseFound;
          notifyListeners();
        }
      });
    } catch (_) {
      _isBusy = false;
      _statusCode = ProStatusCode.restoreFailed;
      notifyListeners();
    }
  }

  Future<void> _handlePurchases(List<PurchaseDetails> detailsList) async {
    for (final details in detailsList) {
      if (details.productID != productId) continue;
      switch (details.status) {
        case PurchaseStatus.pending:
          _isBusy = true;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _unlockPro();
          _isBusy = false;
          _statusCode = details.status == PurchaseStatus.restored
              ? ProStatusCode.restoredThanks
              : ProStatusCode.purchasedThanks;
        case PurchaseStatus.error:
          _isBusy = false;
          _statusCode = ProStatusCode.purchaseError;
        case PurchaseStatus.canceled:
          _isBusy = false;
          _statusCode = ProStatusCode.purchaseCanceled;
      }
      if (details.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(details);
      }
      notifyListeners();
    }
  }

  Future<void> _unlockPro() async {
    _isPro = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyPro, true);
  }

  @visibleForTesting
  Future<void> setProForTesting(bool value) async {
    _isPro = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyPro, value);
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
