import 'package:flutter/foundation.dart';

/// Ad unit ids. Debug and profile builds always use Google's demo units, so
/// tapping an ad while testing can never flag the real AdMob account.
/// Release builds use the ids from .env.json; a release without them shows
/// no ads at all (rather than demo ads). ADMOB_DEMO=true in .env.json makes a
/// release build use the demo units too: for closed testing before the AdMob
/// account exists. Remove it before production (docs/02 Dev/출시 빌드와 서명.md).
///
/// The AdMob *app* id is not here: it goes in AndroidManifest (from
/// android/local.properties, admob.appId) and ios/Runner/Info.plist.
class AdUnits {
  const AdUnits._();

  // Google demo units: https://developers.google.com/admob/android/test-ads
  static const _demoAndroid = (
    banner: 'ca-app-pub-3940256099942544/9214589741',
    native: 'ca-app-pub-3940256099942544/2247696110',
    rewarded: 'ca-app-pub-3940256099942544/5224354917',
  );
  static const _demoIos = (
    banner: 'ca-app-pub-3940256099942544/2435281174',
    native: 'ca-app-pub-3940256099942544/3986624511',
    rewarded: 'ca-app-pub-3940256099942544/1712485313',
  );

  static const _android = (
    banner: String.fromEnvironment('ADMOB_ANDROID_BANNER'),
    native: String.fromEnvironment('ADMOB_ANDROID_NATIVE'),
    rewarded: String.fromEnvironment('ADMOB_ANDROID_REWARDED'),
  );
  static const _ios = (
    banner: String.fromEnvironment('ADMOB_IOS_BANNER'),
    native: String.fromEnvironment('ADMOB_IOS_NATIVE'),
    rewarded: String.fromEnvironment('ADMOB_IOS_REWARDED'),
  );

  static const _forceDemo = bool.fromEnvironment('ADMOB_DEMO');

  static bool get _onIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String? _pick(String real, String demo) {
    if (!kReleaseMode || _forceDemo) return demo;
    return real.isEmpty ? null : real;
  }

  /// Bottom banner on History, Collection and Me.
  static String? get banner => _onIos
      ? _pick(_ios.banner, _demoIos.banner)
      : _pick(_android.banner, _demoAndroid.banner);

  /// One native card on Home.
  static String? get native => _onIos
      ? _pick(_ios.native, _demoIos.native)
      : _pick(_android.native, _demoAndroid.native);

  /// "Watch an ad · +1 respin" on the limit sheet.
  static String? get rewarded => _onIos
      ? _pick(_ios.rewarded, _demoIos.rewarded)
      : _pick(_android.rewarded, _demoAndroid.rewarded);
}
