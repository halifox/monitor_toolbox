/// Access and transport rules for the MCCS features exposed by the application.
enum VcpAccess { readOnly, readWrite, writeOnly, table }

VcpAccess vcpAccess(int code, {String? version}) {
  final major = int.tryParse(version?.split('.').first ?? '');
  return switch (code) {
    0x73 ||
    0x74 ||
    0x75 ||
    0x76 ||
    0x78 ||
    0xC3 ||
    0xCF ||
    0xD2 => VcpAccess.table,
    0x60 || 0xD0 when major == 3 => VcpAccess.table,
    0xA4 when major == 3 || version == '2.2' => VcpAccess.table,
    0xB4 when version != '2.1' => VcpAccess.table,
    0x82 || 0x84 || 0xDE when version == '2.0' => VcpAccess.writeOnly,
    0x01 ||
    0x04 ||
    0x05 ||
    0x06 ||
    0x08 ||
    0x0A ||
    0x8B ||
    0xA2 ||
    0xB0 => VcpAccess.writeOnly,
    0x0B ||
    0x52 ||
    0xAA ||
    0xAC ||
    0xAE ||
    0xB2 ||
    0xB6 ||
    0xB7 ||
    0xC0 ||
    0xC2 ||
    0xC6 ||
    0xCE ||
    0xC8 ||
    0xC9 ||
    0xDF => VcpAccess.readOnly,
    _ => VcpAccess.readWrite,
  };
}
