import 'package:fluent_ui/fluent_ui.dart';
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
