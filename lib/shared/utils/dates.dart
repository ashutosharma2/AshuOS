/// The date without the time.
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Moves by whole calendar days. Adding 24 hours would drift when clocks
/// change.
DateTime addDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

/// Whole calendar days from [from] to [to]. Counted in UTC, where every day
/// has 24 hours.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Every date of the month that holds [day].
List<DateTime> monthOf(DateTime day) => [
  for (
    var date = DateTime(day.year, day.month);
    date.month == day.month;
    date = addDays(date, 1)
  )
    date,
];

/// The seven dates of the week that holds [day], Monday first.
List<DateTime> weekOf(DateTime day) {
  final monday = addDays(day, 1 - day.weekday);
  return [for (var i = 0; i < 7; i++) addDays(monday, i)];
}
