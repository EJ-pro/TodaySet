import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../sheets/exercise_sheet.dart';
import '../sheets/limit_sheet.dart';
import '../workout/workout_screen.dart';

/// S03 Draw result: slot roll, lock, respin, start.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, this.preset, this.daily = false});

  /// A fixed draw (today's common draw). Null means draw from settings.
  final List<Exercise>? preset;
  final bool daily;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const Duration _tick = Duration(milliseconds: 80);
  static const int _ticks = 10;

  final Random _random = Random();
  final Set<String> _locked = {};

  List<Exercise> _current = [];

  /// A respin was spent here: leaving would throw that away, so ask first.
  bool _respun = false;

  bool get _askBeforeLeaving =>
      !_spinning && _current.isNotEmpty && (_respun || _locked.isNotEmpty);

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    if (_askBeforeLeaving) {
      final s = S.of(context);
      final ok = await confirmAction(
        context,
        title: s.leaveResultTitle,
        body: s.leaveResultBody,
        confirm: s.leave,
        cancel: s.stay,
      );
      if (!ok || !mounted) return;
    }
    navigator.pop();
  }

  /// While rolling: for each slot, the exercises shown above, in and below the window.
  List<List<Exercise>>? _rolling;
  Timer? _timer;

  bool get _spinning => _rolling != null;

  @override
  void initState() {
    super.initState();
    // setState is not allowed during initState, so roll after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final preset = widget.preset;
      if (preset != null) {
        _roll(preset);
      } else {
        _spin(initial: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _spin({bool initial = false}) async {
    final state = AppScope.read(context);
    if (!initial) {
      if (state.respinsLeft <= 0) {
        await showAppSheet<void>(context, (_) => const LimitSheet());
        if (!mounted || state.respinsLeft <= 0) return;
      }
      state.useRespin();
      _respun = true;
    }
    final locked = _current.where((e) => _locked.contains(e.id)).toList();
    _roll(state.draw(_random, locked: locked));
  }

  void _roll(List<Exercise> result) {
    final state = AppScope.read(context);
    final pool = state.engine.eligible(
      state.settings,
      excluded: state.drawExcluded,
    );
    if (result.isEmpty || pool.isEmpty) {
      setState(() => _current = result);
      return;
    }
    Exercise any() => pool[_random.nextInt(pool.length)];
    List<List<Exercise>> frame() => [
      for (final e in result)
        _locked.contains(e.id) ? [e, e, e] : [any(), any(), any()],
    ];

    var count = 0;
    _timer?.cancel();
    setState(() => _rolling = frame());
    _timer = Timer.periodic(_tick, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      count++;
      if (count >= _ticks) {
        timer.cancel();
        setState(() {
          _current = result;
          _rolling = null;
        });
        return;
      }
      setState(() => _rolling = frame());
    });
  }

  void _toggleLock(Exercise e) {
    setState(() {
      if (!_locked.remove(e.id)) _locked.add(e.id);
    });
  }

  void _start() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => WorkoutScreen(
          plan: List.of(_current),
          source: widget.daily ? WorkoutSource.daily : WorkoutSource.drawn,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final settings = state.settings;
    final rolling = _rolling;
    final count = rolling?.length ?? _current.length;
    final minutes = _current.fold<int>(0, (sum, e) => sum + e.sets) * 5 ~/ 2;

    final String subtitle;
    if (widget.daily) {
      subtitle = s.dailyCount(count);
    } else if (settings.allRandom) {
      subtitle = s.allRandomCount(count);
    } else {
      subtitle = s.partsCount(settings.parts, count);
    }

    final resting = state.recoveringParts;
    final restingNote =
        !widget.daily && settings.allRandom && resting.isNotEmpty
        ? s.restingNote(resting)
        : null;

    return PopScope(
      canPop: !_askBeforeLeaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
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
                    tooltip: s.back,
                    onPressed: _leave,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Text(
                      s.todaysSet,
                      textAlign: TextAlign.center,
                      style: AppText.inter(16, weight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              subtitle,
                              style: AppText.inter(
                                13,
                                color: AppColors.textSoft,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _spinning ? s.spinning : s.workoutTitle(_current),
                              style: AppText.grotesk(28, letterSpacing: -0.6),
                            ),
                          ],
                        ),
                      ),
                      if (!_spinning && _current.isNotEmpty)
                        Text(
                          s.aboutMinutes(minutes),
                          style: AppText.inter(13, color: AppColors.textSoft),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!_spinning && _current.isEmpty)
                    Panel(
                      child: Text(
                        s.noMatchResult,
                        style: AppText.inter(15, color: AppColors.textSoft),
                      ),
                    ),
                  for (var i = 0; i < count; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: rolling != null
                          ? _RollingCard(
                              names: rolling.elementAt(i).map(s.name).toList(),
                            )
                          : _ResultCard(
                              exercise: _current.elementAt(i),
                              locked: _locked.contains(
                                _current.elementAt(i).id,
                              ),
                              onLock: () => _toggleLock(_current.elementAt(i)),
                              onInfo: () => showAppSheet<void>(
                                context,
                                (_) => ExerciseSheet(
                                  exercise: _current.elementAt(i),
                                ),
                              ),
                            ),
                    ),
                  if (!_spinning &&
                      _current.isNotEmpty &&
                      _current.length < settings.count &&
                      !widget.daily)
                    Text(
                      s.onlyFit(_current.length),
                      style: AppText.inter(13, color: AppColors.textSoft),
                    ),
                  if (restingNote != null && !_spinning)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 16,
                            color: AppColors.textSoft,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              restingNote,
                              style: AppText.inter(
                                13,
                                color: AppColors.textSoft,
                              ),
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
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 10,
                        child: SecondaryButton(
                          icon: Icons.refresh,
                          label: state.plus
                              ? s.respinUnlimited
                              : s.respinLeft(state.respinsLeft),
                          onPressed: _spinning ? null : () => _spin(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 13,
                        child: PrimaryButton(
                          label: s.startWorkout,
                          onPressed: _spinning || _current.isEmpty
                              ? null
                              : _start,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.lockHint,
                    textAlign: TextAlign.center,
                    style: AppText.inter(12, color: AppColors.textFaint),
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

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.exercise,
    required this.locked,
    required this.onLock,
    required this.onInfo,
  });

  final Exercise exercise;
  final bool locked;
  final VoidCallback onLock;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Panel(
      onTap: onInfo,
      padding: const EdgeInsets.all(12),
      borderColor: locked ? AppColors.accent : AppColors.line,
      borderWidth: locked ? 1.5 : 1,
      child: Row(
        children: [
          ExerciseMedia(exercise: exercise, width: 60, height: 60),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name(exercise),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.inter(16, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  '${s.part(exercise.part)} · ${s.setsReps(exercise)}',
                  style: AppText.inter(13, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          SquareIconButton(
            icon: locked ? Icons.lock : Icons.lock_open,
            tooltip: locked ? s.unlock : s.lock,
            filled: locked,
            onPressed: onLock,
          ),
        ],
      ),
    );
  }
}

class _RollingCard extends StatelessWidget {
  const _RollingCard({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(12),
      // Same height as a result card (60px image + padding). The names are
      // clipped to that box rather than overflowing it: Korean fallback
      // fonts and larger system text are taller than Inter.
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.refresh, color: AppColors.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ClipRect(
                child: OverflowBox(
                  maxHeight: double.infinity,
                  alignment: Alignment.centerLeft,
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    names.elementAt(0),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.inter(
                      13,
                      color: AppColors.textDim,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    names.elementAt(1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.inter(
                      16,
                      weight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  Text(
                    names.elementAt(2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.inter(
                      13,
                      color: AppColors.textDim,
                      height: 1.25,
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
    );
  }
}
