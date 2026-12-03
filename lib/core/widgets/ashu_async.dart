import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'ashu_states.dart';

/// Shows loading, error, empty or content, whichever is true.
class AshuAsync<T> extends StatelessWidget {
  const AshuAsync({
    required this.value,
    required this.what,
    required this.onRetry,
    required this.builder,
    this.isEmpty,
    this.empty,
    super.key,
  });

  final AsyncValue<T> value;

  /// What is being loaded, such as "your goals". Used in the error message.
  final String what;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue(:final value?)
        when empty != null && (isEmpty?.call(value) ?? false) =>
      empty!,
    AsyncValue(:final value?) => builder(value),
    AsyncValue(hasError: true, isLoading: false) => AshuErrorState(
      title: 'Could not load $what',
      message: 'Nothing you saved was changed. Try again in a moment.',
      onRetry: onRetry,
    ),
    _ => AshuLoadingState(label: 'Loading $what'),
  };
}
