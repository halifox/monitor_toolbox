import 'package:fluent_ui/fluent_ui.dart';

FluentThemeData monitorTheme(Brightness brightness, Color seed) =>
    FluentThemeData(
      brightness: brightness,
      accentColor: seed.toAccentColor(),
      fontFamily: 'Segoe UI',
    );
