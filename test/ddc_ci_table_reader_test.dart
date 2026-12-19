import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/ddc_ci_codec.dart';
import 'package:monitor_toolbox/src/api/ddc_ci_table_reader.dart';

void main() {
  test(
    'joins variable-sized fragments and waits for the explicit empty fragment',
    () async {
      final transport = _ScriptedTransport([
        _fragment(0, [1, 2, 3]),
        _fragment(3, [4]),
        _fragment(4, []),
      ]);

      expect(await DdcCiTableReader(transport).read(0x78), [1, 2, 3, 4]);
      expect(transport.requests, [
        [0x51, 0x84, 0xE2, 0x78, 0x00, 0x00, 0x21],
        [0x51, 0x84, 0xE2, 0x78, 0x00, 0x03, 0x22],
        [0x51, 0x84, 0xE2, 0x78, 0x00, 0x04, 0x25],
      ]);
    },
  );

  test(
    'uses the high offset byte and tolerates fixed-size read padding',
    () async {
      final data = List<int>.generate(256, (index) => index);
      final transport = _ScriptedTransport([
        for (var offset = 0; offset < data.length; offset += 32)
          _fragment(offset, data.sublist(offset, offset + 32)),
        [..._fragment(256, []), ...List.filled(32, 0xFF)],
      ]);
      expect(await DdcCiTableReader(transport).read(0x78), data);
      expect(transport.requests.last, [
        0x51,
        0x84,
        0xE2,
        0x78,
        0x01,
        0x00,
        0x20,
      ]);
    },
  );

  test(
    'retries a Null Message at the same offset and accepts a real empty table',
    () async {
      final transport = _ScriptedTransport([
        [0x6E, 0x80, 0xBE],
        _fragment(0, []),
      ]);
      expect(await DdcCiTableReader(transport).read(0x78), isEmpty);
      expect(transport.requests, hasLength(2));
      expect(transport.requests[0], transport.requests[1]);
    },
  );

  test(
    'stops after the initial request and three Null Message retries',
    () async {
      final transport = _ScriptedTransport(
        List.generate(4, (_) => [0x6E, 0x80, 0xBE]),
      );
      await expectLater(
        DdcCiTableReader(transport).read(0x78),
        throwsStateError,
      );
      expect(transport.requests, hasLength(4));
    },
  );

  test('rejects stale offsets, wrong opcodes, short headers and oversized fragments', () async {
    for (final invalid in [
      _fragment(0, [9]),
      _fragment(0, []),
      DdcCiCodec.encodeReply([0xE3, 0, 1, 9]),
      DdcCiCodec.encodeReply([0xE4, 0]),
      _fragment(1, List.filled(33, 9)),
    ]) {
      final transport = _ScriptedTransport([
        _fragment(0, [1]),
        invalid,
      ]);
      await expectLater(
        DdcCiTableReader(transport).read(0x78),
        throwsFormatException,
      );
      expect(transport.requests, hasLength(2));
    }
  });

  test('rejects corrupt frames and enforces the total byte limit', () async {
    final corrupt = _fragment(0, [1]);
    corrupt[corrupt.length - 1] ^= 1;
    await expectLater(
      DdcCiTableReader(_ScriptedTransport([corrupt])).read(0x78),
      throwsFormatException,
    );

    final transport = _ScriptedTransport([
      _fragment(0, [1, 2]),
      _fragment(2, [3, 4]),
    ]);
    await expectLater(
      DdcCiTableReader(transport).read(0x78, maxBytes: 3),
      throwsFormatException,
    );
    expect(transport.requests, hasLength(2));
  });

  test(
    'checks inputs before transport and propagates a transport failure',
    () async {
      final transport = _ScriptedTransport([]);
      final reader = DdcCiTableReader(transport);
      await expectLater(reader.read(0x100), throwsRangeError);
      await expectLater(reader.read(0x78, maxBytes: 0x10000), throwsRangeError);
      expect(transport.requests, isEmpty);
      await expectLater(reader.read(0x78), throwsA(isA<TimeoutException>()));
      expect(transport.requests, hasLength(1));
    },
  );
}

Uint8List _fragment(int offset, List<int> data) =>
    DdcCiCodec.encodeReply([0xE4, offset >> 8, offset & 0xFF, ...data]);

class _ScriptedTransport implements DdcCiTransport {
  _ScriptedTransport(this.replies);

  final List<List<int>> replies;
  final requests = <List<int>>[];

  @override
  Future<Uint8List> exchange(
    Uint8List request, {
    required int address,
    required int maxReplyBytes,
    required Duration responseDelay,
  }) async {
    expect(address, 0x37);
    expect(maxReplyBytes, 38);
    expect(responseDelay, const Duration(milliseconds: 50));
    final index = requests.length;
    requests.add(request.toList());
    if (index >= replies.length) {
      throw TimeoutException('No simulated response');
    }
    return Uint8List.fromList(replies[index]);
  }
}
