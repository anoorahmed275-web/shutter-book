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

/// FINAL Pro pricing (confirmed by the client, Dec 2026). These are set up in
/// Play Console as one subscription, product id [kProProductId] = 'pvg_pro',
/// with three base plans (Monetize → Products → Subscriptions → pvg_pro →
/// Add base plan, "Auto-renewing"):
///
///   | Base plan id | Billing period | Price (INR) | Per month | vs monthly |
///   |--------------|----------------|-------------|-----------|------------|
///   | monthly      | 1 month (P1M)  | ₹20         | ₹20.00    | -          |
///   | six-months   | 6 months (P6M) | ₹100        | ₹16.67    | ~17% off   |
///   | yearly       | 1 year (P1Y)   | ₹160        | ₹13.33    | ~33% off   |
///
/// Notes:
///  * The price shown to users always comes live from Google Play, not from
///    these values, so Play Console must match this table. [kProPlans] is the
///    reference copy (and the base plan ids the app expects).
///  * Yearly saves ~33% (12 × ₹20 = ₹240 vs ₹160); 6 months saves ~17%
///    (6 × ₹20 = ₹120 vs ₹100). Don't advertise bigger figures: Play can
///    flag misleading pricing claims.
///  * Pro gives unlimited bookings while the plan is active; the free plan
///    allows [kFreeBookingLimit] bookings.
const kProPlans = <ProPlan>[
  ProPlan(basePlanId: 'monthly', months: 1, priceInr: 20),
  ProPlan(basePlanId: 'six-months', months: 6, priceInr: 100),
  ProPlan(basePlanId: 'yearly', months: 12, priceInr: 160),
];

/// One Pro base plan in Play Console (reference pricing, see [kProPlans]).
@immutable
class ProPlan {
  const ProPlan({
    required this.basePlanId,
    required this.months,
    required this.priceInr,
  });

  /// Base plan id, exactly as created under the 'pvg_pro' subscription.
  final String basePlanId;

  /// Billing period in months (1, 6 or 12).
  final int months;

  /// Price in Indian rupees, as set in Play Console.
  final int priceInr;

  /// Effective monthly cost, e.g. ₹160 / 12 = ₹13.33.
  double get perMonthInr => priceInr / months;

  /// Whole-percent saving vs paying monthly for the same period
  /// (yearly: 1 - 160/240 = 33%). 0 for the monthly plan itself.
  int get savingPercent {
    final monthly = kProPlans.first.priceInr * months;
    return ((1 - priceInr / monthly) * 100).round();
  }
}

/// Bookings allowed on the free plan. Pro (while the plan is active) is
/// unlimited.
const kFreeBookingLimit = 5;

const _kProUnlockedKey = 'pro_unlocked';

/// One purchasable Pro plan as loaded live from Google Play (one per base
/// plan: monthly, six-months, yearly).
@immutable
class ProOption {
  const ProOption({
    required this.basePlanId,
    required this.product,
    required this.priceLabel,
    required this.months,
    required this.recurringMicros,
    this.savingPercent = 0,
  });

  /// Base plan id from Play Console, e.g. 'yearly'.
  final String basePlanId;

  /// The Play product entry to pass to the purchase sheet for this plan.
  final ProductDetails product;

  /// Localised price from Google Play, e.g. "₹160.00 / year".
  final String priceLabel;

  /// Billing period in months (1, 6, 12), 0 if unknown.
  final int months;

  /// Recurring price in micros, used to work out [savingPercent].
  final int recurringMicros;

  /// Whole-percent saving vs paying monthly for the same period, from the
  /// live Play prices. 0 for the monthly plan or when there is no saving.
  final int savingPercent;

  String get title => switch (basePlanId) {
        'monthly' => 'Monthly',
        'six-months' => '6 Months',
        'yearly' => 'Yearly',
        _ => product.title,
      };

