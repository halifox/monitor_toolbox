import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/domain/screen_test.dart';
import 'package:monitor_toolbox/src/widgets/screen_test_view.dart';

void main() {
  testWidgets('a native full screen error leaves the test controls available', (
    tester,
  ) async {
    const channel = MethodChannel('monitor_toolbox/screen_test');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(
        code: 'screen_test',
        message: 'Display disconnected',
      );
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      const FluentApp(home: ScreenTestView(logicalHandle: 42)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(FluentIcons.full_screen));
    await tester.pumpAndSettle();
    expect(find.text('Display disconnected'), findsOneWidget);
    expect(find.byIcon(FluentIcons.full_screen), findsOneWidget);
  });

  testWidgets(
    'full screen sends selected handle and Escape restores the window',
    (tester) async {
      const channel = MethodChannel('monitor_toolbox/screen_test');
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(
        const FluentApp(
          home: ScreenTestView(
            logicalHandle: 42,
            initial: ScreenTestPattern.text,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('RGB 1234567890 · AaBbCc · 文字清晰度'), findsNWidgets(4));
      await tester.tap(find.byIcon(FluentIcons.full_screen));
      await tester.pumpAndSettle();
      expect(calls.map((call) => (call.method, call.arguments)), [
        ('start', 42),
      ]);
      expect(find.byIcon(FluentIcons.full_screen), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.textContaining('App frame interval'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(calls.map((call) => call.method), ['start', 'end']);
      expect(find.byIcon(FluentIcons.full_screen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(calls, hasLength(2));
    },
  );
}
