import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_units.dart';
import 'ads.dart';

/// [Ads] on AdMob (google_mobile_ads), with Google's consent SDK (UMP).
///
/// Order matters: consent first, then MobileAds.initialize, then requests.
/// In Korea and most countries UMP shows nothing; in the EEA, UK and
/// Switzerland it shows Google's consent form once.
class GoogleAds extends Ads {
  bool _ready = false;
  bool _privacyRequired = false;
  Future<void>? _starting;
  RewardedAd? _rewarded;
  bool _loadingRewarded = false;

  @override
  bool get ready => _ready;

  @override
  bool get privacyOptionsRequired => _privacyRequired;

  @override
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    try {
      await _updateConsent();
      // Shows the form only where it is required and not answered yet.
      final formDone = Completer<void>();
      ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
        if (error != null) {
          debugPrint('TodaySet: ads: consent form: ${error.message}');
        }
        formDone.complete();
      });
      await formDone.future;
      _privacyRequired =
          await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (!await ConsentInformation.instance.canRequestAds()) {
        notifyListeners();
        return;
      }
      await MobileAds.instance.initialize();
      _ready = true;
      notifyListeners();
      _preloadRewarded();
    } catch (e, stack) {
      // Ads never block the app.
      debugPrint('TodaySet: ads: start failed: $e\n$stack');
      _starting = null;
    }
  }

  Future<void> _updateConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      done.complete,
      (FormError error) {
        // Offline or misconfigured: go on with what UMP knew before.
        debugPrint('TodaySet: ads: consent update: ${error.message}');
        done.complete();
      },
    );
    return done.future;
  }

  void _preloadRewarded() {
    final unit = AdUnits.rewarded;
    if (!_ready || unit == null || _rewarded != null || _loadingRewarded) {
      return;
    }
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: unit,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingRewarded = false;
          debugPrint('TodaySet: ads: rewarded load: ${error.message}');
        },
      ),
    );
  }

  /// Waits up to [timeout] for the preloaded rewarded ad.
  Future<RewardedAd?> _awaitRewarded(Duration timeout) async {
    _preloadRewarded();
    final until = DateTime.now().add(timeout);
    while (_rewarded == null && _loadingRewarded && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return _rewarded;
  }

  @override
  Future<RewardOutcome> showRewarded() async {
    await start();
    if (!_ready) return RewardOutcome.unavailable;
    final ad = await _awaitRewarded(const Duration(seconds: 8));
    if (ad == null) return RewardOutcome.unavailable;
    _rewarded = null;

    final done = Completer<RewardOutcome>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!done.isCompleted) {
          done.complete(earned ? RewardOutcome.earned : RewardOutcome.skipped);
        }
        _preloadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('TodaySet: ads: rewarded show: ${error.message}');
        ad.dispose();
        if (!done.isCompleted) done.complete(RewardOutcome.unavailable);
        _preloadRewarded();
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return done.future;
  }

  @override
  Future<void> showPrivacyOptions() {
    final done = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((FormError? error) {
      if (error != null) {
        debugPrint('TodaySet: ads: privacy options: ${error.message}');
      }
      done.complete();
    });
    return done.future;
  }

  @override
  void dispose() {
    _rewarded?.dispose();
    super.dispose();
  }
}
