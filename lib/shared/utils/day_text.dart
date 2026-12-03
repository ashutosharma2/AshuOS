import 'package:material_ui/material_ui.dart';

import 'dates.dart';

/// A day in words: Today, Tomorrow, Yesterday, or its date.
String dayText(BuildContext context, DateTime day, DateTime now) {
  final today = dateOnly(now);
  final date = dateOnly(day);
  if (date == today) return 'Today';
  if (date == addDays(today, 1)) return 'Tomorrow';
  if (date == addDays(today, -1)) return 'Yesterday';
  return MaterialLocalizations.of(context).formatShortDate(date);
}
