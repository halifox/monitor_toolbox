import 'package:flutter/widgets.dart';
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
}
