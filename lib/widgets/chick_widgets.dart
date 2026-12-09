import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n.dart';
import '../providers/reading_provider.dart';

enum ChickPose {
  reading,
  alarm,
  heart,
  gear,
  glassesHead,
  sleeping,
  peeking,
}

class ChickMascot extends StatelessWidget {
  final ChickPose pose;
  final double size;

  const ChickMascot({
    super.key,
    required this.pose,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: ChickPainter(pose),
      ),
    );
  }
}

class ChickPainter extends CustomPainter {
  final ChickPose pose;
  ChickPainter(this.pose);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = Paint()
      ..color = const Color(0xFF5D4A3E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.045).clamp(1.2, 2.5)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final yellowFill = Paint()..color = const Color(0xFFFFE57F);
    final combFill = Paint()..color = const Color(0xFFEF7A6B);
    final beakFill = Paint()..color = const Color(0xFFF39C4F);
    final cheekFill = Paint()..color = const Color(0xFFF7A8A8).withValues(alpha: 0.65);
    final eyeFill = Paint()..color = const Color(0xFF4A3B32);

    // 1. 珊瑚红小鸡冠
    final combPath = Path()
      ..moveTo(w * 0.43, h * 0.22)
      ..quadraticBezierTo(w * 0.40, h * 0.08, w * 0.49, h * 0.12)
      ..quadraticBezierTo(w * 0.56, h * 0.06, w * 0.58, h * 0.16)
      ..quadraticBezierTo(w * 0.63, h * 0.14, w * 0.57, h * 0.23)
      ..close();
    canvas.drawPath(combPath, combFill);
    canvas.drawPath(combPath, outline);

