import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:ffi/ffi.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/capabilities_info.dart';
import 'providers/settings_provider.dart';
import 'api/ddc_bindings.dart';
import 'api/ddc_ci_table_reader.dart';
import 'api/edid_info.dart';
import 'api/monitor_request_queue.dart';
import 'api/monitor_edid.dart';
import 'api/vcp_feature.dart';
import 'api/windows_ddc_mutex.dart';
import 'backend/display_backend.dart' as backend;

// Isolates have their own debugPrint callback. Keep release CLI stdout JSON-only.
void _logMonitor(String message) {
  if (kDebugMode) debugPrint(message);
}

final logicalMonitorsProvider = Provider<List<int>>(logicalMonitors);

/// Unified backend entry point for new screens and domain services.
/// Existing legacy providers remain available while migration is in progress.
final displayBackendProvider = Provider<backend.DisplayBackend>(
  _WindowsDisplayBackend.new,
);

final lastBackendWriteProvider =
    Provider.family<ValueNotifier<backend.DisplayOperationResult?>, int>((
      ref,
      _,
    ) {
      final feedback = ValueNotifier<backend.DisplayOperationResult?>(null);
      ref.onDispose(feedback.dispose);
      return feedback;
    });

class _WindowsDisplayBackend implements backend.DisplayBackend {
  const _WindowsDisplayBackend(this.ref);
  final Ref ref;

  @override
  backend.BackendKind get kind => backend.BackendKind.windows;

  @override
  Future<List<backend.DisplayDevice>> enumerateDevices() async {
    final devices = <backend.DisplayDevice>[];
    final active = ref.read(displaySessionProvider).capture();
    for (final logical in ref.read(logicalMonitorsProvider)) {
      final handles = ref.read(physicalMonitorsProvider(logical));
      if (handles.isEmpty) continue;
      final edid = await ref.read(monitorEdidProvider(logical).future);
      if (!ref.mounted || !active()) throw StateError('Display session ended');
      for (final physical in handles) {
        devices.add(
          backend.DisplayDevice(
            id: '${edid?.manufacturerCode ?? 'unknown'}-${edid?.productCode ?? logical}-$physical',
            name:
                edid?.displayName ??
                ref.read(logicalMonitorNameProvider(logical)),
            logicalHandle: logical,
            physicalHandle: physical,
            connection: backend.DisplayConnectionState.connected,
            backend: backend.BackendKind.windows,
            edid: handles.length == 1 ? edid : null,
          ),
        );
      }
    }
    return devices;
  }

  @override
  Future<CapabilitiesInfo> readCapabilities(backend.DisplayDevice device) =>
      ref.read(monitorCapabilitiesProvider(device.physicalHandle).future);

  @override
  Future<EdidInfo?> readEdid(backend.DisplayDevice device) =>
      ref.read(monitorEdidProvider(device.logicalHandle).future);

  @override
  Future<VcpReadResult> readFeature(backend.DisplayDevice device, int code) =>
      ref.read(
        featureValueProvider((handle: device.physicalHandle, code: code))
            .future,
      );

  @override
  Future<backend.DisplayOperationResult> writeFeature(
    backend.DisplayDevice device,
    int code,
    int value, {
    int? maximum,
  }) async {
    final active = ref.read(displaySessionProvider).capture();
    backend.DisplayOperationResult finish(
      backend.DisplayOperationResult result,
    ) {
      if (active() && ref.mounted) {
        ref.read(lastBackendWriteProvider(device.physicalHandle)).value =
            result;
      }
      return result;
    }

    try {
      final result = await ref.read(writeVcpProvider)(
        device.physicalHandle,
        code,
        value,
        maximum: maximum,
      );
      return finish(
        backend.DisplayOperationResult(
          status: switch (result.outcome) {
            WriteOutcome.confirmed => backend.DisplayOperationStatus.confirmed,
            WriteOutcome.sent => backend.DisplayOperationStatus.sent,
            WriteOutcome.mismatch => backend.DisplayOperationStatus.mismatch,
            WriteOutcome.readFailed =>
              backend.DisplayOperationStatus.readFailed,
          },
          message: switch (result.outcome) {
            WriteOutcome.confirmed => 'Value confirmed',
            WriteOutcome.sent => 'Sent, unverified',
            WriteOutcome.mismatch => 'Sent, readback differs',
            WriteOutcome.readFailed => 'Sent, readback failed',
          },
          actualValue: result.actual,
          error: result.error,
        ),
      );
    } catch (error) {
      return finish(
        backend.DisplayOperationResult(
          status: !active()
              ? backend.DisplayOperationStatus.cancelled
              : error is UnsupportedError
              ? backend.DisplayOperationStatus.unsupported
              : backend.DisplayOperationStatus.failed,
          message: 'Windows write failed',
          error: error,
        ),
      );
    }
  }

