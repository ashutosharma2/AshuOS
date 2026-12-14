import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/goal_plan.dart';

/// Keeps the key in the Keychain of the iPhone or Mac. The native half is in
/// AppDelegate.swift on iPhone and MainFlutterWindow.swift on Mac.
class DeviceKeyVault implements KeyVault {
  const DeviceKeyVault();

  static const _channel = MethodChannel('ashuos/key_vault');

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  Future<String?> read() async =>
      isSupported ? _channel.invokeMethod<String>('read') : null;

  @override
  Future<void> save(String key) => _channel.invokeMethod<void>('save', key);

  @override
  Future<void> remove() => _channel.invokeMethod<void>('remove');
}
