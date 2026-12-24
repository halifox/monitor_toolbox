import 'package:material_3_expressive/material_3_expressive.dart';

import 'src/providers/settings_provider.dart';
import 'src/theme.dart';

import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/src/widgets/toolbox_shell.dart';

import 'l10n/app_localizations.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        settingsFileProvider.overrideWithValue(desktopSettingsFile()),
      ],
      child: const MonitorToolboxApp(),
    ),
  );
}

class MonitorToolboxApp extends ConsumerWidget {
  const MonitorToolboxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(toolboxSettingsProvider);
    final seed = Color(settings.seed);
    return MaterialApp(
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
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => M3ETheme(
        data: monitorExpressiveTheme(Theme.of(context)),
        child: child!,
      ),
      home: const ToolboxShell(),
    );
  }
}
