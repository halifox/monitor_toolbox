import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/widgets/windows_display_page.dart';

void main() {
  for (final keep in [true, false]) {
    testWidgets(
      keep
          ? 'confirm saves and resolves the new display handle'
          : 'preview times out and requests restore',
      (tester) async {
        const channel = MethodChannel('monitor_toolbox/display_mode');
        final calls = <MethodCall>[];
        var handle = 42;
        final refreshed = Completer<List<List<int>>>();
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'identity' => 'target-path',
            'resolve' => handle,
            'list' when handle == 43 => refreshed.future,
            'list' => [
              [0, 1920, 1080, 60, 0],
            ],
            'layoutInfo' => [true, 0, 0, 'on'],
            'preview' => 15000,
            'confirm' => (handle = 43) == 43,
            'restore' => true,
            _ => throw StateError(call.method),
          };
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await tester.pumpWidget(
          const FluentApp(home: WindowsDisplayPage(logicalHandle: 42)),
        );
        await tester.pumpAndSettle();
        expect(find.text('HDR is on'), findsOneWidget);
        await tester.tap(find.text('1920 × 1080 · 60 Hz'));
        await tester.pumpAndSettle();
        expect(
          calls.singleWhere((call) => call.method == 'preview').arguments,
          [
            42,
            0,
            [1920, 1080, 60, 0],
          ],
        );
        if (keep) {
          await tester.tap(find.text('Keep'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();
          expect(find.text('1920 × 1080 · 60 Hz'), findsNothing);
          refreshed.complete([
            [0, 2560, 1440, 60, 0],
          ]);
        } else {
          await tester.pump(const Duration(seconds: 15));
        }
        await tester.pumpAndSettle();
        if (keep) expect(find.text('2560 × 1440 · 60 Hz'), findsOneWidget);
        expect(
          calls.where((call) => call.method == 'restore'),
          hasLength(keep ? 0 : 1),
        );
        expect(
          calls.where((call) => call.method == 'confirm'),
          hasLength(keep ? 1 : 0),
        );
        expect(
          calls.where((call) => call.method == 'list').last.arguments,
          keep ? 43 : 42,
        );
      },
    );
  }
}
