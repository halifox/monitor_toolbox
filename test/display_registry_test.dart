import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/backend/display_backend.dart';
import 'package:monitor_toolbox/src/domain/display_registry.dart';

void main() {
  test('registry preserves aliases and marks disconnected devices', () {
    const device = DisplayDevice(
      id: 'display-a',
      name: 'Mock A',
      logicalHandle: 1,
      physicalHandle: 10,
      connection: DisplayConnectionState.connected,
      backend: BackendKind.macPreview,
    );
    final registry = DisplayRegistry([device]);
    registry.setAlias('display-a', 'Desk display');
    registry.reconcile(const []);
    expect(registry.devices.single.displayName, 'Desk display');
    expect(
      registry.devices.single.connection,
      DisplayConnectionState.disconnected,
    );
    registry.dispose();
  });
}
