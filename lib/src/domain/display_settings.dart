enum ThemePreference { system, light, dark }

enum ConfirmationPolicy { dangerousOnly, everyWrite, never }

class ToolboxSettings {
  const ToolboxSettings({
    this.language = 'system',
    this.theme = ThemePreference.system,
    this.refreshIntervalSeconds = 5,
    this.autoReadAfterWrite = true,
    this.confirmation = ConfirmationPolicy.dangerousOnly,
    this.hideSensitiveReportData = true,
    this.simulationMode = false,
  });

  final String language;
  final ThemePreference theme;
  final int refreshIntervalSeconds;
  final bool autoReadAfterWrite;
  final ConfirmationPolicy confirmation;
  final bool hideSensitiveReportData;
  final bool simulationMode;

  ToolboxSettings copyWith({
    String? language,
    ThemePreference? theme,
    int? refreshIntervalSeconds,
    bool? autoReadAfterWrite,
    ConfirmationPolicy? confirmation,
    bool? hideSensitiveReportData,
    bool? simulationMode,
  }) => ToolboxSettings(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    refreshIntervalSeconds:
        refreshIntervalSeconds ?? this.refreshIntervalSeconds,
    autoReadAfterWrite: autoReadAfterWrite ?? this.autoReadAfterWrite,
    confirmation: confirmation ?? this.confirmation,
    hideSensitiveReportData:
        hideSensitiveReportData ?? this.hideSensitiveReportData,
    simulationMode: simulationMode ?? this.simulationMode,
  );
}
