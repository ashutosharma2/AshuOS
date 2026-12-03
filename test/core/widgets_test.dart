import 'package:ashuos/core/theme/app_spacing.dart';
import 'package:ashuos/core/widgets/ashu_button.dart';
import 'package:ashuos/core/widgets/ashu_chip.dart';
import 'package:ashuos/core/widgets/ashu_dialogs.dart';
import 'package:ashuos/core/widgets/ashu_progress_bar.dart';
import 'package:ashuos/core/widgets/ashu_states.dart';
import 'package:ashuos/core/widgets/ashu_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('a button runs its action once per press', (tester) async {
    var presses = 0;
    await pumpPart(
      tester,
      AshuButton.primary(label: 'Save', onPressed: () => presses++),
    );
    await tester.tap(find.text('Save'));
    expect(presses, 1);
  });

  testWidgets('a busy button ignores presses and shows progress', (
    tester,
  ) async {
    var presses = 0;
    await pumpPart(
      tester,
      AshuButton.primary(label: 'Save', busy: true, onPressed: () => presses++),
    );
    await tester.tap(find.text('Save'));
    expect(presses, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('buttons and chips are big enough to touch', (tester) async {
    await pumpPart(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AshuButton.quiet(label: 'A', onPressed: () {}),
          AshuIconButton(icon: Icons.add, label: 'Add', onPressed: () {}),
          AshuChip(label: 'B', selected: false, onSelected: (_) {}),
        ],
      ),
    );
    for (final type in [AshuButton, AshuIconButton, AshuChip]) {
      final size = tester.getSize(find.byType(type));
      expect(size.height, greaterThanOrEqualTo(AppSizes.touchTarget));
      expect(size.width, greaterThanOrEqualTo(AppSizes.touchTarget));
    }
  });

  testWidgets('a chip reports the opposite of its state', (tester) async {
    bool? reported;
    await pumpPart(
      tester,
      AshuChip(
        label: 'Physical',
        selected: true,
        onSelected: (on) => reported = on,
      ),
    );
    await tester.tap(find.text('Physical'));
    expect(reported, isFalse);
  });

  testWidgets('a field shows its error instead of its help', (tester) async {
    await pumpPart(
      tester,
      const AshuTextField(
        label: 'Name',
        helper: 'A short name.',
        error: 'Enter a name.',
      ),
    );
    expect(find.text('Enter a name.'), findsOneWidget);
    expect(find.text('A short name.'), findsNothing);
  });

  for (final (value, shown) in [
    (0.0, '0%'),
    (0.584, '58%'),
    (1.0, '100%'),
    (1.7, '100%'),
    (-0.3, '0%'),
    (double.nan, '0%'),
  ]) {
    testWidgets('progress of $value shows $shown', (tester) async {
      await pumpPart(
        tester,
        SizedBox(
          width: 200,
          child: AshuProgressBar(value: value, label: 'Progress'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(shown), findsOneWidget);
    });
  }

  testWidgets('an error offers a way to try again', (tester) async {
    var retries = 0;
    await pumpPart(
      tester,
      AshuErrorState(
        title: 'Could not load',
        message: 'Check your connection.',
        onRetry: () => retries++,
      ),
    );
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });

  for (final (tap, expected) in [('Delete', true), ('Cancel', false)]) {
    testWidgets('choosing $tap answers $expected', (tester) async {
      bool? answer;
      await pumpPart(
        tester,
        Builder(
          builder: (context) => AshuButton.secondary(
            label: 'Ask',
            onPressed: () async => answer = await showAshuConfirm(
              context,
              title: 'Delete this?',
              message: 'It cannot be undone.',
              confirmLabel: 'Delete',
              destructive: true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      expect(answer, expected);
    });
  }
}
