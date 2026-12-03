import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tells the time. Tests swap in a fixed one.
typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((ref) => DateTime.now);
