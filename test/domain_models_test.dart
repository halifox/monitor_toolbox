import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/domain/diagnostic_report.dart';
import 'package:monitor_toolbox/src/domain/display_profile.dart';
import 'package:monitor_toolbox/src/storage/profile_store.dart';

void main() {
  test('profile JSON round trip preserves feature values and targets', () {
    const profile = DisplayProfile(
      id: 'gaming',
      name: 'Gaming',
      version: 1,
      features: {0x10: 80, 0x12: 70},
      deviceIds: ['display-a'],
      mode: 'game',
    );
    final restored = DisplayProfile.fromJson(profile.toJson());
    expect(restored.id, profile.id);
    expect(restored.features, profile.features);
    expect(restored.deviceIds, profile.deviceIds);
  });

  test('memory store imports and exports profiles', () async {
    final store = MemoryProfileStore();
    await store.importJson(
      '[{"id":"night","name":"Night","version":1,"features":{"0x10":20}}]',
    );
    expect((await store.load()).single.name, 'Night');
    expect(store.exportJson(), contains('night'));
  });

  test('diagnostic report redacts device identifiers by default', () {
    final report = DiagnosticReport(
      deviceId: 'SERIAL-1234',
      createdAt: DateTime.utc(2026, 1, 1),
      checks: [
        DiagnosticCheck(
          id: 'connection',
          title: 'Connection',
          level: DiagnosticLevel.pass,
          message: 'Connected',
        ),
      ],
    );
    expect(report.toJsonText(), contains('SE…34'));
    expect(report.toText(), contains('[PASS] Connection'));
  });
}
