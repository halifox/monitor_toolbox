import 'dart:convert';
import 'dart:io';

import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'backend/display_backend.dart';
import 'domain/profile_application.dart';
import 'providers.dart';
import 'providers/profile_providers.dart';

Future<int> runCli(ProviderContainer container, List<String> args) async {
  try {
    final backend = container.read(displayBackendProvider);
    final current = container.read(displaySessionProvider).capture();
    Future<List<DisplayDevice>> devices() => backend.enumerateDevices();
    DisplayDevice target(List<DisplayDevice> available, String id) {
      final matches = available.where(
        (item) =>
            item.persistentId == id ||
            item.alias == id ||
            item.displayName == id,
      );
      if (matches.length != 1) {
        throw StateError('Display is unavailable or ambiguous: $id');
      }
      return matches.single;
    }

    Map<String, Object?> result(DisplayOperationResult value) => {
      'status': value.status.name,
      'message': value.message,
      'actualValue': value.actualValue,
      if (value.error != null) 'error': value.error.toString(),
    };
    bool successful(DisplayOperationResult value) =>
        value.status == DisplayOperationStatus.confirmed ||
        value.status == DisplayOperationStatus.sent;

    switch (args) {
      case ['list']:
        stdout.writeln(
          jsonEncode([
            for (final item in await devices())
              {'id': item.persistentId, 'name': item.displayName},
          ]),
        );
      case ['get-brightness', final id]:
        final item = target(await devices(), id);
        final value = await backend.readFeature(item, 0x10);
        stdout.writeln(
          jsonEncode({
            'value': value.currentValue,
            'maximum': value.maximumValue,
          }),
        );
      case ['set-brightness', final id, final percent]:
        final amount = int.tryParse(percent);
        if (amount == null || amount < 0 || amount > 100) {
          throw const FormatException(
            'Brightness percentage must be between 0 and 100',
          );
        }
        final item = target(await devices(), id);
        final previous = await backend.readFeature(item, 0x10);
        if (!current() || previous.maximumValue <= 0) {
          throw StateError('Brightness range or display is unavailable');
        }
        final written = await backend.writeFeature(
          item,
          0x10,
          (previous.maximumValue * amount / 100).round(),
          maximum: previous.maximumValue,
        );
        stdout.writeln(jsonEncode(result(written)));
        if (!successful(written)) return 1;
      case ['apply-profile', final name] || ['apply-profile', final name, _]:
        final profiles = await container.read(profilesProvider.future);
        final profilesMatching = profiles.where(
          (item) => item.id == name || item.name == name,
        );
        if (profilesMatching.length != 1) {
          throw StateError('Profile is unavailable or ambiguous: $name');
        }
        final profile = profilesMatching.single;
        final available = await devices();
        if (profile.isScene && args.length == 3) {
          throw const FormatException(
            'Scenes already define their target displays',
          );
        }
        if (!profile.isScene &&
            args.length == 2 &&
            profile.deviceIds.length != 1) {
          throw const FormatException('Specify a display for this profile');
        }
        final assignments = profile.isScene
            ? profile.deviceFeatures
            : {
                args.length == 3 ? args.last : profile.deviceIds.single:
                    profile.features,
              };
        var failed = assignments.isEmpty;
        final output = <String, Object?>{};
        for (final entry in assignments.entries) {
          if (!current()) throw StateError('Display connection changed');
          try {
            final item = target(available, entry.key);
            if (!profile.isScene &&
                profile.deviceIds.isNotEmpty &&
                !profile.deviceIds.contains(item.persistentId)) {
              throw StateError('Profile belongs to another display');
            }
            final values = await applyProfileControls(
              backend,
              item,
              entry.value,
              isCurrent: current,
            );
            failed |=
                values.isEmpty ||
                values.values.any((value) => !successful(value));
            output[entry.key] = {
              for (final entry in values.entries)
                '0x${entry.key.toRadixString(16)}': result(entry.value),
            };
          } catch (error) {
            failed = true;
            output[entry.key] = {'error': error.toString()};
          }
        }
        stdout.writeln(jsonEncode(output));
        if (failed || !current()) return 1;
      case [] || ['help'] || ['--help']:
        stdout.writeln(
          jsonEncode({
            'commands': [
              'list',
              'get-brightness <display>',
              'set-brightness <display> <percent>',
              'apply-profile <profile> [display]',
            ],
          }),
        );
      default:
        throw const FormatException('Unknown command. Use --cli help');
    }
    return 0;
  } catch (error) {
    stderr.writeln(jsonEncode({'error': error.toString()}));
    return 1;
  }
}
