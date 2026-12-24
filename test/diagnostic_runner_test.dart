import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/backend/callback_backend.dart';
import 'package:monitor_toolbox/src/backend/display_backend.dart';
import 'package:monitor_toolbox/src/diagnostics/diagnostic_runner.dart';

void main() {
  const device = DisplayDevice(
    id: 'display-1',
    name: 'Display 1',
    logicalHandle: 1,
    physicalHandle: 10,
    connection: DisplayConnectionState.connected,
    backend: BackendKind.windows,
  );
  final capabilities = CapabilitiesInfo.parse('(vcp(10))');
  CallbackDisplayBackend backend({
    CapabilitiesReader? readCapabilities,
    EdidReader? readEdid,
  }) => CallbackDisplayBackend(
    kind: BackendKind.windows,
    enumerator: () async => [device],
    capabilitiesReader: readCapabilities ?? (_) async => capabilities,
    edidReader: readEdid ?? (_) async => null,
    featureReader: (_, _) async =>
        const VcpReadResult(currentValue: 50, maximumValue: 100, codeType: 1),
    timingReader: (_) async => (horizontalHz: 67500, verticalHz: 60, status: 0),
    featureWriter: (_, _, _, _) async => fail('Unexpected VCP write'),
    modeReader: (_) async => null,
    identifyAction: (_) async {},
    saveAction: (_) async {},
    deviceEvents: const Stream.empty(),
  );

  test('diagnostic runner performs backend checks', () async {
    final report = await DiagnosticRunner(backend()).run(device);
    expect(
      report.checks.map((check) => check.id),
      containsAll(['connection', 'capabilities', 'edid', 'timing', 'vcp-10']),
    );
  });

  test('diagnoses a Windows display without a physical handle', () async {
    const logicalOnly = DisplayDevice(
      id: 'logical',
      name: 'Logical display',
      logicalHandle: 1,
      physicalHandle: 0,
      connection: DisplayConnectionState.connected,
      backend: BackendKind.windows,
    );
    final result = await DiagnosticRunner(
      backend(readCapabilities: (_) async => fail('Unexpected DDC read')),
    ).run(logicalOnly);
    expect(result.checks.map((check) => check.id), [
      'connection',
      'physical-handle',
      'edid',
    ]);
    expect(result.checks[1].level.name, 'warning');
  });

  test('reports a backend readback mismatch as a diagnostic failure', () async {
    final report = await DiagnosticRunner(backend()).run(
      device,
      lastBackendWrite: const DisplayOperationResult(
        status: DisplayOperationStatus.mismatch,
        message: 'Sent, readback differs',
        actualValue: 50,
      ),
    );
    final write = report.checks.singleWhere(
      (check) => check.id == 'last-backend-write',
    );
    expect(write.level.name, 'failure');
    expect(write.message, 'Sent, readback differs');
  });

  test(
    'disconnect during capabilities skips subsequent diagnostic reads',
    () async {
      final capabilitiesStarted = Completer<void>();
      final capabilitiesResult = Completer<CapabilitiesInfo>();
      var edidReads = 0;
      final delayed = backend(
        readCapabilities: (_) {
          capabilitiesStarted.complete();
          return capabilitiesResult.future;
        },
        readEdid: (_) async {
          edidReads++;
          return null;
        },
      );
      var connected = true;
      final result = DiagnosticRunner(delayed)
          .run(device, isCurrent: () => connected);
      final failure = expectLater(
        result,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'Display changed',
          ),
        ),
      );
      await capabilitiesStarted.future;
      connected = false;
      capabilitiesResult.complete(capabilities);
      await failure;
      expect(edidReads, 0);
    },
  );
}
