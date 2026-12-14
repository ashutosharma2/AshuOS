import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/wake_up.dart';

/// Sends notifications through the iPhone or the Mac itself. The other
/// platforms are not set up for it yet (ADR-009).
class PluginAlerts implements DeviceAlerts {
  PluginAlerts({required this.onOpened});

  /// Called when a notification is tapped while the app is running. One that
  /// starts the app needs nothing: the app starts on Home.
  final VoidCallback onOpened;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  static const _tryOutId = 1000;
  static const _tryOutDelay = Duration(seconds: 10);

  static const _details = NotificationDetails(
    iOS: DarwinNotificationDetails(threadIdentifier: 'morning'),
    macOS: DarwinNotificationDetails(threadIdentifier: 'morning'),
  );

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> _start() => _ready ??= _initialize();

  Future<void> _initialize() async {
    // Permission is asked for when the person switches this on, not here.
    const settings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(iOS: settings, macOS: settings),
      onDidReceiveNotificationResponse: (_) => onOpened(),
    );
  }

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  MacOSFlutterLocalNotificationsPlugin? get _mac => _plugin
      .resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> isAllowed() async {
    if (!isSupported) return false;
    await _start();
    final allowed =
        await _ios?.checkPermissions() ?? await _mac?.checkPermissions();
    return allowed?.isEnabled ?? false;
  }

  @override
  Future<bool> askPermission() async {
    if (!isSupported) return false;
    await _start();
    return await _ios?.requestPermissions(alert: true, sound: true) ??
        await _mac?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  @override
  Future<void> openSettings() async {
    await _start();
    await _plugin.openAppNotificationSettings();
  }

  @override
  Future<void> prepare(List<WakeUpMessage> messages) async {
    if (!isSupported) return;
    await _start();
    await _plugin.cancelAllPendingNotifications();
    for (final (id, message) in messages.indexed) {
      await _schedule(id, message, message.at);
    }
  }

  @override
  Future<void> tryOut(WakeUpMessage message) async {
    await _start();
    await _schedule(_tryOutId, message, DateTime.now().add(_tryOutDelay));
  }

  Future<void> _schedule(int id, WakeUpMessage message, DateTime at) =>
      _plugin.zonedSchedule(
        id: id,
        title: message.title,
        body: message.body,
        // Saved as one exact moment, so no time zone has to be looked up.
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
}
