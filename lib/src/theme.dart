import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

ThemeData monitorTheme(Brightness brightness, Color seed) {
  final colors = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  final base = ThemeData(colorScheme: colors, brightness: brightness);
  final text = base.textTheme;
  final inputRadius = BorderRadius.circular(12);
  return base.copyWith(
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: colors.surface,
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(fontSize: 22),
      headlineSmall: text.headlineSmall?.copyWith(fontSize: 20),
      titleLarge: text.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: text.titleSmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 14),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 13),
      bodySmall: text.bodySmall?.copyWith(fontSize: 12),
      labelLarge: text.labelLarge?.copyWith(fontSize: 13),
    ),
    iconTheme: const IconThemeData(size: 20),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        iconSize: 18,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.all(8),
      ),
    ),
    appBarTheme: AppBarTheme(
      toolbarHeight: 48,
      centerTitle: false,
      scrolledUnderElevation: 0,
      backgroundColor: colors.surface,
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: 1),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      filled: true,
      fillColor: colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: colors.primary),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      minVerticalPadding: 6,
      minLeadingWidth: 20,
      horizontalTitleGap: 10,
    ),
    popupMenuTheme: const PopupMenuThemeData(iconSize: 18),
  );
}

M3EThemeData monitorExpressiveTheme(ThemeData theme) =>
    M3EThemeData.fromMaterial(theme).copyWith(
      listTheme: const M3EListTheme(
        item: M3EListItemTheme(
          horizontalPadding: 10,
          verticalPadding: 5,
          leadingIconTopPadding: 0,
          minHeight: 38,
          twoLineHeight: 48,
          minTarget: 48,
          iconSize: 18,
          gap: 8,
          selectedRadius: 10,
        ),
      ),
    );
