import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../providers/hive_boxes.dart';

/// Google Play product id for PVG App Pro. Create a product with this exact
/// id in Play Console (Monetize → Products → Subscriptions, or In-app
/// products for a one-time unlock). Price, currency and billing period are
/// read from Play at runtime, so changing them in Play Console needs no app
/// update.
const kProProductId = 'pvg_pro';

/// Bookings allowed on the free plan. Pro (while the plan is active) is
/// unlimited.
const kFreeBookingLimit = 5;

const _kProUnlockedKey = 'pro_unlocked';

@immutable
class ProState {
  /// True when the user owns an active Pro purchase/subscription.
  final bool isPro;

  /// True while store availability and product details are being loaded.
  final bool loading;

  /// True while the Google Play purchase sheet is in progress.
  final bool purchasing;

  /// False when Google Play billing is unavailable on this device.
  final bool storeAvailable;

  /// Product from Google Play, or null if not (yet) loaded / not found.
  final ProductDetails? product;

  /// Localised price from Google Play, e.g. "₹499.00 / month".
  final String? priceLabel;

  /// Last error to surface to the user (cleared after it is shown).
  final String? error;

  const ProState({
    this.isPro = false,
    this.loading = true,
    this.purchasing = false,
    this.storeAvailable = false,
    this.product,
    this.priceLabel,
    this.error,
  });