  @override
  Future<backend.MonitorTiming> readTiming(backend.DisplayDevice device) =>
      ref.read(monitorTimingProvider(device.physicalHandle).future);

  @override
  Future<backend.DisplayMode?> readDisplayMode(
    backend.DisplayDevice device,
  ) async {
    const channel = MethodChannel('monitor_toolbox/display_mode');
    final values = await channel.invokeListMethod<int>(
      'current',
      device.logicalHandle,
    );
    if (values == null || values.length != 3) return null;
    return (width: values[0], height: values[1], hz: values[2]);
  }

  @override
  Future<void> identify(backend.DisplayDevice device) async {
    await const MethodChannel('monitor_toolbox/identity').invokeMethod<void>(
      'identify',
      [device.logicalHandle, device.displayName],
    );
  }

  @override
  Future<void> saveSettings(backend.DisplayDevice device) =>
      ref.refresh(saveMonitorSettingsProvider(device.physicalHandle).future);

  @override
  Stream<List<backend.DisplayDevice>> watchDevices() => const Stream.empty();
}

final physicalMonitorsProvider = Provider.family<List<int>, int>(
  physicalMonitors,
);

final logicalMonitorNameProvider = Provider.family<String, int>(
  logicalMonitorName,
);

/// Native operations are replaceable so provider behavior can be tested without a display.
final monitorIoProvider = Provider(
  (_) => (
    capabilities: _readCapabilities,
    timing: _readTiming,
    read: _readVcp,
    write: _writeVcp,
    save: _saveSettings,
  ),
);

// A rescan can reuse a handle before Riverpod rebuilds a cached provider.
// Capture the generation at submission, then check again inside the queue.
class DisplaySession {
  int _generation = 0;
  bool _changing = false;
  void end() => _generation++;
  void beginTopologyChange() {
    end();
    _changing = true;
  }

  void finishTopologyChange() => _changing = false;

  bool Function() capture() {
    final current = _generation;
    final available = !_changing;
    return () => available && !_changing && current == _generation;
  }
}

final displaySessionProvider = Provider((_) => DisplaySession());
final _monitorRequestQueuesProvider = Provider((_) => MonitorRequestQueues());

Future<T> _runMonitorRequest<T>(
  Ref ref,
  int handle,
  Future<T> Function() request,
) {
  final active = ref.read(displaySessionProvider).capture();
  return ref.read(_monitorRequestQueuesProvider).run(handle, () {
    if (!ref.mounted || !active()) throw StateError('Display session ended');
    return request();
  });
}

/// A vendor backend can supply a raw transport for a verified physical handle.
final ddcCiTransportProvider = Provider.family<DdcCiTransport?, int>(
  (_, _) => null,
);

final tableVcpProvider = FutureProvider.autoDispose
    .family<Uint8List, ({int handle, int code})>((ref, feature) {
      final transport = ref.watch(ddcCiTransportProvider(feature.handle));
      if (transport == null) {
        throw UnsupportedError('This display has no raw DDC/CI transport');
      }
      return _runMonitorRequest(
        ref,
        feature.handle,
        () => DdcCiTableReader(transport).read(feature.code),
      );
    }, retry: (_, _) => null);

final monitorCapabilitiesProvider =
    FutureProvider.family<CapabilitiesInfo, int>((ref, handle) {
      final io = ref.watch(monitorIoProvider);
      return _runMonitorRequest(ref, handle, () => io.capabilities(handle));
    }, retry: (_, _) => null);

typedef DisplayMode = ({int width, int height, int hz});

final displayModeProvider = FutureProvider.autoDispose
    .family<DisplayMode?, int>((ref, logical) async {
      const channel = MethodChannel('monitor_toolbox/display_mode');
      final values = await channel.invokeListMethod<int>('current', logical);
      if (values == null ||
          values.length != 3 ||
          values[0] <= 0 ||
          values[1] <= 0) {
        return null;
      }
      return (width: values[0], height: values[1], hz: values[2]);
    }, retry: (_, _) => null);

typedef MonitorTiming = ({int horizontalHz, int verticalHz, int status});

final monitorTimingProvider = FutureProvider.autoDispose
    .family<MonitorTiming, int>((ref, handle) {
      final io = ref.watch(monitorIoProvider);
      return _runMonitorRequest(ref, handle, () => io.timing(handle));
    }, retry: (_, _) => null);

