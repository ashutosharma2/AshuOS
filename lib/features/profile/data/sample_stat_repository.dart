import '../../../shared/models/life_area.dart';
import '../domain/character_stat.dart';

/// Invented content, so the design can be judged before real data exists.
class SampleStatRepository implements StatRepository {
  const SampleStatRepository();

  @override
  Future<List<CharacterStat>> all() async => const [
    CharacterStat(
      area: LifeArea.intellect,
      level: 4,
      progress: 0.6,
      priority: StatPriority.primary,
      weight: 25,
    ),
    CharacterStat(
      area: LifeArea.career,
      level: 2,
      progress: 0.35,
      priority: StatPriority.primary,
      weight: 25,
    ),
    CharacterStat(
      area: LifeArea.physical,
      level: 5,
      progress: 0.2,
      priority: StatPriority.secondary,
      weight: 20,
    ),
    CharacterStat(
      area: LifeArea.discipline,
      level: 3,
      progress: 0.75,
      priority: StatPriority.secondary,
      weight: 12,
    ),
    CharacterStat(
      area: LifeArea.expression,
      level: 3,
      progress: 0.4,
      priority: StatPriority.maintenance,
      weight: 6,
    ),
    CharacterStat(
      area: LifeArea.creativity,
      level: 2,
      progress: 0.5,
      priority: StatPriority.maintenance,
      weight: 5,
    ),
    CharacterStat(
      area: LifeArea.exploration,
      level: 2,
      progress: 0.1,
      priority: StatPriority.maintenance,
      weight: 4,
    ),
    CharacterStat(
      area: LifeArea.financial,
      level: 1,
      progress: 0.8,
      priority: StatPriority.maintenance,
      weight: 3,
    ),
  ];
}
