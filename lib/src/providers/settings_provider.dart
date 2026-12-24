import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/display_settings.dart';
export '../domain/display_settings.dart';

final settingsFileProvider = Provider<File?>((_) => null);

File desktopSettingsFile() {
  final root = Platform.environment['APPDATA']!;
  return File('$root/MonitorToolbox/settings.json');
}

final controlModeProvider = Provider(
  (ref) =>
      ref.watch(toolboxSettingsProvider.select((settings) => settings.mode)),
);

final toolboxSettingsProvider =
    NotifierProvider<ToolboxSettingsController, ToolboxSettings>(
      ToolboxSettingsController.new,
    );

class ToolboxSettingsController extends Notifier<ToolboxSettings> {
  @override
  ToolboxSettings build() {
    final file = ref.watch(settingsFileProvider);
    if (file == null || !file.existsSync()) return const ToolboxSettings();
    try {
      final data = jsonDecode(file.readAsStringSync()) as Map;
      return ToolboxSettings(
        developer: data['developer'] == true,
        force: data['force'] == true,
        theme:
            ThemePreference.values
                .where((v) => v.name == data['theme'])
                .firstOrNull ??
            ThemePreference.system,
        language: const ['zh', 'en'].contains(data['language'])
            ? data['language'] as String
            : 'system',
        seed: data['seed'] as int? ?? 0xff405bb9,
        autoReadAfterWrite: data['readBack'] != false,
        favoriteProfileId: data['favoriteProfileId'] as String? ?? '',
      );
    } catch (_) {
      return const ToolboxSettings();
    }
  }

  void update(ToolboxSettings Function(ToolboxSettings current) change) {
    final next = change(state);
    final file = ref.read(settingsFileProvider);
    if (file != null) {
      file.parent.createSync(recursive: true);
      final temp = File('${file.path}.tmp');
      temp.writeAsStringSync(
        jsonEncode({
          'developer': next.developer,
          'force': next.force,
          'language': next.language,
          'theme': next.theme.name,
          'seed': next.seed,
          'readBack': next.autoReadAfterWrite,
          'favoriteProfileId': next.favoriteProfileId,
        }),
        flush: true,
      );
      temp.renameSync(file.path);
    }
    state = next;
  }
}
