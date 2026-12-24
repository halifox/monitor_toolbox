import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/domain/display_profile.dart';
import 'package:monitor_toolbox/src/providers/profile_providers.dart';
import 'package:monitor_toolbox/src/storage/profile_store.dart';

void main() {
  test(
    'queued edits preserve saved profiles and scene triggers on reopen',
    () async {
      final folder = await Directory.systemTemp.createTemp('monitor-profiles-');
      addTearDown(() => folder.delete(recursive: true));
      final store = FileProfileStore(File('${folder.path}/profiles.json'));
      const original = DisplayProfile(
        id: 'original',
        name: 'Original',
        version: 1,
        features: {0x10: 40},
      );
      await store.save([original]);
      final container = ProviderContainer(
        overrides: [profileStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      final controller = container.read(profilesProvider.notifier);
      const scene = DisplayProfile(
        id: 'night',
        name: 'Night',
        version: 2,
        mode: 'scene',
        features: {},
        dailyMinute: 1320,
        onReconnect: true,
        deviceFeatures: {
          'ABC:101': {0x10: 25},
          'ABC:102': {0x62: 12},
        },
      );
      const other = DisplayProfile(
        id: 'new',
        name: 'New',
        version: 1,
        features: {0x10: 60},
      );
      await Future.wait([
        controller.saveProfile(scene),
        controller.saveProfile(other),
      ]);
      final loaded = await FileProfileStore(store.file).load();
      expect(loaded.map((item) => item.id), ['original', 'night', 'new']);
      expect(loaded[1].toJson(), scene.toJson());
    },
  );
}
