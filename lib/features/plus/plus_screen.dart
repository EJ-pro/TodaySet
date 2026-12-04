import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';

enum _Plan { yearly, monthly }

/// S10 TodaySet Plus. Prices are the plan's first guess; store
/// purchases (RevenueCat) are not connected yet.
class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  _Plan _plan = _Plan.yearly;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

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

    Widget plan(_Plan value, String title, String detail, {String? badge}) {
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
            onTap: () => setState(() => _plan = value),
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

    Widget link(String text) => TextButton(
      onPressed: () => showToast(context, s.notConnected),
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
                    s.plusHeadline,
                    style: AppText.grotesk(
                      32,
                      letterSpacing: -0.8,
                      height: 1.12,
                    ),
                  ),
                  const SizedBox(height: 22),
                  benefit(s.benefitRespins),
                  benefit(s.benefitNoAds),
                  benefit(s.benefitOwnList),
                  benefit(s.benefitCharts),
                  const SizedBox(height: 8),
                  plan(_Plan.yearly, s.yearly, s.yearlyDetail, badge: s.save48),
                  plan(_Plan.monthly, s.monthly, s.monthlyDetail),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrimaryButton(
                    label: s.continueLabel,
                    onPressed: () => showToast(context, s.purchasesSoon),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [link(s.restore), link(s.terms), link(s.privacy)],
                  ),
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
