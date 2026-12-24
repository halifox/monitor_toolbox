import 'dart:convert';
import 'dart:io';

import '../domain/display_profile.dart';

/// Platform-neutral profile storage contract. Desktop adapters can persist this
/// JSON in the app data directory while previews use the in-memory adapter.
abstract interface class ProfileStore {
  Future<List<DisplayProfile>> load();
  Future<void> save(List<DisplayProfile> profiles);
}

class FileProfileStore implements ProfileStore {
  const FileProfileStore(this.file);

  final File file;

  @override
  Future<List<DisplayProfile>> load() async {
    if (!await file.exists()) return [];
    final decoded = jsonDecode(await file.readAsString()) as List;
    return [
      for (final item in decoded)
        DisplayProfile.fromJson((item as Map).cast<String, Object?>()),
    ];
  }

  @override
  Future<void> save(List<DisplayProfile> profiles) async {
    await file.parent.create(recursive: true);
    final temporary = await file.parent.createTemp('profiles-');
    try {
      final pending = File('${temporary.path}/profiles.json');
      await pending.writeAsString(
        jsonEncode([for (final profile in profiles) profile.toJson()]),
        flush: true,
      );
      await pending.rename(file.path);
    } finally {
      await temporary.delete(recursive: true);
    }
  }
}

class MemoryProfileStore implements ProfileStore {
  MemoryProfileStore([Iterable<DisplayProfile> initial = const []])
    : _profiles = [...initial];

  List<DisplayProfile> _profiles;

  @override
  Future<List<DisplayProfile>> load() async => [..._profiles];

  @override
  Future<void> save(List<DisplayProfile> profiles) async {
    _profiles = [...profiles];
  }

  String exportJson() =>
      jsonEncode([for (final profile in _profiles) profile.toJson()]);

  Future<void> importJson(String value) async {
    final decoded = jsonDecode(value) as List;
    await save([
      for (final item in decoded)
        DisplayProfile.fromJson((item as Map).cast<String, Object?>()),
    ]);
  }
}
