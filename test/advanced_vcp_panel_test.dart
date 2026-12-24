import 'package:material_3_expressive/material_3_expressive.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/providers/settings_provider.dart';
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
          monitorIoProvider.overrideWithValue((
            capabilities: (_) async => CapabilitiesInfo.parse('(vcp(10))'),
            timing: (_) async => (horizontalHz: 0, verticalHz: 0, status: 0),
            read: read,
            write: write,
            save: (_) async {},
          )),
        ],
        child: M3EMaterialApp(
          data: M3EThemeData.light(),
          localizationsDelegates: [AppLocalizations.delegate],
          home: const Scaffold(body: AdvancedVcpPanel(42)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(codeField, findsNothing);
    await tester.tap(find.text('Advanced VCP diagnostics'));
    await tester.pumpAndSettle();
  }

  testWidgets('advanced writes follow standard, probe and force policy', (
    tester,
  ) async {
    final requests = <(int, int, int?)>[];
    await showPanel(
      tester,
      read: (handle, code) async {
        requests.add((handle, code, null));
        return const VcpReadResult(
          currentValue: 40,
          maximumValue: 100,
          codeType: 1,
        );
      },
      write: (handle, code, value) async => requests.add((handle, code, value)),
    );
    final container = ProviderScope.containerOf(tester.element(codeField));
    final settings = container.read(toolboxSettingsProvider.notifier);
    settings.update((s) => s.copyWith(autoReadAfterWrite: false));
    final read = find.widgetWithText(M3EButton, 'Read');
    final write = find.widgetWithText(M3EButton, 'Write');
    bool enabled(Finder finder) =>
        tester.widget<M3EButton>(finder).onPressed != null;
    Future<void> submit() async {
      await tester.ensureVisible(write);
      await tester.tap(write);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
    }

    await tester.enterText(codeField, '87');
    await tester.enterText(valueField, '45');
    await tester.pumpAndSettle();
    expect(enabled(read), isFalse);
    expect(enabled(write), isFalse);
    settings.update((s) => s.copyWith(developer: true));
    await tester.pumpAndSettle();
    expect(enabled(read), isTrue);
    expect(enabled(write), isFalse);
    expect(requests, isEmpty);
    await tester.tap(read);
    await tester.pumpAndSettle();
    expect(requests, [(42, 0x87, null)]);
    expect(enabled(write), isTrue);
    await submit();
    expect(requests.last, (42, 0x87, 45));

    await tester.enterText(codeField, '62');
    await tester.pumpAndSettle();
    expect(enabled(write), isFalse);
    settings.update((s) => s.copyWith(force: true));
    await tester.pumpAndSettle();
    expect(enabled(write), isTrue);
    await submit();
    expect(requests, [(42, 0x87, null), (42, 0x87, 45), (42, 0x62, 45)]);
  });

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

      ProviderScope.containerOf(tester.element(codeField))
          .read(toolboxSettingsProvider.notifier)
          .update((s) => s.copyWith(autoReadAfterWrite: false));
      await tester.enterText(codeField, '10');
      await tester.pump();
      await tester.tap(find.text('Read'));
      await tester.pump();
      expect(requests, [(42, 0x10, null)]);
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

      await tester.enterText(codeField, '0X10');
      await tester.enterText(valueField, '0x0032');
      await tester.pump();
      await tester.tap(find.text('Write'));
      await tester.pumpAndSettle();
      expect(requests, [(42, 0x10, null)]);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(requests, [(42, 0x10, null), (42, 0x10, 50)]);
      expect(find.textContaining('Sent value 50 (0x32)'), findsOneWidget);
      final verify = find.text('Read back');
      await tester.ensureVisible(verify);
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(requests.last, (42, 0x10, null));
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
