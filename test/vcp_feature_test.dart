import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/api/vcp_feature.dart';

void main() {
  test('preserves distinct MCCS permissions and table operations', () {
    expect(vcpAccess(0x04), VcpAccess.writeOnly);
    expect(vcpAccess(0x05), VcpAccess.writeOnly);
    expect(vcpAccess(0xB0), VcpAccess.writeOnly);
    expect(vcpAccess(0xDF), VcpAccess.readOnly);
    expect(vcpAccess(0x10), VcpAccess.readWrite);
    expect(vcpAccess(0x78), VcpAccess.table);
    expect(vcpAccess(0x60, version: '2.2'), VcpAccess.readWrite);
    expect(vcpAccess(0x60, version: '3.0'), VcpAccess.table);
    expect(vcpAccess(0xA4, version: '2.2a'), VcpAccess.table);
    expect(vcpAccess(0xE0), VcpAccess.unsupported);
  });
}
