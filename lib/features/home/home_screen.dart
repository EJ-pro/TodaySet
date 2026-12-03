import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../picker/exercise_picker_screen.dart';
import '../result/result_screen.dart';

/// S02 Spin home: pick parts and count, then spin.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final settings = state.settings;
    final available = state.availableCount;
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final left = midnight.difference(now);

    void update(DrawSettings next) => state.updateSettings(next);

    void togglePart(BodyPart part) {
      final next = {...settings.parts};
      if (!next.remove(part)) next.add(part);
      update(settings.copyWith(parts: next));
    }

    void openDaily() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(preset: state.dailyDraw(), daily: true),
        ),
      );
    }

    void spin() {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ResultScreen()));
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
            child: Material(
              color: selected ? AppColors.accent : AppColors.surface,
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : const BorderSide(color: AppColors.line),
              ),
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
      );
    }

    Widget partChip(BodyPart p) =>
        chip(s.part(p), settings.parts.contains(p), () => togglePart(p));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Text('TodaySet', style: AppText.grotesk(22)),
                const SizedBox(width: 12),
                // The streak chip gives way (ellipsis) on narrow screens or large text.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department_outlined,
                            size: 16,
                            color: AppColors.streak,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              state.streak > 0
                                  ? s.streakDays(state.streak)
                                  : s.startStreak,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.inter(13, weight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.longDate(now),
            style: AppText.inter(14, color: AppColors.textSoft),
          ),
          const SizedBox(height: 6),
          Text(
            s.homeTitle,
            style: AppText.grotesk(30, letterSpacing: -0.8, height: 1.15),
          ),
          const SizedBox(height: 20),
          Panel(
            onTap: openDaily,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(14),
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
                        style: AppText.inter(13, color: AppColors.textSoft),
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
          const SizedBox(height: 12),
          SecondaryButton(
            label: s.logWorkout,
            icon: Icons.edit_note,
            onPressed: () => startLoggedWorkout(context),
          ),
        ],
      ),
    );
  }
}
