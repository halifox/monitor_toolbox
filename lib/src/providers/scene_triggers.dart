import '../backend/display_backend.dart';
import '../domain/display_profile.dart';
import '../domain/profile_application.dart';

class SceneTriggers {
  Set<String>? _connected;
  final _scheduled = <String, DateTime>{};

  Future<void> check({
    required DisplayBackend backend,
    required List<DisplayProfile> profiles,
    required DateTime now,
    required bool Function() isCurrent,
    required void Function(List<String>) report,
  }) async {
    final scenes = profiles.where((profile) => profile.isScene).toList();
    if (scenes.isEmpty) {
      _connected = null;
      _scheduled.clear();
      return;
    }
    final devices = await backend.enumerateDevices();
    if (!isCurrent()) return;
    final connected = {
      for (final device in devices)
        if (device.persistentId case final id?)
          if (uniqueProfileTarget(devices, id) != null) id,
    };
    final added = _connected == null
        ? <String>{}
        : connected.difference(_connected!);
    _connected = connected;
    final today = DateTime(now.year, now.month, now.day);
    _scheduled.removeWhere((id, date) => date != today);
    for (final scene in scenes) {
      if (!isCurrent()) break;
      final scheduled =
          scene.dailyMinute == now.hour * 60 + now.minute &&
          !_scheduled.containsKey(scene.id);
      final reconnected = scene.onReconnect
          ? added.intersection(scene.deviceFeatures.keys.toSet())
          : <String>{};
      if (!scheduled && reconnected.isEmpty) continue;
      if (scheduled) _scheduled[scene.id] = today;
      final results = await applyScene(
        backend,
        scene,
        devices,
        isCurrent: isCurrent,
        targets: scheduled ? null : reconnected,
      );
      if (results.isNotEmpty) report([scene.name, ...results]);
    }
  }
}
