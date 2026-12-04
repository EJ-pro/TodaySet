import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../result/result_screen.dart';

/// Opens the draw settings (common draw, body parts, count) as a sheet.
/// Spinning closes the sheet and shows the result.
Future<void> showSpinSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const SpinSheet(),
  );
}

class SpinSheet extends StatelessWidget {
  const SpinSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final settings = state.settings;
    final available = state.availableCount;
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final left = midnight.difference(now);
    final navigator = Navigator.of(context);

    void update(DrawSettings next) => state.updateSettings(next);

    void togglePart(BodyPart part) {
      final next = {...settings.parts};
      if (!next.remove(part)) next.add(part);
      update(settings.copyWith(parts: next));
    }

    void openDaily() {
      navigator.pop();
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(preset: state.dailyDraw(), daily: true),
        ),
      );
    }

    void spin() {
      navigator.pop();
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const ResultScreen()),
      );
    }

    Widget chip(
      String label,
      bool selected,
      VoidCallback onTap, {
      int flex = 1,
    }) {
      return Expanded(
        flex: flex,
        child: Semantics(
          selected: selected,
          button: true,
          child: SizedBox(
            height: 44,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                gradient: selected ? AppColors.fillGradient : null,
                color: selected ? null : AppColors.surface,
                shape: StadiumBorder(
                  side: selected
                      ? BorderSide.none
                      : const BorderSide(color: AppColors.line),
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Center(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.inter(
                        14,
                        weight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.onAccent : AppColors.text,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget partChip(BodyPart p) =>
        chip(s.part(p), settings.parts.contains(p), () => togglePart(p));

    return SingleChildScrollView(
      // useSafeArea only covers the top and sides: clear the system
      // navigation bar (Galaxy 3-button nav) at the bottom too.
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.lineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(s.spinSheetTitle, style: AppText.grotesk(24)),
          const SizedBox(height: 16),
          Panel(
            onTap: openDaily,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.surface2,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.public, color: AppColors.accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.dailyEyebrow, style: AppText.eyebrow()),
                      const SizedBox(height: 3),
                      Text(
                        s.dailyTitle,
                        style: AppText.inter(15, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.resetsIn(left.inHours, left.inMinutes.remainder(60)),
                        style: AppText.inter(13, color: AppColors.textSoft),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSoft),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionLabel(s.bodyParts),
          const SizedBox(height: 12),
          Row(
            children: [
              chip(
                s.allRandom,
                settings.allRandom,
                () => update(settings.copyWith(parts: {})),
                flex: 2,
              ),
              const SizedBox(width: 8),
              partChip(BodyPart.chest),
              const SizedBox(width: 8),
              partChip(BodyPart.back),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              partChip(BodyPart.shoulders),
              const SizedBox(width: 8),
              partChip(BodyPart.arms),
              const SizedBox(width: 8),
              partChip(BodyPart.legs),
              const SizedBox(width: 8),
              partChip(BodyPart.core),
            ],
          ),
          const SizedBox(height: 20),
          Panel(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.exercisesLabel,
                        style: AppText.inter(14, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.access(settings.access)} · ${s.level(settings.level)}',
                        style: AppText.inter(13, color: AppColors.textSoft),
                      ),
                    ],
                  ),
                ),
                SquareIconButton(
                  icon: Icons.remove,
                  tooltip: s.fewer,
                  onPressed: settings.count > DrawSettings.minCount
                      ? () =>
                            update(settings.copyWith(count: settings.count - 1))
                      : null,
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    '${settings.count}',
                    textAlign: TextAlign.center,
                    style: AppText.grotesk(32),
                  ),
                ),
                SquareIconButton(
                  icon: Icons.add,
                  tooltip: s.more,
                  onPressed: settings.count < DrawSettings.maxCount
                      ? () =>
                            update(settings.copyWith(count: settings.count + 1))
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: s.spin,
            icon: Icons.casino_outlined,
            height: 64,
            textStyle: AppText.grotesk(22),
            onPressed: available == 0 ? null : spin,
          ),
          if (available < settings.count) ...[
            const SizedBox(height: 10),
            Text(
              available == 0 ? s.noMatch : s.onlyMatch(available),
              textAlign: TextAlign.center,
              style: AppText.inter(13, color: AppColors.textSoft),
            ),
          ],
        ],
      ),
    );
  }
}
