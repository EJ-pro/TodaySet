import 'package:flutter/widgets.dart';

/// Result of offering a rewarded ad.
enum RewardOutcome {
  /// Watched to the end: grant the reward.
  earned,

  /// Closed early: no reward.
  skipped,

  /// No ad could be loaded or shown (offline, no fill, not started).
  unavailable,
}

/// Ads as the app sees them. Screens only talk to this; GoogleAds is the
/// AdMob implementation, and tests run without any (AdsScope.of is null).
///
/// Placements (docs/04 Decisions/ADR-007): a rewarded ad for one more
/// respin, a banner under History, Collection and Me, and one native card
/// on Home. Never during or right after a workout.
abstract class Ads extends ChangeNotifier {
  /// True once consent is settled and the SDK may request ads.
  bool get ready;

  bool _suppressed = false;

  /// TodaySet Plus: no ads anywhere.
  bool get suppressed => _suppressed;

  void setSuppressed(bool value) {
    if (_suppressed == value) return;
    _suppressed = value;
    notifyListeners();
  }

  /// Whether ad slots should load and show.
  bool get showAds => ready && !_suppressed;

  /// Asks for consent where the law needs it (EEA, UK, Switzerland), then
  /// starts the SDK. Safe to call more than once.
  Future<void> start();

  /// Loads (if needed) and shows a rewarded ad.
  Future<RewardOutcome> showRewarded();

  /// True when the person must be able to reopen the consent choices
  /// (Me › App shows a row then).
  bool get privacyOptionsRequired;

  Future<void> showPrivacyOptions();
}

/// Gives screens the [Ads]; null when the app runs without ads.
class AdsScope extends InheritedNotifier<Ads> {
  const AdsScope({super.key, required Ads? ads, required super.child})
    : super(notifier: ads);

  static Ads? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdsScope>()?.notifier;

  static Ads? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AdsScope>()?.notifier;
}
