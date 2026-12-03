import 'package:uuid/uuid.dart';

/// A fresh id that no other record has, on this device or any other.
String newId() => const Uuid().v4();
