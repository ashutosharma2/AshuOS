import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../data/sample_memory_repository.dart';
import '../domain/memory.dart';

final memoryRepositoryProvider = Provider<MemoryRepository>(
  (ref) => SampleMemoryRepository(ref.watch(clockProvider)()),
);

final memoriesProvider = FutureProvider<List<Memory>>(
  (ref) => ref.watch(memoryRepositoryProvider).all(),
);
