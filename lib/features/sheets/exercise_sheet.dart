import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';

/// Sheet A: exercise detail with video, how-to, my records and "don't show again".
class ExerciseSheet extends StatelessWidget {
  const ExerciseSheet({super.key, required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final e = exercise;
    final best = state.bestSet(e);
    final lastSets = state.lastSets(e);
    final lastDay = state.lastDate(e);
    final hidden = state.excluded.contains(e.id);
    final steps = s.steps(e);

    Widget record(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.inter(12, color: AppColors.textSoft)),
            const SizedBox(height: 2),
            Text(value, style: AppText.inter(16, weight: FontWeight.w700)),
          ],
        ),
      ),
    );

    String fmt(SetLog set) => e.logType == LogType.weightReps
        ? '${weightIn(set.weight ?? 0, state.unit)} ${state.unitLabel} × ${set.reps ?? 0}'
        : setText(e, set, state.unit);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 14),
              ExerciseVideo(exercise: e, height: 180, radius: 18),
              const SizedBox(height: 14),
              Text(s.name(e), style: AppText.grotesk(24, letterSpacing: -0.4)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Tag(s.part(e.part)),
                  Tag(s.equipment(e.equipment)),
                  if (e.compound) Tag(s.compound),
                  if (e.heavyLowerBack)
                    Tag(
                      s.lowerBack,
                      background: AppColors.warnBg,
                      color: AppColors.warnText,
                    ),
                ],
              ),
              if (!e.drawable) ...[
                const SizedBox(height: 10),
                Text(
                  s.notInDraws,
                  style: AppText.inter(13, color: AppColors.warnText),
                ),
              ],
              const SizedBox(height: 14),
              if (steps.isEmpty)
                Text(
                  s.stepsSoon,
                  style: AppText.inter(14, color: AppColors.textSoft),
                )
              else
                for (var i = 0; i < steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 20,
                          child: Text(
                            '${i + 1}.',
                            style: AppText.inter(
                              14,
                              color: AppColors.textSoft,
                              height: 1.45,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            steps.elementAt(i),
                            style: AppText.inter(
                              14,
                              color: const Color(0xFFD7D9DE),
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 14),
              Row(
                children: [
                  record(s.bestRecord, best == null ? '—' : fmt(best)),
                  const SizedBox(width: 8),
                  record(
                    lastDay == null ? s.lastTime : s.lastTimeOn(lastDay),
                    lastSets == null || lastSets.isEmpty
                        ? '—'
                        : fmt(lastSets.first),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      height: 52,
                      icon: hidden ? Icons.visibility_outlined : Icons.block,
                      label: hidden ? s.showAgain : s.dontShow,
                      onPressed: () {
                        state.setExcluded(e, !hidden);
                        Navigator.of(context).pop();
                        showToast(
                          context,
                          hidden
                              ? s.shownToast(s.name(e))
                              : s.hiddenToast(s.name(e)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: Material(
                        color: AppColors.text,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: Center(
                            child: Text(
                              s.close,
                              style: AppText.inter(
                                15,
                                weight: FontWeight.w700,
                                color: AppColors.onAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
