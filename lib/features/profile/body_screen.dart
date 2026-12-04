import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import 'profile_widgets.dart';

/// Me › Body: weight log with a weekly chart, and profile.
/// Injuries have their own screen (injury_screen.dart).
class BodyScreen extends StatefulWidget {
  const BodyScreen({super.key});

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  late ProfileDraft _profile;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final state = AppScope.read(context);
    _profile = ProfileDraft(
      height: state.heightCm == null ? '' : weight(state.heightCm!),
      birthYear: state.birthYear?.toString() ?? '',
      sex: state.sex,
    );
    _savedProfile = _profileKey;
    _ready = true;
  }

  // What was last saved, to warn before leaving with unsaved edits.
  String _savedProfile = '';

  String get _profileKey => [
    _profile.height.trim(),
    _profile.birthYear.trim(),
    _profile.sex?.name ?? '',
  ].join('|');

  bool get _dirty => _profileKey != _savedProfile;

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    if (_dirty) {
      final s = S.of(context);
      final ok = await confirmAction(
        context,
        title: s.discardTitle,
        body: s.discardBody,
        confirm: s.leave,
        cancel: s.keepEditing,
      );
      if (!ok || !mounted) return;
    }
    navigator.pop();
  }

  Future<void> _deleteWeight(WeightEntry w) async {
    final state = AppScope.read(context);
    final s = S.of(context);
    final ok = await confirmAction(
      context,
      title: s.deleteWeightTitle,
      body:
          '${s.shortDate(w.measuredAt)} · ${weightIn(w.kg, state.unit)} ${state.unitLabel}',
      confirm: s.delete,
      cancel: s.cancel,
    );
    if (ok && mounted) state.deleteWeight(w.id);
  }

  void _saveProfile() {
    final state = AppScope.read(context);
    final s = S.of(context);
    state.setProfile(
      heightCm: parseNumber(_profile.height, min: 80, max: 260),
      birthYear: parseNumber(
        _profile.birthYear,
        min: 1900,
        max: DateTime.now().year.toDouble(),
      )?.toInt(),
      sex: _profile.sex,
    );
    _savedProfile = _profileKey;
    showToast(context, s.saved);
  }

  Future<void> _logWeight() async {
    final state = AppScope.read(context);
    final s = S.of(context);
    final current = state.currentWeightKg;
    final controller = TextEditingController(
      text: current == null ? '' : weightIn(current, state.unit),
    );
    final value = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (context, setDialog) {
            void submit() {
              final v = parseNumber(controller.text, min: 20, max: 700);
              if (v == null) {
                setDialog(() => error = s.enterNumber);
                return;
              }
              Navigator.of(dialogContext).pop(v);
            }

            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: Text(s.logWeight, style: AppText.grotesk(20)),
              content: TextField(
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                style: AppText.inter(18),
                decoration: fieldDecoration(
                  s.bodyWeight,
                  suffix: state.unitLabel,
                ).copyWith(errorText: error),
                onSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    s.cancel,
                    style: AppText.inter(15, color: AppColors.textSoft),
                  ),
                ),
                TextButton(
                  onPressed: submit,
                  child: Text(
                    s.save,
                    style: AppText.inter(
                      15,
                      weight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    // Not disposed here: the dialog's field may still be animating out.
    if (value == null || !mounted) return;
    state.logWeight(state.toKg(value));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final weights = state.weights;
    final current = state.currentWeightKg;
    String delta = '';
    if (weights.length >= 2) {
      final d = state.toDisplayWeight(weights.last.kg - weights.first.kg);
      delta = '${d > 0 ? '+' : ''}${weight(d)}';
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(s.profileAndBody, style: AppText.inter(16, weight: FontWeight.w600)),
      ),
      body: ListView(
        // Clear the system navigation bar at the bottom.
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Panel(
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.bodyWeight,
                            style: AppText.inter(13, color: AppColors.textSoft),
                          ),
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: current == null
                                      ? '–'
                                      : weightIn(current, state.unit),
                                  style: AppText.grotesk(32),
                                ),
                                TextSpan(
                                  text: ' ${state.unitLabel}',
                                  style: AppText.inter(
                                    15,
                                    color: AppColors.textSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (delta.isNotEmpty)
                            Text(
                              s.weightChange(delta, state.unitLabel),
                              style: AppText.inter(12, color: AppColors.accent),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 132,
                      child: PrimaryButton(
                        label: s.logWeight,
                        icon: Icons.add,
                        height: 44,
                        textStyle: AppText.inter(14, weight: FontWeight.w700),
                        onPressed: _logWeight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  s.weightTrend,
                  style: AppText.inter(14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                _WeightChart(entries: weights),
              ],
            ),
          ),
          if (weights.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionLabel(s.weightHistory),
            const SizedBox(height: 8),
            Panel(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (final w in weights.reversed.take(10))
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.shortDate(w.measuredAt),
                              style: AppText.inter(14, color: AppColors.textSoft),
                            ),
                          ),
                          Text(
                            '${weightIn(w.kg, state.unit)} ${state.unitLabel}',
                            style: AppText.inter(15, weight: FontWeight.w600),
                          ),
                          IconButton(
                            tooltip: s.delete,
                            onPressed: () => _deleteWeight(w),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: AppColors.textFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SectionLabel(s.obProfileTitle),
          const SizedBox(height: 10),
          ProfileForm(
            draft: _profile,
            unitLabel: state.unitLabel,
            showWeight: false,
          ),
          const SizedBox(height: 12),
          SecondaryButton(label: s.save, onPressed: _saveProfile, height: 48),
        ],
      ),
      ),
    );
  }
}

/// Weekly average weight as a line with dots.
///
/// The axis runs from the first week with an entry to this week (at most
/// [maxWeeks]), so a new log starts at the left edge instead of being a lone
/// dot at the right of an empty 12-week axis.
class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.entries});

  final List<WeightEntry> entries;

  static const int maxWeeks = 12;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final now = DateTime.now();
    final thisMonday = DateTime(now.year, now.month, now.day - (now.weekday - 1));

    // Weeks back from this week: 0 = this week.
    int weeksBack(DateTime t) {
      final monday = DateTime(t.year, t.month, t.day - (t.weekday - 1));
      // Rounded: DST days are 23 or 25 hours.
      return (thisMonday.difference(monday).inHours / (24 * 7)).round();
    }

    final sums = <int, double>{};
    final counts = <int, int>{};
    for (final e in entries) {
      final back = weeksBack(e.measuredAt);
      if (back < 0 || back >= maxWeeks) continue;
      sums[back] = (sums[back] ?? 0) + e.kg;
      counts[back] = (counts[back] ?? 0) + 1;
    }

    if (sums.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            s.noWeightYet,
            textAlign: TextAlign.center,
            style: AppText.inter(13, color: AppColors.textSoft),
          ),
        ),
      );
    }

    // Index 0 = oldest week shown, weeks - 1 = this week.
    final weeks = sums.keys.reduce(math.max) + 1;
    final points = <int, double>{
      for (final back in sums.keys)
        weeks - 1 - back: state.toDisplayWeight(sums[back]! / counts[back]!),
    };
    DateTime mondayOf(int i) => DateTime(
      thisMonday.year,
      thisMonday.month,
      thisMonday.day - (weeks - 1 - i) * 7,
    );

    final keys = points.keys.toList()..sort();
    final first = weight(points[keys.first]!);
    final last = weight(points[keys.last]!);
    final values = points.values;
    return Semantics(
      label: s.weightChartLabel(first, last, state.unitLabel, weeks),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 150,
          width: double.infinity,
          child: CustomPaint(
            painter: _WeightPainter(
              points: points,
              weeks: weeks,
              lo: values.reduce(math.min),
              hi: values.reduce(math.max),
              startLabel: s.dayMonth(mondayOf(0)),
              midLabel: weeks >= 5 ? s.dayMonth(mondayOf(weeks ~/ 2)) : null,
              endLabel: weeks > 1 ? s.dayMonth(mondayOf(weeks - 1)) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter({
    required this.points,
    required this.weeks,
    required this.lo,
    required this.hi,
    required this.startLabel,
    this.midLabel,
    this.endLabel,
  });

  final Map<int, double> points;
  final int weeks;
  final double lo;
  final double hi;
  final String startLabel;
  final String? midLabel;
  final String? endLabel;

  static const double _fontSize = 10;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final span = math.max(1.0, hi - lo);
    final top = hi + span * 0.25;
    final bottom = lo - span * 0.25;
    final ticks = [top, (top + bottom) / 2, bottom];

    // Room for the widest y label, so labels never run into the plot.
    final yLabels = [for (final v in ticks) _layout(weight(v))];
    final leftPad = yLabels.map((t) => t.width).reduce(math.max) + 8;
    const labelH = 16.0;
    // Inset so the end dots and the line caps aren't cut off.
    const inset = 8.0;
    final chart = Rect.fromLTRB(
      leftPad + inset,
      inset,
      size.width - inset,
      size.height - labelH - inset,
    );

    double x(int i) =>
        weeks == 1 ? chart.center.dx : chart.left + chart.width * i / (weeks - 1);
    double y(double v) =>
        chart.bottom - chart.height * ((v - bottom) / (top - bottom));

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var t = 0; t < ticks.length; t++) {
      final gy = y(ticks[t]);
      canvas.drawLine(Offset(leftPad, gy), Offset(size.width, gy), grid);
      final label = yLabels[t];
      label.paint(canvas, Offset(0, gy - label.height / 2));
    }

    final keys = points.keys.toList()..sort();
    final shader = const LinearGradient(
      colors: [AppColors.glowStart, AppColors.glowEnd],
    ).createShader(chart);
    if (keys.length > 1) {
      final path = Path();
      for (var k = 0; k < keys.length; k++) {
        final o = Offset(x(keys[k]), y(points[keys[k]]!));
        if (k == 0) {
          path.moveTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..shader = shader,
      );
    }
    for (final k in keys) {
      final o = Offset(x(k), y(points[k]!));
      canvas.drawCircle(o, 5, Paint()..color = AppColors.surface);
      canvas.drawCircle(o, 3.5, Paint()..shader = shader);
    }

    // Date labels: first left-aligned, last right-aligned, middle centered,
    // so none hangs off the edge.
    final labelY = chart.bottom + inset;
    if (weeks == 1) {
      final t = _layout(startLabel);
      t.paint(canvas, Offset(x(0) - t.width / 2, labelY));
      return;
    }
    final start = _layout(startLabel);
    start.paint(canvas, Offset(math.max(leftPad, x(0) - start.width / 2), labelY));
    final end = endLabel == null ? null : _layout(endLabel!);
    end?.paint(
      canvas,
      Offset(math.min(size.width - end.width, x(weeks - 1) - end.width / 2), labelY),
    );
    if (midLabel != null) {
      final mid = _layout(midLabel!);
      mid.paint(canvas, Offset(x(weeks ~/ 2) - mid.width / 2, labelY));
    }
  }

  TextPainter _layout(String text) => TextPainter(
    text: TextSpan(
      text: text,
      style: AppText.inter(_fontSize, color: AppColors.textFaint),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(_WeightPainter old) =>
      old.points.toString() != points.toString() ||
      old.weeks != weeks ||
      old.startLabel != startLabel;
}
