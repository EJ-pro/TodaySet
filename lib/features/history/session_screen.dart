import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../sheets/exercise_sheet.dart';

/// S07 Past workout detail.
class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key, required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    tooltip: s.back,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Text(
                    s.shortDate(session.startedAt),
                    style: AppText.inter(16, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Text(
                    s.workoutTitle(
                      session.logs.map((l) => l.exercise).toList(),
                    ),
                    style: AppText.grotesk(28, letterSpacing: -0.6),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(s.source(session.source)),
                      _Chip(s.minutes(session.duration.inMinutes)),
                      _Chip(s.setsCount(session.totalSets)),
                      if (session.volume > 0)
                        _Chip(
                          '${volumeIn(session.volume, state.unit)} ${state.unitLabel}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (final log in session.logs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        onTap: () => showAppSheet<void>(
                          context,
                          (_) => ExerciseSheet(exercise: log.exercise),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.name(log.exercise),
                                    style: AppText.inter(
                                      15,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (log.doneSets.contains(
                                  state.bestSet(log.exercise),
                                ))
                                  Tag(
                                    s.best,
                                    background: AppColors.accentFill,
                                    color: AppColors.onAccent,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                for (var i = 0; i < log.doneSets.length; i++)
                                  SizedBox(
                                    width: 130,
                                    child: Text(
                                      '${i + 1} · ${setText(log.exercise, log.doneSets.elementAt(i), state.unit)}',
                                      style: AppText.inter(
                                        13,
                                        color: AppColors.textSoft,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    s.weightsIn(state.unitLabel),
                    textAlign: TextAlign.center,
                    style: AppText.inter(12, color: AppColors.textFaint),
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

class _Chip extends StatelessWidget {
  const _Chip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: AppText.inter(13)),
    );
  }
}
