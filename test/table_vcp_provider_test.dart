import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/capabilities_info.dart';
import 'package:monitor_toolbox/src/api/ddc_ci_codec.dart';
import 'package:monitor_toolbox/src/api/ddc_ci_table_reader.dart';
import 'package:monitor_toolbox/src/api/vcp_read_result.dart';
import 'package:monitor_toolbox/src/providers.dart';

void main() {
  test('requires an explicit raw transport and leaves standard controls independent', () async {
    final events = <String>[];
    final container = _container(events);

    await expectLater(
      container.read(tableVcpProvider((handle: 1, code: 0x78)).future),
      throwsUnsupportedError,
    );
    await container.read(diagnosticVcpProvider).read(1, 0x10);
    expect(events, ['scalar:1']);
  });

  test(
    'keeps all fragments together on the same physical display queue',
    () async {
      final events = <String>[];
      final transport = _PausedTableTransport(events);
      final container = _container(events, transport: transport);
      final table = container.read(
        tableVcpProvider((handle: 1, code: 0x78)).future,
      );
      await transport.started.future;

      final diagnostic = container.read(diagnosticVcpProvider);
      final sameDisplay = diagnostic.read(1, 0x10);
      await diagnostic.read(2, 0x10);
      expect(events, ['table:0', 'scalar:2']);

      transport.resume.complete();
      expect(await table, [0x01, 0x02]);
      await sameDisplay;
      expect(events, ['table:0', 'scalar:2', 'table:2', 'scalar:1']);
    },
  );
}

ProviderContainer _container(
  List<String> events, {
  DdcCiTransport? transport,
}) => ProviderContainer.test(
  overrides: [
    if (transport != null)
      ddcCiTransportProvider(1).overrideWithValue(transport),
    monitorIoProvider.overrideWithValue((
      capabilities: (_) async => CapabilitiesInfo.parse('(vcp(10))'),
      timing: (_) async => (horizontalHz: 0, verticalHz: 0, status: 0),
      read: (handle, code) async {
        events.add('scalar:$handle');
        return const VcpReadResult(
          currentValue: 40,
          maximumValue: 100,
          codeType: 1,
        );
      },
      write: (_, _, _) async {},
      save: (_) async {},
    )),
  ],
);

class _PausedTableTransport implements DdcCiTransport {
  _PausedTableTransport(this.events);

  final List<String> events;
  final started = Completer<void>();
  final resume = Completer<void>();

  @override
  Future<Uint8List> exchange(
    Uint8List request, {
    required int address,
    required int maxReplyBytes,
    required Duration responseDelay,
  }) async {
    final payload = DdcCiCodec.decodeRequest(request);
    final offset = (payload[2] << 8) | payload[3];
    events.add('table:$offset');
    if (offset == 0) {
      started.complete();
      await resume.future;
      return DdcCiCodec.encodeReply([0xE4, 0, 0, 0x01, 0x02]);
    }
    return DdcCiCodec.encodeReply([0xE4, 0, 2]);
  }
}
