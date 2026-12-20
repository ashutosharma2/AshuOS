import 'package:material_ui/material_ui.dart';

import '../domain/measure.dart';

/// A number the way it is read: 1,250 or 72.5.
String numberText(BuildContext context, double value) {
  final [whole, decimals] = value.abs().toStringAsFixed(2).split('.');
  final grouped = MaterialLocalizations.of(context)
      .formatDecimal(int.parse(whole));
  final rest = decimals.replaceFirst(RegExp(r'0+$'), '');
  final text = rest.isEmpty ? grouped : '$grouped.$rest';
  return value < 0 && text != '0' ? '−$text' : text;
}

/// The number with its unit.
String measuredText(BuildContext context, Measure measure, double value) => [
  numberText(context, value),
  if (measure.unit.isNotEmpty) measure.unit,
].join(' ');

/// How it changed, such as: +0.4 kg in 7 days.
String? changeText(BuildContext context, Measure measure) {
  final change = measure.change;
  if (change == null) return null;
  final (:by, :days) = change;
  if (by == 0) return 'The same as $days days before';
  final text = measuredText(context, measure, by);
  return '${by > 0 ? '+$text' : text} in $days days';
}
