import '../api/capabilities_info.dart';
import '../api/edid_info.dart';
import '../api/vcp_read_result.dart';
import 'display_backend.dart';

typedef DeviceEnumerator = Future<List<DisplayDevice>> Function();
typedef CapabilitiesReader = Future<CapabilitiesInfo> Function(
  DisplayDevice device,
);
typedef EdidReader = Future<EdidInfo?> Function(DisplayDevice device);
typedef FeatureReader = Future<VcpReadResult> Function(
  DisplayDevice device,
  int code,
);
typedef FeatureWriter = Future<DisplayOperationResult> Function(
  DisplayDevice device,
  int code,
  int value,
  int? maximum,
);

/// Adapter used by the Windows implementation to expose native operations
/// without allowing UI code to reference FFI or MethodChannel directly.
class CallbackDisplayBackend implements DisplayBackend {
  const CallbackDisplayBackend({
    required this.kind,
    required this.enumerator,
    required this.capabilitiesReader,
    required this.edidReader,
    required this.featureReader,
    required this.featureWriter,
    required this.timingReader,
    required this.modeReader,
    required this.identifyAction,
    required this.saveAction,
    required this.deviceEvents,
  });

  @override
  final BackendKind kind;
  final DeviceEnumerator enumerator;
  final CapabilitiesReader capabilitiesReader;
  final EdidReader edidReader;
  final FeatureReader featureReader;
  final FeatureWriter featureWriter;
  final Future<MonitorTiming> Function(DisplayDevice) timingReader;
  final Future<DisplayMode?> Function(DisplayDevice) modeReader;
  final Future<void> Function(DisplayDevice) identifyAction;
  final Future<void> Function(DisplayDevice) saveAction;
  final Stream<List<DisplayDevice>> deviceEvents;

  @override
  Future<List<DisplayDevice>> enumerateDevices() => enumerator();

  @override
  Future<CapabilitiesInfo> readCapabilities(DisplayDevice device) =>
      capabilitiesReader(device);

  @override
  Future<EdidInfo?> readEdid(DisplayDevice device) => edidReader(device);

  @override
  Future<VcpReadResult> readFeature(DisplayDevice device, int code) =>
      featureReader(device, code);

  @override
  Future<DisplayOperationResult> writeFeature(
    DisplayDevice device,
    int code,
    int value, {
    int? maximum,
  }) => featureWriter(device, code, value, maximum);

  @override
  Future<MonitorTiming> readTiming(DisplayDevice device) =>
      timingReader(device);

  @override
  Future<DisplayMode?> readDisplayMode(DisplayDevice device) =>
      modeReader(device);

  @override
  Future<void> identify(DisplayDevice device) => identifyAction(device);

  @override
  Future<void> saveSettings(DisplayDevice device) => saveAction(device);

  @override
  Stream<List<DisplayDevice>> watchDevices() => deviceEvents;
}
