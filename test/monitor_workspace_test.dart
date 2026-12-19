import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/main.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/edid_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';

void main() {
  Future<void> showWorkspace(WidgetTester tester, double width) async {
    tester.binding.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(Size(width, 720));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          logicalMonitorsProvider.overrideWithValue(const [1, 2]),
          physicalMonitorsProvider.overrideWith((ref, handle) => [handle * 10]),
          logicalMonitorNameProvider.overrideWith(
            (ref, handle) => 'Display $handle',
          ),
          monitorEdidProvider.overrideWith(
            (ref, handle) async => EdidInfo(
              manufacturerName: 'Display $handle',
              productCode: 'Model $handle',
              serialNumber: 'SN$handle',
              manufactured: '2026',
              edidVersion: '1.4',
              inputType: 'Digital',
              preferredTiming: '1920×1080',
              extensionBlocks: 0,
              rawData: '00 FF FF FF',
            ),
          ),
          monitorIoProvider.overrideWithValue((
            capabilities: (handle) async =>
                CapabilitiesInfo.parse('(vcp(10 12 60(11 12))mccs_ver(2.2))'),
            timing: (handle) async =>
                (horizontalHz: 67500, verticalHz: 60, status: 0),
            read: (handle, code) async => VcpReadResult(
              currentValue: code == 0x60 ? 0x11 : 42,
              maximumValue: 100,
              codeType: 1,
            ),
            write: (handle, code, value) async {},
            save: (handle) async {},
          )),
        ],
        child: const MonitorToolboxApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  final displayTwo = find.byKey(const ValueKey('monitor-list-item-2-20'));
  final back = find.byKey(const ValueKey('monitor-back'));
  final code = find.byKey(const ValueKey('advanced-vcp-code'));
  final value = find.byKey(const ValueKey('advanced-vcp-value'));

  testWidgets(
    'keeps device, diagnostics tab and form data across the breakpoint',
    (tester) async {
      await showWorkspace(tester, 840);
      await tester.tap(displayTwo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diagnostics'));
      await tester.pumpAndSettle();
      await tester.enterText(code, '0xE1');
      await tester.enterText(value, '0x32');

      await tester.binding.setSurfaceSize(const Size(839, 720));
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);
      expect(displayTwo, findsNothing);
      expect(find.text('Display 2'), findsOneWidget);
      expect(tester.widget<TextBox>(code).controller!.text, '0xE1');
      expect(tester.widget<TextBox>(value).controller!.text, '0x32');

      await tester.binding.setSurfaceSize(const Size(920, 720));
      await tester.pumpAndSettle();
      expect(displayTwo, findsOneWidget);
      expect(tester.widget<ListTile>(displayTwo).selected, isTrue);
      expect(tester.widget<TextBox>(code).controller!.text, '0xE1');
      expect(tester.widget<TextBox>(value).controller!.text, '0x32');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'opens controls first and returns to the narrow monitor list from device information',
    (tester) async {
      await showWorkspace(tester, 700);
      expect(find.text('Controls'), findsNothing);
      await tester.tap(displayTwo);
      await tester.pumpAndSettle();
      expect(find.text('Brightness'), findsOneWidget);
      expect(find.text('Contrast'), findsOneWidget);
      expect(find.text('Input source'), findsOneWidget);

      await tester.tap(find.text('Device information'));
      await tester.pumpAndSettle();
      expect(find.text('Serial number'), findsOneWidget);
      expect(find.textContaining('Horizontal 67500 Hz'), findsOneWidget);
      expect(code, findsNothing);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(displayTwo, findsOneWidget);
      expect(find.text('Controls'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('keeps labels and controls usable at a 320 logical pixel width', (
    tester,
  ) async {
    await showWorkspace(tester, 320);
    await tester.tap(displayTwo);
    await tester.pumpAndSettle();
    expect(find.text('Brightness'), findsOneWidget);
    expect(find.text('Input source'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Device information'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Horizontal 67500 Hz'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Diagnostics'));
    await tester.pumpAndSettle();
    expect(code, findsOneWidget);
    expect(value, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
