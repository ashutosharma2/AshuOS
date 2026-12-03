/// A moment, saved in UTC so it stays right when the time zone changes.
String momentToRecord(DateTime value) => value.toUtc().toIso8601String();

DateTime momentFromRecord(Object? value) =>
    DateTime.parse(value! as String).toLocal();

/// A calendar day, saved without a time so it never slips to the day before.
String dayToRecord(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

DateTime dayFromRecord(Object? value) => DateTime.parse(value! as String);

/// Applies [convert] unless there is nothing to convert.
R? ifPresent<T, R>(T? value, R Function(T value) convert) =>
    value == null ? null : convert(value);
