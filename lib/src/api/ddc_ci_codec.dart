import 'dart:typed_data';

/// DDC/CI 1.1 framing with the standard host and display addresses.
///
/// The frames exclude the I²C address byte, which the transport supplies
/// separately. The first byte in a frame is the DDC/CI source address.
abstract final class DdcCiCodec {
  static const i2cAddress = 0x37;
  static const _hostSource = 0x51;
  static const _displaySource = 0x6E;
  static const _virtualHostAddress = 0x50;
  static const _protocolFlag = 0x80;
  static const _lengthMask = 0x7F;

  static Uint8List encodeRequest(List<int> payload) {
    if (payload.isEmpty) {
      throw ArgumentError('A DDC/CI request needs an opcode');
    }
    return _encode(payload, _hostSource, _displaySource);
  }

  /// An empty reply payload encodes the DDC/CI Null Message.
  static Uint8List encodeReply(List<int> payload) =>
      _encode(payload, _displaySource, _virtualHostAddress);

  static Uint8List decodeRequest(List<int> frame) {
    final payload = _decode(frame, _hostSource, _displaySource);
    if (payload.isEmpty) throw const FormatException('Missing DDC/CI opcode');
    return payload;
  }

  /// Fixed-size I²C reads can opt in to ignoring bytes after the checksum.
  static Uint8List decodeReply(
    List<int> frame, {
    bool allowTrailingBytes = false,
  }) => _decode(
    frame,
    _displaySource,
    _virtualHostAddress,
    allowTrailingBytes: allowTrailingBytes,
  );

  static Uint8List _encode(List<int> payload, int source, int checksumAddress) {
    RangeError.checkValueInInterval(
      payload.length,
      0,
      _lengthMask,
      'payload length',
    );
    final frame = Uint8List(payload.length + 3);
    frame[0] = source;
    frame[1] = _protocolFlag | payload.length;
    var checksum = checksumAddress ^ frame[0] ^ frame[1];
    for (var index = 0; index < payload.length; index++) {
      final byte = RangeError.checkValueInInterval(
        payload[index],
        0,
        0xFF,
        'payload byte',
      );
      frame[index + 2] = byte;
      checksum ^= byte;
    }
    frame[frame.length - 1] = checksum;
    return frame;
  }

  static Uint8List _decode(
    List<int> frame,
    int source,
    int checksumAddress, {
    bool allowTrailingBytes = false,
  }) {
    if (frame.length < 3) throw const FormatException('Truncated DDC/CI frame');
    if (frame[0] != source) {
      throw const FormatException('Unexpected DDC/CI source address');
    }
    final length = frame[1];
    if (length < _protocolFlag || length > 0xFF) {
      throw const FormatException('Invalid DDC/CI length byte');
    }
    final frameLength = (length & _lengthMask) + 3;
    if (frame.length < frameLength ||
        (!allowTrailingBytes && frame.length != frameLength)) {
      throw const FormatException('DDC/CI frame length mismatch');
    }

    var checksum = checksumAddress;
    for (var index = 0; index < frameLength; index++) {
      final byte = frame[index];
      if (byte < 0 || byte > 0xFF) {
        throw const FormatException('Invalid byte in DDC/CI frame');
      }
      checksum ^= byte;
    }
    if (checksum != 0) throw const FormatException('DDC/CI checksum mismatch');
    return Uint8List.fromList(frame.sublist(2, frameLength - 1));
  }
}
