import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sample_stat_repository.dart';
import '../domain/character_stat.dart';

final statRepositoryProvider = Provider<StatRepository>(
  (ref) => const SampleStatRepository(),
);

final statsProvider = FutureProvider<List<CharacterStat>>(
  (ref) => ref.watch(statRepositoryProvider).all(),
);
