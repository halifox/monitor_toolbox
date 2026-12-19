import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/ddc_ci_codec.dart';

void main() {
  test('encodes and decodes Get VCP and Set VCP request frames', () {
    expect(DdcCiCodec.i2cAddress, 0x37);
    expect(DdcCiCodec.encodeRequest([0x01, 0x10]), [
      0x51,
      0x82,
      0x01,
      0x10,
      0xAC,
    ]);
    expect(DdcCiCodec.encodeRequest([0x03, 0x10, 0x00, 0x32]), [
      0x51,
      0x84,
      0x03,
      0x10,
      0x00,
      0x32,
      0x9A,
    ]);
    expect(DdcCiCodec.decodeRequest([0x51, 0x82, 0x01, 0x10, 0xAC]), [
      0x01,
      0x10,
    ]);
  });

  test('uses the virtual host address for the standard self-test reply and Null Message', () {
    const reply = [0x6E, 0x82, 0xA1, 0x00, 0x1D];
    const nullMessage = [0x6E, 0x80, 0xBE];
    expect(DdcCiCodec.encodeReply([0xA1, 0]), reply);
    expect(DdcCiCodec.decodeReply(reply), [0xA1, 0]);
    expect(DdcCiCodec.encodeReply([]), nullMessage);
    expect(DdcCiCodec.decodeReply(nullMessage), isEmpty);
  });

  test(
    'rejects wrong source, invalid protocol bit, truncation and bad checksum',
    () {
      for (final malformed in [
        [0x6F, 0x82, 0xA1, 0x00, 0x1D],
        [0x6E, 0x02, 0xA1, 0x00, 0x9D],
        [0x6E, 0x82, 0xA1, 0x1D],
        [0x6E, 0x82, 0xA1, 0x00, 0x1C],
        [0x6E, 0x82, 0x1A1, 0x00, 0x1D],
      ]) {
        expect(() => DdcCiCodec.decodeReply(malformed), throwsFormatException);
      }
    },
  );

  test('only ignores bytes beyond the checksum when explicitly requested', () {
    const padded = [0x6E, 0x82, 0xA1, 0x00, 0x1D, 0xFF, 0x00];
    expect(() => DdcCiCodec.decodeReply(padded), throwsFormatException);
    expect(DdcCiCodec.decodeReply(padded, allowTrailingBytes: true), [0xA1, 0]);
    expect(
      () => DdcCiCodec.decodeReply([
        0x6E,
        0x82,
        0xA1,
        0x00,
        0x1C,
        0x1D,
      ], allowTrailingBytes: true),
      throwsFormatException,
    );
  });

  test(
    'enforces opcode and byte limits without silently truncating inputs',
    () {
      final maximumPayload = List<int>.filled(127, 0xFF);
      expect(
        DdcCiCodec.decodeRequest(DdcCiCodec.encodeRequest(maximumPayload)),
        maximumPayload,
      );
      expect(() => DdcCiCodec.encodeRequest([]), throwsArgumentError);
      expect(
        () => DdcCiCodec.decodeRequest([0x51, 0x80, 0xBF]),
        throwsFormatException,
      );
      expect(() => DdcCiCodec.encodeRequest([0x100]), throwsRangeError);
      expect(
        () => DdcCiCodec.encodeReply(List.filled(128, 0)),
        throwsRangeError,
      );
    },
  );
}