Future<T> _runWindowsDdc<T>(T Function() transaction) =>
    Isolate.run(() => withWindowsDdcMutex(transaction));

Future<MonitorTiming> _readTiming(int handle) => _runWindowsDdc(
  () => using((arena) {
    final report = arena<McTimingReport>();
    if (getTimingReport(handle, report) == 0) {
      final error = getLastError();
      throw StateError('Failed to read monitor timing, Win32 error $error.');
    }
    return (
      horizontalHz: report.ref.horizontalFrequencyInHertz,
      verticalHz: report.ref.verticalFrequencyInHertz,
      status: report.ref.timingStatusByte,
    );
  }),
);

Future<CapabilitiesInfo?> _optionalCapabilities(
  Future<CapabilitiesInfo> pending,
) => pending.then<CapabilitiesInfo?>(
  (value) => value,
  onError: (Object _) => null,
);

final featureValueProvider =
    FutureProvider.family<VcpReadResult, ({int handle, int code})>((
      ref,
      feature,
    ) async {
      final io = ref.watch(monitorIoProvider);
      final queues = ref.watch(_monitorRequestQueuesProvider);
      final active = ref.read(displaySessionProvider).capture();
      final mode = ref.read(controlModeProvider);
      ref.watch(
        controlModeProvider.select((m) => m == VcpControlMode.standard),
      );
      final capabilities = await _optionalCapabilities(
        ref.watch(monitorCapabilitiesProvider(feature.handle).future),
      );
      final access = vcpAccess(
        feature.code,
        version: capabilities?.mccsVersion,
      );
      if (access != VcpAccess.readOnly && access != VcpAccess.readWrite) {
        throw UnsupportedError('VCP ${hex(feature.code)} has no scalar read');
      }
      if (!canReadScalarVcp(feature.code, access, capabilities, mode)) {
        throw UnsupportedError('VCP ${hex(feature.code)} was not advertised');
      }
      if (!ref.mounted) throw StateError('VCP read was disposed');
      return queues.run(feature.handle, () {
        if (!ref.mounted || !active()) throw StateError('VCP read cancelled');
        return io.read(feature.handle, feature.code);
      });
    }, retry: (_, _) => null);

bool canProbeVcp(int code, CapabilitiesInfo? capabilities) {
  if (capabilities != null) return capabilities.vcpCodes.contains(code);
  return const {0x10, 0x12, 0x60, 0x62, 0xD6, 0xDF}.contains(code);
}

bool canReadScalarVcp(
  int code,
  VcpAccess access,
  CapabilitiesInfo? capabilities,
  VcpControlMode mode,
) =>
    (access == VcpAccess.readOnly || access == VcpAccess.readWrite) &&
    (mode != VcpControlMode.standard || canProbeVcp(code, capabilities));

bool canWriteScalarVcp(
  int code,
  VcpAccess access,
  CapabilitiesInfo? capabilities,
  VcpControlMode mode, {
  required bool readSucceeded,
  bool readFailed = false,
}) {
  final declared = capabilities?.vcpCodes.contains(code) ?? false;
  return switch (access) {
    VcpAccess.writeOnly => declared || mode == VcpControlMode.force,
    VcpAccess.readWrite => switch (mode) {
      VcpControlMode.standard => canProbeVcp(code, capabilities) && !readFailed,
      VcpControlMode.probe => readSucceeded || (declared && !readFailed),
      VcpControlMode.force => true,
    },
    _ => false,
  };
}

bool isScalarVcpValueAllowed(
  int value,
  Set<int>? advertisedValues,
  VcpControlMode mode, {
  int? maximum,
}) =>
    value >= 0 &&
    value <= 0xFFFF &&
    (maximum == null || value <= maximum) &&
    (mode == VcpControlMode.force ||
        advertisedValues == null ||
        advertisedValues.isEmpty ||
        advertisedValues.contains(value));

/// Native write failures throw. Successful submissions may still lack verification.
enum WriteOutcome { confirmed, sent, mismatch, readFailed }

typedef WriteResult = ({WriteOutcome outcome, int? actual, Object? error});
const sent = (outcome: WriteOutcome.sent, actual: null, error: null);

