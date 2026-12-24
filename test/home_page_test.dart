import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/main.dart';
import 'package:monitor_toolbox/src/providers.dart';

void main() {
  for (final (language, message) in [
    ('en', 'No compatible monitors found.'),
    ('zh', '未找到兼容的显示器。'),
  ]) {
    testWidgets('shows an empty state in $language', (tester) async {
      tester.binding.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [logicalMonitorsProvider.overrideWithValue(const [])],
          child: const MonitorToolboxApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(message), findsOneWidget);
    });
  }
  testWidgets('keeps enumerating when one logical monitor fails', (
    tester,
  ) async {
    final attempted = <int>[];
    tester.binding.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          logicalMonitorsProvider.overrideWithValue(const [1, 2]),
          physicalMonitorsProvider.overrideWith((ref, handle) {
            attempted.add(handle);
            if (handle == 1) throw StateError('monitor detached');
            return const [];
          }),
        ],
        child: const MonitorToolboxApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(attempted, [1, 2]);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.byKey(const ValueKey('monitor-list')), findsOneWidget);
  });
  testWidgets('uses stacked navigation below 840 and split panes at 840', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(839, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          logicalMonitorsProvider.overrideWithValue(const [1]),
          physicalMonitorsProvider.overrideWith((ref, handle) {
            throw StateError('monitor unavailable');
          }),
        ],
        child: const MonitorToolboxApp(),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.byKey(const ValueKey('monitor-list'));
    final back = find.byKey(const ValueKey('monitor-back'));
    expect(list, findsOneWidget);
    expect(back, findsNothing);

    await tester.tap(find.byKey(const ValueKey('monitor-list-item-1-null')));
    await tester.pumpAndSettle();
    expect(list, findsNothing);
    expect(back, findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(840, 650));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationView), findsOneWidget);
    expect(
      find.byKey(const ValueKey('monitor-list-item-1-null')),
      findsOneWidget,
    );
    expect(back, findsNothing);

    await tester.binding.setSurfaceSize(const Size(839, 650));
    await tester.pumpAndSettle();
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(list, findsOneWidget);
    expect(back, findsNothing);
  });
}
