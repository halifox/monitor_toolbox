import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart';

final _kernel = ffi.DynamicLibrary.open('kernel32.dll');
final _createMutex = _kernel
    .lookupFunction<
      ffi.IntPtr Function(ffi.Pointer<ffi.Void>, ffi.Int32, ffi.Pointer<Utf16>),
      int Function(ffi.Pointer<ffi.Void>, int, ffi.Pointer<Utf16>)
    >('CreateMutexW');
final _wait = _kernel
    .lookupFunction<
      ffi.Uint32 Function(ffi.IntPtr, ffi.Uint32),
      int Function(int, int)
    >('WaitForSingleObject');
final _release = _kernel
    .lookupFunction<ffi.Int32 Function(ffi.IntPtr), int Function(int)>(
      'ReleaseMutex',
    );
final _close = _kernel
    .lookupFunction<ffi.Int32 Function(ffi.IntPtr), int Function(int)>(
      'CloseHandle',
    );

/// Keep native DDC transactions exclusive across the CLI and desktop process.
/// Call from a worker isolate and keep the mutex body synchronous.
T withWindowsDdcMutex<T>(T Function() transaction) => using((arena) {
  final name = r'Local\MonitorToolbox.DdcCi'.toNativeUtf16(allocator: arena);
  final mutex = _createMutex(ffi.nullptr, 0, name);
  if (mutex == 0) throw StateError('Could not open the DDC/CI mutex');
  try {
    final status = _wait(mutex, 15000);
    if (status != 0 && status != 0x80) {
      throw StateError('Could not acquire the DDC/CI mutex ($status)');
    }
    try {
      return transaction();
    } finally {
      _release(mutex);
    }
  } finally {
    _close(mutex);
  }
});
