import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/edid_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/backend/callback_backend.dart';
import 'package:monitor_toolbox/src/backend/display_backend.dart';
import 'package:monitor_toolbox/src/domain/display_profile.dart';
import 'package:monitor_toolbox/src/providers/scene_triggers.dart';

DisplayDevice _device(int handle, String serial) => DisplayDevice(
  id: '$handle',
  name: 'Model',
  logicalHandle: handle,
  physicalHandle: handle,
  connection: DisplayConnectionState.connected,
  backend: BackendKind.windows,
  edid: EdidInfo(
    manufacturerName: 'ABC',
    productCode: 'ABC1',
    serialNumber: serial,
    manufactured: '',
    edidVersion: '',
    inputType: '',
    preferredTiming: '',
    extensionBlocks: 0,
    rawData: '',
  ),
);

void main() {
  test('daily scene runs once per day and reconnect only targets the returning display', () async {
    final first = _device(10, '101');
    final second = _device(20, '102');
    var devices = [first, second];
    final writes = <(int, int, int, int?)>[];
    final backend = CallbackDisplayBackend(
      kind: BackendKind.windows,
      enumerator: () async => devices,
      capabilitiesReader: (_) async => fail('Unexpected capabilities request'),
      edidReader: (_) async => fail('Unexpected EDID request'),
      featureReader: (_, _) async =>
          const VcpReadResult(currentValue: 50, maximumValue: 100, codeType: 1),
      featureWriter: (device, code, value, maximum) async {
        writes.add((device.physicalHandle, code, value, maximum));
        return const DisplayOperationResult(
          status: DisplayOperationStatus.confirmed,
          message: 'Confirmed',
        );
      },
      timingReader: (_) async => fail('Unexpected timing request'),
      modeReader: (_) async => null,
      identifyAction: (_) async {},
      saveAction: (_) async {},
      deviceEvents: const Stream.empty(),
    );
    const scene = DisplayProfile(
      id: 'night',
      name: 'Night',
      version: 2,
      mode: 'scene',
      features: {},
      dailyMinute: 60,
      onReconnect: true,
      deviceFeatures: {
        'ABC1:101': {0x10: 35, 0x60: 2},
        'ABC1:102': {0x62: 20},
      },
    );
    final trigger = SceneTriggers();
    final reports = <List<String>>[];
    Future<void> tick(int day, int minute, [int second = 0]) => trigger.check(
      backend: backend,
      profiles: [scene],
      now: DateTime(2026, 1, day, 1, minute, second),
      isCurrent: () => true,
      report: reports.add,
    );
    await tick(1, 0);
    await tick(1, 0, 5);
    expect(writes, [(10, 0x10, 35, 100), (20, 0x62, 20, 100)]);
    devices = [first];
    await tick(1, 1);
    devices = [first, _device(21, '102'), _device(22, '102')];
    await tick(1, 1, 5);
    expect(writes, hasLength(2));
    devices = [first, _device(23, '102')];
    await tick(1, 1, 10);
    expect(writes.last, (23, 0x62, 20, 100));
    expect(writes, hasLength(3));
    await tick(2, 0);
    expect(writes.skip(3), [(10, 0x10, 35, 100), (23, 0x62, 20, 100)]);
    expect(reports, hasLength(3));
  });
}
