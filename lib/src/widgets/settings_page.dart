import 'dart:io';

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/settings_provider.dart';
import 'workspace.dart';

class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key, this.back});
  final VoidCallback? back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final settings = ref.watch(toolboxSettingsProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final version = useMemoized(
      () =>
          const OptionalMethodChannel('monitor_toolbox/identity')
              .invokeMethod<String>('version'),
    );
    final versionLabel = useFuture(version).data;
    final motion = useAnimationController(
      initialValue: settings.developer ? 1 : 0,
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      final target = settings.developer ? 1.0 : 0.0;
      if (reduced) {
        motion.value = target;
      } else if (motion.value != target || motion.isAnimating) {
        motion.animateWith(
          SpringSimulation(
            M3EMotion.spatialDefault.toDescription(),
            motion.value,
            target,
            motion.velocity,
            snapToEnd: true,
          ),
        );
      }
      return null;
    }, [settings.developer, reduced]);
    void update(ToolboxSettings next) {
      try {
        ref.read(toolboxSettingsProvider.notifier).update((_) => next);
        HapticFeedback.lightImpact();
      } on FileSystemException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${t("保存失败", "Save failed")} · $e')),
        );
      }
    }

    Widget group(String label, List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(label, style: theme.textTheme.titleMedium),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            ),
          ),
        ),
      ],
    );
    Widget toggle(
      String label,
      bool value,
      ValueChanged<bool> change, [
      String? note,
    ]) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      minTileHeight: 48,
      title: Text(label, style: theme.textTheme.bodyLarge),
      subtitle: note == null
          ? null
          : Text(note, style: theme.textTheme.bodySmall),
      trailing: M3ESwitch(
        value: value,
        semanticLabel: label,
        onChanged: change,
      ),
      onTap: () => change(!value),
    );
    Widget choices<T>(
      String label,
      T selected,
      Map<T, String> values,
      ValueChanged<T> change,
    ) => Padding(
      padding: const EdgeInsets.all(8),
      child: _PreferenceRow(
        label: label,
        child: M3EButtonGroup(
          size: M3EButtonSize.xs,
          type: M3EButtonGroupType.connected,
          selectionRequired: true,
          selectedIndex: values.keys.toList().indexOf(selected),
          actions: [
            for (final label in values.values)
              M3EButtonGroupAction(label: Text(label)),
          ],
          onSelectedIndexChanged: (index) {
            if (index != null) change(values.keys.elementAt(index));
          },
        ),
      ),
    );
    return Column(
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.outlineVariant)),
          ),
          child: Row(
            spacing: 4,
            children: [
              if (back != null) BackButton(onPressed: back),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    t('设置', 'Settings'),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    group(t('显示器控制', 'Display controls'), [
                      toggle(
                        t('开发者模式', 'Developer mode'),
                        settings.developer,
                        (v) => update(settings.copyWith(developer: v)),
                        t(
                          '显示全部 VCP 控件，包括显示器未声明的功能。',
                          'Show all VCP controls, including unadvertised features.',
                        ),
                      ),
                      AnimatedBuilder(
                        animation: motion,
                        builder: (_, child) => motion.value == 0
                            ? const SizedBox.shrink()
                            : SizeTransition(sizeFactor: motion, child: child),
                        child: Column(
                          children: [
                            for (final force in [false, true])
                              M3EListItem(
                                headline: force
                                    ? t('C · 强制模式', 'C · Force')
                                    : t('B · 探测模式', 'B · Probe'),
                                supportingText: force
                                    ? t(
                                        '允许直接写入未声明的功能和选项。',
                                        'Allow writes to unadvertised features and values.',
                                      )
                                    : t(
                                        '未声明的功能读取成功后才可调节。',
                                        'Require a successful read for unadvertised features.',
                                      ),
                                leading: Icon(
                                  settings.force == force
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                ),
                                selected: settings.force == force,
                                onTap: () =>
                                    update(settings.copyWith(force: force)),
                              ),
                            if (settings.force)
                              ListTile(
                                leading: Icon(
                                  Icons.warning_rounded,
                                  color: colors.error,
                                ),
                                title: Text(
                                  t(
                                    '强制写入可能中断信号或改变显示器设置。',
                                    'Forced writes may interrupt video or change display settings.',
                                  ),
                                  style: TextStyle(color: colors.error),
                                ),
                              ),
                          ],
                        ),
                      ),
                      toggle(
                        t('写入后回读', 'Read back after writes'),
                        settings.autoReadAfterWrite,
                        (v) => update(settings.copyWith(autoReadAfterWrite: v)),
                      ),
                    ]),
                    group(t('外观与语言', 'Appearance and language'), [
                      choices(t('主题', 'Theme'), settings.theme, {
                        ThemePreference.system: t('跟随系统', 'System'),
                        ThemePreference.light: t('浅色', 'Light'),
                        ThemePreference.dark: t('深色', 'Dark'),
                      }, (v) => update(settings.copyWith(theme: v))),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: _PreferenceRow(
                          label: t('主题色', 'Accent color'),
                          child: Wrap(
                            children: [
                              for (final swatch in {
                                0xff405bb9: t('靛蓝', 'Indigo'),
                                0xff006b60: t('青绿', 'Teal'),
                                0xff87449a: t('紫色', 'Purple'),
                                0xffa33b52: t('玫红', 'Rose'),
                              }.entries)
                                IconButton(
                                  tooltip: swatch.value,
                                  isSelected: swatch.key == settings.seed,
                                  icon: CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Color(swatch.key),
                                    child: settings.seed == swatch.key
                                        ? const Icon(
                                            Icons.check,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  onPressed: () => update(
                                    settings.copyWith(seed: swatch.key),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      choices(t('语言', 'Language'), settings.language, {
                        'system': t('跟随系统', 'System'),
                        'zh': '简体中文',
                        'en': 'English',
                      }, (v) => update(settings.copyWith(language: v))),
                    ]),
                    group(t('关于', 'About'), [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        leading: const Icon(Icons.monitor_outlined),
                        title: const Text('Monitor Toolbox'),
                        subtitle: versionLabel == null
                            ? null
                            : Text('${t("版本", "Version")} $versionLabel'),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (constraints.maxWidth < 440 * scale) {
        return FieldLabel(label: label, child: child);
      }
      return Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
          ),
          child,
        ],
      );
    },
  );
}
