import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'workspace.dart';

const _channel = MethodChannel('monitor_toolbox/display_mode');

class WindowsDisplayPage extends HookWidget {
  const WindowsDisplayPage({super.key, required this.logicalHandle});

  final int logicalHandle;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final revision = useState(0);
    final pending = useState(false);
    final message = useState('');
    final identity = useMemoized(
      () => _channel.invokeMethod<String>('identity', logicalHandle),
      [logicalHandle],
    );
    final handleFuture = useMemoized(() async {
      final id = await identity;
      if (id == null || id.isEmpty) return logicalHandle;
      return await _channel.invokeMethod<int>('resolve', id) ?? 0;
    }, [identity, revision.value]);
    final handle = useFuture(handleFuture, preserveState: false);
    final modes = useFuture(
      useMemoized(() async {
        final list = await _channel.invokeListMethod<List<dynamic>>(
          'list',
          await handleFuture,
        );
        return list?.map((row) => row.cast<int>()).toList() ?? <List<int>>[];
      }, [handleFuture]),
      preserveState: false,
    );

    final layout = useFuture(
      useMemoized(
        () async => _channel.invokeListMethod<Object?>(
          'layoutInfo',
          await handleFuture,
        ),
        [handleFuture],
      ),
      preserveState: false,
    );

    Future<void> change(String method, List<Object?> arguments) async {
      pending.value = true;
      message.value = '';
      Timer? timer;
      var previewed = false;
      try {
        final timeout = await _channel.invokeMethod<int>(method, [
          await handleFuture,
          ...arguments,
        ]);
        previewed = true;
        if (!context.mounted) return;
        final previewDuration = timeout ?? 15000;
        const tick = Duration(milliseconds: 250);
        var remaining = previewDuration;
        final keep = await showDialog<bool>(
          context: context,
          builder: (dialog) {
            return StatefulBuilder(
              builder: (context, update) {
                timer ??= Timer.periodic(tick, (elapsed) {
                  if (!dialog.mounted) return;
                  remaining =
                      previewDuration - elapsed.tick * tick.inMilliseconds;
                  if (remaining <= 0) {
                    if (ModalRoute.of(dialog)?.isCurrent == true) {
                      Navigator.pop(dialog, false);
                    }
                  } else {
                    update(() {});
                  }
                });
                final seconds = (remaining / 1000).ceil();
                return ContentDialog(
                  title: Text(t('保留显示模式？', 'Keep this display mode?')),
                  content: Text(
                    t(
                      '将在 $seconds 秒后自动恢复。',
                      'Restoring automatically in $seconds seconds.',
                    ),
                  ),
                  actions: [
                    Button(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: Text(t('恢复', 'Revert')),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(t('保留', 'Keep')),
                    ),
                  ],
                );
              },
            );
          },
        );
        final success = await _channel.invokeMethod<bool>(
          keep == true ? 'confirm' : 'restore',
        );
        previewed = false;
        if (context.mounted) {
          message.value = keep == true
              ? (success == true
                    ? t('已保存显示模式', 'Display mode saved')
                    : t('未能保存显示模式', 'Could not save display mode'))
              : (success == true
                    ? t('已恢复显示模式', 'Display mode restored')
                    : t(
                        '预览已结束，请在 Windows 中确认当前模式。',
                        'Preview ended. Check the current mode in Windows.',
                      ));
        }
      } on PlatformException catch (error) {
        if (context.mounted) message.value = error.message ?? error.code;
      } finally {
        timer?.cancel();
        if (previewed) await _channel.invokeMethod<bool>('restore');
        if (context.mounted) {
          pending.value = false;
          revision.value++;
        }
      }
    }

