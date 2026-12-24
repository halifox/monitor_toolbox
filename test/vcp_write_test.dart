import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';

import 'package:monitor_toolbox/src/providers/settings_provider.dart';

void main() {
  test('restores the developer mode and preferred policy from disk', () {
    final dir = Directory.systemTemp.createTempSync('monitor-settings-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/settings.json');
    ProviderContainer session() => ProviderContainer.test(
      overrides: [settingsFileProvider.overrideWithValue(file)],
    );

    final initial = session();
    final settings = initial.read(toolboxSettingsProvider.notifier);
    expect(initial.read(controlModeProvider), VcpControlMode.standard);
    settings.update((s) => s.copyWith(developer: true));
    expect(session().read(controlModeProvider), VcpControlMode.probe);
    settings.update(
      (s) => s.copyWith(
        force: true,
        autoReadAfterWrite: false,
        theme: ThemePreference.dark,
        language: 'zh',
        seed: 0xff006b60,
      ),
    );
    final forced = session();
    expect(forced.read(controlModeProvider), VcpControlMode.force);
    final restored = forced.read(toolboxSettingsProvider);
    expect(restored.autoReadAfterWrite, isFalse);
    expect(restored.theme, ThemePreference.dark);
    expect(restored.language, 'zh');
    expect(restored.seed, 0xff006b60);
    forced
        .read(toolboxSettingsProvider.notifier)
        .update((s) => s.copyWith(developer: false));
    final standard = session();
    expect(standard.read(controlModeProvider), VcpControlMode.standard);
    standard
        .read(toolboxSettingsProvider.notifier)
        .update((s) => s.copyWith(developer: true));
    expect(session().read(controlModeProvider), VcpControlMode.force);
  });

  late ProviderContainer container;
  late List<(String, int, int)> calls;
  late Map<int, int> values;

  setUp(() {
    calls = [];
    values = {0x10: 70, 0x12: 80};
    container = ProviderContainer.test(
      overrides: [
        monitorIoProvider.overrideWithValue((
          capabilities: (_) async => CapabilitiesInfo.parse(
            '(vcp(04 05 10 12 60(11 12) 78 DF E0)mccs_ver(2.2))',
          ),
          read: (handle, code) async {
            calls.add(('read', handle, code));
            if (values[code] == 47) throw StateError('lost reply');
            return VcpReadResult(
              currentValue: values[code] ?? 0,
              maximumValue: 100,
              codeType: 1,
            );
          },
          write: (handle, code, value) async {
            calls.add(('write', handle, code));
            if (value == 99) throw StateError('rejected');
            if (code == 0x05) {
              values.addAll({0x10: 50, 0x12: 60});
            } else {
              values[code] = value == 46 ? 45 : value;
            }
          },
          save: (_) async {},
          timing: (_) async => (horizontalHz: 67500, verticalHz: 60, status: 0),
        )),
      ],
    );
  });

  test('probe requires a successful read on this handle and force preserves access rules', () async {
    final settings = container.read(toolboxSettingsProvider.notifier);
    final write = container.read(writeVcpProvider);
    final sharpness = featureValueProvider((handle: 1, code: 0x87));
    await expectLater(container.read(sharpness.future), throwsUnsupportedError);
    settings.update((s) => s.copyWith(developer: true));
    await expectLater(write(1, 0x87, 23), throwsUnsupportedError);
    await container.read(sharpness.future);
    await write(1, 0x87, 23);
    await expectLater(write(2, 0x87, 24), throwsUnsupportedError);
    await expectLater(write(1, 0x60, 15), throwsRangeError);
    await expectLater(write(1, 0x08, 1), throwsUnsupportedError);
    values[0x62] = 47;
    await expectLater(
      container.read(featureValueProvider((handle: 1, code: 0x62)).future),
      throwsStateError,
    );
    await expectLater(write(1, 0x62, 25), throwsUnsupportedError);
    settings.update((s) => s.copyWith(force: true));
    await write(1, 0x62, 25);
    await write(1, 0x60, 15);
    await write(1, 0x08, 1);
    for (final code in [0x78, 0xDF, 0xE0]) {
      await expectLater(write(1, code, 1), throwsUnsupportedError);
    }
    settings.update((s) => s.copyWith(developer: false));
    await expectLater(write(1, 0x87, 23), throwsUnsupportedError);
  });

  test('invalidating the display session cancels pending writes', () async {
    await container.read(monitorCapabilitiesProvider(1).future);
    final pending = container.read(writeVcpProvider)(1, 0x10, 25);
    final explicit = container.read(diagnosticVcpProvider).write(1, 0x10, 30);
    container.read(displaySessionProvider).end();
    await Future.wait([
      expectLater(pending, throwsStateError),
      expectLater(explicit, throwsStateError),
    ]);
    expect(calls, isEmpty);
  });

  test(
    'invalidating the display session cancels queued diagnostic reads',
    () async {
      final read = container.read(diagnosticVcpProvider).read(1, 0x10);
      container.read(displaySessionProvider).end();
      await expectLater(read, throwsStateError);
      expect(calls, isEmpty);
    },
  );

  test(
    'only force allows a write after an advertised scalar read fails',
    () async {
      final settings = container.read(toolboxSettingsProvider.notifier);
      final brightness = featureValueProvider((handle: 1, code: 0x10));
      final write = container.read(writeVcpProvider);
      values[0x10] = 47;
      await expectLater(container.read(brightness.future), throwsStateError);
      await expectLater(write(1, 0x10, 50), throwsUnsupportedError);
      settings.update((s) => s.copyWith(developer: true));
      await expectLater(container.read(brightness.future), throwsStateError);
      await expectLater(write(1, 0x10, 50), throwsUnsupportedError);
      settings.update((s) => s.copyWith(force: true));
      expect((await write(1, 0x10, 50)).outcome, WriteOutcome.confirmed);
    },
  );

  test(
    'write-only reset sends no preflight read and refreshes affected controls',
    () async {
      final brightness = featureValueProvider((handle: 1, code: 0x10));
      expect((await container.read(brightness.future)).currentValue, 70);
      calls.clear();
      await container.read(writeVcpProvider)(1, 0x05, 1);
      expect(calls.first, ('write', 1, 0x05));
      expect(
        calls.skip(1),
        unorderedEquals([('read', 1, 0x10), ('read', 1, 0x12)]),
      );
      expect(container.read(brightness).requireValue.currentValue, 50);
    },
  );

  test('failed writes preserve the confirmed value and successful writes refresh it', () async {
    final brightness = featureValueProvider((handle: 1, code: 0x10));
    await container.read(brightness.future);
    final write = container.read(writeVcpProvider);
    await expectLater(write(1, 0x10, 99), throwsStateError);
    expect(container.read(brightness).requireValue.currentValue, 70);
    expect((await write(1, 0x10, 45)).outcome, WriteOutcome.confirmed);
    expect(container.read(brightness).requireValue.currentValue, 45);
    await expectLater(write(1, 0x10, 101, maximum: 100), throwsRangeError);
  });

  test('separates sent commands, mismatches and lost replies', () async {
    final write = container.read(writeVcpProvider);
    expect((await write(1, 0x04, 1)).outcome, WriteOutcome.sent);
    final result = await write(1, 0x10, 46);
    expect(result.outcome, WriteOutcome.mismatch);
    expect(result.actual, 45);
    expect((await write(1, 0x10, 47)).outcome, WriteOutcome.readFailed);
  });

  test(
    'factory reset refreshes previously read codes only for the chosen monitor',
    () async {
      await container.read(
        featureValueProvider((handle: 1, code: 0x10)).future,
      );
      await container.read(
        featureValueProvider((handle: 2, code: 0x12)).future,
      );
      calls.clear();
      await container.read(writeVcpProvider)(1, 0x04, 1);
      expect(calls, [('write', 1, 0x04), ('read', 1, 0x10)]);
    },
  );

  test(
    'table reads and read-only writes never reach the scalar transport',
    () async {
      await expectLater(
        container.read(featureValueProvider((handle: 1, code: 0x78)).future),
        throwsUnsupportedError,
      );
      await expectLater(
        container.read(writeVcpProvider)(1, 0xDF, 1),
        throwsUnsupportedError,
      );
      await expectLater(
        container.read(writeVcpProvider)(1, 0xE0, 1),
        throwsUnsupportedError,
      );
      expect(calls, isEmpty);
    },
  );
}
