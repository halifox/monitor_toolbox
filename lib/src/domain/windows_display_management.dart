enum DisplayOrientation {
  landscape,
  portrait,
  landscapeFlipped,
  portraitFlipped,
}

class WindowsDisplayState {
  const WindowsDisplayState({
    required this.deviceId,
    required this.width,
    required this.height,
    required this.refreshRate,
    required this.orientation,
    required this.isPrimary,
    required this.scalePercent,
    required this.hdrEnabled,
  });

  final String deviceId;
  final int width;
  final int height;
  final int refreshRate;
  final DisplayOrientation orientation;
  final bool isPrimary;
  final int scalePercent;
  final bool hdrEnabled;

  WindowsDisplayState copyWith({
    int? width,
    int? height,
    int? refreshRate,
    DisplayOrientation? orientation,
    bool? isPrimary,
    int? scalePercent,
    bool? hdrEnabled,
  }) => WindowsDisplayState(
    deviceId: deviceId,
    width: width ?? this.width,
    height: height ?? this.height,
    refreshRate: refreshRate ?? this.refreshRate,
    orientation: orientation ?? this.orientation,
    isPrimary: isPrimary ?? this.isPrimary,
    scalePercent: scalePercent ?? this.scalePercent,
    hdrEnabled: hdrEnabled ?? this.hdrEnabled,
  );
}

class DisplayModeChangeResult {
  const DisplayModeChangeResult({
    required this.applied,
    required this.verified,
    required this.message,
    this.restored = false,
  });

  final bool applied;
  final bool verified;
  final String message;
  final bool restored;
}