  ProState copyWith({
    bool? isPro,
    bool? loading,
    bool? purchasing,
    bool? storeAvailable,
    ProductDetails? product,
    String? priceLabel,
    String? error,
    bool clearError = false,
  }) =>
      ProState(
        isPro: isPro ?? this.isPro,
        loading: loading ?? this.loading,
        purchasing: purchasing ?? this.purchasing,
        storeAvailable: storeAvailable ?? this.storeAvailable,
        product: product ?? this.product,
        priceLabel: priceLabel ?? this.priceLabel,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Google Play Billing for the Pro upgrade. Created once at app start so
/// purchases completed while the app was closed are delivered, unlocked and
/// acknowledged (Play refunds purchases not acknowledged within 3 days).
class ProNotifier extends StateNotifier<ProState> {
  ProNotifier() : super(ProState(isPro: _cachedPro())) {
    _init();
  }

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  static Box get _box => Hive.box(HiveBoxes.settings);
  static bool _cachedPro() => _box.get(_kProUnlockedKey) == true;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _init() async {
    if (!_supported) {
      state = state.copyWith(loading: false, storeAvailable: false);
      return;
    }
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => state = state.copyWith(
          purchasing: false, error: 'Purchase failed. Please try again.'),
    );
    await refresh();
  }

  /// Reloads store availability, the product's live price and ownership.
  Future<void> refresh() async {
    if (!_supported) return;
    state = state.copyWith(loading: true);
    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(loading: false, storeAvailable: false);
        return;
      }
      final response = await _iap.queryProductDetails({kProProductId});
      final product = _pickProduct(response.productDetails);
      state = state.copyWith(
        loading: false,
        storeAvailable: true,
        product: product,
        priceLabel: product == null ? null : _priceLabel(product),
      );
      await _syncOwnership();
    } catch (e) {
      debugPrint('Billing refresh failed: $e');
      state = state.copyWith(loading: false);
    }
  }

  /// Opens the Google Play purchase sheet. Returns false (with [ProState.error]
  /// set) when the purchase could not be started.
  Future<bool> buy() async {
    final product = state.product;
    if (!state.storeAvailable || product == null) {
      state = state.copyWith(
          error: 'Pro is not available right now. Please make sure Google '
              'Play is installed and you are signed in, then try again.');
      return false;
    }
    state = state.copyWith(purchasing: true, clearError: true);
    try {
      // Used for both subscriptions and one-time (non-consumable) products.
      final started = await _iap.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: product));
      if (!started) state = state.copyWith(purchasing: false);
      return started;
    } catch (e) {
      debugPrint('Billing buy failed: $e');
      state = state.copyWith(
          purchasing: false, error: 'Could not start the purchase.');
      return false;
    }
  }

  /// Re-checks Play for purchases owned by this Google account.
  Future<void> restore() async {
    if (!_supported || !state.storeAvailable) return;
    await _syncOwnership();
  }

  void clearError() => state = state.copyWith(clearError: true);

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.productID != kProProductId) {
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        continue;
      }
      switch (p.status) {
        case PurchaseStatus.pending:
          state = state.copyWith(purchasing: true);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _setPro(true);
          state = state.copyWith(purchasing: false, clearError: true);
        case PurchaseStatus.error:
          state = state.copyWith(
              purchasing: false,
              error: p.error?.message ?? 'Purchase failed. Please try again.');
        case PurchaseStatus.canceled:
          state = state.copyWith(purchasing: false);
      }
      if (p.pendingCompletePurchase) {
        // Acknowledges the purchase with Google Play.
        await _iap.completePurchase(p);
      }
    }
  }

  /// Asks Play which purchases are active right now, so an expired or
  /// refunded subscription turns Pro off again.
  Future<void> _syncOwnership() async {
    try {
      final android =
          _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final response = await android.queryPastPurchases();
      if (response.error != null) return;
      final owned = response.pastPurchases.where((p) =>
          p.productID == kProProductId &&
          p.billingClientPurchase.purchaseState ==
              PurchaseStateWrapper.purchased);
      for (final p in owned) {
        if (!p.billingClientPurchase.isAcknowledged) {
          await _iap.completePurchase(p);
        }
      }
      await _setPro(owned.isNotEmpty);
    } catch (e) {
      debugPrint('Billing ownership check failed: $e');
    }
  }

  Future<void> _setPro(bool value) async {
    await _box.put(_kProUnlockedKey, value);
    state = state.copyWith(isPro: value);
  }

  /// For a subscription Play returns one entry per base plan / offer the user
  /// is eligible for. Prefer an eligible offer (trial/intro), else the base
  /// plan.
  static ProductDetails? _pickProduct(List<ProductDetails> list) {
    if (list.isEmpty) return null;
    final play = list.whereType<GooglePlayProductDetails>().toList();
    for (final p in play) {
      if (_offer(p)?.offerId != null) return p;
    }
    return list.first;
  }

  static SubscriptionOfferDetailsWrapper? _offer(GooglePlayProductDetails p) {
    final i = p.subscriptionIndex;
    final offers = p.productDetails.subscriptionOfferDetails;
    if (i == null || offers == null || i >= offers.length) return null;
    return offers[i];
  }

  /// Recurring price with its billing period, e.g. "₹499.00 / month".
  static String _priceLabel(ProductDetails product) {
    if (product is GooglePlayProductDetails) {
      final offer = _offer(product);
      if (offer != null && offer.pricingPhases.isNotEmpty) {
        final phases = offer.pricingPhases;
        final recurring = phases.last;
        final period = _period(recurring.billingPeriod);
        final base = period == null
            ? recurring.formattedPrice
            : '${recurring.formattedPrice} / $period';
        final first = phases.first;
        if (phases.length > 1 && first.priceAmountMicros == 0) {
          final trial = _period(first.billingPeriod, withCount: true);
          return trial == null ? base : '$trial free, then $base';
        }
        return base;
      }
    }
    return product.price;
  }

  /// ISO-8601 period ("P1M", "P1Y", "P7D", "P3M") to readable text.
  static String? _period(String iso, {bool withCount = false}) {
    final m = RegExp(r'^P(\d+)([DWMY])$').firstMatch(iso);
    if (m == null) return null;
    final n = int.parse(m.group(1)!);
    const units = {'D': 'day', 'W': 'week', 'M': 'month', 'Y': 'year'};
    final unit = units[m.group(2)]!;
    if (n == 1 && !withCount) return unit;
    return '$n ${n == 1 ? unit : '${unit}s'}';
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final proProvider =
    StateNotifierProvider<ProNotifier, ProState>((ref) => ProNotifier());