final writeVcpProvider = Provider((ref) {
  final io = ref.watch(monitorIoProvider);
  final queues = ref.watch(_monitorRequestQueuesProvider);
  return (int handle, int code, int value, {int? maximum}) async {
    final active = ref.read(displaySessionProvider).capture();
    final mode = ref.read(controlModeProvider);
    final capabilities = await _optionalCapabilities(
      ref.read(monitorCapabilitiesProvider(handle).future),
    );
    final access = vcpAccess(code, version: capabilities?.mccsVersion);
    if (!ref.mounted || !active()) throw StateError('Display session ended');
    final reading = featureValueProvider((handle: handle, code: code));
    bool permitted() {
      final cached = ref.read(reading.exists) ? ref.read(reading) : null;
      return mode == ref.read(controlModeProvider) &&
          canWriteScalarVcp(
            code,
            access,
            capabilities,
            mode,
            readSucceeded: cached is AsyncData<VcpReadResult>,
            readFailed: cached?.hasError ?? false,
          );
    }

    if (!permitted()) {
      throw UnsupportedError('VCP ${hex(code)} has no supported scalar write');
    }
    if (!isScalarVcpValueAllowed(
      value,
      capabilities?.vcpValues[code],
      mode,
      maximum: maximum,
    )) {
      throw RangeError.value(
        value,
        'value',
        'Invalid value for VCP ${hex(code)}',
      );
    }

    if (!ref.mounted) throw StateError('VCP write was disposed');
    await queues.run(handle, () {
      if (!active() || !ref.mounted) {
        throw StateError('Display session ended');
      }
      if (!permitted()) throw StateError('Control policy changed');
      return io.write(handle, code, value);
    });
    if (!active() ||
        !ref.mounted ||
        code == 0x60 ||
        code == 0xD0 ||
        code == 0xD6) {
      return sent;
    }

    if (!ref.read(toolboxSettingsProvider).autoReadAfterWrite) return sent;
    final affected = _vcpValuesAffectedByWrite(
      ref,
      handle,
      code,
      value,
      access,
    );
    WriteResult feedback = sent;
    await Future.wait(
      affected.map((affectedCode) async {
        try {
          final result = await ref.refresh(
            featureValueProvider((handle: handle, code: affectedCode)).future,
          );
          if (affectedCode == code) {
            feedback = (
              outcome: result.currentValue == value
                  ? WriteOutcome.confirmed
                  : WriteOutcome.mismatch,
              actual: result.currentValue,
              error: null,
            );
          }
        } catch (error) {
          if (affectedCode == code) {
            feedback = (
              outcome: WriteOutcome.readFailed,
              actual: null,
              error: error,
            );
          }
        }
      }),
    );
    return feedback;
  };
});

/// Explicit scalar requests skip capability advertisement and enum filtering.
final diagnosticVcpProvider =
    Provider<
      ({
        Future<VcpReadResult> Function(int handle, int code) read,
        Future<void> Function(int handle, int code, int value) write,
      })
    >((ref) {
      final io = ref.watch(monitorIoProvider);
      final queues = ref.watch(_monitorRequestQueuesProvider);
      return (
        read: (int handle, int code) async {
          final access = _diagnosticVcpAccess(ref, handle, code);
          if (access == VcpAccess.writeOnly || access == VcpAccess.table) {
            throw UnsupportedError('VCP ${hex(code)} has no scalar read');
          }
          return _runMonitorRequest(ref, handle, () => io.read(handle, code));
        },
        write: (int handle, int code, int value) async {
          final access = _diagnosticVcpAccess(ref, handle, code);
          if (access == VcpAccess.readOnly || access == VcpAccess.table) {
            throw UnsupportedError('VCP ${hex(code)} has no scalar write');
          }
          final active = ref.read(displaySessionProvider).capture();
          RangeError.checkValueInInterval(value, 0, 0xFFFF, 'value');
          await queues.run(handle, () {
            if (!active() || !ref.mounted) {
              throw StateError('Display session ended');
            }
            return io.write(handle, code, value);
          });
          if (!active() ||
              !ref.mounted ||
              code == 0x60 ||
              code == 0xD0 ||
              code == 0xD6) {
            return;
          }

          for (final affected in _vcpValuesAffectedByWrite(
            ref,
            handle,
            code,
            value,
            access,
          )) {
            final cached = featureValueProvider((
              handle: handle,
              code: affected,
            ));
            if (ref.read(cached.exists)) ref.invalidate(cached);
          }
        },
      );
    });

VcpAccess _diagnosticVcpAccess(Ref ref, int handle, int code) {
  RangeError.checkValueInInterval(code, 0, 0xFF, 'code');
  final capabilities = monitorCapabilitiesProvider(handle);
  final version = ref.read(capabilities.exists)
      ? ref.read(capabilities).value?.mccsVersion
      : null;
  return vcpAccess(code, version: version);
}

