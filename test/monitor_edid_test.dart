import 'dart:typed_data';

import 'package:monitor_toolbox/src/api/edid_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/monitor_edid.dart';

void main() {
  const first = r'\\?\DISPLAY#MODEL123#INSTANCE_A#{monitor}';
  const second = r'\\?\DISPLAY#MODEL123#INSTANCE_B#{monitor}';

  test('preserves the specific instance path for identical models', () {
    expect(uniqueMonitorInterface([first]), first);
    expect(uniqueMonitorInterface([second]), second);
    expect(uniqueMonitorInterface([first, second]), isNull);
  });

  test('ignores empty paths and deduplicates equivalent device interfaces', () {
    expect(uniqueMonitorInterface(['']), isNull);
    expect(
      uniqueMonitorInterface([first, '', first.toLowerCase()])?.toLowerCase(),
      first.toLowerCase(),
    );
  });

  test('keeps extension bytes and reports the detailed timing once', () {
    final bytes = Uint8List(256);
    bytes[1] = 255;
    bytes[126] = 1;
    bytes[255] = 0xAB;
    // 148.5 MHz, 2200 x 1125 total, 1920 x 1080 active.
    bytes.setAll(54, [0x02, 0x3A, 0x80, 0x18, 0x71, 0x38, 0x2D, 0x40]);
    final info = EdidInfo.parse(bytes)!;
    expect(info.preferredTiming, '1920x1080 at 60Hz');
    expect(info.rawData.replaceAll(' ', ''), hasLength(512));
    expect(info.rawData, endsWith('AB'));
  });
}
