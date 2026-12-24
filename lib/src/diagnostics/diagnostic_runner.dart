import '../backend/display_backend.dart';
import '../domain/diagnostic_report.dart';

class DiagnosticRunner {
  const DiagnosticRunner(this.backend);
  final DisplayBackend backend;

  Future<DiagnosticReport> run(
    DisplayDevice device, {
    bool Function()? isCurrent,
  }) async {
    void checkCurrent() {
      if (isCurrent?.call() == false) throw StateError('Display changed');
    }

    final checks = <DiagnosticCheck>[];
    checks.add(
      DiagnosticCheck(
        id: 'connection',
        title: 'Connection',
        level: device.connection == DisplayConnectionState.connected
            ? DiagnosticLevel.pass
            : DiagnosticLevel.failure,
        message: device.connection.name,
      ),
    );
    checkCurrent();
    try {
      final capabilities = await backend.readCapabilities(device);
      checks.add(
        DiagnosticCheck(
          id: 'capabilities',
          title: 'DDC/CI capabilities',
          level: DiagnosticLevel.pass,
          message: capabilities.model.isEmpty
              ? 'Capabilities received'
              : capabilities.model,
        ),
      );
    } catch (error) {
      checks.add(_failure('capabilities', 'DDC/CI capabilities', error));
    }
    checkCurrent();
    try {
      final edid = await backend.readEdid(device);
      checks.add(
        DiagnosticCheck(
          id: 'edid',
          title: 'EDID',
          level: edid == null ? DiagnosticLevel.warning : DiagnosticLevel.pass,
          message: edid == null ? 'EDID unavailable' : 'EDID received',
        ),
      );
    } catch (error) {
      checks.add(_failure('edid', 'EDID', error));
    }
    checkCurrent();
    try {
      final timing = await backend.readTiming(device);
      checks.add(
        DiagnosticCheck(
          id: 'timing',
          title: 'Timing',
          level: DiagnosticLevel.pass,
          message:
              '${timing.horizontalHz} Hz horizontal · ${timing.verticalHz} Hz vertical',
        ),
      );
    } catch (error) {
      checks.add(_failure('timing', 'Timing', error));
    }
    checkCurrent();
    try {
      final value = await backend.readFeature(device, 0x10);
      checks.add(
        DiagnosticCheck(
          id: 'vcp-10',
          title: 'VCP 0x10 brightness',
          level: DiagnosticLevel.pass,
          message: '${value.currentValue}/${value.maximumValue}',
        ),
      );
    } catch (error) {
      checks.add(_failure('vcp-10', 'VCP 0x10 brightness', error));
    }
    checkCurrent();
    return DiagnosticReport(
      deviceId: device.id,
      createdAt: DateTime.now(),
      checks: checks,
    );
  }

  DiagnosticCheck _failure(String id, String title, Object error) =>
      DiagnosticCheck(
        id: id,
        title: title,
        level: DiagnosticLevel.failure,
        message: 'Check failed',
        details: '$error',
      );
}
