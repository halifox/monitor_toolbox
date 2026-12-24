import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class SoftGroup extends HookWidget {
  const SoftGroup({
    required this.title,
    required this.children,
    this.initiallyExpanded = false,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final hasOpened = useState(initiallyExpanded);
    return Expander(
      header: Text(title),
      initiallyExpanded: initiallyExpanded,
      onStateChanged: (expanded) {
        if (expanded) hasOpened.value = true;
      },
      contentPadding: EdgeInsets.zero,
      content: hasOpened.value
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _withDividers(children),
            )
          : const SizedBox.shrink(),
    );
  }
}

List<Widget> _withDividers(List<Widget> children) {
  final List<Widget> result = <Widget>[];
  for (int index = 0; index < children.length; index++) {
    if (index > 0) {
      result.add(const Divider());
    }
    result.add(children[index]);
  }
  return result;
}
