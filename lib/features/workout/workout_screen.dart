import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../done/done_screen.dart';
import '../picker/exercise_picker_screen.dart';
import '../sheets/exercise_sheet.dart';
import '../sheets/swap_sheet.dart';

/// S04 Workout in progress: full screen, no tabs.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({
    super.key,
    required this.plan,
    this.source = WorkoutSource.drawn,
    this.day,
  });

  final List<Exercise> plan;

  /// Logged workouts only: the date it happened, when it wasn't today.
  /// Changeable from the header.
  final DateTime? day;

  /// How this workout started; saved with the session.
  final WorkoutSource source;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late final List<Exercise> _plan = List.of(widget.plan);
  late final List<ExerciseLog> _logs = _plan.map(_newLog).toList();
  final DateTime _startedAt = DateTime.now();

  /// The past date this is logged on; null = today (live, with the clock).
  late DateTime? _day = _pastDay(widget.day);
  final TextEditingController _a = TextEditingController();
  final TextEditingController _b = TextEditingController();

  int _index = 0;
  Duration _elapsed = Duration.zero;
  int _restLeft = 0;
  Timer? _clock;

  static ExerciseLog _newLog(Exercise e) =>
      ExerciseLog(e, List.generate(e.sets, (_) => SetLog()));

  Exercise get _exercise => _plan.elementAt(_index);
  ExerciseLog get _log => _logs.elementAt(_index);
  int get _activeSet => _log.sets.indexWhere((set) => !set.done);
  bool get _anyDone => _logs.any((l) => l.doneSets.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsed = DateTime.now().difference(_startedAt);
        if (_restLeft > 0) _restLeft--;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _prefill();
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  /// Fills the active row from the previous set, or from last time.
  void _prefill() {
    final i = _activeSet;
    _a.clear();
    _b.clear();
    if (i < 0) return;
    SetLog? source;
    if (i > 0) source = _log.sets.elementAt(i - 1);
    final last = AppScope.read(context).lastSets(_exercise);
    if (source == null && last != null && last.isNotEmpty) {
      source = i < last.length ? last.elementAt(i) : last.last;
    }
    if (source == null) return;
    switch (_exercise.logType) {
      case LogType.weightReps:
        if (source.weight != null) {
          _a.text = weight(
            AppScope.read(context).toDisplayWeight(source.weight!),
          );
        }
        if (source.reps != null) _b.text = '${source.reps}';
      case LogType.reps:
        if (source.reps != null) _b.text = '${source.reps}';
      case LogType.time:
        if (source.seconds != null) _b.text = '${source.seconds}';
    }
  }

  void _completeSet() {
    final i = _activeSet;
    if (i < 0) return;
    final entry = _log.sets.elementAt(i);
    final b = int.tryParse(_b.text.trim());
    switch (_exercise.logType) {
      case LogType.weightReps:
        // Typed in the user's unit, saved in kg.
        entry.weight = AppScope.read(
          context,
        ).toKg(double.tryParse(_a.text.trim().replaceAll(',', '.')) ?? 0);
        entry.reps = b ?? 0;
      case LogType.reps:
        entry.reps = b ?? 0;
      case LogType.time:
        entry.seconds = b ?? 0;
    }
    entry.done = true;
    HapticFeedback.lightImpact();
    setState(() => _restLeft = AppState.restSeconds);
    _prefill();
  }

  void _next() {
    if (_index < _plan.length - 1) {
      setState(() {
        _index++;
        _restLeft = 0;
      });
      _prefill();
    } else {
      _confirmFinish();
    }
  }

  /// Sets not marked done are dropped on finish: say how many first.
  Future<void> _confirmFinish() async {
    final s = S.of(context);
    final undone = _logs.fold<int>(
      0,
      (sum, l) => sum + l.sets.where((x) => !x.done).length,
    );
    if (undone > 0) {
      final ok = await confirmAction(
        context,
        title: s.finishEarlyTitle,
        body: _anyDone ? s.finishEarlyBody(undone) : s.exitNoSetsBody,
        confirm: s.finish,
        cancel: s.keepGoing,
      );
      if (!ok || !mounted) return;
    }
    _finish();
  }

  void _finish() {
    final state = AppScope.read(context);
    final s = S.of(context);
    final navigator = Navigator.of(context);
    if (!_anyDone) {
      navigator.pop();
      showToast(context, s.nothingSaved);
      return;
    }
    var startedAt = _startedAt;
    var duration = DateTime.now().difference(_startedAt);
    final day = _day;
    if (day != null) {
      // A past day: same clock time as now on that date, and a duration
      // from the sets (2.5 min each, as the draw estimate), since the time
      // spent typing it in says nothing about the workout.
      final sets = _logs.fold<int>(0, (n, l) => n + l.doneSets.length);
      duration = Duration(seconds: sets * 150);
      startedAt = DateTime(
        day.year,
        day.month,
        day.day,
        _startedAt.hour,
        _startedAt.minute,
      );
    }
    final result = state.completeSession(
      startedAt: startedAt,
      duration: duration,
      logs: _logs,
      source: widget.source,
    );
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => DoneScreen(result: result)),
    );
  }

  Future<void> _exit() async {
    final s = S.of(context);
    if (!_anyDone) {
      // Nothing to save, but the drawn plan is lost: still ask.
      final navigator = Navigator.of(context);
      final ok = await confirmAction(
        context,
        title: s.leaveTitle,
        body: s.exitNoSetsBody,
        confirm: s.leave,
        cancel: s.keepGoing,
      );
      if (ok && mounted) navigator.pop();
      return;
    }
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(s.leaveTitle, style: AppText.grotesk(20)),
        content: Text(
          s.leaveBody,
          style: AppText.inter(15, color: AppColors.textSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.keepGoing),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.saveExit),
          ),
        ],
      ),
    );
    if (save == true && mounted) _finish();
  }

  bool get _manual => widget.source == WorkoutSource.manual;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// [d] as a date if it's before today, else null (today).
  static DateTime? _pastDay(DateTime? d) {
    if (d == null) return null;
    final day = _dateOnly(d);
    return day.isBefore(_dateOnly(DateTime.now())) ? day : null;
  }

  Future<void> _pickDay() async {
    final today = _dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? today,
      firstDate: DateTime(today.year - 1, today.month, today.day),
      lastDate: today,
      helpText: S.of(context).workoutDate,
    );
    if (picked == null || !mounted) return;
    setState(() => _day = _pastDay(picked));
  }

  /// Turns a finished set back into the active row with its values, so a
  /// typo can be fixed and checked again.
  void _reopenSet(int i) {
    final entry = _log.sets.elementAt(i);
    if (!entry.done) return;
    final state = AppScope.read(context);
    setState(() => entry.done = false);
    HapticFeedback.selectionClick();
    // _activeSet is now i or an earlier reopened row: load what's there.
    final active = _log.sets.elementAt(_activeSet);
    _a.clear();
    _b.clear();
    switch (_exercise.logType) {
      case LogType.weightReps:
        if (active.weight != null) {
          _a.text = weight(state.toDisplayWeight(active.weight!));
        }
        if (active.reps != null) _b.text = '${active.reps}';
      case LogType.reps:
        if (active.reps != null) _b.text = '${active.reps}';
      case LogType.time:
        if (active.seconds != null) _b.text = '${active.seconds}';
    }
    showToast(context, S.of(context).setReopened);
  }

  Set<String> get _planIds => {for (final e in _plan) e.id};

  /// Drawn workouts swap within the draw rules; logged ones pick from everything.
  Future<void> _swap() async {
    final Exercise? picked;
    if (_manual) {
      final list = await Navigator.of(context).push<List<Exercise>>(
        MaterialPageRoute(
          builder: (_) =>
              ExercisePickerScreen(mode: PickerMode.replace, exclude: _planIds),
        ),
      );
      picked = list == null || list.isEmpty ? null : list.first;
    } else {
      picked = await showAppSheet<Exercise>(
        context,
        (_) => SwapSheet(current: _exercise, workout: _plan),
      );
    }
    if (picked == null || !mounted) return;
    // A non-null copy: a late-assigned local is not promoted inside closures.
    final replacement = picked;
    setState(() {
      _plan[_index] = replacement;
      _logs[_index] = _newLog(replacement);
      _restLeft = 0;
    });
    _prefill();
  }

  Future<void> _addExercises() async {
    final picked = await Navigator.of(context).push<List<Exercise>>(
      MaterialPageRoute(
        builder: (_) =>
            ExercisePickerScreen(mode: PickerMode.add, exclude: _planIds),
      ),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    final firstNew = _plan.length;
    final moveOn = _activeSet < 0; // current exercise already finished
    setState(() {
      _plan.addAll(picked);
      _logs.addAll(picked.map(_newLog));
      if (moveOn) {
        _index = firstNew;
        _restLeft = 0;
      }
    });
    if (moveOn) _prefill();
  }

  void _jumpTo(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _restLeft = 0;
    });
    _prefill();
  }

  void _addSet() {
    final hadActive = _activeSet >= 0;
    setState(() => _log.sets.add(SetLog()));
    // Keep what is typed in the active row; only fill the new row if it became active.
    if (!hadActive) _prefill();
  }

  /// Removes the last set if it is not finished.
  void _removeSet() {
    final sets = _log.sets;
    if (sets.length <= 1 || sets.last.done) return;
    final removingActive = _activeSet == sets.length - 1;
    setState(sets.removeLast);
    if (removingActive) _prefill();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final e = _exercise;
    final last = state.lastSets(e);
    final isLast = _index == _plan.length - 1;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 12, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: s.exitWorkout,
                      onPressed: _exit,
                      icon: const Icon(Icons.close),
                    ),
                    Expanded(
                      child: _manual
                          ? _DateClock(
                              label: _day == null
                                  ? '${s.todayLabel} · ${clock(_elapsed)}'
                                  : s.shortDate(_day!),
                              tooltip: s.workoutDate,
                              onTap: _pickDay,
                            )
                          : Text(
                              clock(_elapsed),
                              textAlign: TextAlign.center,
                              style: AppText.grotesk(18),
                            ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${_index + 1}/${_plan.length}',
                        textAlign: TextAlign.center,
                        style: AppText.inter(
                          13,
                          weight: FontWeight.w600,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.addExercise,
                      onPressed: _addExercises,
                      icon: const Icon(Icons.playlist_add),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Row(
                  children: [
                    for (var i = 0; i < _plan.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == _index,
                          label: '${i + 1}. ${s.name(_plan[i])}',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _jumpTo(i),
                            child: SizedBox(
                              height: 20,
                              child: Center(
                                child: Container(
                                  height: i == _index ? 6 : 4,
                                  decoration: BoxDecoration(
                                    color:
                                        i == _index ||
                                            _logs[i].doneSets.isNotEmpty
                                        ? AppColors.accent
                                        : AppColors.line,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  children: [
                    if (_day != null) ...[
                      Text(
                        s.pastWorkoutNote,
                        textAlign: TextAlign.center,
                        style: AppText.inter(12, color: AppColors.accent),
                      ),
                      const SizedBox(height: 10),
                    ],
                    ExerciseFigure(exercise: e),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name(e),
                                style: AppText.grotesk(24, letterSpacing: -0.4),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.workoutInfo(e),
                                style: AppText.inter(
                                  13,
                                  color: AppColors.textSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SquareIconButton(
                          icon: Icons.info_outline,
                          tooltip: s.howTo,
                          onPressed: () => showAppSheet<void>(
                            context,
                            (_) => ExerciseSheet(exercise: e),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 44,
                          child: Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: AppColors.line),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _swap,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.swap_horiz, size: 18),
                                    const SizedBox(width: 6),
                                    Text(
                                      _manual ? s.change : s.swap,
                                      style: AppText.inter(
                                        14,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Panel(
                      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                      child: Column(
                        children: [
                          _SetHeader(exercise: e, unit: state.unitLabel),
                          for (var i = 0; i < _log.sets.length; i++)
                            _SetRow(
                              number: i + 1,
                              exercise: e,
                              entry: _log.sets.elementAt(i),
                              active: i == _activeSet,
                              lastText: last != null && i < last.length
                                  ? setText(e, last.elementAt(i), state.unit)
                                  : '—',
                              a: _a,
                              b: _b,
                              onDone: _completeSet,
                              onUndo: () => _reopenSet(i),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                            child: Row(
                              children: [
                                TextButton.icon(
                                  onPressed: _addSet,
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(s.addSet),
                                ),
                                const Spacer(),
                                if (_log.sets.length > 1 &&
                                    !_log.sets.last.done)
                                  TextButton.icon(
                                    onPressed: _removeSet,
                                    icon: const Icon(Icons.remove, size: 18),
                                    label: Text(s.removeSet),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.textSoft,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 10,
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.line),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                value: _restLeft / AppState.restSeconds,
                                strokeWidth: 3,
                                color: AppColors.accent,
                                backgroundColor: AppColors.line,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.rest,
                                  style: AppText.inter(
                                    11,
                                    color: AppColors.textSoft,
                                  ),
                                ),
                                Text(
                                  _restLeft > 0
                                      ? clock(Duration(seconds: _restLeft))
                                      : s.ready,
                                  style: AppText.grotesk(18),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 14,
                      child: PrimaryButton(
                        label: isLast ? s.finish : s.nextExercise,
                        icon: isLast
                            ? Icons.flag_outlined
                            : Icons.arrow_forward,
                        onPressed: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const double _setCol = 36;
const double _valueCol = 64;
const double _checkCol = 44;

class _SetHeader extends StatelessWidget {
  const _SetHeader({required this.exercise, required this.unit});

  final Exercise exercise;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final style = AppText.inter(
      11,
      weight: FontWeight.w700,
      color: AppColors.textFaint,
      letterSpacing: 0.6,
    );
    final a = exercise.logType == LogType.weightReps ? unit.toUpperCase() : '';
    final b = exercise.logType == LogType.time ? s.colSec : s.colReps;
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          SizedBox(
            width: _setCol,
            child: Text(s.colSet, style: style),
          ),
          Expanded(child: Text(s.colLast, style: style)),
          SizedBox(
            width: _valueCol,
            child: Text(a, textAlign: TextAlign.center, style: style),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: _valueCol,
            child: Text(b, textAlign: TextAlign.center, style: style),
          ),
          const SizedBox(width: 8),
          const SizedBox(width: _checkCol),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.number,
    required this.exercise,
    required this.entry,
    required this.active,
    required this.lastText,
    required this.a,
    required this.b,
    required this.onDone,
    required this.onUndo,
  });

  final int number;
  final Exercise exercise;
  final SetLog entry;
  final bool active;
  final String lastText;
  final TextEditingController a;
  final TextEditingController b;
  final VoidCallback onDone;

  /// Unchecks a finished set to fix it.
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final weighted = exercise.logType == LogType.weightReps;
    final timed = exercise.logType == LogType.time;
    final dim = !entry.done && !active;
    final textColor = dim ? AppColors.textFaint : AppColors.text;

    Widget value(String text) => SizedBox(
      width: _valueCol,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.inter(15, weight: FontWeight.w600, color: textColor),
      ),
    );

    Widget aCell;
    Widget bCell;
    if (entry.done) {
      aCell = value(
        weighted ? weightIn(entry.weight ?? 0, AppScope.of(context).unit) : '',
      );
      bCell = value(timed ? '${entry.seconds ?? 0}' : '${entry.reps ?? 0}');
    } else if (active) {
      aCell = weighted
          ? _NumberField(
              controller: a,
              label: s.setWeight(number),
              decimal: true,
              highlight: true,
            )
          : const SizedBox(width: _valueCol);
      bCell = _NumberField(
        controller: b,
        label: timed ? s.setSeconds(number) : s.setReps(number),
        highlight: !weighted,
      );
    } else {
      aCell = value(weighted ? '–' : '');
      bCell = value('–');
    }

    Widget check;
    if (entry.done) {
      // Tap again to uncheck and edit.
      check = Tooltip(
        message: s.setUndo(number),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            gradient: AppColors.fillGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onUndo,
              child: const Icon(
                Icons.check,
                size: 20,
                color: AppColors.onAccent,
              ),
            ),
          ),
        ),
      );
    } else if (active) {
      check = Tooltip(
        message: s.setDone(number),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Material(
            color: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppColors.lineStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onDone,
              child: const Icon(
                Icons.check,
                size: 20,
                color: AppColors.textFaint,
              ),
            ),
          ),
        ),
      );
    } else {
      check = const SizedBox(width: 36, height: 36);
    }

    return Container(
      height: active ? 52 : 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.surface2 : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _setCol,
            child: Text(
              '$number',
              style: AppText.inter(
                15,
                weight: FontWeight.w700,
                color: active ? AppColors.accent : AppColors.textSoft,
              ),
            ),
          ),
          Expanded(
            child: Text(
              lastText,
              style: AppText.inter(
                15,
                color: dim ? AppColors.textFaint : AppColors.textSoft,
              ),
            ),
          ),
          aCell,
          const SizedBox(width: 8),
          bCell,
          const SizedBox(width: 8),
          SizedBox(
            width: _checkCol,
            child: Align(alignment: Alignment.centerLeft, child: check),
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    this.decimal = false,
    this.highlight = false,
  });

  final TextEditingController controller;
  final String label;
  final bool decimal;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c, width: w),
    );
    return SizedBox(
      width: _valueCol,
      height: 38,
      child: Semantics(
        label: label,
        textField: true,
        child: TextField(
          controller: controller,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          style: AppText.inter(15, weight: FontWeight.w600),
          decoration: InputDecoration(
            isDense: true,
            hintText: '0',
            hintStyle: AppText.inter(15, color: AppColors.textDim),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            filled: true,
            fillColor: AppColors.bg,
            enabledBorder: border(
              highlight ? AppColors.accent : AppColors.lineStrong,
              highlight ? 1.5 : 1,
            ),
            focusedBorder: border(AppColors.accent, 1.5),
          ),
        ),
      ),
    );
  }
}

/// Logged workouts: today's clock, or the past date it's logged on.
/// Tap to change the date.
class _DateClock extends StatelessWidget {
  const _DateClock({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textSoft,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.grotesk(16),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down,
                  size: 20,
                  color: AppColors.textSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
