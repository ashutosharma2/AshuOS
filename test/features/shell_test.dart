import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/core/theme/app_spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

Finder navItem(Destination item) => find.byKey(ValueKey('nav-${item.name}'));

GoRouter routerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(routerProvider);

const sizes = {
  'small phone': Size(320, 568),
  'phone': Size(393, 852),
  'tablet': Size(820, 1180),
  'computer': Size(1440, 900),
};

void main() {
  setUpAll(loadInter);

  testWidgets('Home greets by the clock and shows the date', (tester) async {
    await pumpApp(tester, size: sizes['phone']!);
    expect(find.text('Good evening'), findsOneWidget);
    expect(find.text('Thursday, December 3, 2026'), findsOneWidget);
  });

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('all five sections open on a $name', (tester) async {
      await pumpApp(tester, size: size);
      for (final item in Destination.values) {
        await tester.tap(navItem(item));
        await tester.pumpAndSettle();
        expect(
          routerOf(tester).routeInformationProvider.value.uri.path,
          item.path,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('navigation is at the bottom on a phone', (tester) async {
    await pumpApp(tester, size: sizes['phone']!);
    expect(tester.getTopLeft(navItem(Destination.home)).dy, greaterThan(700));
    expect(find.text('Goals'), findsOneWidget);
  });

  testWidgets('navigation is a narrow strip on a tablet', (tester) async {
    await pumpApp(tester, size: sizes['tablet']!);
    expect(
      tester.getSize(navItem(Destination.home)).width,
      lessThan(AppSizes.rail),
    );
    expect(find.text('Goals'), findsNothing);
  });

  testWidgets('navigation shows labels on a computer', (tester) async {
    await pumpApp(tester, size: sizes['computer']!);
    expect(tester.getTopLeft(navItem(Destination.home)).dx, lessThan(50));
    expect(find.text('Goals'), findsOneWidget);
  });

  for (final name in ['tablet', 'computer']) {
    testWidgets('the sidebar fills the height of a $name', (tester) async {
      await pumpApp(tester, size: sizes[name]!);
      final bar = tester.getRect(find.byKey(const ValueKey('side-navigation')));
      expect(bar.top, 0);
      expect(bar.height, sizes[name]!.height);
    });
  }

  testWidgets('text uses the spacing from the type scale', (tester) async {
    await pumpApp(tester, size: sizes['phone']!);
    final text = tester.widget<RichText>(
      find.descendant(
        of: find.text('Thursday, December 3, 2026'),
        matching: find.byType(RichText),
      ),
    );
    expect(text.text.style!.letterSpacing, 0);
  });

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('nothing overflows on a $name at text size $scale', (
        tester,
      ) async {
        await pumpApp(tester, size: size, textScale: scale);
        for (final path in [
          for (final item in Destination.values) item.path,
          AppRoutes.designGallery,
          AppRoutes.goal('read'),
          AppRoutes.goal('trek'),
          AppRoutes.tasks,
          AppRoutes.history,
          AppRoutes.wakeUp,
          AppRoutes.planner,
          AppRoutes.effort('blog'),
          AppRoutes.effort('practice'),
          '/nowhere',
        ]) {
          routerOf(tester).go(path);
          // The gallery has a spinner that never settles.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull, reason: path);
        }
      });
    }
  }

  testWidgets('every section is big enough to touch', (tester) async {
    await pumpApp(tester, size: sizes['small phone']!);
    for (final item in Destination.values) {
      final size = tester.getSize(navItem(item));
      expect(size.height, greaterThanOrEqualTo(AppSizes.touchTarget));
      expect(size.width, greaterThanOrEqualTo(AppSizes.touchTarget));
    }
  });

  testWidgets('screen readers hear each section and which is open', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, size: sizes['phone']!);
    expect(
      tester.getSemantics(navItem(Destination.home)),
      isSemantics(label: 'Home', isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(navItem(Destination.goals)),
      isSemantics(label: 'Goals', isButton: true, isSelected: false),
    );
    handle.dispose();
  });

  testWidgets('a section keeps its place while you visit another', (
    tester,
  ) async {
    await pumpApp(tester, size: sizes['computer']!);
    routerOf(tester).go(AppRoutes.designGallery);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(navItem(Destination.goals));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(navItem(Destination.profile));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Design system'), findsWidgets);
    expect(
      routerOf(tester).routeInformationProvider.value.uri.path,
      AppRoutes.designGallery,
    );
  });

  testWidgets('an unknown address leads back to Home', (tester) async {
    await pumpApp(tester, size: sizes['phone']!);
    routerOf(tester).go('/nowhere');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Go to Home'));
    await tester.pumpAndSettle();
    expect(find.text('Good evening'), findsOneWidget);
  });
}
