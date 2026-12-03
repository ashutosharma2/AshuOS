import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Two values that arrive separately, as one. It has content only when both
/// do, and an error when either does.
AsyncValue<(A, B)> both<A extends Object, B extends Object>(
  AsyncValue<A> a,
  AsyncValue<B> b,
) {
  if ((a.value, b.value) case (final x?, final y?)) return AsyncData((x, y));
  for (final value in [a, b]) {
    if (value case AsyncValue(
      isLoading: false,
      :final error?,
      :final stackTrace?,
    )) {
      return AsyncError(error, stackTrace);
    }
  }
  return const AsyncLoading();
}
