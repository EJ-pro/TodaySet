import 'package:flutter/material.dart';

import '../../ads/ads.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../plus/plus_screen.dart';

/// Sheet B: shown when today's free respins are used up.
class LimitSheet extends StatefulWidget {
  const LimitSheet({super.key});

  @override
  State<LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<LimitSheet> {
  bool _loading = false;

  /// Rewarded ad: one more respin only when it was watched to the end.
  Future<void> _watchAd() async {
    final state = AppScope.read(context);
    final ads = AdsScope.read(context);
    final s = S.of(context);
    final navigator = Navigator.of(context);
    if (ads == null) {
      // No ads in this build (tests, local runs): grant it.
      state.grantBonusRespin();
      navigator.pop();
      return;
    }
    setState(() => _loading = true);
    final outcome = await ads.showRewarded();
    if (!mounted) return;
    setState(() => _loading = false);
    switch (outcome) {
      case RewardOutcome.earned:
        state.grantBonusRespin();
        navigator.pop();
      case RewardOutcome.skipped:
        showToast(context, s.adSkipped);
      case RewardOutcome.unavailable:
        showToast(context, s.adUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.refresh,
                  size: 30,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < AppState.freeRespins; i++)
                  Container(
                    width: 28,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: AppColors.lineStrong,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              s.limitTitle(AppState.freeRespins),
              textAlign: TextAlign.center,
              style: AppText.grotesk(24, letterSpacing: -0.4),
            ),
            const SizedBox(height: 8),
            Text(
              s.limitBody,
              textAlign: TextAlign.center,
              style: AppText.inter(15, color: AppColors.textSoft, height: 1.5),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: _loading ? s.adLoading : s.watchAd,
              icon: Icons.play_arrow,
              onPressed: _loading ? null : _watchAd,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: s.seePlus,
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => const PlusScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                s.keepSet,
                style: AppText.inter(14, color: AppColors.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
