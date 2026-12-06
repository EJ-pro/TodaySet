import 'package:flutter/widgets.dart';

/// TodaySet Plus: no ads, unlimited respins. Sold as two Google Play
/// subscriptions (one base plan each). Ids must match Play Console and
/// supabase/functions/verify-purchase.
enum PlusPlan {
  monthly('plus_monthly'),
  yearly('plus_yearly');

  const PlusPlan(this.productId);
  final String productId;

  static PlusPlan? fromProductId(String id) {
    for (final p in values) {
      if (p.productId == id) return p;
    }
    return null;
  }
}

/// A plan as the store sells it in the person's country.
class PlusOffer {
  const PlusOffer({
    required this.plan,
    required this.price,
    required this.rawPrice,
  });

  final PlusPlan plan;

  /// Localized price with currency, e.g. "₩5,900".
  final String price;
  final double rawPrice;
}

/// What happened to a purchase, for the screen to say.
enum PlusEvent {
  /// Verified: Plus is on.
  purchased,

  /// Restore found an active subscription.
  restored,

  /// Restore found nothing to restore.
  nothingToRestore,

  /// Waiting for payment (e.g. cash or slow card): Plus starts when done.
  pending,

  /// The person backed out of the store sheet.
  canceled,

  /// Bought while signed in to another TodaySet account.
  otherAccount,

  /// The store or our server failed; nothing was charged twice, and the
  /// purchase is checked again on the next start.
  failed,
}

/// Plus as the app sees it. PlayPlus is the Google Play implementation;
/// tests run without it (PlusScope.of is null, everything free-tier).
abstract class Plus extends ChangeNotifier {
  /// Plus right now (checked against the server's expiry).
  bool get active;

  /// Until when Plus runs (renews before then unless canceled).
  DateTime? get until;

  /// False when the store can't be reached (no Play Store, offline).
  bool get storeAvailable;

  Map<PlusPlan, PlusOffer> get offers;

  /// A purchase or restore is in progress.
  bool get busy;

  Stream<PlusEvent> get events;

  /// Loads offers, listens for purchases and checks the account's Plus.
  Future<void> start();

  /// Opens the store's purchase sheet. The outcome arrives on [events].
  Future<void> buy(PlusPlan plan);

  /// Re-checks purchases made with this store account.
  Future<void> restore();

  /// Asks the server for the account's Plus (renewals, cancellations).
  Future<void> refresh();
}

class PlusScope extends InheritedNotifier<Plus> {
  const PlusScope({super.key, required Plus? plus, required super.child})
    : super(notifier: plus);

  static Plus? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlusScope>()?.notifier;

  static Plus? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PlusScope>()?.notifier;
}

/// Percent saved by the yearly plan against twelve months, rounded down.
/// Null when the prices aren't known or there's no saving.
int? yearlySavingPercent(Map<PlusPlan, PlusOffer> offers) {
  final m = offers[PlusPlan.monthly]?.rawPrice;
  final y = offers[PlusPlan.yearly]?.rawPrice;
  if (m == null || y == null || m <= 0) return null;
  final pct = ((1 - y / (m * 12)) * 100).floor();
  return pct > 0 ? pct : null;
}
