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
}
