import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/display_profile.dart';
import '../storage/profile_store.dart';

final profileStoreProvider = Provider<ProfileStore>(
  (ref) => MemoryProfileStore(),
);

final profilesProvider =
    AsyncNotifierProvider<ProfilesController, List<DisplayProfile>>(
      ProfilesController.new,
    );

class ProfilesController extends AsyncNotifier<List<DisplayProfile>> {
  Future<void> _pending = Future.value();

  @override
  Future<List<DisplayProfile>> build() => ref.read(profileStoreProvider).load();

  Future<void> _mutate(void Function(List<DisplayProfile>) update) {
    final result = _pending.then((_) async {
      if (!ref.mounted) return;
      final current = [...await future];
      if (!ref.mounted) return;
      update(current);
      await ref.read(profileStoreProvider).save(current);
      if (ref.mounted) state = AsyncData(current);
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> saveProfile(DisplayProfile profile) => _mutate((current) {
    final index = current.indexWhere((item) => item.id == profile.id);
    if (index == -1) {
      current.add(profile);
    } else {
      current[index] = profile;
    }
  });

  Future<void> deleteProfile(String id) =>
      _mutate((current) => current.removeWhere((item) => item.id == id));

  Future<void> duplicateProfile(String id) async {
    final source = (state.asData?.value ?? const <DisplayProfile>[])
        .where((item) => item.id == id)
        .firstOrNull;
    if (source == null) return;
    await saveProfile(
      DisplayProfile(
        id: '${source.id}-copy-${DateTime.now().microsecondsSinceEpoch}',
        name: '${source.name} copy',
        version: source.version,
        features: Map<int, int>.from(source.features),
        deviceIds: [...source.deviceIds],
        mode: source.mode,
        deviceFeatures: source.deviceFeatures,
      ),
    );
  }

  Future<void> renameProfile(String id, String name) async {
    final source = (state.asData?.value ?? const <DisplayProfile>[])
        .where((item) => item.id == id)
        .firstOrNull;
    if (source == null || name.trim().isEmpty) return;
    await saveProfile(
      DisplayProfile(
        id: source.id,
        name: name.trim(),
        version: source.version,
        features: source.features,
        deviceIds: source.deviceIds,
        mode: source.mode,
        deviceFeatures: source.deviceFeatures,
        dailyMinute: source.dailyMinute,
        onReconnect: source.onReconnect,
      ),
    );
  }
}
