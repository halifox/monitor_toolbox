import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/backend/preview_backend.dart';
import 'package:monitor_toolbox/src/diagnostics/diagnostic_runner.dart';

void main() {
  test('diagnostic runner performs backend checks', () async {
    final backend = MacPreviewDisplayBackend();
    final device = (await backend.enumerateDevices()).first;
    final report = await DiagnosticRunner(backend).run(device);
    expect(
      report.checks.map((check) => check.id),
      containsAll(['connection', 'capabilities', 'edid', 'timing', 'vcp-10']),
    );
    await backend.dispose();
  });
}
