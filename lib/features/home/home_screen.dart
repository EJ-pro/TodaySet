import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ads/ad_widgets.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../domain/training_stats.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../history/session_screen.dart';
import '../picker/exercise_picker_screen.dart';
import '../result/result_screen.dart';
import '../sheets/exercise_sheet.dart';
import 'spin_sheet.dart';

/// S02 Home: this week's training at a glance, built from saved sessions.
/// The draw settings live in the Spin sheet (center tab button).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final now = DateTime.now();
    final stats = TrainingStats(state.sessions, now: now);
    final ready = stats.readyParts;
    final last = stats.last;
    final blocked = state.drawExcluded;
    final tip = TrainingStats.tipExercise([
      for (final e in state.engine.exercises)
        if (!blocked.contains(e.id)) e,
    ], now);

    final String title;
    if (last == null) {
      title = s.homeTitle;
    } else if (ready.isNotEmpty) {
      title = s.readyToday(ready);
    } else {
      title = s.goLight;
    }

    void drawReady() {
      if (ready.isEmpty) {
        showSpinSheet(context);
        return;
      }
      state.updateSettings(state.settings.copyWith(parts: {ready.first}));
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ResultScreen()));
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          _Header(streak: state.streak),
          const SizedBox(height: 16),
          Text(
            s.longDate(now),
            style: AppText.inter(13, color: AppColors.textSoft),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppText.grotesk(26, letterSpacing: -0.6, height: 1.15),
          ),
          const SizedBox(height: 16),
          _WeekCard(stats: stats),
          const SizedBox(height: 12),
          _ReadinessCard(readiness: stats.readiness),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 13,
                child: PrimaryButton(
                  label: ready.isEmpty ? s.drawASet : s.drawPartDay(ready.first),
                  icon: Icons.casino_outlined,
                  height: 52,
                  textStyle: AppText.inter(15, weight: FontWeight.w700),
                  onPressed: drawReady,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 10,
                child: SecondaryButton(
                  label: s.logShort,
                  icon: Icons.add,
                  height: 52,
                  onPressed: () => startLoggedWorkout(context),
                ),
              ),
            ],
          ),
          // One ad card (adds its own top gap; nothing until it loads).
          const HomeNativeAd(),
          const SizedBox(height: 12),
          _ActivityCard(stats: stats, today: now),
          const SizedBox(height: 12),
          _BalanceCard(stats: stats),
          if (last != null) ...[
            const SizedBox(height: 12),
            _LastWorkout(session: last, now: now),
          ],
          const SizedBox(height: 12),
          _VolumeCard(stats: stats, today: now),
          if (tip != null) ...[
            const SizedBox(height: 12),
            _TipCard(exercise: tip, today: now),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: AppColors.fillGradient,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.event_available,
              size: 18,
              color: AppColors.onAccent,
            ),
          ),
          const SizedBox(width: 8),
          Text('TodaySet', style: AppText.grotesk(22)),
          const SizedBox(width: 12),
          // The streak chip gives way (ellipsis) on narrow screens or large text.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                        streak > 0 ? s.streakDays(streak) : s.startStreak,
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
    );
  }
}

