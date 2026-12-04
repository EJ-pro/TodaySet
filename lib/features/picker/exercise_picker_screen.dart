import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/exercise_search.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../sheets/exercise_sheet.dart';
import '../workout/workout_screen.dart';

enum PickerMode {
  /// Pick several, then start a logged workout.
  start,

  /// Pick several to add to the workout in progress.
  add,

  /// Pick one to replace the current exercise.
  replace,
}

/// Opens the picker and starts a logged (not drawn) workout with the picks.
/// [day] logs it on a past date (e.g. from the History calendar); it can
/// still be changed on the workout screen.
Future<void> startLoggedWorkout(BuildContext context, {DateTime? day}) async {
  final picked = await Navigator.of(context).push<List<Exercise>>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const ExercisePickerScreen(mode: PickerMode.start),
    ),
  );
  if (picked == null || picked.isEmpty || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => WorkoutScreen(
        plan: picked,
        source: WorkoutSource.manual,
        day: day,
      ),
    ),
  );
}

/// Every exercise in the catalog, including stretching and cardio that
/// never come up in draws. Search by English or Korean name, filter by part.
/// Pops with the picked exercises in the order they were tapped.
class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({
    super.key,
    required this.mode,
    this.exclude = const {},
  });

  final PickerMode mode;

  /// Ids already in the workout: shown but not pickable.
  final Set<String> exclude;

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  final TextEditingController _query = TextEditingController();
  final List<Exercise> _picked = [];
  BodyPart? _part;

  bool get _single => widget.mode == PickerMode.replace;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Closing with picks made throws them away, so ask first.
  Future<void> _close() async {
    final navigator = Navigator.of(context);
    if (_picked.isNotEmpty) {
      final s = S.of(context);
      final ok = await confirmAction(
        context,
        title: s.discardPicksTitle,
        body: s.discardPicksBody(_picked.length),
        confirm: s.leave,
        cancel: s.stay,
      );
      if (!ok || !mounted) return;
    }
    navigator.pop();
  }

  void _tap(Exercise e) {
    if (widget.exclude.contains(e.id)) return;
    if (_single) {
      Navigator.of(context).pop(<Exercise>[e]);
      return;
    }
    setState(() {
      if (!_picked.remove(e)) _picked.add(e);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final query = _query.text;
    final results = searchExercises(
      state.engine.exercises,
      query: query,
      part: _part,
    );
    final recent = query.isEmpty && _part == null
        ? state.recentExercises()
        : const <Exercise>[];

    // Headers (String) and rows (Exercise) in one lazy list.
    final items = <Object>[
      if (recent.isNotEmpty) ...[s.recent, ...recent, s.allExercises],
      ...results,
    ];

    final title = switch (widget.mode) {
      PickerMode.replace => s.changeExercise,
      PickerMode.add => s.addExercise,
      PickerMode.start => s.pickExercises,
    };

    Widget partChip(String label, BodyPart? part) {
      final selected = _part == part;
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
                onTap: () => setState(() => _part = part),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(
                    child: Text(
                      label,
                      style: AppText.inter(
                        13,
                        weight: selected ? FontWeight.w700 : FontWeight.w400,
                        color: selected ? AppColors.ink : AppColors.text,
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

    return PopScope(
      canPop: _picked.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    tooltip: s.close,
                    onPressed: _close,
                    icon: const Icon(Icons.close),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      style: AppText.inter(17, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                style: AppText.inter(15),
                decoration: InputDecoration(
                  hintText: s.searchExercises,
                  hintStyle: AppText.inter(15, color: AppColors.textFaint),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textSoft,
                  ),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: s.clearSearch,
                          icon: const Icon(
                            Icons.clear,
                            color: AppColors.textSoft,
                          ),
                          onPressed: () => setState(_query.clear),
                        ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.accent),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  partChip(s.allParts, null),
                  for (final p in BodyPart.values) partChip(s.part(p), p),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Text(
                        s.noExerciseMatch,
                        style: AppText.inter(14, color: AppColors.textSoft),
                      ),
                    )
                  : ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final item = items[i];
                        if (item is String) {
                          return Padding(
                            padding: EdgeInsets.only(
                              top: i == 0 ? 4 : 16,
                              bottom: 8,
                            ),
                            child: SectionLabel(item),
                          );
                        }
                        final e = item as Exercise;
                        final order = _picked.indexOf(e);
                        return _PickRow(
                          exercise: e,
                          single: _single,
                          order: order < 0 ? null : order + 1,
                          already: widget.exclude.contains(e.id),
                          onTap: () => _tap(e),
                        );
                      },
                    ),
            ),
            if (!_single)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: PrimaryButton(
                  label: _picked.isEmpty
                      ? s.pickAtLeastOne
                      : widget.mode == PickerMode.add
                      ? s.addCount(_picked.length)
                      : s.startCount(_picked.length),
                  icon: widget.mode == PickerMode.add
                      ? Icons.add
                      : Icons.play_arrow_rounded,
                  onPressed: _picked.isEmpty
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pop(List<Exercise>.of(_picked)),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.exercise,
    required this.single,
    required this.order,
    required this.already,
    required this.onTap,
  });

  final Exercise exercise;
  final bool single;

  /// 1-based pick order, or null when not picked.
  final int? order;

  /// Already in the workout.
  final bool already;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final picked = order != null;
    final subtitle = already
        ? s.alreadyInWorkout
        : '${s.part(exercise.part)} · ${s.equipment(exercise.equipment)}';
    return Semantics(
      button: true,
      selected: picked,
      enabled: !already,
      child: InkWell(
        onTap: already ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: already ? 0.45 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                ExerciseMedia(
                  exercise: exercise,
                  width: 56,
                  height: 56,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name(exercise),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.inter(15, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.inter(13, color: AppColors.textSoft),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: s.howTo,
                  icon: const Icon(
                    Icons.info_outline,
                    size: 20,
                    color: AppColors.textSoft,
                  ),
                  onPressed: () => showAppSheet<void>(
                    context,
                    (_) => ExerciseSheet(exercise: exercise),
                  ),
                ),
                if (!single)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: picked ? AppColors.accentFill : Colors.transparent,
                      border: picked
                          ? null
                          : Border.all(color: AppColors.lineStrong, width: 1.5),
                    ),
                    child: picked
                        ? Text(
                            '$order',
                            style: AppText.inter(
                              13,
                              weight: FontWeight.w700,
                              color: AppColors.onAccent,
                            ),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
