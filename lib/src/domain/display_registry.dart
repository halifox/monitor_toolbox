import 'dart:async';

import '../backend/display_backend.dart';

class DisplayRegistry {
  DisplayRegistry([Iterable<DisplayDevice> initial = const []]) {
    _devices.addEntries(initial.map((device) => MapEntry(device.id, device)));
  }

  final Map<String, DisplayDevice> _devices = {};
  final _changes = StreamController<List<DisplayDevice>>.broadcast();

  List<DisplayDevice> get devices => List.unmodifiable(_devices.values);
  Stream<List<DisplayDevice>> get changes => _changes.stream;

  void reconcile(Iterable<DisplayDevice> discovered) {
    final next = <String, DisplayDevice>{};
    for (final device in discovered) {
      final previous = _devices[device.id];
      next[device.id] = device.withAlias(previous?.alias);
    }
    for (final old in _devices.values) {
      if (!next.containsKey(old.id)) {
        next[old.id] = old.withConnection(DisplayConnectionState.disconnected);
      }
    }
    _devices
      ..clear()
      ..addAll(next);
    _publish();
  }

  void setAlias(String id, String? alias) {
    final device = _devices[id];
    if (device == null) return;
    _devices[id] = device.withAlias(alias);
    _publish();
  }

  void markReconnecting(String id) {
    final device = _devices[id];
    if (device == null) return;
    _devices[id] = device.withConnection(DisplayConnectionState.reconnecting);
    _publish();
  }

  void _publish() => _changes.add(devices);

  Future<void> dispose() => _changes.close();
}

extension on DisplayDevice {
  DisplayDevice withConnection(DisplayConnectionState value) => DisplayDevice(
    id: id,
    name: name,
    alias: alias,
    logicalHandle: logicalHandle,
    physicalHandle: physicalHandle,
    connection: value,
    backend: backend,
    edid: edid,
  );
}
