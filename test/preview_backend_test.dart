import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/backend/display_backend.dart';
import 'package:monitor_toolbox/src/backend/preview_backend.dart';

void main() {
  test(
    'preview backend exposes two independent displays and mutable VCP state',
    () async {
      final backend = MacPreviewDisplayBackend();
      final devices = await backend.enumerateDevices();
      expect(devices, hasLength(2));
      expect(devices.first.backend, BackendKind.macPreview);
      expect((await backend.readFeature(devices.first, 0x10)).currentValue, 70);
      final result = await backend.writeFeature(devices.first, 0x10, 42);
      expect(result.status, DisplayOperationStatus.confirmed);
      expect((await backend.readFeature(devices.first, 0x10)).currentValue, 42);
      await backend.dispose();
    },
  );
}