Set<int> _vcpValuesAffectedByWrite(
  Ref ref,
  int handle,
  int code,
  int value,
  VcpAccess access,
) => switch (code) {
  0x04 || 0x06 || 0x08 || 0x0A => _activeVcpCodes(ref, handle),
  0x05 => {0x10, 0x12},
  0xB0 when value == 0x02 => _activeVcpCodes(ref, handle),
  _ when access == VcpAccess.readWrite => {code},
  _ => <int>{},
};

Set<int> _activeVcpCodes(Ref ref, int handle) => ref.container
    .allProviders(family: featureValueProvider)
    .map((reference) => reference.provider.argument)
    .whereType<({int handle, int code})>()
    .where((feature) => feature.handle == handle)
    .map((feature) => feature.code)
    .toSet();

final saveMonitorSettingsProvider = FutureProvider.autoDispose
    .family<void, int>((ref, handle) {
      final io = ref.watch(monitorIoProvider);
      return _runMonitorRequest(ref, handle, () => io.save(handle));
    }, retry: (_, _) => null);

final monitorEdidProvider = FutureProvider.family<EdidInfo?, int>(monitorEdid);

/// 逻辑监视器列表提供者
///
/// 枚举系统中所有的逻辑监视器，返回监视器句柄列表。
/// 通过调用 Windows API enumDisplayMonitors 遍历所有显示监视器。
/// 每个逻辑监视器可能对应一个或多个物理监视器（如拼接屏）。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
///
/// 返回值: 逻辑监视器句柄（HMONITOR）列表
List<int> logicalMonitors(Ref ref) {
  _logMonitor('[Provider] logicalMonitors: 开始枚举逻辑监视器');
  final List<int> localMonitors = [];
  final callable = ffi.NativeCallable<MonitorEnumProcNative>.isolateLocal((
    int hMonitor,
    int hdcMonitor,
    ffi.Pointer<Rect> lprcMonitor,
    int dwData,
  ) {
    _logMonitor(
      '[Provider] logicalMonitors: 发现监视器句柄 0x${hMonitor.toRadixString(16)}',
    );
    using((arena) {
      final info = arena<MonitorInfoEx>();
      info.ref.cbSize = ffi.sizeOf<MonitorInfoEx>();
      if (getMonitorInfoW(hMonitor, info) != 0 && info.ref.dwFlags & 1 != 0) {
        localMonitors.insert(0, hMonitor);
      } else {
        localMonitors.add(hMonitor);
      }
    });
    return 1;
  }, exceptionalReturn: 0);
  try {
    final ffi.Pointer<ffi.NativeFunction<MonitorEnumProcNative>> ptr =
        callable.nativeFunction;
    final int result = enumDisplayMonitors(0, ffi.nullptr, ptr, 0);
    if (result == 0) {
      _logMonitor(
        '[Provider] logicalMonitors: 枚举失败, Win32 错误 ${getLastError()}',
      );
      throw StateError(
        'Failed to enumerate display monitors, Win32 error ${getLastError()}.',
      );
    }
    _logMonitor(
      '[Provider] logicalMonitors: 枚举完成, 共找到 ${localMonitors.length} 个监视器',
    );
  } finally {
    callable.close();
  }
  return localMonitors;
}

