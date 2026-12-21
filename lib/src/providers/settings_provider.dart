import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/display_settings.dart';

final toolboxSettingsProvider =
    NotifierProvider<ToolboxSettingsController, ToolboxSettings>(
      ToolboxSettingsController.new,
    );

class ToolboxSettingsController extends Notifier<ToolboxSettings> {
  @override
  ToolboxSettings build() => const ToolboxSettings();

  void update(ToolboxSettings Function(ToolboxSettings current) change) {
    state = change(state);
  }
}
