import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../api/vcp_feature.dart';

extension Labels on BuildContext {
  String tr(String zh, String en) =>
      Localizations.localeOf(this).languageCode == 'zh' ? zh : en;
  String permission(VcpAccess access) => switch (access) {
    VcpAccess.readWrite => tr('标量读写', 'Read/write'),
    VcpAccess.readOnly => tr('只读', 'Read only'),
    VcpAccess.writeOnly => tr('只写', 'Write only'),
    VcpAccess.table => tr('表格传输未接入', 'Table transport unavailable'),
    VcpAccess.unsupported => tr('未知权限', 'Unknown access'),
  };
}

final statusProvider = StateProvider.family<String, int>((ref, handle) => '');
final showMissingProvider = StateProvider.family<bool, int>(
  (ref, handle) => false,
);
final draftProvider = StateProvider.family<(String, String), int>(
  (ref, handle) => ('', ''),
);
final historyProvider = StateProvider.family<List<String>, int>(
  (ref, handle) => [],
);
final feedbackProvider = StateProvider.family<String, (int, int)>(
  (ref, key) => "",
);
final busyProvider = StateProvider.family<bool, (int, int)>(
  (ref, key) => false,
);

class Pair extends StatelessWidget {
  const Pair(this.first, this.second, {super.key});
  final Widget first, second;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => box.maxWidth < 790
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [first, second],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(flex: 3, child: first),
              Expanded(flex: 2, child: second),
            ],
          ),
  );
}

class Target extends InheritedWidget {
  const Target(this.label, {required super.child, super.key});
  final String label;
  static String of(BuildContext context, int handle) =>
      context.getInheritedWidgetOfExactType<Target>()?.label ?? '#$handle';
  @override
  bool updateShouldNotify(Target oldWidget) => label != oldWidget.label;
}

Future<bool> confirmRequest(
  BuildContext context,
  int handle,
  int code,
  int value,
  String action,
) async {
  final t = context.tr;
  final warning = switch (code) {
    0x60 || 0xD0 || 0xD6 => t(
      '画面或连接可能中断。可能需要实体按键恢复。',
      'Video or control may disconnect. You may need the monitor buttons to recover.',
    ),
    0x04 ||
    0x05 ||
    0x06 ||
    0x08 ||
    0x0A ||
    0xB0 when code != 0xB0 || value == 2 => t(
      '自定义设置可能丢失，应用没有可撤销的备份。',
      'Custom settings may be lost. There is no undo backup.',
    ),
    _ => t('请核对设备和目标值。', 'Check the target and value before continuing.'),
  };
  final target = Target.of(context, handle);
  final accepted = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(action),
      content: Text(
        '$target\nVCP 0x${code.toRadixString(16).padLeft(2, "0").toUpperCase()} → $value (0x${value.toRadixString(16).toUpperCase()})\n\n$warning',
      ),
      actions: [
        M3EButton.outlined(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(t('确认执行', 'Confirm')),
        ),
        M3EButton.tonal(
          autofocus: true,
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(t('取消', 'Cancel')),
        ),
      ],
    ),
  );
  return accepted == true &&
      context.mounted &&
      target == Target.of(context, handle);
}

class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      child,
    ],
  );
}

class IdentityRows extends StatelessWidget {
  const IdentityRows(this.fields, {super.key});
  final Map<String, String> fields;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      spacing: 12,
      children: [
        for (final field in fields.entries)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                child: Text(field.key, style: text.bodyMedium),
              ),
              Expanded(
                child: Text(
                  field.value,
                  textAlign: TextAlign.end,
                  style: text.titleSmall,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
