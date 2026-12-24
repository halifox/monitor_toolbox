import 'dart:convert';

class DisplayProfile {
  const DisplayProfile({
    required this.id,
    required this.name,
    required this.version,
    required this.features,
    this.deviceIds = const [],
    this.mode = 'custom',
    this.deviceFeatures = const {},
    this.dailyMinute,
    this.onReconnect = false,
  });

  final String id;
  final String name;
  final int version;
  final Map<int, int> features;
  final List<String> deviceIds;
  final String mode;
  final Map<String, Map<int, int>> deviceFeatures;
  final int? dailyMinute;
  final bool onReconnect;

  bool get isScene => mode == 'scene';

  static Map<String, int> _encodeFeatures(Map<int, int> features) => {
    for (final entry in features.entries)
      '0x${entry.key.toRadixString(16)}': entry.value,
  };

  static Map<int, int> _decodeFeatures(Object? value) => {
    for (final entry in (value as Map? ?? const {}).entries)
      int.parse(entry.key.toString().replaceFirst('0x', ''), radix: 16):
          (entry.value as num).toInt(),
  };

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'version': version,
    'features': _encodeFeatures(features),
    'deviceIds': deviceIds,
    'mode': mode,
    if (deviceFeatures.isNotEmpty)
      'deviceFeatures': {
        for (final entry in deviceFeatures.entries)
          entry.key: _encodeFeatures(entry.value),
      },
    'dailyMinute': ?dailyMinute,
    if (onReconnect) 'onReconnect': true,
  };

  String encode() => jsonEncode(toJson());

  factory DisplayProfile.fromJson(Map<String, Object?> json) {
    final minute = json['dailyMinute'];
    return DisplayProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Profile',
      version: (json['version'] as num?)?.toInt() ?? 1,
      features: _decodeFeatures(json['features']),
      deviceIds: [
        for (final id in (json['deviceIds'] as List? ?? const []))
          id.toString(),
      ],
      mode: json['mode'] as String? ?? 'custom',
      deviceFeatures: {
        for (final entry
            in (json['deviceFeatures'] as Map? ?? const {}).entries)
          entry.key as String: _decodeFeatures(entry.value),
      },
      dailyMinute: minute is int && minute >= 0 && minute < 1440
          ? minute
          : null,
      onReconnect: json['onReconnect'] == true,
    );
  }
}
