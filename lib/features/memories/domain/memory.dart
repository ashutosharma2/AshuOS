import '../../../shared/models/life_area.dart';

class Memory {
  const Memory({
    required this.id,
    required this.title,
    required this.story,
    required this.date,
    required this.area,
    this.place,
  });

  final String id;
  final String title;
  final String story;
  final DateTime date;
  final LifeArea area;
  final String? place;
}

/// Newest first. Keeps those in [area] whose words include every word of
/// [query].
List<Memory> findMemories(
  List<Memory> memories, {
  String query = '',
  LifeArea? area,
}) {
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((word) => word.isEmpty);

  final found = [
    for (final memory in memories)
      if (area == null || memory.area == area)
        if (words.every(
          '${memory.title} ${memory.story} ${memory.place ?? ''}'
              .toLowerCase()
              .contains,
        ))
          memory,
  ];
  return found..sort((a, b) => b.date.compareTo(a.date));
}

abstract interface class MemoryRepository {
  Future<List<Memory>> all();
}
