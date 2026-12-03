import 'package:ashuos/features/home/domain/greeting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (hour, minute, greeting) in [
    (0, 0, 'Good evening'),
    (4, 59, 'Good evening'),
    (5, 0, 'Good morning'),
    (11, 59, 'Good morning'),
    (12, 0, 'Good afternoon'),
    (16, 59, 'Good afternoon'),
    (17, 0, 'Good evening'),
    (23, 59, 'Good evening'),
  ]) {
    test('$hour:$minute is "$greeting"', () {
      expect(greetingFor(DateTime(2026, 12, 3, hour, minute)), greeting);
    });
  }
}
