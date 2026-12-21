import 'package:flutter_test/flutter_test.dart';
import 'package:monitor_toolbox/src/domain/display_settings.dart';
import 'package:monitor_toolbox/src/domain/windows_display_management.dart';

void main() {
  test('settings copyWith changes only selected values', () {
    const settings = ToolboxSettings();
    final updated = settings.copyWith(
      theme: ThemePreference.dark,
      simulationMode: true,
    );
    expect(updated.theme, ThemePreference.dark);
    expect(updated.simulationMode, isTrue);
    expect(updated.autoReadAfterWrite, isTrue);
  });

  test('Windows display state can model a verified change', () {
    const state = WindowsDisplayState(
      deviceId: 'display-1',
      width: 1920,
      height: 1080,
      refreshRate: 60,
      orientation: DisplayOrientation.landscape,
      isPrimary: true,
      scalePercent: 100,
      hdrEnabled: false,
    );
    final portrait = state.copyWith(
      orientation: DisplayOrientation.portrait,
      width: 1080,
      height: 1920,
    );
    expect(portrait.orientation, DisplayOrientation.portrait);
    expect(portrait.isPrimary, isTrue);
  });
}
