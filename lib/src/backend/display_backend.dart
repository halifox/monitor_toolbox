import '../api/capabilities_info.dart';
import '../api/edid_info.dart';
import '../api/vcp_read_result.dart';

typedef DisplayMode = ({int width, int height, int hz});
typedef MonitorTiming = ({int horizontalHz, int verticalHz, int status});

enum BackendKind { windows }

enum DisplayConnectionState { connected, disconnected, reconnecting }

enum DisplayOperationStatus {
  confirmed,
  sent,
  mismatch,
  readFailed,
  failed,
  unsupported,
  cancelled,
}

class DisplayDevice {
  const DisplayDevice({
    required this.id,
    required this.name,
    required this.logicalHandle,
    required this.physicalHandle,
    required this.connection,
    required this.backend,
    this.alias,
    this.edid,
  });

  final String id;
  final String name;
  final String? alias;
  final int logicalHandle;
  final int physicalHandle;
  final DisplayConnectionState connection;
  final BackendKind backend;
  final EdidInfo? edid;

  String get displayName => alias?.trim().isNotEmpty == true ? alias! : name;

  /// Stable across enumeration sessions when the monitor supplies a serial.
  String? get persistentId {
    final identity = edid;
    if (identity == null) return null;
    final serial = identity.serialNumber.trim().toUpperCase();
    if (serial.isEmpty || serial == '0' || serial == '1') return null;
    return '${identity.productCode}:$serial';
  }

  DisplayDevice withAlias(String? value) => DisplayDevice(
    id: id,
    name: name,
    alias: value,
    logicalHandle: logicalHandle,
    physicalHandle: physicalHandle,
    connection: connection,
    backend: backend,
    edid: edid,
  );
}

class DisplayFeatureState {
  const DisplayFeatureState({
    required this.code,
    required this.value,
    required this.writable,
    this.maximum,
  });

  final int code;
  final VcpReadResult value;
  final bool writable;
  final int? maximum;
}

class DisplayOperationResult {
  const DisplayOperationResult({
    required this.status,
    required this.message,
    this.actualValue,
    this.error,
  });

  final DisplayOperationStatus status;
  final String message;
  final int? actualValue;
  final Object? error;
}

abstract interface class DisplayBackend {
  BackendKind get kind;

  Future<List<DisplayDevice>> enumerateDevices();

  Future<CapabilitiesInfo> readCapabilities(DisplayDevice device);

  Future<EdidInfo?> readEdid(DisplayDevice device);

  Future<VcpReadResult> readFeature(DisplayDevice device, int code);

  Future<DisplayOperationResult> writeFeature(
    DisplayDevice device,
    int code,
    int value, {
    int? maximum,
  });

  Future<MonitorTiming> readTiming(DisplayDevice device);

  Future<DisplayMode?> readDisplayMode(DisplayDevice device);

  Future<void> identify(DisplayDevice device);

  Future<void> saveSettings(DisplayDevice device);

  Stream<List<DisplayDevice>> watchDevices();
}