    Future<void> position(List<Object?> current) async {
      var x = current[1].toString();
      var y = current[2].toString();
      final result = await showDialog<(int, int)>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (context, update) {
            final newX = int.tryParse(x.trim());
            final newY = int.tryParse(y.trim());
            return ContentDialog(
              title: Text(t('设置屏幕位置', 'Set display position')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Text(
                    t(
                      '坐标为相对主屏左上角的物理像素。',
                      'Coordinates are physical pixels relative to the primary display origin.',
                    ),
                  ),
                  TextFormBox(
                    initialValue: x,
                    placeholder: 'X',
                    onChanged: (value) => update(() => x = value),
                  ),
                  TextFormBox(
                    initialValue: y,
                    placeholder: 'Y',
                    onChanged: (value) => update(() => y = value),
                  ),
                ],
              ),
              actions: [
                Button(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(t('取消', 'Cancel')),
                ),
                FilledButton(
                  onPressed: newX == null || newY == null
                      ? null
                      : () => Navigator.pop(dialog, (newX, newY)),
                  child: Text(t('预览', 'Preview')),
                ),
              ],
            );
          },
        ),
      );
      if (result != null && context.mounted) {
        await change('layoutPreview', ['position', result.$1, result.$2]);
      }
    }

    final currentLayout = layout.data;
    final primary = currentLayout?.firstOrNull == true;
    final hdr = switch (currentLayout?.lastOrNull) {
      'on' => t('HDR 已开启', 'HDR is on'),
      'off' => t('HDR 已关闭', 'HDR is off'),
      'unsupported' => t('HDR 不可用', 'HDR unavailable'),
      'advancedColorOn' => t('高级颜色已开启', 'Advanced color is on'),
      'advancedColorOff' => t('高级颜色已关闭', 'Advanced color is off'),
      'multiple' => t('复制模式下有多个输出', 'Multiple outputs in clone mode'),
      _ => t('HDR 状态未知', 'HDR status unknown'),
    };

    return ScaffoldPage(
      header: PageHeader(
        leading: IconButton(
          icon: const Icon(FluentIcons.back),
          onPressed: pending.value
              ? null
              : () => Navigator.of(context).maybePop(),
        ),
        title: Text(t('Windows 显示模式', 'Windows display modes')),
        commandBar: Button(
          onPressed: pending.value ? null : () => revision.value++,
          child: Text(t('刷新', 'Refresh')),
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (handle.data == 0 || handle.hasError)
            InfoBar(
              title: Text(
                t(
                  '选中的屏幕已断开或无法识别',
                  'The selected display is disconnected or unavailable',
                ),
              ),
            ),
          if (currentLayout != null)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  primary
                      ? t('主屏幕', 'Primary display')
                      : '${currentLayout[1]}, ${currentLayout[2]}',
                ),
                Text(hdr),
                Button(
                  onPressed: pending.value || primary
                      ? null
                      : () => change('layoutPreview', ['primary', 0, 0]),
                  child: Text(t('设为主屏', 'Make primary')),
                ),
                Button(
                  onPressed: pending.value || primary
                      ? null
                      : () => position(currentLayout),
                  child: Text(t('设置位置', 'Set position')),
                ),
                Button(
                  onPressed: pending.value
                      ? null
                      : () => change('layoutPreview', ['clone', 0, 0]),
                  child: Text(t('复制', 'Duplicate')),
                ),
                Button(
                  onPressed: pending.value
                      ? null
                      : () => change('layoutPreview', ['extend', 0, 0]),
                  child: Text(t('扩展', 'Extend')),
                ),
              ],
            ),
          if (message.value.isNotEmpty) InfoBar(title: Text(message.value)),
          Expanded(
            child: switch (modes) {
              AsyncSnapshot(hasError: true) => Center(
                child: Text('${modes.error}'),
              ),
              AsyncSnapshot(data: final List<List<int>> list)
                  when list.isEmpty =>
                Center(child: Text(t('没有可用模式', 'No display modes available'))),
              AsyncSnapshot(data: final List<List<int>> list) =>
                ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final mode = list[index];
                    final orientation = switch (mode[4]) {
                      1 => t('纵向', 'Portrait'),
                      2 => t('横向（翻转）', 'Landscape (flipped)'),
                      3 => t('纵向（翻转）', 'Portrait (flipped)'),
                      _ => t('横向', 'Landscape'),
                    };
                    return ListTile(
                      title: Text('${mode[1]} × ${mode[2]} · ${mode[3]} Hz'),
                      subtitle: Text(orientation),
                      onPressed: pending.value
                          ? null
                          : () => change('preview', [
                              mode.first,
                              mode.sublist(1),
                            ]),
                    );
                  },
                ),
              _ => const Center(child: ProgressRing()),
            },
          ),
        ],
      ),
    );
  }
}
