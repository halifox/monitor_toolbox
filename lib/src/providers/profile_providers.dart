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
  @override
  Future<List<DisplayProfile>> build() => ref.read(profileStoreProvider).load();

  Future<void> saveProfile(DisplayProfile profile) async {
    final current = [...(state.asData?.value ?? const <DisplayProfile>[])];
    final index = current.indexWhere((item) => item.id == profile.id);
    if (index == -1) {
      current.add(profile);
    } else {
      current[index] = profile;
    }
    state = const AsyncLoading();
    await ref.read(profileStoreProvider).save(current);
    state = AsyncData(current);
  }

  Future<void> deleteProfile(String id) async {
    final current = [...(state.asData?.value ?? const <DisplayProfile>[])]
      ..removeWhere((item) => item.id == id);
    await ref.read(profileStoreProvider).save(current);
    state = AsyncData(current);
  }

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
      ),
    );
  }
}