    if (pose == ChickPose.glassesHead) {
      final headRect = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.56),
        width: w * 0.78,
        height: h * 0.68,
      );
      canvas.drawOval(headRect, yellowFill);
      canvas.drawOval(headRect, outline);

      canvas.drawCircle(Offset(w * 0.26, h * 0.62), w * 0.08, cheekFill);
      canvas.drawCircle(Offset(w * 0.74, h * 0.62), w * 0.08, cheekFill);

      canvas.drawCircle(Offset(w * 0.36, h * 0.54), w * 0.045, eyeFill);
      canvas.drawCircle(Offset(w * 0.64, h * 0.54), w * 0.045, eyeFill);
      canvas.drawCircle(Offset(w * 0.36, h * 0.54), w * 0.13, outline);
      canvas.drawCircle(Offset(w * 0.64, h * 0.54), w * 0.13, outline);
      canvas.drawLine(Offset(w * 0.49, h * 0.54), Offset(w * 0.51, h * 0.54), outline);

      final beak = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.64),
        width: w * 0.16,
        height: h * 0.10,
      );
      canvas.drawOval(beak, beakFill);
      canvas.drawOval(beak, outline);
      return;
    }

    if (pose == ChickPose.peeking) {
      final headRect = Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.56),
        width: w * 0.72,
        height: h * 0.64,
      );
      canvas.drawOval(headRect, yellowFill);
      canvas.drawOval(headRect, outline);
      canvas.drawCircle(Offset(w * 0.27, h * 0.62), w * 0.075, cheekFill);
      canvas.drawCircle(Offset(w * 0.73, h * 0.62), w * 0.075, cheekFill);
      canvas.drawCircle(Offset(w * 0.38, h * 0.53), w * 0.04, eyeFill);
      canvas.drawCircle(Offset(w * 0.62, h * 0.53), w * 0.04, eyeFill);
      final beak = Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.62),
        width: w * 0.15,
        height: h * 0.09,
      );
      canvas.drawOval(beak, beakFill);
      canvas.drawOval(beak, outline);
      final pawLeft = Rect.fromCenter(center: Offset(w * 0.24, h * 0.84), width: w * 0.20, height: h * 0.14);
      final pawRight = Rect.fromCenter(center: Offset(w * 0.76, h * 0.84), width: w * 0.20, height: h * 0.14);
      canvas.drawOval(pawLeft, yellowFill);
      canvas.drawOval(pawLeft, outline);
      canvas.drawOval(pawRight, yellowFill);
      canvas.drawOval(pawRight, outline);
      return;
    }

    // 2. 梨形胖身子
    final bodyPath = Path()
      ..moveTo(w * 0.50, h * 0.21)
      ..cubicTo(w * 0.72, h * 0.21, w * 0.75, h * 0.38, w * 0.78, h * 0.52)
      ..cubicTo(w * 0.85, h * 0.72, w * 0.74, h * 0.88, w * 0.50, h * 0.88)
      ..cubicTo(w * 0.26, h * 0.88, w * 0.15, h * 0.72, w * 0.22, h * 0.52)
      ..cubicTo(w * 0.25, h * 0.38, w * 0.28, h * 0.21, w * 0.50, h * 0.21)
      ..close();
    canvas.drawPath(bodyPath, yellowFill);
    canvas.drawPath(bodyPath, outline);

    // 3. 腮红 + 眼睛 + 小嘴
    canvas.drawCircle(Offset(w * 0.31, h * 0.45), w * 0.065, cheekFill);
    canvas.drawCircle(Offset(w * 0.69, h * 0.45), w * 0.065, cheekFill);

    if (pose == ChickPose.sleeping) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(w * 0.38, h * 0.39), width: w * 0.12, height: h * 0.06),
        0,
        3.14,
        false,
        outline,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(w * 0.62, h * 0.39), width: w * 0.12, height: h * 0.06),
        0,
        3.14,
        false,
        outline,
      );
    } else {
      canvas.drawCircle(Offset(w * 0.39, h * 0.39), w * 0.038, eyeFill);
      canvas.drawCircle(Offset(w * 0.61, h * 0.39), w * 0.038, eyeFill);
    }

    final beak = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.45),
      width: w * 0.14,
      height: h * 0.08,
    );
    canvas.drawOval(beak, beakFill);
    canvas.drawOval(beak, outline);

    // 4. 专属道具：书本 / 闹钟 / 爱心 / 齿轮
    if (pose == ChickPose.reading || pose == ChickPose.sleeping) {
      final bookPaint = Paint()..color = const Color(0xFF9BB89E);
      final bookRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.66), width: w * 0.44, height: h * 0.28),
        Radius.circular(w * 0.05),
      );
      canvas.drawRRect(bookRect, bookPaint);
      canvas.drawRRect(bookRect, outline);
      canvas.drawLine(Offset(w * 0.50, h * 0.52), Offset(w * 0.50, h * 0.80), outline);
    } else if (pose == ChickPose.alarm) {
      final clockPaint = Paint()..color = const Color(0xFFEF8D7A);
      final clockFace = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(w * 0.36, h * 0.68), w * 0.18, clockPaint);
      canvas.drawCircle(Offset(w * 0.36, h * 0.68), w * 0.18, outline);
      canvas.drawCircle(Offset(w * 0.36, h * 0.68), w * 0.13, clockFace);
      canvas.drawLine(Offset(w * 0.36, h * 0.68), Offset(w * 0.36, h * 0.60), outline);
      canvas.drawLine(Offset(w * 0.36, h * 0.68), Offset(w * 0.42, h * 0.68), outline);
    } else if (pose == ChickPose.heart) {
      // 小鸡双手抱着一颗明显的心形爱心
      final heartFill = Paint()..color = const Color(0xFFEF6B6B);
      final cx = w * 0.50;
      final cy = h * 0.68;
      final r = w * 0.16;
      final heartPath = Path()
        ..moveTo(cx, cy + r * 0.95)
        ..cubicTo(cx - r * 1.45, cy + r * 0.1, cx - r * 0.85, cy - r * 0.95, cx, cy - r * 0.32)
        ..cubicTo(cx + r * 0.85, cy - r * 0.95, cx + r * 1.45, cy + r * 0.1, cx, cy + r * 0.95)
        ..close();
      canvas.drawPath(heartPath, heartFill);
      canvas.drawPath(heartPath, outline);
    } else if (pose == ChickPose.gear) {
      final gearPaint = Paint()..color = const Color(0xFFD5CFC4);
      canvas.drawCircle(Offset(w * 0.38, h * 0.68), w * 0.16, gearPaint);
      canvas.drawCircle(Offset(w * 0.38, h * 0.68), w * 0.16, outline);
      canvas.drawCircle(Offset(w * 0.38, h * 0.68), w * 0.06, yellowFill);
    }
  }

  @override
  bool shouldRepaint(covariant ChickPainter oldDelegate) => oldDelegate.pose != pose;
}

