import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reading_provider.dart';

/// 学习用示例：勾选状态只存在本组件内，不保存、不发送
class ConsentCard extends StatefulWidget {
  const ConsentCard({super.key, required this.bad});
  final bool bad;

  @override
  State<ConsentCard> createState() => _ConsentCardState();
}

class _ConsentCardState extends State<ConsentCard> {
  late bool _checked = widget.bad;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReadingProvider>().s;
    final color = widget.bad ? Colors.red.shade700 : Colors.green.shade700;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(border: Border.all(color: color, width: 2), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.all(4),
            child: Text(widget.bad ? '다크패턴 예시 (미리 체크된 선택)' : '정직한 디자인',
                style: const TextStyle(color: Colors.white, fontSize: 11)),
          ),
          Row(children: [
            Checkbox(value: _checked, onChanged: (v) => setState(() => _checked = v ?? false)),
            Expanded(
              child: Text(s.tr(widget.bad ? 'dp_bad' : 'dp_good'),
                  style: widget.bad
                      ? const TextStyle(fontSize: 10.5, color: Color(0xFF9E9E9E))
                      : const TextStyle(fontSize: 14, color: Color(0xFF212121))),
            ),
          ]),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('${s.tr('dp_saved')}${_checked ? 'ON' : 'OFF'}'))),
            child: Text(s.tr('dp_save')),
          ),
        ],
      ),
    );
  }
}

class DarkPatternReminderDialog extends StatefulWidget {
  const DarkPatternReminderDialog({super.key});

  @override
  State<DarkPatternReminderDialog> createState() => _DialogState();
}

class _DialogState extends State<DarkPatternReminderDialog> {
  bool _honest = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReadingProvider>().s;
    return AlertDialog(
      scrollable: true,
      title: Text(s.tr('dp_reminder')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        SwitchListTile(
          title: Text(s.tr('dp_switch')),
          value: _honest,
          onChanged: (v) => setState(() => _honest = v),
        ),
        AnimatedSwitcher(
          // 动画用途：告诉用户版本已经切换
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
          child: ConsentCard(key: ValueKey(_honest), bad: !_honest),
        ),
      ]),
    );
  }
}

class DarkPatternLab extends StatelessWidget {
  const DarkPatternLab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReadingProvider>().s;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: ConsentCard(bad: true)),
            SizedBox(width: 8),
            Expanded(child: ConsentCard(bad: false)),
          ],
        ),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(s.tr('dp_why')))),
      ]),
    );
  }
}