/// 物理监视器列表提供者
///
/// 根据逻辑监视器句柄获取所有关联的物理监视器句柄列表。
/// 一个逻辑监视器可能对应多个物理监视器（如拼接屏幕）。
/// 物理监视器句柄用于后续的 DDC/CI 通信操作。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
/// - [hMonitor]: 逻辑监视器句柄
///
/// 返回值: 物理监视器句柄列表
///
/// 异常: 如果获取失败则抛出 StateError
List<int> physicalMonitors(Ref ref, int hMonitor) {
  _logMonitor(
    '[Provider] physicalMonitors: 开始获取物理监视器, hMonitor=0x${hMonitor.toRadixString(16)}',
  );
  return using((arena) {
    final ffi.Pointer<ffi.Uint32> countPointer = arena<ffi.Uint32>();
    final int countResult = getNumberOfPhysicalMonitorsFromHMonitor(
      hMonitor,
      countPointer,
    );
    if (countResult == 0) {
      _logMonitor(
        '[Provider] physicalMonitors: 获取物理监视器数量失败, Win32 错误 ${getLastError()}',
      );
      throw StateError(
        'Failed to get physical monitor count, Win32 error ${getLastError()}.',
      );
    }
    final int count = countPointer.value;
    _logMonitor('[Provider] physicalMonitors: 物理监视器数量 = $count');
    if (count == 0) {
      return const [];
    }
    final ffi.Pointer<PhysicalMonitor> physicalArray = arena<PhysicalMonitor>(
      count,
    );
    final int getResult = getPhysicalMonitorsFromHMonitor(
      hMonitor,
      count,
      physicalArray,
    );
    if (getResult == 0) {
      _logMonitor(
        '[Provider] physicalMonitors: 获取物理监视器信息失败, Win32 错误 ${getLastError()}',
      );
      throw StateError(
        'Failed to get physical monitor info, Win32 error ${getLastError()}.',
      );
    }

    final List<int> handles = <int>[];
    for (int index = 0; index < count; index++) {
      final PhysicalMonitor raw = (physicalArray + index).ref;
      _logMonitor(
        '[Provider] physicalMonitors: 物理监视器[$index] 句柄 = 0x${raw.hPhysicalMonitor.toRadixString(16)}',
      );
      handles.add(raw.hPhysicalMonitor);
    }
    final monitorHandles = List<int>.unmodifiable(handles);
    final queues = ref.read(_monitorRequestQueuesProvider);
    ref.onDispose(() {
      for (final handle in monitorHandles) {
        unawaited(
          queues.close(handle, () {
            if (destroyPhysicalMonitor(handle) == 0) {
              _logMonitor(
                '[Provider] physicalMonitors: 释放物理监视器句柄失败, Win32 错误 ${getLastError()}',
              );
            }
          }),
        );
      }
    });
    _logMonitor(
      '[Provider] physicalMonitors: 完成, 返回 ${monitorHandles.length} 个物理监视器句柄',
    );
    return monitorHandles;
  });
}

/// 逻辑监视器名称提供者
///
/// 获取逻辑监视器的友好名称（显示设备描述字符串）。
/// 通过 getMonitorInfoW 获取设备名称，再通过 enumDisplayDevicesW 获取设备描述。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
/// - [hMonitor]: 逻辑监视器句柄
///
/// 返回值: 监视器的友好名称字符串
///
/// 异常: 如果获取失败则抛出 StateError
String logicalMonitorName(Ref ref, int hMonitor) {
  _logMonitor(
    '[Provider] logicalMonitorName: 开始获取监视器名称, hMonitor=0x${hMonitor.toRadixString(16)}',
  );
  return using((arena) {
    final ffi.Pointer<MonitorInfoEx> monitorInfo = arena<MonitorInfoEx>();
    monitorInfo.ref.cbSize = ffi.sizeOf<MonitorInfoEx>();

    final int result = getMonitorInfoW(hMonitor, monitorInfo);
    if (result == 0) {
      _logMonitor(
        '[Provider] logicalMonitorName: 获取监视器信息失败, Win32 错误 ${getLastError()}',
      );
      throw StateError(
        'Failed to get monitor info, Win32 error ${getLastError()}.',
      );
    }

    final String deviceName = wcharArrayToStringN(monitorInfo.ref.szDevice, 32);
    _logMonitor('[Provider] logicalMonitorName: 设备名称 = $deviceName');
    if (deviceName.isEmpty) {
      throw StateError('Monitor device name is empty.');
    }

    final ffi.Pointer<DisplayDevice> displayDevice = arena<DisplayDevice>();
    displayDevice.ref.cb = ffi.sizeOf<DisplayDevice>();

    final ffi.Pointer<Utf16> deviceNamePtr = deviceName.toNativeUtf16(
      allocator: arena,
    );
    final int enumResult = enumDisplayDevicesW(
      deviceNamePtr,
      0,
      displayDevice,
      0,
    );
    if (enumResult == 0) {
      _logMonitor(
        '[Provider] logicalMonitorName: 枚举显示设备失败, Win32 错误 ${getLastError()}',
      );
      throw StateError(
        'Failed to enumerate display devices, Win32 error ${getLastError()}.',
      );
    }
    final String displayName = wcharArrayToString(
      displayDevice.ref.deviceString,
    );
    _logMonitor('[Provider] logicalMonitorName: 显示名称 = $displayName');
    return displayName;
  });
}

