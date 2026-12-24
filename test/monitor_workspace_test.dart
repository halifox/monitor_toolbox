import 'dart:async';

import 'package:flutter/services.dart';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/main.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/edid_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/providers/settings_provider.dart';

void main() {
  Future<void> showWorkspace(
    WidgetTester tester,
    double width, {
    bool complete = false,
    bool limited = false,
    Future<CapabilitiesInfo> Function(int)? capabilities,
    void Function(int)? onRead,
    void Function(int, int, int)? onWrite,
  }) async {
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
            capabilities:
                capabilities ??
                (handle) async => limited
                    ? throw StateError('no capabilities')
                    : CapabilitiesInfo.parse(
                        complete
                            ? '(vcp(${List.generate(256, hex).join(" ")})mccs_ver(2.2))'
                            : '(vcp(10 12 60(11 12))mccs_ver(2.2))',
                      ),
            timing: (handle) async =>
                (horizontalHz: 67500, verticalHz: 60, status: 0),
            read: (handle, code) async {
              onRead?.call(code);
              return VcpReadResult(
                currentValue: code == 0x60 ? 0x11 : 42,
                maximumValue: 100,
                codeType: 1,
              );
            },
            write: (handle, code, value) async {
              onWrite?.call(handle, code, value);
            },
            save: (handle) async {},
          )),
        ],
        child: const MonitorToolboxApp(),
      ),
    );
    if (capabilities == null) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  final displayTwo = find.byKey(const ValueKey('monitor-list-item-2-20'));
  final back = find.byKey(const ValueKey('monitor-back'));
  final code = find.byKey(const ValueKey('advanced-vcp-code'));
  final value = find.byKey(const ValueKey('advanced-vcp-value'));

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('keeps group headers visible while capabilities load', (
    tester,
  ) async {
    final initial = Completer<CapabilitiesInfo>();
    final refresh = Completer<CapabilitiesInfo>();
    final reads = <int>[];
    await showWorkspace(
      tester,
      1280,
      capabilities: (_) =>
          initial.isCompleted ? refresh.future : initial.future,
      onRead: reads.add,
    );
    expect(find.text('Power'), findsOneWidget);
    expect(find.byType(ProgressBar), findsWidgets);
    expect(reads, isEmpty);
    initial.complete(CapabilitiesInfo.parse('(vcp(10 D6))'));
    await tester.pumpAndSettle();
    expect(find.text('Picture'), findsNothing);
    expect(find.text('Brightness'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await tester.pump();
    expect(find.text('Power'), findsOneWidget);
    expect(find.text('Picture'), findsNothing);
    expect(find.byType(Slider), findsNothing);
    refresh.complete(CapabilitiesInfo.parse('(vcp(10))'));
    await tester.pumpAndSettle();
    expect(find.text('Power'), findsNothing);
    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('one page per display with global probe and force preferences', (
    tester,
  ) async {
    await showWorkspace(tester, 1280);
    expect(find.text('Brightness'), findsOneWidget);
    expect(find.text('Picture'), findsNothing);
    await tapVisible(tester, find.text('Settings'));
    await tapVisible(tester, find.text('Developer mode'));
    expect(find.text('Probe mode'), findsOneWidget);
    await tapVisible(tester, find.text('Force mode'));
    await tapVisible(tester, displayTwo);
    expect(find.text('Probe all'), findsOneWidget);
    await tapVisible(tester, find.text('Probe all'));
    expect(find.text('Probe all'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(320, 720));
    await tester.pumpAndSettle();
    expect(find.text('Brightness'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tapVisible(tester, back);
    await tapVisible(tester, find.text('Settings'));
    await tapVisible(tester, find.text('Developer mode'));
    await tapVisible(tester, find.byKey(const ValueKey('settings-back')));
    await tapVisible(tester, displayTwo);
    expect(find.text('Probe all'), findsNothing);
  });

  testWidgets('keeps failed probe controls read-only and lets force write', (
    tester,
  ) async {
    final writes = <(int, int, int)>[];
    await showWorkspace(
      tester,
      1280,
      onRead: (code) {
        if (code == 0x87) throw StateError('no sharpness reply');
      },
      onWrite: (h, c, v) => writes.add((h, c, v)),
    );
    final container = ProviderScope.containerOf(tester.element(displayTwo));
    final settings = container.read(toolboxSettingsProvider.notifier);
    Finder sharpness(VcpControlMode mode) =>
        find.byKey(ValueKey((20, 0x87, mode)));
    Finder inRow(VcpControlMode mode, Finder child) =>
        find.descendant(of: sharpness(mode), matching: child);

    await tapVisible(tester, displayTwo);
    expect(find.text('Sharpness'), findsNothing);
    settings.update((s) => s.copyWith(developer: true));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Picture').first);
    final probe = VcpControlMode.probe;
    expect(inRow(probe, find.textContaining('Read failed')), findsWidgets);
    expect(inRow(probe, find.byType(TextBox)), findsNothing);
    expect(inRow(probe, find.byType(Slider)), findsNothing);
    expect(writes, isEmpty);

    settings.update((s) => s.copyWith(force: true));
    await tester.pumpAndSettle();
    final force = VcpControlMode.force;
    final input = inRow(force, find.byType(TextBox));
    expect(inRow(force, find.textContaining('Force write')), findsWidgets);
    await tester.ensureVisible(input);
    await tester.enterText(input, '27');
    await tapVisible(tester, inRow(force, find.text('Write')));
    expect(writes, [(20, 0x87, 27)]);
  });

  testWidgets('follows system brightness with Fluent UI', (tester) async {
    final platform = tester.binding.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    platform.platformBrightnessTestValue = Brightness.light;
    await showWorkspace(tester, 840);
    for (final brightness in Brightness.values) {
      platform.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();
      final theme = FluentTheme.of(tester.element(displayTwo));
      expect(theme.brightness, brightness);
      expect(find.byType(NavigationView), findsOneWidget);
      expect(find.byType(Slider), findsWidgets);
      expect(find.text('Brightness'), findsOneWidget);
    }
  });

  testWidgets('changes theme and language in narrow settings', (tester) async {
    await showWorkspace(tester, 320);
    await tapVisible(tester, find.text('Settings').last);
    final dark = find.text('Dark').first;
    await tapVisible(tester, dark);
    expect(FluentTheme.of(tester.element(dark)).brightness, Brightness.dark);
    await tapVisible(tester, find.text('简体中文').first);
    expect(find.text('设置'), findsOneWidget);
    final light = find.text('浅色').first;
    await tapVisible(tester, light);
    expect(FluentTheme.of(tester.element(light)).brightness, Brightness.light);
    await tapVisible(tester, find.text('English').first);
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'keeps device, diagnostics section and form data across the breakpoint',
    (tester) async {
      await showWorkspace(tester, 840);
      await tester.tap(displayTwo);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Diagnostics'));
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
      final pane = tester
          .widget<NavigationView>(find.byType(NavigationView))
          .pane!;
      expect(
        pane.selectedItem.title?.key,
        const ValueKey('monitor-list-item-2-20'),
      );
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

      await tapVisible(tester, find.text('Device information'));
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

    await tapVisible(tester, find.text('Device information'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Horizontal 67500 Hz'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tapVisible(tester, find.text('Diagnostics'));
    await tester.pumpAndSettle();
    expect(code, findsOneWidget);
    expect(value, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('isolates drafts by display and forgets them on rescan', (
    tester,
  ) async {
    await showWorkspace(tester, 1280);
    Future<void> tap(Finder item) async {
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Diagnostics'));
    await tester.enterText(code, 'FF');
    await tester.enterText(value, '881');
    await tap(displayTwo);
    await tap(find.text('Diagnostics'));
    expect(tester.widget<TextBox>(value).controller!.text, isEmpty);
    await tap(find.byKey(const ValueKey('monitor-list-item-1-10')));
    expect(value, findsOneWidget);
    expect(tester.widget<TextBox>(value).controller!.text, '881');
    await tap(find.text('Rescan displays'));
    await tap(find.text('Diagnostics'));
    expect(tester.widget<TextBox>(value).controller!.text, isEmpty);
  });

  testWidgets('navigates every task with a full scalar feature set', (
    tester,
  ) async {
    await showWorkspace(tester, 1280, complete: true);
    for (final name in [
      'Six-axis saturation and hue',
      'Position and size',
      'Shape and corners',
      'Save settings',
      'Maintenance',
      'Device information',
      'Protocol data',
      'Diagnostics',
      'DPVL link',
    ]) {
      await tapVisible(tester, find.text(name).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      await tester.binding.setSurfaceSize(const Size(320, 720));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('opens a protocol code without carrying a pending write', (
    tester,
  ) async {
    await showWorkspace(tester, 1280);
    await tapVisible(tester, find.text('Diagnostics'));
    await tester.pumpAndSettle();
    await tester.enterText(value, '99');
    await tapVisible(tester, find.text('Device information'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Protocol data'));
    await tester.pumpAndSettle();
    final inspect = find.text('Inspect →').first;
    await tester.ensureVisible(inspect);
    await tester.tap(inspect);
    await tester.pumpAndSettle();
    expect(tester.widget<TextBox>(code).controller!.text, '0x10');
    expect(tester.widget<TextBox>(value).controller!.text, isEmpty);
  });

  testWidgets('uses keyboard shortcuts and the device menu to reach tasks', (
    tester,
  ) async {
    await showWorkspace(tester, 1280);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(code, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('display-actions')));
    await tester.pumpAndSettle();
    expect(find.text('Screen tests'), findsOneWidget);
    expect(find.text('Profiles'), findsOneWidget);
    await tester.tapAt(const Offset(20, 200));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets(
    'factory reset requires confirmation and sends just the chosen command',
    (tester) async {
      final writes = <(int, int, int)>[];
      await showWorkspace(
        tester,
        1280,
        complete: true,
        onWrite: (h, c, v) => writes.add((h, c, v)),
      );
      Future<void> tap(String label) async {
        final item = find.text(label).first;
        await tester.ensureVisible(item);
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tap('Restore factory defaults');
      await tap('Restore…');
      expect(find.textContaining('Display 1 · #1'), findsOneWidget);
      await tap('Cancel');
      expect(writes, isEmpty);
      await tap('Restore…');
      await tap('Confirm');
      expect(writes, [(10, 4, 1)]);
    },
  );

  testWidgets('submits the latest slider position once on release', (
    tester,
  ) async {
    final writes = <(int, int, int)>[];
    await showWorkspace(
      tester,
      1280,
      onWrite: (h, c, v) => writes.add((h, c, v)),
    );
    final slider = find.byType(Slider).first;
    final bounds = tester.getRect(slider);
    await tester.tapAt(bounds.centerRight - Offset(bounds.width * .15, 0));
    await tester.pumpAndSettle();
    expect(writes.single.$3, greaterThan(70));
    writes.clear();
    final gesture = await tester.startGesture(bounds.center);
    await gesture.moveBy(Offset(bounds.width * .25, 0));
    await tester.pump();
    expect(writes, isEmpty);
    await gesture.moveBy(Offset(-bounds.width * .50, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(writes.single.$1, 10);
    expect(writes.single.$2, 0x10);
    expect(writes.single.$3, lessThan(35));
    writes.clear();
    final cancelled = await tester.startGesture(bounds.center);
    await cancelled.moveBy(Offset(bounds.width * .25, 0));
    await tester.pump();
    await cancelled.cancel();
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    expect(tester.widget<Slider>(slider).value, 42);
  });

  testWidgets(
    'coalesces slider steps and cancels a keyboard draft with Escape',
    (tester) async {
      final writes = <(int, int, int)>[];
      await showWorkspace(
        tester,
        1280,
        onWrite: (h, c, v) => writes.add((h, c, v)),
      );
      final slider = find.byKey(const ValueKey('slider-10-16'));
      tester.widget<Focus>(slider).focusNode!.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 400));
      expect(writes, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 150));
      expect(writes, isEmpty);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(writes, [(10, 0x10, 44)]);
      expect(find.textContaining('Device returned 42'), findsWidgets);
    },
  );

  testWidgets(
    'limits probes after capability failure and retries one failed feature',
    (tester) async {
      final reads = <int>[];
      await showWorkspace(
        tester,
        320,
        limited: true,
        onRead: (code) {
          if (code == 0x12 && !reads.contains(code)) {
            reads.add(code);
            throw StateError('read failed');
          }
          reads.add(code);
        },
      );
      await tester.tap(displayTwo);
      await tester.pumpAndSettle();
      expect(find.textContaining('Limited controls'), findsOneWidget);
      expect(find.text('Read failed'), findsOneWidget);
      expect(reads.toSet(), {0x10, 0x12, 0x60, 0x62, 0xD6});
      final retry = find.text('Retry').last;
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('Read failed'), findsNothing);
      expect(reads.length, 6);
      expect(reads.last, 0x12);
    },
  );

  testWidgets(
    'identifies the logical display and switches only the selected physical input',
    (tester) async {
      const channel = MethodChannel('monitor_toolbox/identity');
      final messenger = tester.binding.defaultBinaryMessenger;
      final identities = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        identities.add(call);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final writes = <(int, int, int)>[];
      final reads = <int>[];
      await showWorkspace(
        tester,
        1280,
        onRead: reads.add,
        onWrite: (h, c, v) => writes.add((h, c, v)),
      );
      await tester.tap(displayTwo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Identify'));
      await tester.pumpAndSettle();
      expect(identities.single.method, 'identify');
      expect(identities.single.arguments, [2, '#2  Display 2']);
      reads.clear();
      await tester.tap(find.byType(ComboBox<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('HDMI-2').last);
      await tester.pumpAndSettle();
      expect(writes, isEmpty);
      await tester.tap(find.text('Apply…'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Display 2 · #2'), findsOneWidget);
      expect(writes, isEmpty);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(writes, [(20, 0x60, 0x12)]);
      expect(reads, isEmpty);
      expect(find.text('Last read · HDMI-1'), findsOneWidget);
      expect(find.textContaining('Sent, unverified'), findsWidgets);
    },
  );

  testWidgets(
    'distinguishes Windows current mode from the monitor timing report',
    (tester) async {
      const channel = MethodChannel('monitor_toolbox/display_mode');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'current');
        expect(call.arguments, 1);
        return [3840, 2160, 160];
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await showWorkspace(tester, 1280);
      expect(find.textContaining('3840 × 2160 · 160 Hz'), findsOneWidget);
      expect(find.textContaining('Horizontal 67500 Hz'), findsNothing);
      await tapVisible(tester, find.text('Device information'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3840 × 2160 · 160 Hz'), findsNWidgets(2));
      expect(find.textContaining('Horizontal 67500 Hz'), findsOneWidget);
    },
  );
}