/// Card shell for the dashboard.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Panel(
      radius: 24,
      padding: padding ?? const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: child,
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.stats});

  final TrainingStats stats;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final days = stats.workoutDays;
    final sets = stats.sets;
    final time = stats.time;
    final hm =
        '${time.inHours}:${time.inMinutes.remainder(60).toString().padLeft(2, '0')}';

    Widget stat(String label, String value, String suffix, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.inter(12, color: AppColors.textSoft)),
          const SizedBox(height: 1),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: AppText.grotesk(20, color: color),
                ),
                TextSpan(
                  text: ' $suffix',
                  style: AppText.inter(13, color: AppColors.textSoft),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }

    return _Card(
      child: Row(
        children: [
          Semantics(
            label: s.ringLabel(
              days,
              TrainingStats.weeklyWorkoutGoal,
              sets,
              TrainingStats.weeklySetGoal,
            ),
            child: SizedBox(
              width: 116,
              height: 116,
              child: CustomPaint(
                painter: _RingPainter(
                  outer: days / TrainingStats.weeklyWorkoutGoal,
                  inner: sets / TrainingStats.weeklySetGoal,
                ),
                child: Center(
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$days/${TrainingStats.weeklyWorkoutGoal}',
                          style: AppText.grotesk(26, height: 1),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.thisWeek,
                          style: AppText.inter(11, color: AppColors.textSoft),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: stat(
                        s.statWorkouts,
                        '$days',
                        '/ ${TrainingStats.weeklyWorkoutGoal}',
                        AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: stat(
                        s.statSets,
                        '$sets',
                        '/ ${TrainingStats.weeklySetGoal}',
                        AppColors.accent2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: stat(
                        s.statVolume,
                        volumeIn(stats.volume, state.unit),
                        state.unitLabel,
                        AppColors.text,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: stat(s.statTime, hm, s.hoursUnit, AppColors.text),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Two progress rings with a soft coral glow.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.outer, required this.inner});

  final double outer;
  final double inner;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    void ring(
      double radius,
      double stroke,
      double value,
      List<Color> colors,
    ) {
      final rect = Rect.fromCircle(center: c, radius: radius);
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = AppColors.line,
      );
      final v = value.clamp(0.0, 1.0).toDouble();
      if (v <= 0) return;
      final sweep = 2 * math.pi * v;
      final shader = LinearGradient(colors: colors).createShader(rect);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = shader
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
          ..color = colors.first.withValues(alpha: 0.5),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = shader,
      );
    }

    final r = size.shortestSide / 2;
    ring(r - 7, 10, outer, const [AppColors.glowStart, AppColors.glowEnd]);
    ring(r - 21, 8, inner, const [AppColors.glowEnd, AppColors.glowEnd2]);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.outer != outer || old.inner != inner;
}

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.readiness});

  final Map<BodyPart, double> readiness;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.muscleReadiness,
                  style: AppText.inter(15, weight: FontWeight.w600),
                ),
              ),
              Text(
                s.readinessHint,
                style: AppText.inter(12, color: AppColors.textSoft),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final part in TrainingStats.trackedParts)
                Expanded(child: _ReadinessBar(part: part, value: readiness[part] ?? 1.0)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadinessBar extends StatelessWidget {
  const _ReadinessBar({required this.part, required this.value});

  final BodyPart part;
  final double value;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final isReady = value >= 1;
    final pct = '${(value * 100).round()}%';
    return Semantics(
      label: '${s.part(part)}: ${isReady ? s.partReady : pct}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            Container(
              width: 14,
              height: 52,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(999),
              ),
              child: FractionallySizedBox(
                heightFactor: value.clamp(0.04, 1.0).toDouble(),
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: isReady ? AppColors.glowGradient : null,
                    color: isReady ? null : AppColors.recovering,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.partShort(part),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.inter(11, weight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              isReady ? s.partReady : pct,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.inter(
                10,
                weight: isReady ? FontWeight.w700 : FontWeight.w400,
                color: isReady ? AppColors.accent : AppColors.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VolumeCard extends StatelessWidget {
  const _VolumeCard({required this.stats, required this.today});

  final TrainingStats stats;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final daily = stats.dailyVolume;
    final top = daily.fold<double>(0, (a, b) => math.max(a, b));
    final change = stats.volumeChangePercent;
    final todayIndex = today.weekday - 1;
    final letters = s.weekdayLettersMon;
    const barMax = 54.0;

    final summary = [
      for (var i = 0; i < 7; i++)
        if (daily[i] > 0)
          '${letters[i]} ${volumeIn(daily[i], state.unit)} ${state.unitLabel}',
    ].join(', ');

    return _Card(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.weeklyVolume,
                  style: AppText.inter(15, weight: FontWeight.w600),
                ),
              ),
              if (change != null)
                Text(
                  s.vsLastWeek(change),
                  style: AppText.inter(12, color: AppColors.textSoft),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: summary.isEmpty ? s.noStatsYet : '${s.weeklyVolume}: $summary',
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        children: [
                          SizedBox(
                            height: barMax,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: _bar(
                                daily[i],
                                top,
                                barMax,
                                i == todayIndex,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            letters[i],
                            style: AppText.inter(
                              11,
                              weight: i == todayIndex
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: i == todayIndex
                                  ? AppColors.accent
                                  : AppColors.textSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (stats.last == null) ...[
            const SizedBox(height: 10),
            Text(
              s.noStatsYet,
              style: AppText.inter(12, color: AppColors.textSoft),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bar(double value, double top, double max, bool isToday) {
    if (value > 0 && top > 0) {
      return Container(
        height: math.max(6.0, max * value / top),
        decoration: BoxDecoration(
          gradient: AppColors.glowGradient,
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }
    if (isToday) {
      return Container(
        height: max,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.accent, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.line,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _LastWorkout extends StatelessWidget {
  const _LastWorkout({required this.session, required this.now});

  final WorkoutSession session;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final day = DateTime(now.year, now.month, now.day);
    final started = DateTime(
      session.startedAt.year,
      session.startedAt.month,
      session.startedAt.day,
    );
    final ago = day.difference(started).inDays;

    // A set from this session that is still the all-time best for its exercise.
    String? best;
    for (final log in session.logs) {
      final top = state.bestSet(log.exercise);
      if (top != null && log.doneSets.contains(top)) {
        best = '${s.name(log.exercise)} ${setText(log.exercise, top, state.unit)}';
        break;
      }
    }

    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SessionScreen(session: session)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.surface2,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.fitness_center, size: 22, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.workoutTitle(session.logs.map((l) => l.exercise).toList()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.inter(15, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${s.daysAgo(ago)} · ${s.minutes(session.duration.inMinutes)} · '
                  '${volumeIn(session.volume, state.unit)} ${state.unitLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.inter(12, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          if (best != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    s.newBestTag,
                    style: AppText.inter(
                      10,
                      weight: FontWeight.w700,
                      color: AppColors.accent,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    best,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.inter(12, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
          ],
          const Icon(Icons.chevron_right, color: AppColors.textSoft),
        ],
      ),
    );
  }
}


/// Draw one body part straight away (used by the balance card).
void _drawPart(BuildContext context, BodyPart part) {
  final state = AppScope.read(context);
  state.updateSettings(state.settings.copyWith(parts: {part}));
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ResultScreen()));
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.stats});

  final TrainingStats stats;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final sets = stats.partSets();
    final total = sets.values.fold(0, (a, b) => a + b);
    final top = sets.values.fold<int>(0, (a, b) => math.max(a, b));
    final lagging = stats.laggingPart;
    final enough = total >= TrainingStats.balanceMinSets;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.partBalance,
                  style: AppText.inter(15, weight: FontWeight.w600),
                ),
              ),
              Text(
                s.last4Weeks,
                style: AppText.inter(12, color: AppColors.textSoft),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final part in TrainingStats.trackedParts) ...[
            Semantics(
              label: '${s.part(part)}: ${s.setsCount(sets[part] ?? 0)}',
              child: ExcludeSemantics(
                child: SizedBox(
                  height: 22,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        child: Text(
                          s.part(part),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.inter(
                            12,
                            weight: part == lagging
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: part == lagging
                                ? AppColors.accent
                                : AppColors.text,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 8,
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FractionallySizedBox(
                            widthFactor: top == 0
                                ? 0.0
                                : ((sets[part] ?? 0) / top)
                                      .clamp(0.0, 1.0)
                                      .toDouble(),
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: part == lagging
                                    ? null
                                    : const LinearGradient(
                                        colors: [
                                          AppColors.glowStart,
                                          AppColors.glowEnd,
                                        ],
                                      ),
                                color: part == lagging
                                    ? AppColors.recovering
                                    : null,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text(
                          '${sets[part] ?? 0}',
                          textAlign: TextAlign.right,
                          style: AppText.inter(12, color: AppColors.textSoft),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                lagging != null ? Icons.trending_down : Icons.check_circle_outline,
                size: 18,
                color: lagging != null ? AppColors.accent : AppColors.textSoft,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  !enough
                      ? s.balanceEmpty
                      : lagging != null
                      ? s.lagging(lagging)
                      : s.balanced,
                  style: AppText.inter(
                    13,
                    weight: lagging != null ? FontWeight.w600 : FontWeight.w400,
                    color: lagging != null ? AppColors.text : AppColors.textSoft,
                  ),
                ),
              ),
              if (lagging != null)
                TextButton(
                  onPressed: () => _drawPart(context, lagging),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    minimumSize: const Size(44, 44),
                  ),
                  child: Text(
                    s.drawPart(lagging),
                    style: AppText.inter(
                      13,
                      weight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// GitHub-style activity grid (weeks as columns, Monday on top) with the
/// current and longest streak.
class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.stats, required this.today});

  final TrainingStats stats;
  final DateTime today;

  static const int weeks = 18;
  static const double gap = 3;
  static const double labelWidth = 18;

  static Color? _color(int level) => switch (level) {
    1 => AppColors.accent.withValues(alpha: 0.25),
    2 => AppColors.accent.withValues(alpha: 0.5),
    3 => AppColors.accent.withValues(alpha: 0.78),
    4 => null, // gradient
    _ => AppColors.line,
  };

  static Widget _square(double size, int level, {bool outline = false}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _color(level),
        gradient: level == 4 ? AppColors.fillGradient : null,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: outline ? Border.all(color: AppColors.text, width: 1) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final byDay = stats.setsByDay;
    final day0 = DateTime(today.year, today.month, today.day);
    // Monday of the oldest column.
    final start = DateTime(
      day0.year,
      day0.month,
      day0.day - (day0.weekday - 1) - (weeks - 1) * 7,
    );
    var active = 0;
    for (var i = 0; i < weeks * 7; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      if (d.isAfter(day0)) break;
      if ((byDay[d] ?? 0) > 0) active++;
    }
    final rowLabels = s.weekdayLettersMon;

    Widget streak(String label, int n, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.inter(12, color: AppColors.textSoft)),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(Icons.local_fire_department, size: 18, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  s.dayCount(n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.grotesk(20, color: AppColors.text),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.activity,
                  style: AppText.inter(15, weight: FontWeight.w600),
                ),
              ),
              Text(
                s.weeksBack(weeks),
                style: AppText.inter(12, color: AppColors.textSoft),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              streak(s.currentStreak, stats.currentStreak, AppColors.streak),
              const SizedBox(width: 12),
              streak(s.longestStreak, stats.longestStreak, AppColors.accent),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: s.heatmapLabel(weeks, active),
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, box) {
                  final size =
                      (box.maxWidth - labelWidth - gap * (weeks - 1)) / weeks;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: labelWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var r = 0; r < 7; r++)
                              Container(
                                height: size,
                                margin: EdgeInsets.only(bottom: r < 6 ? gap : 0),
                                alignment: Alignment.centerLeft,
                                // Mon, Wed, Fri only, like GitHub.
                                child: r.isEven && r < 6
                                    ? Text(
                                        rowLabels[r],
                                        style: AppText.inter(
                                          9,
                                          color: AppColors.textFaint,
                                        ),
                                      )
                                    : null,
                              ),
                          ],
                        ),
                      ),
                      for (var w = 0; w < weeks; w++) ...[
                        if (w > 0) const SizedBox(width: gap),
                        Column(
                          children: [
                            for (var r = 0; r < 7; r++) ...[
                              if (r > 0) const SizedBox(height: gap),
                              () {
                                final d = DateTime(
                                  start.year,
                                  start.month,
                                  start.day + w * 7 + r,
                                );
                                if (d.isAfter(day0)) {
                                  return SizedBox(width: size, height: size);
                                }
                                return _square(
                                  size,
                                  TrainingStats.heatLevel(byDay[d] ?? 0),
                                  outline: d == day0,
                                );
                              }(),
                            ],
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.activeDays(active),
                  style: AppText.inter(12, color: AppColors.textSoft),
                ),
              ),
              Text(
                s.heatLess,
                style: AppText.inter(11, color: AppColors.textFaint),
              ),
              const SizedBox(width: 6),
              for (var l = 0; l <= 4; l++) ...[
                _square(11, l),
                const SizedBox(width: 3),
              ],
              const SizedBox(width: 3),
              Text(
                s.heatMore,
                style: AppText.inter(11, color: AppColors.textFaint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.exercise, required this.today});

  final Exercise exercise;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final tips = s.tips(exercise);
    final tip = tips.isEmpty ? '' : tips[TrainingStats.tipIndex(tips.length, today)];
    return Panel(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      onTap: () =>
          showAppSheet<void>(context, (_) => ExerciseSheet(exercise: exercise)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExerciseMedia(
            exercise: exercise,
            width: 56,
            height: 56,
            color: ExerciseFigure.background,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.tipOfDay, style: AppText.eyebrow()),
                const SizedBox(height: 4),
                Text(
                  tip,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.inter(14, height: 1.4),
                ),
                const SizedBox(height: 4),
                Text(
                  s.name(exercise),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.inter(12, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textSoft),
        ],
      ),
    );
  }
}
