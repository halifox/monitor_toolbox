import '../backend/display_backend.dart';
import 'display_profile.dart';

const profileControlCodes = {0x10, 0x12, 0x62};

Future<List<String>> applyScene(
  DisplayBackend backend,
  DisplayProfile scene,
  List<DisplayDevice> devices, {
  required bool Function() isCurrent,
  Set<String>? targets,
}) async {
  final results = <String>[];
  for (final entry in scene.deviceFeatures.entries) {
    if (!isCurrent()) break;
    if (targets != null && !targets.contains(entry.key)) continue;
    final device = uniqueProfileTarget(devices, entry.key);
    if (device == null) {
      results.add('${entry.key} · unavailable or ambiguous');
      continue;
    }
    final controls = await applyProfileControls(
      backend,
      device,
      entry.value,
      isCurrent: isCurrent,
    );
    for (final control in controls.entries) {
      results.add(
        '${device.displayName} · 0x${control.key.toRadixString(16)} · ${control.value.message}',
      );
    }
  }
  if (!isCurrent()) results.add('Display connection changed');
  return results;
}

DisplayDevice? uniqueProfileTarget(
  Iterable<DisplayDevice> devices,
  String persistentId,
) {
  final matching = devices.where(
    (device) =>
        device.connection == DisplayConnectionState.connected &&
        device.persistentId == persistentId,
  );
  return matching.length == 1 ? matching.single : null;
}

Future<Map<int, DisplayOperationResult>> applyProfileControls(
  DisplayBackend backend,
  DisplayDevice target,
  Map<int, int> controls, {
  required bool Function() isCurrent,
}) async {
  final results = <int, DisplayOperationResult>{};
  for (final entry in controls.entries) {
    if (!profileControlCodes.contains(entry.key)) continue;
    if (!isCurrent()) break;
    try {
      final current = await backend.readFeature(target, entry.key);
      if (!isCurrent()) break;
      results[entry.key] = await backend.writeFeature(
        target,
        entry.key,
        entry.value,
        maximum: current.maximumValue,
      );
    } catch (error) {
      results[entry.key] = DisplayOperationResult(
        status: DisplayOperationStatus.failed,
        message: 'Could not read the target control',
        error: error,
      );
    }
  }
  return results;
}