/// 日历通用小鸡头轮廓格子（带顶部珊瑚红三瓣鸡冠 + 圆润梨形小鸡头）
class ChickHeadDayCell extends StatelessWidget {
  final int day;
  final String subLabel;
  final Color fillColor;
  final Color textColor;
  final bool isSelected;
  final VoidCallback onTap;

  const ChickHeadDayCell({
    super.key,
    required this.day,
    required this.subLabel,
    required this.fillColor,
    required this.textColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _ChickHeadCellPainter(
          fillColor: fillColor,
          isSelected: isSelected,
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 9, left: 2, right: 2, bottom: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  height: 1.05,
                  color: textColor,
                ),
              ),
              if (subLabel.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subLabel,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    fontSize: 6.8,
                    height: 1.0,
                    color: textColor.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChickHeadCellPainter extends CustomPainter {
  final Color fillColor;
  final bool isSelected;

  _ChickHeadCellPainter({required this.fillColor, required this.isSelected});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outline = Paint()
      ..color = isSelected ? const Color(0xFF3E352E) : const Color(0xFF7D6B5D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSelected ? 2.0 : 1.1
      ..strokeJoin = StrokeJoin.round;

    final headPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final combPaint = Paint()
      ..color = const Color(0xFFE57C6B)
      ..style = PaintingStyle.fill;

    final combPath = Path()
      ..moveTo(w * 0.39, h * 0.19)
      ..quadraticBezierTo(w * 0.37, h * 0.05, w * 0.46, h * 0.09)
      ..quadraticBezierTo(w * 0.52, h * 0.03, w * 0.56, h * 0.10)
      ..quadraticBezierTo(w * 0.63, h * 0.07, w * 0.61, h * 0.19)
      ..close();
    canvas.drawPath(combPath, combPaint);
    canvas.drawPath(combPath, outline);

    final headPath = Path()
      ..moveTo(w * 0.50, h * 0.17)
      ..cubicTo(w * 0.74, h * 0.17, w * 0.88, h * 0.34, w * 0.92, h * 0.56)
      ..cubicTo(w * 0.96, h * 0.80, w * 0.78, h * 0.96, w * 0.50, h * 0.96)
      ..cubicTo(w * 0.22, h * 0.96, w * 0.04, h * 0.80, w * 0.08, h * 0.56)
      ..cubicTo(w * 0.12, h * 0.34, w * 0.26, h * 0.17, w * 0.50, h * 0.17)
      ..close();
    canvas.drawPath(headPath, headPaint);
    canvas.drawPath(headPath, outline);
  }

  @override
  bool shouldRepaint(covariant _ChickHeadCellPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.isSelected != isSelected;
}

class LoadingStateView extends StatelessWidget {
  const LoadingStateView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ChickMascot(pose: ChickPose.reading, size: 68),
          const SizedBox(height: 14),
          const CircularProgressIndicator(color: Color(0xFFD8A878)),
          const SizedBox(height: 12),
          Text(p.t('loading'), style: const TextStyle(color: Color(0xFF6E5D52))),
        ],
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorStateView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChickMascot(pose: ChickPose.alarm, size: 68),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6E5D52))),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(p.t('retry')),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD8A878),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 戴眼镜的小鸡本体作为滑块旋钮 (Slider Thumb)
class ChickThumbShape extends SliderComponentShape {
  final double size;
  const ChickThumbShape({this.size = 36});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size(size, size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final scale = 1.0 + 0.12 * activationAnimation.value;
    final s = size * scale;
    canvas.save();
    canvas.translate(center.dx - s / 2, center.dy - s / 2);
    canvas.drawCircle(
      Offset(s / 2, s * 0.58),
      s * 0.40,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    ChickPainter(ChickPose.glassesHead).paint(canvas, Size(s, s));
    canvas.restore();
  }
}

/// 🌐 한국어 · 中文 · EN · 日本語 언어 전환 캡슐
class LangCapsule extends StatelessWidget {
  const LangCapsule({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF0E9DC),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 6, right: 2),
            child: Icon(Icons.public, size: 15, color: Color(0xFF7A6A5E)),
          ),
          ...AppLocale.values.map((l) {
            final sel = p.locale == l;
            return GestureDetector(
              onTap: () => p.setLocale(l),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFFFE57F) : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  l.short,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                    color: const Color(0xFF3E352E),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
