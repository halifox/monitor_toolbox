import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';

void main() {
  late ProviderContainer container;
  late List<(int, int)> reads;
  late List<(int, int, int)> writes;
  late int capabilityRequests;
  late int brightness;

  setUp(() {
    reads = [];
    writes = [];
    capabilityRequests = 0;
    brightness = 42;
    container = ProviderContainer.test(
      overrides: [
        monitorIoProvider.overrideWithValue((
          capabilities: (_) async {
            capabilityRequests++;
            return CapabilitiesInfo.parse('(vcp(10)mccs_ver(2.2))');
          },
          read: (handle, code) async {
            reads.add((handle, code));
            if (code == 0xF0) throw StateError('Win32 error 31');
            return VcpReadResult(
              currentValue: brightness,
              maximumValue: 100,
              codeType: 1,
            );
          },
          write: (handle, code, value) async {
            writes.add((handle, code, value));
            if (code == 0x10) brightness = value;
          },
          save: (_) async {},
          timing: (_) async => (horizontalHz: 0, verticalHz: 0, status: 0),
        )),
      ],
    );
  });

  test(
    'explicitly probes unadvertised codes without a capabilities preflight',
    () async {
      final diagnostic = container.read(diagnosticVcpProvider);
      expect((await diagnostic.read(1, 0xE1)).currentValue, 42);
      await diagnostic.write(1, 0xE1, 0x1234);
      expect(reads, [(1, 0xE1)]);
      expect(writes, [(1, 0xE1, 0x1234)]);
      expect(capabilityRequests, 0);

      await expectLater(
        container.read(featureValueProvider((handle: 1, code: 0x12)).future),
        throwsUnsupportedError,
      );
      await expectLater(
        container.read(writeVcpProvider)(1, 0xE1, 1),
        throwsUnsupportedError,
      );
      expect(writes, [(1, 0xE1, 0x1234)]);
    },
  );

  test(
    'blocks invalid numbers and known non-scalar or forbidden operations',
    () async {
      final diagnostic = container.read(diagnosticVcpProvider);
      await expectLater(diagnostic.read(1, 0x100), throwsRangeError);
      await expectLater(diagnostic.write(1, 0x10, 0x10000), throwsRangeError);
      await expectLater(diagnostic.read(1, 0x04), throwsUnsupportedError);
      await expectLater(diagnostic.read(1, 0x78), throwsUnsupportedError);
      await expectLater(diagnostic.write(1, 0xDF, 1), throwsUnsupportedError);
      expect(reads, isEmpty);
      expect(writes, isEmpty);
    },
  );

  test(
    'reports native failures and refreshes an existing ordinary control',
    () async {
      final diagnostic = container.read(diagnosticVcpProvider);
      await expectLater(diagnostic.read(1, 0xF0), throwsStateError);
      final ordinary = featureValueProvider((handle: 1, code: 0x10));
      expect((await container.read(ordinary.future)).currentValue, 42);
      await diagnostic.write(1, 0x10, 55);
      expect((await container.read(ordinary.future)).currentValue, 55);
    },
  );
}
