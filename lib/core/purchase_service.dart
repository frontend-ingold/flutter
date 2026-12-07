import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

/// One-time "Ludo Pro" purchase (non-consumable).
///
/// Create a product with this exact ID in Google Play Console
/// (Monetize > In-app products) as a one-time, non-consumable product.
const proProductId = 'ludo_pro_unlock';

class PurchaseService extends ChangeNotifier {
  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Store reachable and the product exists.
  bool available = false;
  bool busy = false;
  ProductDetails? product;

  /// Last message for the UI (error / info); cleared when read.
  String? message;

  /// Store price; Indian prices are shown as ₹ (no decimals).
  String get price {
    final p = product;
    if (p == null) return '';
    if (p.currencyCode == 'INR') {
      final v = p.rawPrice;
      return '₹${v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(2)}';
    }
    return p.price;
  }

  Future<void> init() async {
    try {
      available = await _iap.isAvailable();
      if (!available) return;
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      final r = await _iap.queryProductDetails({proProductId});
      if (r.productDetails.isNotEmpty) product = r.productDetails.first;
      available = product != null;
      // Re-check ownership with the store (covers reinstall / new phone).
      if (available && !appState.isPro) await _iap.restorePurchases();
    } catch (_) {
      available = false; // unsupported platform (e.g. desktop) or no store
    }
    notifyListeners();
  }

  Future<void> buyPro() async {
    final p = product;
    if (p == null || busy) return;
    busy = true;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: p));
    } catch (_) {
      _finish('Could not start the purchase');
    }
  }

  Future<void> restore() async {
    if (!available || busy) return;
    busy = true;
    notifyListeners();
    try {
      await _iap.restorePurchases();
      // Nothing restored => no stream event; stop the spinner after a moment.
      Future.delayed(const Duration(seconds: 6), () {
        if (busy) _finish(appState.isPro ? null : 'No purchase found to restore');
      });
    } catch (_) {
      _finish('Restore failed');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final d in list) {
      if (d.productID != proProductId) continue;
      switch (d.status) {
        case PurchaseStatus.pending:
          busy = true;
          notifyListeners();
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          appState.setPro(true);
          _finish(d.status == PurchaseStatus.purchased
              ? 'Ludo Pro unlocked!'
              : 'Purchase restored');
        case PurchaseStatus.error:
          _finish(d.error?.message ?? 'Purchase failed');
        case PurchaseStatus.canceled:
          _finish(null);
      }
      if (d.pendingCompletePurchase) {
        await _iap.completePurchase(d);
      }
    }
  }

  void _finish(String? msg) {
    busy = false;
    message = msg;
    notifyListeners();
  }

  String? takeMessage() {
    final m = message;
    message = null;
    return m;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final purchases = PurchaseService();
