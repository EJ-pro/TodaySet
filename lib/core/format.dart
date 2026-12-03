import '../domain/models.dart';

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String weekdayName(DateTime d) => _weekdays[d.weekday - 1];
String weekdayShort(DateTime d) => _weekdays[d.weekday - 1].substring(0, 3);
String monthName(DateTime d) => _months[d.month - 1];
String monthShort(DateTime d) => _months[d.month - 1].substring(0, 3);

/// "Thursday, Dec 3"
String longDate(DateTime d) => '${weekdayName(d)}, ${monthShort(d)} ${d.day}';

/// "Wed, Dec 2"
String shortDate(DateTime d) => '${weekdayShort(d)}, ${monthShort(d)} ${d.day}';

/// "12:04" or "1:02:10"
String clock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(h > 0 ? 2 : 1, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// 60 → "60", 57.5 → "57.5", 61.235 → "61.2" (one decimal at most).
String weight(double w) {
  final r = (w * 10).round() / 10;
  return r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(1);
}

const double _kgPerLb = 0.45359237;

/// Kilograms in [unit] for showing: 61.235 kg in lb → "135".
String weightIn(double kg, WeightUnit unit) =>
    weight(unit == WeightUnit.kg ? kg : kg / _kgPerLb);

/// Total volume (kg) in [unit], with thousands separators.
String volumeIn(double kg, WeightUnit unit) =>
    thousands(unit == WeightUnit.kg ? kg : kg / _kgPerLb);

/// 4820 → "4,820"
String thousands(num n) {
  final s = n.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// One set as text: "57.5 × 8", "× 12", "45s". Weight is shown in [unit].
String setText(Exercise e, SetLog s, WeightUnit unit) {
  switch (e.logType) {
    case LogType.weightReps:
      return '${weightIn(s.weight ?? 0, unit)} × ${s.reps ?? 0}';
    case LogType.reps:
      return '× ${s.reps ?? 0}';
    case LogType.time:
      return '${s.seconds ?? 0}s';
  }
}
