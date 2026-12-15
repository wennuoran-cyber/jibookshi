import 'package:flutter/material.dart';
import 'chick_widgets.dart';

/// 화면 데이터 상태 4종: 로딩 / 오류 / 빈 상태 / 데이터 있음
enum ViewStatus { loading, error, empty, data }

/// 로딩·오류·빈 상태를 공통 형태로 보여주는 안내 카드
/// (데이터 있음 상태는 각 화면이 직접 그리므로 이 위젯을 쓰지 않습니다.)
class StateMessageView extends StatelessWidget {
  const StateMessageView({
    super.key,
    required this.status,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  }) : assert(status != ViewStatus.data);

  final ViewStatus status;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final pose = switch (status) {
      ViewStatus.loading => ChickPose.reading,
      ViewStatus.error => ChickPose.alarm,
      _ => ChickPose.sleeping,
    };

    return Container(
      key: Key('state_${status.name}'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5DEC9)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChickMascot(pose: pose, size: 56),
          const SizedBox(height: 12),
          if (status == ViewStatus.loading) ...[
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFD88C6A)),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3E352E),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF7A6A5E)),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              key: Key('state_${status.name}_action'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFE57F),
                foregroundColor: const Color(0xFF3E352E),
              ),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
          if (secondaryLabel != null && onSecondary != null)
            TextButton(
              key: Key('state_${status.name}_secondary'),
              onPressed: onSecondary,
              child: Text(secondaryLabel!, style: const TextStyle(color: Color(0xFF7A6A5E))),
            ),
        ],
      ),
    );
  }
}
