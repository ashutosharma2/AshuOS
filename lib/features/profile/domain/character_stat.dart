import '../../../shared/models/life_area.dart';

/// How much attention an area gets right now. This is a choice, and says
/// nothing about how developed the area is.
enum StatPriority {
  primary('Primary focus'),
  secondary('Secondary focus'),
  maintenance('Maintenance');

  const StatPriority(this.label);

  final String label;
}

class CharacterStat {
  const CharacterStat({
    required this.area,
    required this.level,
    required this.progress,
    required this.priority,
    required this.weight,
  });

  final LifeArea area;

  /// How developed the area is. Never raised by [priority] or [weight].
  final int level;

  /// From 0 to 1, towards the next level.
  final double progress;
  final StatPriority priority;

  /// Share of attention, in percent.
  final int weight;
}

/// Stats with this priority, the most important first.
List<CharacterStat> statsWith(
  StatPriority priority,
  List<CharacterStat> stats,
) =>
    stats.where((stat) => stat.priority == priority).toList()
      ..sort((a, b) => b.weight.compareTo(a.weight));

abstract interface class StatRepository {
  Future<List<CharacterStat>> all();
}
