import 'dart:async';

import '../api/capabilities_info.dart';
import '../api/edid_info.dart';
import '../api/vcp_read_result.dart';
import 'display_backend.dart';

class MacPreviewDisplayBackend implements DisplayBackend {
  MacPreviewDisplayBackend()
    : _devices = [
        DisplayDevice(
          id: 'preview-mockview-27',
          name: 'MockView Pro 27',
          logicalHandle: 1,
          physicalHandle: 10,
          connection: DisplayConnectionState.connected,
          backend: BackendKind.macPreview,
        ),
        DisplayDevice(
          id: 'preview-mockview-32',
          name: 'MockView Studio 32',
          logicalHandle: 2,
          physicalHandle: 20,
          connection: DisplayConnectionState.connected,
          backend: BackendKind.macPreview,
        ),
      ];

  final List<DisplayDevice> _devices;
  final Map<String, Map<int, int>> _values = {
    'preview-mockview-27': {
      0x10: 70,
      0x12: 80,
      0x60: 15,
      0x62: 45,
      0x8D: 2,
      0x14: 1,
      0xD6: 1,
    },
    'preview-mockview-32': {
      0x10: 55,
      0x12: 70,
      0x60: 20,
      0x62: 35,
      0x8D: 1,
      0x14: 15,
      0xD6: 1,
    },
  };
  final _events = StreamController<List<DisplayDevice>>.broadcast();

  @override
  BackendKind get kind => BackendKind.macPreview;

  @override
  Future<List<DisplayDevice>> enumerateDevices() async =>
      List.unmodifiable(_devices);

  @override
  Future<CapabilitiesInfo> readCapabilities(
    DisplayDevice device,
  ) async => CapabilitiesInfo.parse(
    '(prot(monitor)type(LCD)model(${device.name})mccs_ver(2.2)cmds(01 02 03 10 12 14 60 62 8D B0 D6 DF)vcp(10 12 14 60 62 8D D6 DF))',
  );

  @override
  Future<EdidInfo> readEdid(DisplayDevice device) async => EdidInfo(
    manufacturerName: 'Mock Display',
    displayName: device.name,
    manufacturerCode: 'MCK',
    productCode: device.logicalHandle == 1 ? '2701' : '3201',
    serialNumber: 'PREVIEW-${device.logicalHandle}',
    manufactured: '2026 / 1',
    edidVersion: '1.4',
    inputType: 'Digital',
    preferredTiming: device.logicalHandle == 1
        ? '2560 × 1440 @ 60 Hz'
        : '3840 × 2160 @ 60 Hz',
    extensionBlocks: 1,
    rawData: '00 FF FF FF FF FF FF 00 4D 43 4B 27 01 00 00 00\nMAC PREVIEW DISPLAY EDID',
  );

  @override
  Future<VcpReadResult> readFeature(DisplayDevice device, int code) async {
    final value = _values[device.id]?[code] ?? 50;
    return VcpReadResult(
      currentValue: value,
      maximumValue: code == 0x60 ? 31 : 100,
      codeType: 0,
    );
  }

  @override
  Future<DisplayOperationResult> writeFeature(
    DisplayDevice device,
    int code,
    int value, {
    int? maximum,
  }) async {
    if (value < 0 || value > (maximum ?? 100)) {
      return const DisplayOperationResult(
        status: DisplayOperationStatus.failed,
        message: 'Value is outside the supported range',
      );
    }
    _values[device.id]?[code] = value;
    return DisplayOperationResult(
      status: DisplayOperationStatus.confirmed,
      message: 'Preview value updated',
      actualValue: value,
    );
  }

  @override
  Future<MonitorTiming> readTiming(DisplayDevice device) async =>
      (horizontalHz: 67, verticalHz: 60, status: 0);

  @override
  Future<DisplayMode> readDisplayMode(DisplayDevice device) async =>
      device.logicalHandle == 1
      ? (width: 2560, height: 1440, hz: 60)
      : (width: 3840, height: 2160, hz: 60);

  @override
  Future<void> identify(DisplayDevice device) async {}

  @override
  Future<void> saveSettings(DisplayDevice device) async {}

  @override
  Stream<List<DisplayDevice>> watchDevices() => _events.stream;

  void publishDeviceChange() => _events.add(List.unmodifiable(_devices));

  Future<void> dispose() => _events.close();
}