/// 异步读取监视器 Capabilities 字符串
///
/// 在独立的 Isolate 中执行，避免阻塞主线程。
/// 首先获取 Capabilities 字符串长度，然后分配缓冲区并读取完整字符串。
/// 读取后在内部解析为结构化的 CapabilitiesInfo 对象。
///
/// 参数:
/// - [handle]: 物理监视器句柄
///
/// 返回值: 解析后的 CapabilitiesInfo 对象
///
/// 异常: 如果读取失败则抛出 StateError
Future<CapabilitiesInfo> _readCapabilities(int handle) async {
  _logMonitor(
    '[Provider] monitorCapabilities: 开始读取 Capabilities, handle=0x${handle.toRadixString(16)}',
  );
  return await _runWindowsDdc(() {
    return using((arena) {
      final ffi.Pointer<ffi.Uint32> lengthPointer = arena<ffi.Uint32>();
      final int lengthResult = getCapabilitiesStringLength(
        handle,
        lengthPointer,
      );
      if (lengthResult == 0 || lengthPointer.value == 0) {
        _logMonitor(
          '[Provider] monitorCapabilities: 读取 Capabilities 长度失败, Win32 错误 ${getLastError()}',
        );
        throw StateError(
          'Failed to read capabilities length, Win32 error ${getLastError()}.',
        );
      }
      final int length = lengthPointer.value;
      _logMonitor(
        '[Provider] monitorCapabilities: Capabilities 字符串长度 = $length',
      );
      final ffi.Pointer<ffi.Int8> buffer = arena<ffi.Int8>(length);
      final int capabilityResult = capabilitiesRequestAndCapabilitiesReply(
        handle,
        buffer,
        length,
      );
      if (capabilityResult == 0) {
        _logMonitor(
          '[Provider] monitorCapabilities: 读取 Capabilities 失败, Win32 错误 ${getLastError()}',
        );
        throw StateError(
          'Failed to read capabilities, Win32 error ${getLastError()}.',
        );
      }
      final rawString = buffer.cast<Utf8>().toDartString();
      _logMonitor(
        '[Provider] monitorCapabilities: 读取成功, 原始字符串长度 = ${rawString.length}',
      );
      final result = CapabilitiesInfo.parse(rawString);
      _logMonitor('[Provider] monitorCapabilities: 解析完成');
      return result;
    });
  });
}

/// VCP 功能值读取提供者
///
/// 异步读取监视器指定 VCP 功能代码的当前值、最大值和类型。
/// 在独立的 Isolate 中执行，避免阻塞主线程。
/// VCP (Virtual Control Panel) 用于控制监视器的各种参数，如亮度、对比度、输入源等。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
/// - [handle]: 物理监视器句柄
/// - [code]: VCP 功能代码（如 0x10 表示亮度）
///
/// 返回值: VcpReadResult 对象，包含当前值、最大值和代码类型
///
/// 异常: 如果读取失败则抛出 StateError
Future<VcpReadResult> _readVcp(int handle, int code) async {
  _logMonitor(
    '[Provider] featureValue: 开始读取 VCP, handle=0x${handle.toRadixString(16)}, code=0x${code.toRadixString(16)}',
  );
  return await _runWindowsDdc(() {
    return using((arena) {
      final ffi.Pointer<ffi.Uint32> codeType = arena<ffi.Uint32>();
      final ffi.Pointer<ffi.Uint32> currentValue = arena<ffi.Uint32>();
      final ffi.Pointer<ffi.Uint32> maximumValue = arena<ffi.Uint32>();
      final int result = getVcpFeatureAndVcpFeatureReply(
        handle,
        code,
        codeType,
        currentValue,
        maximumValue,
      );
      if (result == 0) {
        final error = getLastError();
        _logMonitor(
          '[Provider] featureValue: 读取 VCP 失败, code=0x${code.toRadixString(16)}, Win32 错误 $error',
        );
        throw StateError(
          'Failed to read VCP 0x${hex(code)}, Win32 error $error.',
        );
      }
      _logMonitor(
        '[Provider] featureValue: 读取成功, code=0x${code.toRadixString(16)}, current=0x${currentValue.value.toRadixString(16)}, max=0x${maximumValue.value.toRadixString(16)}, type=${codeType.value}',
      );
      return VcpReadResult(
        currentValue: currentValue.value,
        maximumValue: maximumValue.value,
        codeType: codeType.value,
      );
    });
  });
}

