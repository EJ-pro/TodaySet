import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../sheets/exercise_sheet.dart';

/// S08 Collection: one card per exercise, earned by doing it once.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  BodyPart? _filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final all = state.engine.exercises;
    final got = state.collected;
    final shown = all
        .where((e) => _filter == null || e.part == _filter)
        .toList();
    final ratio = all.isEmpty ? 0.0 : got.length / all.length;

    Widget filterChip(String label, bool selected, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          selected: selected,
          button: true,
          child: SizedBox(
            height: 36,
            child: Material(
              color: selected ? AppColors.text : AppColors.surface,
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : const BorderSide(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(
                    child: Text(
                      label,
                      style: AppText.inter(
                        13,
                        weight: selected ? FontWeight.w700 : FontWeight.w400,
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

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  s.collection,
                  style: AppText.grotesk(28, letterSpacing: -0.6),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${got.length}', style: AppText.grotesk(22)),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    s.cardsOf(all.length),
                    style: AppText.inter(
                      15,
                      weight: FontWeight.w500,
                      color: AppColors.textSoft,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${(ratio * 100).round()}%',
                  style: AppText.inter(13, color: AppColors.textSoft),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: AppColors.accent,
                backgroundColor: AppColors.surface2,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  filterChip(
                    s.all,
                    _filter == null,
                    () => setState(() => _filter = null),
                  ),
                  for (final p in BodyPart.values)
                    filterChip(
                      '${s.part(p)} ${all.where((e) => e.part == p && got.contains(e.id)).length}/${all.where((e) => e.part == p).length}',
                      _filter == p,
                      () => setState(() => _filter = p),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 140,
                ),
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final e = shown.elementAt(i);
                  return _CollectionCard(
                    exercise: e,
                    earned: got.contains(e.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.exercise, required this.earned});

  final Exercise exercise;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final faint = earned ? AppColors.textSoft : AppColors.textDim;
    return Panel(
      radius: 16,
      padding: const EdgeInsets.all(8),
      color: earned ? AppColors.surface : const Color(0xFF131418),
      onTap: () =>
          showAppSheet<void>(context, (_) => ExerciseSheet(exercise: exercise)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.partShort(exercise.part),
                style: AppText.inter(10, weight: FontWeight.w700, color: faint),
              ),
              Text(
                '#${exercise.number.toString().padLeft(3, '0')}',
                style: AppText.inter(10, weight: FontWeight.w700, color: faint),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: earned
                ? ExerciseMedia(
                    exercise: exercise,
                    width: double.infinity,
                    radius: 10,
                  )
                : const Center(
                    child: Icon(
                      Icons.lock_outline,
                      size: 22,
                      color: AppColors.textDim,
                    ),
                  ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 30,
            child: Text(
              s.name(exercise),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.inter(
                12,
                weight: FontWeight.w600,
                height: 1.25,
                color: earned ? AppColors.text : AppColors.textFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
