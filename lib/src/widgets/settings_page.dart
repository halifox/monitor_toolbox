import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../providers/settings_provider.dart';
import 'workspace.dart';

class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key, this.back});
  final VoidCallback? back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tr;
    final settings = ref.watch(toolboxSettingsProvider);
    final theme = FluentTheme.of(context);
    final version = useMemoized(
      () =>
          const OptionalMethodChannel('monitor_toolbox/identity')
              .invokeMethod<String>('version'),
    );
    final versionLabel = useFuture(version).data;

    void update(ToolboxSettings next) {
      try {
        ref.read(toolboxSettingsProvider.notifier).update((_) => next);
      } on FileSystemException catch (error) {
        displayInfoBar(
          context,
          builder: (_, close) => InfoBar(
            title: Text(t('保存失败', 'Save failed')),
            content: Text(error.toString()),
            severity: InfoBarSeverity.error,
            onClose: close,
          ),
        );
      }
    }

    Widget group(String label, List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(label, style: theme.typography.subtitle),
        ),
        ...items,
      ],
    );

    Widget toggle(
      String label,
      bool value,
      ValueChanged<bool> change, [
      String? note,
    ]) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          spacing: 10,
          children: [
            Flexible(
              child: GestureDetector(
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTap: () => change(!value),
                child: ExcludeSemantics(child: Text(label)),
              ),
            ),
            ToggleSwitch(
              checked: value,
              onChanged: change,
              semanticLabel: label,
            ),
          ],
        ),
        if (note != null) Text(note, style: theme.typography.caption),
      ],
    );

    Widget choices<T>(
      String label,
      T selected,
      Map<T, String> values,
      ValueChanged<T> change,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(label, style: theme.typography.bodyStrong),
        RadioGroup<T>(
          groupValue: selected,
          onChanged: (value) {
            if (value != null) change(value);
          },
          child: Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              for (final entry in values.entries)
                RadioButton<T>(value: entry.key, content: Text(entry.value)),
            ],
          ),
        ),
      ],
    );

    return ScaffoldPage.scrollable(
      header: PageHeader(
        leading: back == null
            ? null
            : Tooltip(
                message: t('返回', 'Back'),
                child: IconButton(
                  key: const ValueKey('settings-back'),
                  icon: const Icon(WindowsIcons.back),
                  onPressed: back,
                ),
              ),
        title: Text(t('设置', 'Settings')),
      ),
      children: [
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                group(t('显示器控制', 'Display controls'), [
                  toggle(
                    t('开发者模式', 'Developer mode'),
                    settings.developer,
                    (value) => update(settings.copyWith(developer: value)),
                    t(
                      '显示全部 VCP 控件，包括显示器未声明的功能。',
                      'Show all VCP controls, including unadvertised features.',
                    ),
                  ),
                  AnimatedSize(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : theme.fastAnimationDuration,
                    alignment: AlignmentDirectional.topStart,
                    child: settings.developer
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              RadioGroup<bool>(
                                groupValue: settings.force,
                                onChanged: (value) {
                                  if (value != null) {
                                    update(settings.copyWith(force: value));
                                  }
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 8,
                                  children: [
                                    for (final force in [false, true])
                                      RadioButton<bool>(
                                        value: force,
                                        content: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              force
                                                  ? t('C · 强制模式', 'C · Force')
                                                  : t('B · 探测模式', 'B · Probe'),
                                            ),
                                            Text(
                                              force
                                                  ? t(
                                                      '允许直接写入未声明的功能和选项。',
                                                      'Allow writes to unadvertised features and values.',
                                                    )
                                                  : t(
                                                      '未声明的功能读取成功后才可调节。',
                                                      'Require a successful read for unadvertised features.',
                                                    ),
                                              style: theme.typography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (settings.force)
                                InfoBar(
                                  title: Text(
                                    t(
                                      '强制写入可能中断信号或改变显示器设置。',
                                      'Forced writes may interrupt video or change display settings.',
                                    ),
                                  ),
                                  severity: InfoBarSeverity.warning,
                                  isLong: true,
                                ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                  toggle(
                    t('写入后回读', 'Read back after writes'),
                    settings.autoReadAfterWrite,
                    (value) =>
                        update(settings.copyWith(autoReadAfterWrite: value)),
                  ),
                ]),
                group(t('外观与语言', 'Appearance and language'), [
                  choices(t('主题', 'Theme'), settings.theme, {
                    ThemePreference.system: t('跟随系统', 'System'),
                    ThemePreference.light: t('浅色', 'Light'),
                    ThemePreference.dark: t('深色', 'Dark'),
                  }, (value) => update(settings.copyWith(theme: value))),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        t('主题色', 'Accent color'),
                        style: theme.typography.bodyStrong,
                      ),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final swatch in {
                            0xff405bb9: t('靛蓝', 'Indigo'),
                            0xff006b60: t('青绿', 'Teal'),
                            0xff87449a: t('紫色', 'Purple'),
                            0xffa33b52: t('玫红', 'Rose'),
                          }.entries)
                            _AccentSwatch(
                              label: swatch.value,
                              color: Color(swatch.key),
                              selected: settings.seed == swatch.key,
                              onPressed: () =>
                                  update(settings.copyWith(seed: swatch.key)),
                            ),
                        ],
                      ),
                    ],
                  ),
                  choices(t('语言', 'Language'), settings.language, {
                    'system': t('跟随系统', 'System'),
                    'zh': '简体中文',
                    'en': 'English',
                  }, (value) => update(settings.copyWith(language: value))),
                ]),
                group(t('关于', 'About'), [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(WindowsIcons.devices),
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
      ],
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.label,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      label: label,
      selected: selected,
      child: Button(
        onPressed: onPressed,
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return Color.lerp(color, Colors.black, .12);
            }
            if (states.contains(WidgetState.hovered)) {
              return Color.lerp(color, Colors.white, .12);
            }
            return color;
          }),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: selected
              ? Icon(
                  WindowsIcons.check_mark,
                  size: 22,
                  color: color.basedOnLuminance(),
                )
              : null,
        ),
      ),
    ),
  );
}
