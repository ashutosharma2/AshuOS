import 'dart:math';

import '../../../shared/utils/dates.dart';

/// How many days the average looks back, the day itself included. A single
/// day says little about something like weight.
const averageDays = 7;

/// The largest number that can be written down, either way.
const maxMeasured = 1000000000;

/// The longest a unit can be.
const maxUnitLength = 12;

typedef DayValue = ({DateTime day, double value});

/// A number followed over time, such as weight or pages read. It has one value
/// a day at most. It says nothing about how well someone is doing, so it
/// never enters the history and never moves a goal's progress (ADR-013).
class Measure {
  const Measure({
    required this.id,
    required this.title,
    required this.createdAt,
    this.unit = '',
    this.goalId,
    this.target,
    this.values = const {},
  });

  final String id;
  final String title;
  final DateTime createdAt;

  /// Such as kg. Can be empty.
  final String unit;

  /// The goal it belongs to, if any.
  final String? goalId;

  /// The value to get to, if there is one.
  final double? target;

  /// The value of each day, by date without a time.
  final Map<DateTime, double> values;

  /// Every value, the oldest first.
  List<DayValue> get entries => [
    for (final MapEntry(:key, :value) in values.entries)
      (day: key, value: value),
  ]..sort((a, b) => a.day.compareTo(b.day));

  DayValue? get latest => entries.lastOrNull;

  /// How much the latest value differs from the last one written down at least
  /// a week before it, and how many days lie between them. Null when there is
  /// none.
  ({double by, int days})? get change {
    final all = entries;
    if (all.isEmpty) return null;
    final last = all.last;
    final before = all
        .where((entry) => daysBetween(entry.day, last.day) >= averageDays)
        .lastOrNull;
    if (before == null) return null;
    return (
      by: _tidy(last.value - before.value),
      days: daysBetween(before.day, last.day),
    );
  }

  /// What is left to the target, either way. Null without a value or a target.
  double? get toTarget => switch ((latest, target)) {
    (final latest?, final target?) => _tidy((target - latest.value).abs()),
    _ => null,
  };

  /// The average of the values in the week that ends on [day].
  double? averageOn(DateTime day) {
    final week = [
      for (var i = 0; i < averageDays; i++) ?values[addDays(day, -i)],
    ];
    return week.isEmpty ? null : week.reduce((a, b) => a + b) / week.length;
  }

  /// With this value on [day], or without one when [value] is null.
  Measure withValue(DateTime day, double? value) => _with({
    for (final entry in values.entries)
      if (entry.key != dateOnly(day)) entry.key: entry.value,
    dateOnly(day): ?value,
  });

  Measure _with(Map<DateTime, double> values) => Measure(
    id: id,
    title: title,
    createdAt: createdAt,
    unit: unit,
    goalId: goalId,
    target: target,
    values: values,
  );
}

/// Takes away the dust that subtracting decimals leaves behind.
double _tidy(double value) => (value * 100).roundToDouble() / 100;

/// Reads a number as people write it: 72.5, 72,5 or 1,250. Null when it is not
/// one. Keeps two decimals.
double? readNumber(String text) {
  var plain = text.trim().replaceAll(RegExp(r'\s'), '').replaceAll('−', '-');
  // With a dot for the decimals, or three digits at the end, a comma only
  // groups the thousands. 1,00,000 is grouped too.
  final grouped = RegExp(r'^-?\d{1,3}(,\d{2,3})*,\d{3}(\.\d*)?$');
  plain = grouped.hasMatch(plain)
      ? plain.replaceAll(',', '')
      : plain.replaceFirst(',', '.');
  if (!RegExp(r'^-?(\d+\.?\d*|\.\d+)$').hasMatch(plain)) return null;
  final value = double.parse(plain);
  return value.abs() > maxMeasured ? null : _tidy(value);
}

/// What is wrong with a written number, or null when it is fine.
String? numberProblem(String text, {bool isOptional = false}) {
  if (isOptional && text.trim().isEmpty) return null;
  return readNumber(text) == null ? 'Write a number, such as 72.5.' : null;
}

String? unitProblem(String text) => text.trim().length > maxUnitLength
    ? 'Keep it to $maxUnitLength characters, such as kg.'
    : null;

/// Round numbers from below [low] to above [high], about four of them.
List<double> roundSteps(double low, double high) {
  final span = high - low;
  final rough = (span <= 0 ? max(low.abs() * 0.1, 1) : span) / 3;
  final power = pow(10, (log(rough) / ln10).floor()).toDouble();
  final step =
      power * [1, 2, 5, 10].firstWhere((size) => size * power >= rough * 0.999);
  final first = (low / step).floor();
  var last = (high / step).ceil();
  if (last == first) last++;
  return [for (var i = first; i <= last; i++) i * step];
}

abstract interface class MeasureRepository {
  /// Everything that is followed, the oldest first.
  Future<List<Measure>> all();

  Future<void> save(Measure measure);
  Future<void> delete(String id);
}
