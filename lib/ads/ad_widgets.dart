import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/theme.dart';
import 'ad_units.dart';
import 'ads.dart';

/// Anchored adaptive banner, full width. Takes no space until an ad
/// loads, and none at all without ads (tests, no unit id).
class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key, this.visible = true});

  /// Hidden banners stay loaded (no new request when the tab comes back).
  final bool visible;

  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false;
  int? _width;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoad();
  }

  Future<void> _maybeLoad() async {
    final ads = AdsScope.of(context);
    final unit = AdUnits.banner;
    if (ads != null && ads.suppressed && _ad != null) {
      // Plus started: drop the banner (a build follows this call).
      final old = _ad;
      _ad = null;
      _loaded = false;
      _width = null;
      await old?.dispose();
      return;
    }
    if (ads == null || !ads.showAds || unit == null) return;
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (_ad != null && _width == width) return;
    _width = width;
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;
    final old = _ad;
    _ad = BannerAd(
      adUnitId: unit,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('TodaySet: ads: banner: ${error.message}');
          ad.dispose();
          if (mounted) {
            setState(() {
              _ad = null;
              _loaded = false;
            });
          }
        },
      ),
    )..load();
    _loaded = false;
    await old?.dispose();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return Visibility(
      visible: widget.visible,
      maintainState: true,
      child: ColoredBox(
        // Opaque behind smaller creatives (AdMob policy).
        color: AppColors.bg,
        child: SizedBox(
          width: double.infinity,
          height: ad.size.height.toDouble(),
          child: Center(
            child: SizedBox(
              width: ad.size.width.toDouble(),
              height: ad.size.height.toDouble(),
              child: AdWidget(ad: ad),
            ),
          ),
        ),
      ),
    );
  }
}

/// One native ad styled like the Home cards (Google's small template:
/// the "Ad" badge, icon, headline and button are part of it).
class HomeNativeAd extends StatefulWidget {
  const HomeNativeAd({super.key});

  @override
  State<HomeNativeAd> createState() => _HomeNativeAdState();
}

class _HomeNativeAdState extends State<HomeNativeAd> {
  NativeAd? _ad;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ads = AdsScope.of(context);
    final unit = AdUnits.native;
    if (ads != null && ads.suppressed && _ad != null) {
      // Plus started: drop the ad card.
      _ad!.dispose();
      _ad = null;
      _loaded = false;
      return;
    }
    if (_ad != null || ads == null || !ads.showAds || unit == null) return;
    _ad = NativeAd(
      adUnitId: unit,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('TodaySet: ads: native: ${error.message}');
          ad.dispose();
          if (mounted) setState(() => _ad = null);
        },
      ),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: AppColors.surface,
        cornerRadius: 18,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.onAccent,
          backgroundColor: AppColors.accentFill,
          style: NativeTemplateFontStyle.bold,
          size: 14,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.text,
          style: NativeTemplateFontStyle.bold,
          size: 15,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.textSoft,
          size: 13,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.textSoft,
          size: 13,
        ),
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ConstrainedBox(
            // Google's size limits for the small template.
            constraints: const BoxConstraints(
              minWidth: 320,
              minHeight: 90,
              maxWidth: 400,
              maxHeight: 120,
            ),
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}
