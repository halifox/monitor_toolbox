import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'ddc_bindings.dart';
import 'edid_info.dart';

/// Returns an interface only when the logical display identifies one instance.
/// Windows device interface paths are case-insensitive.
String? uniqueMonitorInterface(Iterable<String> interfacePaths) {
  final paths = {
    for (final path in interfacePaths)
      if (path.isNotEmpty) path.toLowerCase(): path,
  };
  return paths.length == 1 ? paths.values.single : null;
}

EdidInfo? readMonitorEdid(int logicalHandle) {
  if (Platform.isMacOS) {
    return EdidInfo(
      manufacturerName: 'Mock Display',
      displayName: logicalHandle == 1
          ? 'MockView Pro 27'
          : 'MockView Studio 32',
      manufacturerCode: 'MCK',
      productCode: logicalHandle == 1 ? '2701' : '3201',
      serialNumber: 'PREVIEW-$logicalHandle',
      manufactured: '2026 / 1',
      edidVersion: '1.4',
      inputType: 'Digital',
      preferredTiming: '2560 × 1440 @ 60 Hz',
      extensionBlocks: 1,
      rawData: '00 FF FF FF FF FF FF 00 4D 43 4B 27 01 00 00 00\nMAC PREVIEW DISPLAY EDID',
    );
  }
  return using((arena) {
    final monitor = arena<MonitorInfoEx>();
    monitor.ref.cbSize = ffi.sizeOf<MonitorInfoEx>();
    if (getMonitorInfoW(logicalHandle, monitor) == 0) return null;

    final name = arena<ffi.Uint16>(32);
    for (var index = 0; index < 32; index++) {
      name[index] = monitor.ref.szDevice[index];
    }

    const getDeviceInterfaceName = 0x00000001;
    const active = 0x00000001;
    final device = arena<DisplayDevice>();
    final interfacePaths = <String>[];
    for (var index = 0; ; index++) {
      device.ref.cb = ffi.sizeOf<DisplayDevice>();
      if (enumDisplayDevicesW(
            name.cast<Utf16>(),
            index,
            device,
            getDeviceInterfaceName,
          ) ==
          0) {
        break;
      }
      if ((device.ref.stateFlags & active) != 0) {
        final units = Iterable.generate(
          128,
          (index) => device.ref.deviceID[index],
        );
        interfacePaths.add(
          String.fromCharCodes(units.takeWhile((unit) => unit != 0)),
        );
      }
    }

    final path = uniqueMonitorInterface(interfacePaths);
    return path == null ? null : _readInterfaceEdid(path, arena);
  });
}

EdidInfo? _readInterfaceEdid(String path, Arena arena) {
  const invalidHandle = -1;
  final devices = setupDiCreateDeviceInfoList(ffi.nullptr, 0);
  if (devices == invalidHandle) return null;

  try {
    final interface = arena<SpDeviceInterfaceData>();
    interface.ref.cbSize = ffi.sizeOf<SpDeviceInterfaceData>();
    if (setupDiOpenDeviceInterfaceW(
          devices,
          path.toNativeUtf16(allocator: arena),
          0,
          interface,
        ) ==
        0) {
      return null;
    }

    final info = arena<SpDevinfoData>();
    info.ref.cbSize = ffi.sizeOf<SpDevinfoData>();
    final requiredSize = arena<ffi.Uint32>();
    // Query the size, then require a successful call that fills DeviceInfoData.
    // The thread's last-error value can change across the Dart FFI boundary.
    setupDiGetDeviceInterfaceDetailW(
      devices,
      interface,
      ffi.nullptr,
      0,
      requiredSize,
      ffi.nullptr,
    );
    final bytes = requiredSize.value;
    // SP_DEVICE_INTERFACE_DETAIL_DATA_W includes a WCHAR and ABI padding.
    final headerSize = ffi.sizeOf<ffi.IntPtr>() == 8 ? 8 : 6;
    if (bytes < headerSize || bytes > 65536) return null;
    final detail = arena<ffi.Uint8>(bytes);
    detail.cast<ffi.Uint32>().value = headerSize;
    if (setupDiGetDeviceInterfaceDetailW(
          devices,
          interface,
          detail.cast(),
          bytes,
          requiredSize,
          info,
        ) ==
        0) {
      return null;
    }

    const globalScope = 1;
    const hardwareKey = 1;
    const queryValue = 1;
    final key = setupDiOpenDevRegKey(
      devices,
      info,
      globalScope,
      0,
      hardwareKey,
      queryValue,
    );
    if (key == invalidHandle) return null;

    try {
      final valueName = 'EDID'.toNativeUtf16(allocator: arena);
      final size = arena<ffi.Uint32>();
      final type = arena<ffi.Uint32>();
      const binary = 3;
      const blockSize = 128;
      const maxEdidSize = 256 * blockSize;
      if (regQueryValueExW(
                key,
                valueName,
                ffi.nullptr,
                type,
                ffi.nullptr,
                size,
              ) !=
              0 ||
          type.value != binary ||
          size.value < blockSize ||
          size.value > maxEdidSize) {
        return null;
      }

      final buffer = arena<ffi.Uint8>(size.value);
      if (regQueryValueExW(key, valueName, ffi.nullptr, type, buffer, size) !=
              0 ||
          type.value != binary) {
        return null;
      }
      return EdidInfo.parse(buffer.asTypedList(size.value));
    } finally {
      regCloseKey(key);
    }
  } finally {
    setupDiDestroyDeviceInfoList(devices);
  }
}
