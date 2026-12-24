import 'package:fluent_ui/fluent_ui.dart';

import 'dart:io';

import 'src/providers/profile_providers.dart';
import 'src/cli.dart';
import 'src/providers/settings_provider.dart';
import 'src/storage/profile_store.dart';
import 'src/theme.dart';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/src/widgets/toolbox_shell.dart';

import 'l10n/app_localizations.dart';

Future<void> main(List<String> arguments) async {
  final settingsFile = desktopSettingsFile();
  final overrides = [
    settingsFileProvider.overrideWithValue(settingsFile),
    profileStoreProvider.overrideWithValue(
      FileProfileStore(File('${settingsFile.parent.path}/profiles.json')),
    ),
  ];
  if (arguments.firstOrNull == '--cli') {
    debugPrint = (message, {wrapWidth}) {};
    WidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer(overrides: overrides);
    final code = await runCli(container, arguments.skip(1).toList());
    container.dispose();
    exit(code);
  }
  runApp(ProviderScope(overrides: overrides, child: const MonitorToolboxApp()));
}

class MonitorToolboxApp extends ConsumerWidget {
  const MonitorToolboxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(toolboxSettingsProvider);
    final seed = Color(settings.seed);
    return FluentApp(
      debugShowCheckedModeBanner: false,
      title: 'Monitor Toolbox',
      theme: monitorTheme(Brightness.light, seed),
      darkTheme: monitorTheme(Brightness.dark, seed),
      themeMode: switch (settings.theme) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      },
      locale: settings.language == 'system' ? null : Locale(settings.language),
      localizationsDelegates: const [AppLocalizations.delegate],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const ToolboxShell(),
    );
  }
}