/// 设置 VCP 功能值
///
/// 异步设置监视器指定 VCP 功能代码的新值。
/// 在独立的 Isolate 中执行，避免阻塞主线程。
/// 用于控制监视器参数，如调整亮度、对比度、切换输入源等。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
/// - [handle]: 物理监视器句柄
/// - [code]: VCP 功能代码
/// - [value]: 要设置的新值
///
/// 异常: 如果设置失败则抛出 StateError
Future<void> _writeVcp(int handle, int code, int value) async {
  _logMonitor(
    '[Provider] setFeatureValue: 开始设置 VCP, handle=0x${handle.toRadixString(16)}, code=0x${code.toRadixString(16)}, value=0x${value.toRadixString(16)}',
  );
  await _runWindowsDdc(() {
    final int result = setVcpFeature(handle, code, value);
    if (result == 0) {
      final error = getLastError();
      _logMonitor(
        '[Provider] setFeatureValue: 设置 VCP 失败, code=0x${code.toRadixString(16)}, Win32 错误 $error',
      );
      throw StateError('Failed to set VCP 0x${hex(code)}, Win32 error $error.');
    }
    _logMonitor(
      '[Provider] setFeatureValue: 设置成功, code=0x${code.toRadixString(16)}, value=0x${value.toRadixString(16)}',
    );
  });
}

/// 保存监视器设置
///
/// 将监视器的当前设置保存到非易失性存储器中。
/// 确保监视器断电后设置不会丢失。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
/// - [handle]: 物理监视器句柄
///
/// 异常: 如果保存失败则抛出 StateError
Future<void> _saveSettings(int handle) async {
  _logMonitor(
    '[Provider] saveMonitorSettings: 开始保存监视器设置, handle=0x${handle.toRadixString(16)}',
  );
  await _runWindowsDdc(() {
    final int result = saveCurrentSettings(handle);
    if (result == 0) {
      _logMonitor(
        '[Provider] saveMonitorSettings: 保存失败, Win32 错误 ${getLastError()}',
      );
      throw StateError(
        'Failed to save monitor settings, Win32 error ${getLastError()}.',
      );
    }
    _logMonitor('[Provider] saveMonitorSettings: 保存成功');
  });
}

/// 将 Windows 宽字符数组转换为 Dart 字符串（固定长度）
///
/// 从 `ffi.Array<ffi.Uint16>` 读取固定长度（128 个字符）的宽字符数组，
/// 并转换为 Dart 字符串。遇到空字符（\0）时停止读取。
/// 用于处理 Windows API 返回的固定大小字符串缓冲区。
///
/// 参数:
/// - [values]: 宽字符数组（UTF-16 编码）
///
/// 返回值: 转换后的 Dart 字符串
String wcharArrayToString(ffi.Array<ffi.Uint16> values) {
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < 128; i++) {
    final int codeUnit = values[i];
    if (codeUnit == 0) {
      break;
    }
    buffer.writeCharCode(codeUnit);
  }
  return buffer.toString().trim();
}

/// 将 Windows 宽字符数组转换为 Dart 字符串（自定义长度）
///
/// 从 `ffi.Array<ffi.Uint16>` 读取指定长度的宽字符数组，
/// 并转换为 Dart 字符串。遇到空字符（\0）时停止读取。
/// 用于处理 Windows API 返回的可变大小字符串缓冲区。
///
/// 参数:
/// - [values]: 宽字符数组（UTF-16 编码）
/// - [maxLength]: 最大读取长度
///
/// 返回值: 转换后的 Dart 字符串
String wcharArrayToStringN(ffi.Array<ffi.Uint16> values, int maxLength) {
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < maxLength; i++) {
    final int codeUnit = values[i];
    if (codeUnit == 0) {
      break;
    }
    buffer.writeCharCode(codeUnit);
  }
  return buffer.toString().trim();
}

/// 将整数转换为两位十六进制字符串
///
/// 将整数值转换为大写的两位十六进制表示形式。
/// 如果值小于 16，则在前面补零。
/// 用于格式化 VCP 功能代码、设备 ID 等十六进制值。
///
/// 参数:
/// - [value]: 要转换的整数值（通常为 0-255）
///
/// 返回值: 两位大写十六进制字符串（如 "0A", "FF"）
String hex(int value) => value.toRadixString(16).padLeft(2, '0').toUpperCase();

/// 读取显示器 EDID 数据提供者
///
/// 从 Windows 注册表读取显示器的 EDID（Extended Display Identification Data）信息。
/// EDID 包含显示器的制造商、型号、序列号、支持的分辨率等详细信息。
///
/// 参数:
/// - [ref]: Riverpod 引用对象
/// - [hMonitor]: 逻辑监视器句柄
///
/// 返回值: 解析后的 EdidInfo 对象，如果读取失败则返回 null
Future<EdidInfo?> monitorEdid(Ref ref, int hMonitor) async {
  // The Windows physical-monitor array does not identify which interface
  // belongs to each handle when one logical monitor spans several devices.
  if (ref.watch(physicalMonitorsProvider(hMonitor)).length != 1) return null;
  return Isolate.run(() => readMonitorEdid(hMonitor));
}
