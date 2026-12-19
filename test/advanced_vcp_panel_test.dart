import 'package:material_3_expressive/material_3_expressive.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/advanced_vcp_panel.dart';

void main() {
  final codeField = find.byKey(const ValueKey('advanced-vcp-code'));
  final valueField = find.byKey(const ValueKey('advanced-vcp-value'));

  Future<void> showPanel(
    WidgetTester tester, {
    required Future<VcpReadResult> Function(int, int) read,
    required Future<void> Function(int, int, int) write,
  }) async {
    tester.binding.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          diagnosticVcpProvider.overrideWithValue((read: read, write: write)),
        ],
        child: M3EMaterialApp(
          data: M3EThemeData.light(),
          localizationsDelegates: [AppLocalizations.delegate],
          home: Scaffold(body: AdvancedVcpPanel(42)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(codeField, findsNothing);
    await tester.tap(find.text('Advanced VCP diagnostics'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'reads hex codes and writes the requested scalar to the selected display',
    (tester) async {
      final pendingRead = Completer<VcpReadResult>();
      final requests = <(int, int, int?)>[];
      await showPanel(
        tester,
        read: (handle, code) {
          requests.add((handle, code, null));
          return pendingRead.future;
        },
        write: (handle, code, value) async =>
            requests.add((handle, code, value)),
      );

      await tester.enterText(codeField, 'e1');
      await tester.pump();
      await tester.tap(find.text('Read'));
      await tester.pump();
      expect(requests, [(42, 0xE1, null)]);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<M3EButton>(find.widgetWithText(M3EButton, 'Write'))
            .onPressed,
        isNull,
      );

      pendingRead.complete(
        const VcpReadResult(currentValue: 42, maximumValue: 100, codeType: 1),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Current 42 (0x2A)'), findsOneWidget);

      await tester.enterText(codeField, '0XE1');
      await tester.enterText(valueField, '0x0032');
      await tester.pump();
      await tester.tap(find.text('Write'));
      await tester.pumpAndSettle();
      expect(requests, [(42, 0xE1, null)]);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(requests, [(42, 0xE1, null), (42, 0xE1, 50)]);
      expect(find.textContaining('Sent value 50 (0x32)'), findsOneWidget);
      final verify = find.text('Read back');
      await tester.ensureVisible(verify);
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(requests.last, (42, 0xE1, null));
      expect(requests.length, 3);
    },
  );

  testWidgets('rejects invalid input and reports a transport failure inline', (
    tester,
  ) async {
    var readCount = 0;
    await showPanel(
      tester,
      read: (_, _) async {
        readCount++;
        throw StateError('Win32 error 31');
      },
      write: (_, _, _) async =>
          fail('invalid input must not reach the transport'),
    );

    await tester.enterText(codeField, '0x100');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<M3EButton>(find.widgetWithText(M3EButton, 'Read'))
          .onPressed,
      isNull,
    );
    await tester.pumpAndSettle();
    expect(readCount, 0);
    expect(
      find.text('Enter a hexadecimal code from 00 to FF.'),
      findsOneWidget,
    );

    await tester.enterText(codeField, '0x10');
    await tester.enterText(valueField, '-1');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<M3EButton>(find.widgetWithText(M3EButton, 'Write'))
          .onPressed,
      isNull,
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Enter a value from 0 to 65535'),
      findsOneWidget,
    );

    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(readCount, 1);
    expect(find.textContaining('Win32 error 31'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
