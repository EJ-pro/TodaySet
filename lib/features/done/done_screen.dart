import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';

/// S05 Workout complete: summary, new card, share.
class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.result});

  final SessionResult result;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final session = result.session;
    final total = state.engine.exercises.length;
    final card = result.newCards.isEmpty ? null : result.newCards.first;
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
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.local_fire_department_outlined,
                        size: 16,
                        color: AppColors.streak,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.streakDays(state.streak),
                        style: AppText.inter(14, color: AppColors.textSoft),
                      ),
                    ],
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
                    borderColor: card != null
                        ? AppColors.accent
                        : AppColors.line,
                    borderWidth: card != null ? 1.5 : 1,
                    child: Column(
                      children: [
                        Text(
                          card != null ? s.newCard : s.collectionEyebrow,
                          style: AppText.eyebrow(
                            color: card != null
                                ? AppColors.accent
                                : AppColors.textSoft,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (card != null)
                          Transform.rotate(
                            angle: -0.05,
                            child: _MiniCard(exercise: card),
                          ),
                        if (card == null)
                          Text(
                            s.noNewCard,
                            textAlign: TextAlign.center,
                            style: AppText.inter(14, color: AppColors.textSoft),
                          ),
                        const SizedBox(height: 14),
                        Text(
                          '${s.collectionCount(state.collected.length, total)}'
                          '${result.newCards.length > 1 ? s.moreNew(result.newCards.length - 1) : ''}',
                          style: AppText.inter(14, color: AppColors.textSoft),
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

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      width: 150,
      height: 196,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        border: Border.all(color: AppColors.lineStrong),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.partShort(exercise.part),
                style: AppText.inter(
                  11,
                  weight: FontWeight.w700,
                  color: AppColors.textSoft,
                ),
              ),
              Text(
                '#${exercise.number.toString().padLeft(3, '0')}',
                style: AppText.inter(
                  11,
                  weight: FontWeight.w700,
                  color: AppColors.textSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ExerciseMedia(
              exercise: exercise,
              width: double.infinity,
              radius: 12,
              color: AppColors.surface,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.name(exercise),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.grotesk(16, height: 1.15),
          ),
        ],
      ),
    );
  }
}
