import '../../../shared/utils/dates.dart';
import '../../plan/domain/day_plan.dart';
import '../../tasks/domain/task.dart';

/// How many mornings are prepared ahead. The device sends them by itself, so
/// after this many days without opening the app they stop (ADR-009).
const morningsAhead = 7;

/// When the morning notification comes, and what it may show.
class WakeUpSettings {
  const WakeUpSettings({
    this.isOn = false,
    this.hour = 7,
    this.minute = 0,
    this.showDetails = true,
    this.isDecided = false,
  });

  final bool isOn;
  final int hour;
  final int minute;

  /// Whether a locked screen may show what there is to do.
  final bool showDetails;

  /// Whether the person has chosen yes or no yet. Until then, Home offers it.
  final bool isDecided;

  WakeUpSettings copyWith({
    bool? isOn,
    int? hour,
    int? minute,
    bool? showDetails,
  }) => WakeUpSettings(
    isOn: isOn ?? this.isOn,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    showDetails: showDetails ?? this.showDetails,
    isDecided: true,
  );

  @override
  bool operator ==(Object other) =>
      other is WakeUpSettings &&
      other.isOn == isOn &&
      other.hour == hour &&
      other.minute == minute &&
      other.showDetails == showDetails &&
      other.isDecided == isDecided;

  @override
  int get hashCode => Object.hash(isOn, hour, minute, showDetails, isDecided);
}

/// One notification and when it comes.
class WakeUpMessage {
  const WakeUpMessage({
    required this.at,
    required this.title,
    required this.body,
  });

  final DateTime at;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is WakeUpMessage &&
      other.at == at &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(at, title, body);
}

/// The coming mornings' times, the soonest first.
List<DateTime> comingMornings(WakeUpSettings settings, DateTime now) {
  DateTime on(DateTime day) =>
      DateTime(day.year, day.month, day.day, settings.hour, settings.minute);
  final first = on(now).isAfter(now) ? 0 : 1;
  return [
    for (var i = first; i < first + morningsAhead; i++) on(addDays(now, i)),
  ];
}

/// What to say on a morning, or null when there is nothing worth saying.
WakeUpMessage? messageFor(
  DayPlan plan,
  DateTime at, {
  required bool showDetails,
}) {
  final open = [
    for (final task in [...plan.today.first, ...plan.today.others])
      if (!task.isDone) task,
  ];
  if (open.isEmpty && plan.suggestions.isEmpty) return null;
  if (!showDetails) {
    return WakeUpMessage(
      at: at,
      title: 'Your plan for today is ready',
      body: 'Open AshuOS to see it.',
    );
  }
  if (open.isNotEmpty) {
    return WakeUpMessage(
      at: at,
      title: plan.brief.title,
      body: [?_then(open.skip(1).toList()), plan.brief.detail].join(' '),
    );
  }
  final suggestion = plan.suggestions.first;
  return WakeUpMessage(
    at: at,
    title: switch (suggestion) {
      TaskSuggestion(:final title) => 'You could start with “$title”',
      StepSuggestion(:final title) => 'A small step for “$title”?',
    },
    body: '${suggestion.reason} Open AshuOS to decide.',
  );
}

/// What comes after the first task. Two names at most, so it fits.
String? _then(List<Task> rest) => switch (rest) {
  [] => null,
  [final one] => 'Then “${one.title}”.',
  [final one, final two] => 'Then “${one.title}” and “${two.title}”.',
  [final one, final two, ...] =>
    'Then “${one.title}”, “${two.title}” and more.',
};

/// Shown when trying it out before there is anything to say.
WakeUpMessage exampleMessage(DateTime at) => WakeUpMessage(
  at: at,
  title: 'AshuOS can reach you',
  body: 'Once you have a task or a goal, this says where to start.',
);

abstract interface class WakeUpRepository {
  Future<WakeUpSettings> settings();
  Future<void> save(WakeUpSettings settings);
}

/// The device's own notifications.
abstract interface class DeviceAlerts {
  /// Whether this device can send a notification later, with the app closed.
  bool get isSupported;

  /// Whether the person lets AshuOS send notifications.
  Future<bool> isAllowed();

  /// Asks for permission. The device asks only once, and then remembers.
  Future<bool> askPermission();

  /// Opens the device's settings for AshuOS.
  Future<void> openSettings();

  /// Replaces everything prepared before.
  Future<void> prepare(List<WakeUpMessage> messages);

  /// Sends one soon, to see what it looks like.
  Future<void> tryOut(WakeUpMessage message);
}
