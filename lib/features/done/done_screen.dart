import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/training_stats.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';

/// S05 Workout complete: summary, streak, share.
class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.result});

  final SessionResult result;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final session = result.session;
    final now = DateTime.now();
    final stats = TrainingStats(state.sessions, now: now);
    final streak = stats.currentStreak;
    final longest = stats.longestStreak;
    final byDay = stats.setsByDay;
    final monday = stats.weekStart;
    final best = result.newBests.entries.isEmpty
        ? null
        : result.newBests.entries.first;

    Widget stat(String value, String label) => Expanded(
      child: Panel(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        radius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: AppText.grotesk(24)),
            ),
            const SizedBox(height: 4),
            Text(label, style: AppText.inter(12, color: AppColors.textSoft)),
          ],
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 12),
                children: [
                  Text(
                    s.workoutComplete,
                    textAlign: TextAlign.center,
                    style: AppText.eyebrow().copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.doneTitle,
                    textAlign: TextAlign.center,
                    style: AppText.grotesk(
                      34,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      stat(clock(session.duration), s.time),
                      const SizedBox(width: 8),
                      stat('${session.totalSets}', s.sets),
                      const SizedBox(width: 8),
                      session.volume > 0
                          ? stat(
                              volumeIn(session.volume, state.unit),
                              s.volume(state.unitLabel),
                            )
                          : stat('${session.logs.length}', s.exercisesStat),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Panel(
                    padding: const EdgeInsets.all(18),
                    radius: 24,
                    borderColor: AppColors.accent,
                    borderWidth: 1.5,
                    child: Column(
                      children: [
                        Text(s.streakTitle, style: AppText.eyebrow()),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.local_fire_department,
                              size: 34,
                              color: AppColors.streak,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.dayCount(streak),
                              style: AppText.grotesk(36, height: 1),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            for (var i = 0; i < 7; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              Expanded(
                                child: () {
                                  final d = DateTime(
                                    monday.year,
                                    monday.month,
                                    monday.day + i,
                                  );
                                  final on = (byDay[d] ?? 0) > 0;
                                  return Column(
                                    children: [
                                      Container(
                                        height: 30,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: on
                                              ? AppColors.fillGradient
                                              : null,
                                          color: on ? null : AppColors.surface2,
                                        ),
                                        child: on
                                            ? const Icon(
                                                Icons.check,
                                                size: 16,
                                                color: AppColors.onAccent,
                                              )
                                            : null,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        s.weekdayLettersMon[i],
                                        style: AppText.inter(
                                          11,
                                          color: AppColors.textSoft,
                                        ),
                                      ),
                                    ],
                                  );
                                }(),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          streak >= 2 && streak >= longest
                              ? s.streakNewBest
                              : '${s.streakBest(longest)} · ${s.streakKeep}',
                          textAlign: TextAlign.center,
                          style: AppText.inter(
                            13,
                            weight: streak >= 2 && streak >= longest
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: streak >= 2 && streak >= longest
                                ? AppColors.accent
                                : AppColors.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (best != null) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Text(
                          s.newBest,
                          style: AppText.inter(14, color: AppColors.textSoft),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${s.name(best.key)} · ${setText(best.key, best.value, state.unit)}',
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.inter(14, weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: SecondaryButton(
                      icon: Icons.ios_share,
                      label: s.share,
                      onPressed: () => showToast(context, s.shareSoon),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 14,
                    child: PrimaryButton(
                      label: s.done,
                      onPressed: () => Navigator.of(
                        context,
                      ).popUntil((route) => route.isFirst),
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
