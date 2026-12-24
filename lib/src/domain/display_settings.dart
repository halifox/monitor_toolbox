enum VcpControlMode { standard, probe, force }

enum ThemePreference { system, light, dark }

enum ConfirmationPolicy { dangerousOnly, everyWrite, never }

class ToolboxSettings {
  const ToolboxSettings({
    this.developer = false,
    this.force = false,
    this.seed = 0xff405bb9,
    this.language = 'system',
    this.theme = ThemePreference.system,
    this.refreshIntervalSeconds = 5,
    this.autoReadAfterWrite = true,
    this.confirmation = ConfirmationPolicy.dangerousOnly,
    this.hideSensitiveReportData = true,
    this.favoriteProfileId = '',
  });

  VcpControlMode get mode => !developer
      ? VcpControlMode.standard
      : force
      ? VcpControlMode.force
      : VcpControlMode.probe;
  final bool developer;
  final bool force;
  final int seed;
  final String language;
  final ThemePreference theme;
  final int refreshIntervalSeconds;
  final bool autoReadAfterWrite;
  final ConfirmationPolicy confirmation;
  final bool hideSensitiveReportData;
  final String favoriteProfileId;

  ToolboxSettings copyWith({
    bool? developer,
    bool? force,
    int? seed,
    String? language,
    ThemePreference? theme,
    int? refreshIntervalSeconds,
    bool? autoReadAfterWrite,
    ConfirmationPolicy? confirmation,
    bool? hideSensitiveReportData,
    String? favoriteProfileId,
  }) => ToolboxSettings(
    developer: developer ?? this.developer,
    force: force ?? this.force,
    seed: seed ?? this.seed,
    language: language ?? this.language,
    theme: theme ?? this.theme,
    refreshIntervalSeconds:
        refreshIntervalSeconds ?? this.refreshIntervalSeconds,
    autoReadAfterWrite: autoReadAfterWrite ?? this.autoReadAfterWrite,
    confirmation: confirmation ?? this.confirmation,
    hideSensitiveReportData:
        hideSensitiveReportData ?? this.hideSensitiveReportData,
    favoriteProfileId: favoriteProfileId ?? this.favoriteProfileId,
  );
}