  ProOption withSaving(int percent) => ProOption(
        basePlanId: basePlanId,
        product: product,
        priceLabel: priceLabel,
        months: months,
        recurringMicros: recurringMicros,
        savingPercent: percent,
      );
}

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

  /// Plans loaded from Google Play, in [kProPlans] order. Empty if not (yet)
  /// loaded / not found.
  final List<ProOption> options;

  /// Base plan id the user has picked on the Upgrade screen.
  final String? selectedPlanId;

  /// Last error to surface to the user (cleared after it is shown).
  final String? error;

  const ProState({
    this.isPro = false,
    this.loading = true,
    this.purchasing = false,
    this.storeAvailable = false,
    this.options = const [],
    this.selectedPlanId,
    this.error,
  });

  /// The picked plan, or the first one if nothing valid is picked.
  ProOption? get selected {
    for (final o in options) {
      if (o.basePlanId == selectedPlanId) return o;
    }
    return options.isEmpty ? null : options.first;
  }

  /// Localised price of the picked plan, e.g. "₹160.00 / year".
  String? get priceLabel => selected?.priceLabel;

  ProState copyWith({
    bool? isPro,
    bool? loading,
    bool? purchasing,
    bool? storeAvailable,
    List<ProOption>? options,
    String? selectedPlanId,
    String? error,
    bool clearError = false,
  }) =>
      ProState(
        isPro: isPro ?? this.isPro,
        loading: loading ?? this.loading,
        purchasing: purchasing ?? this.purchasing,
        storeAvailable: storeAvailable ?? this.storeAvailable,
        options: options ?? this.options,
        selectedPlanId: selectedPlanId ?? this.selectedPlanId,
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
      final options = _options(response.productDetails);
      // Keep the user's pick if it is still offered, else default to the
      // best-value yearly plan (or the first plan Play returned).
      final ids = options.map((o) => o.basePlanId).toSet();
      final picked = ids.contains(state.selectedPlanId)
          ? state.selectedPlanId
          : (ids.contains('yearly') ? 'yearly' : options.firstOrNull?.basePlanId);
      state = state.copyWith(
        loading: false,
        storeAvailable: true,
        options: options,
        selectedPlanId: picked,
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
    final product = state.selected?.product;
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

  /// Picks which plan [buy] will purchase.
  void select(String basePlanId) {
    if (state.purchasing) return;
    state = state.copyWith(selectedPlanId: basePlanId);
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
  /// is eligible for. Builds one option per base plan, preferring an eligible
  /// offer (trial/intro) over the plain base plan, ordered as in [kProPlans].
  static List<ProOption> _options(List<ProductDetails> list) {
    final byPlan = <String, GooglePlayProductDetails>{};
    for (final p in list.whereType<GooglePlayProductDetails>()) {
      final offer = _offer(p);
      if (offer == null) continue;
      final existing = byPlan[offer.basePlanId];
      if (existing == null ||
          (offer.offerId != null && _offer(existing)?.offerId == null)) {
        byPlan[offer.basePlanId] = p;
      }
    }

    // Not a subscription (e.g. a one-time product): a single option.
    if (byPlan.isEmpty) {
      if (list.isEmpty) return const [];
      final p = list.first;
      return [
        ProOption(
          basePlanId: p.id,
          product: p,
          priceLabel: p.price,
          months: 0,
          recurringMicros: (p.rawPrice * 1000000).round(),
        ),
      ];
    }

    int rank(String id) {
      final i = kProPlans.indexWhere((x) => x.basePlanId == id);
      return i < 0 ? kProPlans.length : i;
    }

    final ids = byPlan.keys.toList()
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    final options = [
      for (final id in ids)
        () {
          final p = byPlan[id]!;
          final recurring = _offer(p)!.pricingPhases.lastOrNull;
          return ProOption(
            basePlanId: id,
            product: p,
            priceLabel: _priceLabel(p),
            months: recurring == null ? 0 : _months(recurring.billingPeriod),
            recurringMicros: recurring?.priceAmountMicros ?? 0,
          );
        }(),
    ];

    // Saving vs the monthly plan, from the live prices in the user's
    // currency (so it is right in every country, not just India).
    final monthly = options.where((o) => o.months == 1).firstOrNull;
    if (monthly == null || monthly.recurringMicros <= 0) return options;
    return [
      for (final o in options)
        if (o.months > 1)
          o.withSaving(((1 -
                      o.recurringMicros /
                          (monthly.recurringMicros * o.months)) *
                  100)
              .round()
              .clamp(0, 100))
        else
          o,
    ];
  }

  /// ISO-8601 period ("P1M", "P6M", "P1Y") to months; 0 if not whole months.
  static int _months(String iso) {
    final m = RegExp(r'^P(\d+)([MY])$').firstMatch(iso);
    if (m == null) return 0;
    final n = int.parse(m.group(1)!);
    return m.group(2) == 'Y' ? n * 12 : n;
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
