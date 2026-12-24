import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:monitor_toolbox/main.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/edid_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/providers/settings_provider.dart';

// flutter test --no-pub --dart-define=WORKSPACE_SCREENSHOTS=true test/workspace_screenshots_test.dart
void main() {
  const capture = bool.fromEnvironment('WORKSPACE_SCREENSHOTS');
  if (!capture) return;

  const monitorNames = ['DELL U2723QE', 'LG 27GP850', 'ASUS VG279QM'];

  setUpAll(() async {
    final windows = Platform.environment['WINDIR'] ?? 'C:/Windows';
    final fonts = {
      for (final family in ['Ahem', 'Segoe UI', 'Microsoft YaHei UI'])
        family: ['$windows/Fonts/msyh.ttc', '$windows/Fonts/msyhbd.ttc'],
    };
    for (final MapEntry(key: family, value: paths) in fonts.entries) {
      final loader = FontLoader(family);
      for (final path in paths) {
        loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
    }
    for (final family in ['FluentIcons', 'SegoeIcons']) {
      final loader = FontLoader('packages/fluent_ui/$family');
      loader.addFont(rootBundle.load('packages/fluent_ui/fonts/$family.ttf'));
      await loader.load();
    }
  });

  for (final (width, height, page) in [
    (320, 720, 'monitor-zh-light'),
    (800, 600, 'monitor-zh-light'),
    (1024, 768, 'monitor-zh-light'),
    (1280, 720, 'monitor-zh-light'),
    (1440, 900, 'monitor-zh-light'),
    (1920, 1080, 'monitor-zh-light'),
    (1440, 900, 'developer-en-dark'),
    (1440, 900, 'settings-en-dark'),
  ]) {
    testWidgets('$page $width × $height', (tester) async {
      final dark = page.endsWith('dark');
      final settings = page.startsWith('settings');
      String? version;
      if (settings) {
        version = File('pubspec.yaml')
            .readAsLinesSync()
            .firstWhere((line) => line.startsWith('version: '))
            .substring('version: '.length)
            .trim()
            .split('+')
            .first;
        const identity = MethodChannel('monitor_toolbox/identity');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(identity, (call) async {
          expect(call.method, 'version');
          return version;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(identity, null));
      }
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
      addTearDown(tester.view.reset);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: ProviderScope(
            overrides: [
              toolboxSettingsProvider.overrideWithBuild(
                (notifier, ref) => ToolboxSettings(
                  developer: dark,
                  language: dark ? 'en' : 'zh',
                  theme: dark ? ThemePreference.dark : ThemePreference.light,
                ),
              ),
              logicalMonitorsProvider.overrideWithValue(const [1, 2, 3]),
              physicalMonitorsProvider.overrideWith(
                (ref, handle) => [handle * 10],
              ),
              logicalMonitorNameProvider.overrideWith(
                (ref, handle) => monitorNames[handle - 1],
              ),
              monitorEdidProvider.overrideWith(
                (ref, handle) async => EdidInfo(
                  displayName: monitorNames[handle - 1],
                  manufacturerName: monitorNames[handle - 1].split(' ').first,
                  productCode: monitorNames[handle - 1].split(' ').last,
                  serialNumber: 'TEST-00$handle',
                  manufactured: '2026',
                  edidVersion: '1.4',
                  inputType: 'Digital',
                  preferredTiming: '3840 × 2160',
                  extensionBlocks: 0,
                  rawData: '',
                ),
              ),
              displayModeProvider.overrideWith(
                (ref, handle) async => (width: 3840, height: 2160, hz: 60),
              ),
              monitorIoProvider.overrideWithValue((
                capabilities: (handle) async => CapabilitiesInfo.parse(
                  '(vcp(10 12 14(05 08 0B) 16 18 1A 60(0F 11 12) 62 87 8D(01 02) AC AE D6(01 04 05))mccs_ver(2.2))',
                ),
                timing: (handle) async =>
                    (horizontalHz: 135000, verticalHz: 60, status: 0),
                read: (handle, code) async => VcpReadResult(
                  currentValue: switch (code) {
                    0x10 => 75,
                    0x14 => 0x05,
                    0x16 || 0x18 || 0x1A => 80,
                    0x60 => 0x11,
                    0x62 => 60,
                    0x87 => 65,
                    0x8D => 0x02,
                    0xD6 => 0x01,
                    _ => 50,
                  },
                  maximumValue: 100,
                  codeType: 1,
                ),
                write: (handle, code, value) async {},
                save: (handle) async {},
              )),
            ],
            child: const MonitorToolboxApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (settings) {
        await tester.tap(find.text('Settings').first);
        await tester.pumpAndSettle();
        expect(find.text('Version $version'), findsOneWidget);
      } else if (find.text(dark ? 'Brightness' : '亮度').evaluate().isEmpty) {
        await tester.tap(find.byKey(const ValueKey('monitor-list-item-1-10')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(
        find.text(settings ? 'Developer mode' : (dark ? 'Brightness' : '亮度')),
        findsWidgets,
      );

      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await render.toImage();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          final directory = await Directory(
            'build/fluent-workspace-screenshots',
          ).create(recursive: true);
          await File('${directory.path}/$page-${width}x$height.png')
              .writeAsBytes(bytes.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
      expect(tester.takeException(), isNull);
    });
  }
}
