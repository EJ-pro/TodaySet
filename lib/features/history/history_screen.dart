import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../picker/exercise_picker_screen.dart';
import 'session_screen.dart';

/// S06 History: month calendar and the month's workouts.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final now = DateTime.now();
    final isCurrentMonth = _month.year == now.year && _month.month == now.month;
    final all = state.sessions;
    final inMonth = all
        .where(
          (x) =>
              x.startedAt.year == _month.year &&
              x.startedAt.month == _month.month,
        )
        .toList();
    final doneDays = inMonth.map((x) => x.startedAt.day).toSet();
    final thisYear = all.where((x) => x.startedAt.year == now.year).length;

    final offset =
        DateTime(_month.year, _month.month, 1).weekday % 7; // Sunday first
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((offset + daysInMonth) / 7).ceil();

    Widget dayCell(int index) {
      final day = index - offset + 1;
      if (day < 1 || day > daysInMonth) return const SizedBox(height: 38);
      final isToday = isCurrentMonth && day == now.day;
      final isFuture = isCurrentMonth && day > now.day;
      final done = doneDays.contains(day);
      BoxDecoration? deco;
      Color color = isFuture ? AppColors.textDim : AppColors.text;
      var weightValue = FontWeight.w400;
      if (done) {
        deco = const BoxDecoration(
          gradient: AppColors.fillGradient,
          shape: BoxShape.circle,
        );
        color = AppColors.onAccent;
        weightValue = FontWeight.w700;
      } else if (isToday) {
        deco = BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.accent, width: 1.5),
        );
        color = AppColors.accent;
        weightValue = FontWeight.w700;
      }
      final date = DateTime(_month.year, _month.month, day);
      final cell = Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: deco,
        child: Text(
          '$day',
          style: AppText.inter(13, weight: weightValue, color: color),
        ),
      );
      if (isFuture) return SizedBox(height: 38, child: Center(child: cell));
      // A day with a workout opens it; an empty day logs one on that date
      // (missed logging yesterday's workout, say).
      return SizedBox(
        height: 38,
        child: Center(
          child: Semantics(
            button: true,
            label: done ? s.longDate(date) : '${s.longDate(date)}, ${s.logWorkout}',
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                if (done) {
                  final session = inMonth.firstWhere(
                    (x) => x.startedAt.day == day,
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SessionScreen(session: session),
                    ),
                  );
                } else {
                  startLoggedWorkout(context, day: date);
                }
              },
              child: cell,
            ),
          ),
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Text(
                  s.history,
                  style: AppText.grotesk(28, letterSpacing: -0.6),
                ),
                const Spacer(),
                Text(
                  s.workoutsThisYear(thisYear),
                  style: AppText.inter(13, color: AppColors.textSoft),
                ),
                IconButton(
                  tooltip: s.logWorkout,
                  onPressed: () => startLoggedWorkout(context),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Panel(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    SquareIconButton(
                      icon: Icons.chevron_left,
                      tooltip: s.prevMonth,
                      onPressed: () => _shift(-1),
                    ),
                    Expanded(
                      child: Text(
                        s.monthYear(_month),
                        textAlign: TextAlign.center,
                        style: AppText.inter(15, weight: FontWeight.w600),
                      ),
                    ),
                    SquareIconButton(
                      icon: Icons.chevron_right,
                      tooltip: s.nextMonth,
                      onPressed: isCurrentMonth ? null : () => _shift(1),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final l in s.weekdayLetters)
                      Expanded(
                        child: Text(
                          l,
                          textAlign: TextAlign.center,
                          style: AppText.inter(
                            11,
                            weight: FontWeight.w600,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (var r = 0; r < rows; r++)
                  Row(
                    children: [
                      for (var c = 0; c < 7; c++)
                        Expanded(child: dayCell(r * 7 + c)),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionLabel(isCurrentMonth ? s.thisMonth : s.monthOnly(_month)),
          const SizedBox(height: 10),
          if (inMonth.isEmpty)
            Panel(
              child: Text(
                all.isEmpty ? s.noWorkoutsYet : s.noWorkoutsMonth,
                style: AppText.inter(14, color: AppColors.textSoft),
              ),
            ),
          for (final x in inMonth)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SessionTile(session: x),
            ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final d = session.startedAt;
    return Panel(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SessionScreen(session: session),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Text(
                  s.weekdayShort(d),
                  style: AppText.inter(
                    11,
                    weight: FontWeight.w600,
                    color: AppColors.textSoft,
                  ),
                ),
                Text('${d.day}', style: AppText.grotesk(20)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.workoutTitle(session.logs.map((l) => l.exercise).toList()),
                  style: AppText.inter(15, weight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  s.sessionSub(session.logs.length, session.duration.inMinutes),
                  style: AppText.inter(13, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textFaint),
        ],
      ),
    );
  }
}
