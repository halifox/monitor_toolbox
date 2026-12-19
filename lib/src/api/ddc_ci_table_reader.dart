import 'dart:typed_data';

import 'ddc_ci_codec.dart';

/// Raw request/reply exchange on one physical display connection.
abstract interface class DdcCiTransport {
  /// Writes [request] to the 7-bit I²C [address], waits [responseDelay] after
  /// writing, then reads up to [maxReplyBytes]. Request and reply buffers
  /// exclude the I²C address byte. The reply may include fixed-read padding.
  Future<Uint8List> exchange(
    Uint8List request, {
    required int address,
    required int maxReplyBytes,
    required Duration responseDelay,
  });
}

/// Reads a VCP table over DDC/CI 1.1. The caller must keep the physical
/// connection exclusive until the entire table read completes.
class DdcCiTableReader {
  const DdcCiTableReader(this.transport);

  final DdcCiTransport transport;

  static const _readRequest = 0xE2;
  static const _readReply = 0xE4;
  static const _fragmentHeader = 3; // Opcode and two-byte offset.
  static const _maxFragmentBytes = 32;
  static const _maxReplyBytes = 3 + _fragmentHeader + _maxFragmentBytes;
  static const _responseDelay = Duration(milliseconds: 50);
  static const _maxAttempts = 4; // One request and three Null Message retries.
  static const _maxOffset = 0xFFFF;

  Future<Uint8List> read(int code, {int maxBytes = _maxOffset}) async {
    RangeError.checkValueInInterval(code, 0, 0xFF, 'code');
    RangeError.checkValueInInterval(maxBytes, 0, _maxOffset, 'maxBytes');

    final table = BytesBuilder(copy: false);
    while (true) {
      final offset = table.length;
      final payload = await _readFragment(code, offset);
      final fragmentSize = payload.length - _fragmentHeader;
      if (fragmentSize == 0) return table.takeBytes();
      if (offset + fragmentSize > maxBytes) {
        throw FormatException('DDC/CI table exceeds the $maxBytes-byte limit');
      }
      table.add(Uint8List.sublistView(payload, _fragmentHeader));
    }
  }

  Future<Uint8List> _readFragment(int code, int offset) async {
    // E2, VCP code and the two offset bytes form a four-byte payload.
    final request = DdcCiCodec.encodeRequest([
      _readRequest,
      code,
      offset >> 8,
      offset & 0xFF,
    ]);
    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      final reply = await transport.exchange(
        request,
        address: DdcCiCodec.i2cAddress,
        maxReplyBytes: _maxReplyBytes,
        responseDelay: _responseDelay,
      );
      final payload = DdcCiCodec.decodeReply(reply, allowTrailingBytes: true);
      if (payload.isEmpty) continue; // Null Message, not the end of a table.

      if (payload.first != _readReply ||
          payload.length < _fragmentHeader ||
          payload.length > _fragmentHeader + _maxFragmentBytes) {
        throw const FormatException('Invalid DDC/CI table reply');
      }
      final replyOffset = (payload[1] << 8) | payload[2];
      if (replyOffset != offset) {
        throw FormatException(
          'Unexpected DDC/CI table offset $replyOffset; expected $offset',
        );
      }
      return payload;
    }

    throw StateError(
      'No DDC/CI table reply at offset $offset after $_maxAttempts attempts',
    );
  }
}
