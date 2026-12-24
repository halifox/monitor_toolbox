import 'package:material_3_expressive/material_3_expressive.dart';

import '../api/vcp_feature.dart';
import 'workspace.dart';
import 'monitor_controls.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/control_tiles.dart';
import 'package:monitor_toolbox/src/widgets/soft_group.dart';

class MonitorInformation extends HookConsumerWidget {
  const MonitorInformation(
    this.handle,
    this.logicalHandle, {
    super.key,
    this.protocol = false,
    required this.searchFocus,
    required this.details,
    required this.onInspect,
  });

  final FocusNode searchFocus;
  final Widget details;
  final ValueChanged<int> onInspect;
  final bool protocol;
  final int handle;
  final int logicalHandle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final edid = ref.watch(monitorEdidProvider(logicalHandle));
    final capabilities = ref.watch(monitorCapabilitiesProvider(handle));

    final t = context.tr;
    final cap = capabilities.value;
    final query = useState('');
    final focus = searchFocus;
    final access = useState<VcpAccess?>(null);
    final all = useState(false);
    final names = featureNames(l10n);
    final declared = cap?.vcpCodes ?? <int>{};
    final codes = {
      ...declared,
      if (all.value || query.value.isNotEmpty) ...names.keys,
      if (all.value || query.value.isNotEmpty) ...[0x78, 0x7E],
    }.toList()..sort();
    String list(Iterable<int>? codes) => codes == null || codes.isEmpty
        ? '—'
        : codes.map((v) => '0x${hex(v)}').join(' ');
    if (protocol) {
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyF, control: true):
              focus.requestFocus,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'DDC/CI    Model  ${cap?.model ?? "—"}    Type  ${cap?.type ?? "—"}    MCCS  ${cap?.mccsVersion ?? "—"}\nCommands   ${list(cap?.commands)}',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                M3EButton.tonal(
                  onPressed: () =>
                      ref.invalidate(monitorCapabilitiesProvider(handle)),
                  child: Text(t('重新读取能力', 'Reload capabilities')),
                ),
                M3EButton.tonal(
                  onPressed: () =>
                      ref.invalidate(monitorEdidProvider(logicalHandle)),
                  child: Text(t('重新读取 EDID', 'Reload EDID')),
                ),
              ],
            ),
            SoftGroup(
              title: l10n.capabilitiesString,
              children: [
                _ProtocolText(
                  'DDC/CI',
                  capabilities.whenData((v) => v.rawString),
                ),
              ],
            ),
            SoftGroup(
              title: 'EDID · ${l10n.rawData}',
              children: [
                _ProtocolText('EDID', edid.whenData((v) => v?.rawData)),
              ],
            ),
            Text(
              l10n.controlCodesSupported,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            TextField(
              focusNode: focus,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 18),
                hintText: t('按名称或代码搜索 · Ctrl+F', 'Name or code · Ctrl+F'),
              ),
              onChanged: (v) => query.value = v.trim().toLowerCase(),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                FilterChip(
                  selected: all.value,
                  onSelected: (v) => all.value = v,
                  label: Text(t('全部已知项', 'All known codes')),
                ),
                SizedBox(
                  width: 196,
                  child: DropdownButton<int>(
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(16),
                    value: access.value?.index ?? -1,
                    items: [
                      DropdownMenuItem(
                        value: -1,
                        child: Text(t('全部权限', 'All access types')),
                      ),
                      for (final a in VcpAccess.values)
                        DropdownMenuItem(
                          value: a.index,
                          child: Text(context.permission(a)),
                        ),
                    ],
                    onChanged: (v) => access.value = v == null || v < 0
                        ? null
                        : VcpAccess.values[v],
                  ),
                ),
              ],
            ),
            for (final code in codes)
              if (('0x${hex(code)} ${names[code] ?? ""}')
                      .toLowerCase()
                      .contains(query.value) &&
                  (access.value == null ||
                      vcpAccess(code, version: cap?.mccsVersion) ==
                          access.value))
                Builder(
                  builder: (context) {
                    final a = vcpAccess(code, version: cap?.mccsVersion);
                    final source = cap == null
                        ? '—'
                        : declared.contains(code)
                        ? t('已声明', 'Advertised')
                        : t('未声明', 'Not advertised');
                    return M3ECard(
                      variant: M3ECardVariant.filled,
                      borderRadius: BorderRadius.circular(16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('0x${hex(code)}   ${names[code] ?? "—"}'),
                          Text('$source · ${context.permission(a)}'),
                          Text(list(cap?.vcpValues[code])),
                          if (a != VcpAccess.table)
                            M3EButton.tonal(
                              onPressed: () => onInspect(code),
                              child: Text(t('诊断 →', 'Inspect →')),
                            ),
                        ],
                      ),
                    );
                  },
                ),
          ],
        ),
      );
    }
    String win32;
    try {
      win32 = ref.watch(logicalMonitorNameProvider(logicalHandle));
    } catch (_) {
      win32 = '—';
    }
    final info = edid.value;
    final mode = ref.watch(displayModeProvider(logicalHandle)).value;
    final timing = ref.watch(monitorTimingProvider(handle)).value;
    final summary =
        'EDID   ${info?.manufacturerName ?? "—"}\nProduct   ${info?.productCode ?? "—"}\nS/N   ${info?.serialNumber ?? "—"}\nWin32   $win32\nDDC model   ${cap?.model ?? "—"}\nMCCS   ${cap?.mccsVersion ?? "—"}\nWindows   ${mode ?? "—"}\nDDC timing   ${timing ?? "—"}';
    return Pair(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              M3EButton.tonal(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: summary));
                  if (context.mounted) {
                    ref.read(statusProvider(handle).notifier).state =
                        l10n.protocolDataCopied;
                  }
                },
                child: Text(t('复制设备信息', 'Copy identity')),
              ),
              M3EButton.tonal(
                onPressed: () {
                  ref.invalidate(displayModeProvider(logicalHandle));
                  ref.invalidate(monitorTimingProvider(handle));
                },
                child: Text(t('重新读取时序', 'Reload timing')),
              ),
            ],
          ),
          M3ECard(
            variant: M3ECardVariant.filled,
            borderRadius: BorderRadius.circular(16),
            padding: const EdgeInsets.all(12),
            child: SignalSummary(logicalHandle, handle, details: true),
          ),
          M3ECard(
            variant: M3ECardVariant.filled,
            borderRadius: BorderRadius.circular(16),
            padding: const EdgeInsets.all(12),
            child: IdentityRows({
              'Win32': win32,
              'DDC model': cap?.model ?? '—',
              'EDID': info?.displayName ?? info?.manufacturerName ?? '—',
            }),
          ),
          StaticTextListTile(
            l10n.manufacturerName,
            edid,
            (value) => value.manufacturerCode ?? value.manufacturerName,
          ),
          StaticTextListTile(
            l10n.productCode,
            edid,
            (value) => value.productCode,
          ),
          StaticTextListTile(
            l10n.serialNumber,
            edid,
            (value) => value.serialNumber,
          ),
          StaticTextListTile(
            l10n.edidVersion,
            edid,
            (value) => value.edidVersion,
          ),
          StaticTextListTile(
            l10n.mccsCompliance,
            capabilities,
            (value) => value.mccsVersion,
          ),

          SoftGroup(
            title: l10n.displayIdentification,
            children: [
              StaticTextListTile(
                l10n.manufactured,
                edid,
                (value) => value.manufactured,
              ),
              StaticTextListTile(
                l10n.inputType,
                edid,
                (value) => value.inputType,
              ),
              StaticTextListTile(
                l10n.preferredTiming,
                edid,
                (value) => value.preferredTiming,
              ),
              StaticTextListTile(
                l10n.extensionBlocks,
                edid,
                (value) => value.extensionBlocks.toString(),
              ),
            ],
          ),
        ],
      ),
      details,
    );
  }
}

class _ProtocolText extends HookWidget {
  const _ProtocolText(this.title, this.data);

  final String title;
  final AsyncValue<String?> data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final copied = useState<String?>(null);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FieldLabel(
        label: title,
        child: data.when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => Text(l10n.unavailable),
          data: (value) {
            if (value == null || value.isEmpty) {
              return Text(l10n.noDataAvailable);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(value),
                M3EButton.tonal(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: value));
                    if (context.mounted) copied.value = value;
                  },
                  child: Text(
                    copied.value == value
                        ? l10n.protocolDataCopied
                        : l10n.copyProtocolData,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
