import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../../purchase/plus.dart';

/// S10 TodaySet Plus: no ads and unlimited respins, sold as Google Play
/// subscriptions. Prices come from the store (the person's currency); the
/// purchase is checked by our server before Plus turns on
/// (docs/02 Dev/결제와 플러스.md).
class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});

  static const String _manageUrl =
      'https://play.google.com/store/account/subscriptions?package=com.ejpro.todayset';

  /// Public pages (gh-pages branch, docs/02 Dev/Play 앱 콘텐츠 답안.md).
  static const String termsUrl = 'https://ej-pro.github.io/TodaySet/terms.html';
  static const String privacyUrl =
      'https://ej-pro.github.io/TodaySet/privacy.html';

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  PlusPlan _plan = PlusPlan.yearly;
  StreamSubscription<PlusEvent>? _events;
  Plus? _plus;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final plus = PlusScope.read(context);
    if (!identical(plus, _plus)) {
      _events?.cancel();
      _plus = plus;
      _events = plus?.events.listen(_onEvent);
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  void _onEvent(PlusEvent event) {
    if (!mounted) return;
    final s = S.of(context);
    final text = switch (event) {
      PlusEvent.purchased => s.plusPurchased,
      PlusEvent.restored => s.plusRestored,
      PlusEvent.nothingToRestore => s.plusNothingToRestore,
      PlusEvent.pending => s.plusPending,
      PlusEvent.otherAccount => s.plusOtherAccount,
      PlusEvent.failed => s.plusFailed,
      // Backing out of the store sheet needs no message.
      PlusEvent.canceled => null,
    };
    if (text != null) showToast(context, text);
    if (event == PlusEvent.purchased) Navigator.of(context).maybePop();
  }

  Future<void> _manage() => _open(PlusScreen._manageUrl);

  Future<void> _open(String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) showToast(context, S.of(context).storeUnavailable);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final plus = PlusScope.of(context);
    final offers = plus?.offers ?? const <PlusPlan, PlusOffer>{};
    final active = plus?.active ?? false;
    final busy = plus?.busy ?? false;
    final saving = yearlySavingPercent(offers);
    final canBuy =
        plus != null && plus.storeAvailable && offers[_plan] != null && !busy;

    Widget benefit(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColors.surface2,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, size: 16, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: AppText.inter(15))),
        ],
      ),
    );

    Widget plan(PlusPlan value, String title, String detail, {String? badge}) {
      final selected = _plan == value;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Semantics(
          selected: selected,
          button: true,
          child: Panel(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            borderColor: selected ? AppColors.accent : AppColors.line,
            borderWidth: selected ? 2 : 1,
            onTap: busy ? null : () => setState(() => _plan = value),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.accent : AppColors.textDim,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppText.inter(16, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        style: AppText.inter(13, color: AppColors.textSoft),
                      ),
                    ],
                  ),
                ),
                if (badge != null)
                  Tag(
                    badge,
                    background: AppColors.accentFill,
                    color: AppColors.onAccent,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    String detail(PlusPlan p) {
      final offer = offers[p];
      if (offer == null) return s.priceUnavailable;
      return p == PlusPlan.yearly
          ? s.perYear(offer.price)
          : s.perMonth(offer.price);
    }

    Widget link(String text, VoidCallback? onTap) => TextButton(
      onPressed: onTap,
      child: Text(text, style: AppText.inter(13, color: AppColors.textSoft)),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: s.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Tag(
                      'PLUS',
                      background: AppColors.accentFill,
                      color: AppColors.onAccent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    active ? s.plusActiveTitle : s.plusHeadline,
                    style: AppText.grotesk(
                      32,
                      letterSpacing: -0.8,
                      height: 1.12,
                    ),
                  ),
                  if (active && plus?.until != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      s.plusActiveUntil(plus!.until!.toLocal()),
                      style: AppText.inter(14, color: AppColors.textSoft),
                    ),
                  ],
                  const SizedBox(height: 22),
                  benefit(s.benefitRespins),
                  benefit(s.benefitNoAds),
                  if (!active) ...[
                    const SizedBox(height: 8),
                    plan(
                      PlusPlan.yearly,
                      s.yearly,
                      detail(PlusPlan.yearly),
                      badge: saving == null ? null : s.savePercent(saving),
                    ),
                    plan(PlusPlan.monthly, s.monthly, detail(PlusPlan.monthly)),
                    if (plus != null && !plus.storeAvailable)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          s.storeUnavailable,
                          style: AppText.inter(13, color: AppColors.textSoft),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (active)
                    PrimaryButton(
                      label: s.manageSubscription,
                      onPressed: _manage,
                    )
                  else
                    PrimaryButton(
                      label: busy ? '…' : s.subscribe,
                      onPressed: canBuy ? () => plus!.buy(_plan) : null,
                    ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      link(
                        s.restore,
                        plus == null || busy ? null : () => plus.restore(),
                      ),
                      link(s.terms, () => _open(PlusScreen.termsUrl)),
                      link(s.privacy, () => _open(PlusScreen.privacyUrl)),
                    ],
                  ),
                  if (!active)
                    Text(
                      s.renews,
                      textAlign: TextAlign.center,
                      style: AppText.inter(
                        11,
                        color: AppColors.textFaint,
                        height: 1.5,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
