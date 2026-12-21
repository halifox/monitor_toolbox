import 'dart:convert';

class DisplayProfile {
  const DisplayProfile({
    required this.id,
    required this.name,
    required this.version,
    required this.features,
    this.deviceIds = const [],
    this.mode = 'custom',
  });

  final String id;
  final String name;
  final int version;
  final Map<int, int> features;
  final List<String> deviceIds;
  final String mode;

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'version': version,
    'features': {
      for (final entry in features.entries)
        '0x${entry.key.toRadixString(16)}': entry.value,
    },
    'deviceIds': deviceIds,
    'mode': mode,
  };

  String encode() => jsonEncode(toJson());

  factory DisplayProfile.fromJson(Map<String, Object?> json) {
    final raw = json['features'] as Map? ?? const {};
    return DisplayProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Profile',
      version: (json['version'] as num?)?.toInt() ?? 1,
      features: {
        for (final entry in raw.entries)
          int.parse(entry.key.toString().replaceFirst('0x', ''), radix: 16):
              (entry.value as num).toInt(),
      },
      deviceIds: [
        for (final id in (json['deviceIds'] as List? ?? const []))
          id.toString(),
      ],
      mode: json['mode'] as String? ?? 'custom',
    );
  }
}
