import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';
import '../domain/memory.dart';

/// Invented content, so the design can be judged before real data exists.
class SampleMemoryRepository implements MemoryRepository {
  const SampleMemoryRepository(this.today);

  final DateTime today;

  @override
  Future<List<Memory>> all() async => [
    Memory(
      id: 'ridge',
      title: 'Sunrise on the ridge',
      story: 'Started walking at four. The cloud opened for ten minutes.',
      date: addDays(today, -9),
      area: LifeArea.exploration,
      place: 'A hill trail',
    ),
    Memory(
      id: 'debate',
      title: 'First debate',
      story: 'Hands shook for the first minute, then the words came.',
      date: addDays(today, -23),
      area: LifeArea.expression,
      place: 'College hall',
    ),
    Memory(
      id: 'kilometre',
      title: 'Swam one kilometre',
      story: 'Forty lengths without stopping, for the first time.',
      date: addDays(today, -41),
      area: LifeArea.physical,
      place: 'The local pool',
    ),
    Memory(
      id: 'poem',
      title: 'A poem about rain',
      story: 'Twelve lines, written on the bus.',
      date: addDays(today, -64),
      area: LifeArea.creativity,
    ),
  ];
}
