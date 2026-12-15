import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reading_provider.dart';

// ──────────────────────────────────────────────────────────────
// 다크패턴(Preselection) 비교 데모
// - 순수 프론트엔드 UI 시뮬레이션입니다.
// - 실제 기기 캘린더 API 호출, 캘린더 읽기/쓰기 권한 요청, 데이터 수집·저장·전송은 하지 않습니다.
// - 체크 상태는 이 위젯 내부 상태로만 존재하고, '저장'은 SnackBar 문구만 보여줍니다.
// ──────────────────────────────────────────────────────────────

/// 동의 체크박스 카드 한 장 (왼쪽: 다크패턴, 오른쪽: 정직한 디자인)
class ConsentCard extends StatefulWidget {
  const ConsentCard({
    super.key,
    required this.bad,
    required this.initialChecked,
  });

  /// true: 다크패턴 예시 카드 / false: 정직한 디자인 카드
  final bool bad;

  /// 체크박스 초기값. 다크패턴은 true(미리 체크), 정직한 디자인은 false(미체크)
  final bool initialChecked;

  @override
  State<ConsentCard> createState() => _ConsentCardState();
}

class _ConsentCardState extends State<ConsentCard> {
  // 체크 상태는 로컬 상태로만 보관 (저장·전송 없음)
  late bool _checked = widget.initialChecked;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReadingProvider>().s;
    final bad = widget.bad;
    final color = bad ? Colors.red.shade700 : Colors.green.shade700;
    final prefix = bad ? 'dp_bad' : 'dp_good';

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 카드 유형 라벨 (빨강/초록 박스 상단 표기)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              s.tr(bad ? 'dp_label_bad' : 'dp_label_good'),
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                key: Key('${prefix}_checkbox'),
                value: _checked,
                onChanged: (v) => setState(() => _checked = v ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    s.tr(prefix),
                    // 다크패턴: 작고 옅은 회색 글씨 / 정직한 디자인: 또렷한 짙은 글씨
                    style: bad
                        ? const TextStyle(fontSize: 10.5, color: Color(0xFF9E9E9E))
                        : const TextStyle(fontSize: 14, color: Color(0xFF212121)),
                  ),
                ),
              ),
            ],
          ),
          TextButton(
            key: Key('${prefix}_save'),
            // 저장 버튼: 실제 동작 없이 시뮬레이션 결과(ON/OFF)만 SnackBar로 표시
            onPressed: () {
              final messenger = ScaffoldMessenger.of(context);
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text('${s.tr('dp_saved')}${_checked ? 'ON' : 'OFF'}')),
                );
            },
            child: Text(s.tr('dp_save')),
          ),
        ],
      ),
    );
  }
}

/// 좌우(좁은 화면·큰 글자에서는 상하) 비교 + 원리 해설 카드
class DarkPatternCompare extends StatelessWidget {
  const DarkPatternCompare({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReadingProvider>().s;

    // 다크패턴 카드: 미리 체크(true) / 정직한 카드: 미체크(false)
    const badCard = ConsentCard(bad: true, initialChecked: true);
    const goodCard = ConsentCard(bad: false, initialChecked: false);

    final whyCard = Card(
      margin: EdgeInsets.zero,
      color: const Color(0xFFFFF8E1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          s.tr('dp_why'),
          key: const Key('dp_why_text'),
          style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF3E352E)),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final stacked = constraints.maxWidth < 340 || bigText;

        if (stacked) {
          // 상하 비교: 다크패턴 → 원리 해설(중간) → 정직한 디자인
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              badCard,
              const SizedBox(height: 10),
              whyCard,
              const SizedBox(height: 10),
              goodCard,
            ],
          );
        }

        // 좌우 비교 후 아래에 원리 해설
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: badCard),
                  SizedBox(width: 8),
                  Expanded(child: goodCard),
                ],
              ),
            ),
            const SizedBox(height: 10),
            whyCard,
          ],
        );
      },
    );
  }
}

/// 독서 계획 화면 하단에 붙는 접이식 다크패턴 비교 섹션
class DarkPatternSection extends StatelessWidget {
  const DarkPatternSection({
    super.key,
    required this.expanded,
    required this.onToggle,
  });

  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReadingProvider>().s;
    final noAnim = MediaQuery.disableAnimationsOf(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5DEC9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const Key('dp_section_header'),
            borderRadius: BorderRadius.circular(16),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.event_available_outlined, color: Color(0xFFD88C6A)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.tr('dp_section_title'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3E352E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.tr('dp_section_sub'),
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF7A6A5E)),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF7A6A5E),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: noAnim ? Duration.zero : const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DarkPatternCompare(),
                        const SizedBox(height: 8),
                        Text(
                          s.tr('dp_demo_note'),
                          key: const Key('dp_demo_note'),
                          style: const TextStyle(fontSize: 11, color: Color(0xFF8C7B6E)),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
