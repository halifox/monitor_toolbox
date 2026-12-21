import 'dart:convert';

import '../domain/display_profile.dart';

/// Platform-neutral profile storage contract. Desktop adapters can persist this
/// JSON in the app data directory while previews use the in-memory adapter.
abstract interface class ProfileStore {
  Future<List<DisplayProfile>> load();
  Future<void> save(List<DisplayProfile> profiles);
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
