import 'package:flutter/material.dart';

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
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: UnifiedChickPainter(pose),
      ),
    );
  }
}

/// 统一头部几何规范：所有姿态共享完全一致的三瓣鸡冠、头型弧度、豆豆眼、腮红与小嘴比例
class UnifiedChickPainter extends CustomPainter {
  final ChickPose pose;
  const UnifiedChickPainter(this.pose);

  static void drawUnifiedHead(
    Canvas canvas, {
    required Offset center,
    required double radiusX,
    required double radiusY,
    required bool withGlasses,
    required bool isSleeping,
    required Paint outline,
    required Paint yellowFill,
    required Paint combFill,
    required Paint beakFill,
    required Paint cheekFill,
    required Paint eyeFill,
  }) {
    final cx = center.dx;
    final cy = center.dy;

    // 1. 统一三瓣珊瑚红小鸡冠（锚定在头顶正上方）
    final topY = cy - radiusY;
    final combPath = Path()
      ..moveTo(cx - radiusX * 0.22, topY + radiusY * 0.06)
      ..quadraticBezierTo(
          cx - radiusX * 0.28, topY - radiusY * 0.34, cx - radiusX * 0.04, topY - radiusY * 0.20)
      ..quadraticBezierTo(
          cx + radiusX * 0.12, topY - radiusY * 0.40, cx + radiusX * 0.20, topY - radiusY * 0.12)
      ..quadraticBezierTo(
          cx + radiusX * 0.34, topY - radiusY * 0.18, cx + radiusX * 0.22, topY + radiusY * 0.08)
      ..close();
    canvas.drawPath(combPath, combFill);
    canvas.drawPath(combPath, outline);

    // 2. 统一圆润小鸡头部轮廓
    final headRect = Rect.fromCenter(center: center, width: radiusX * 2, height: radiusY * 2);
    canvas.drawOval(headRect, yellowFill);
    canvas.drawOval(headRect, outline);

    // 3. 统一腮红比例
    final cheekR = radiusX * 0.17;
    canvas.drawCircle(Offset(cx - radiusX * 0.56, cy + radiusY * 0.16), cheekR, cheekFill);
    canvas.drawCircle(Offset(cx + radiusX * 0.56, cy + radiusY * 0.16), cheekR, cheekFill);

    // 4. 统一双眼坐标
    final leftEye = Offset(cx - radiusX * 0.32, cy - radiusY * 0.05);
    final rightEye = Offset(cx + radiusX * 0.32, cy - radiusY * 0.05);
    if (isSleeping) {
      canvas.drawArc(
        Rect.fromCenter(center: leftEye, width: radiusX * 0.28, height: radiusY * 0.16),
        0,
        3.14,
        false,
        outline,
      );
      canvas.drawArc(
        Rect.fromCenter(center: rightEye, width: radiusX * 0.28, height: radiusY * 0.16),
        0,
        3.14,
        false,
        outline,
      );
    } else {
      final eyeR = radiusX * 0.095;
      canvas.drawCircle(leftEye, eyeR, eyeFill);
      canvas.drawCircle(rightEye, eyeR, eyeFill);
    }

    // 5. 戴圆框眼镜（滑块旋钮 & AI词典专用）
    if (withGlasses) {
      final glassR = radiusX * 0.29;
      canvas.drawCircle(leftEye, glassR, outline);
      canvas.drawCircle(rightEye, glassR, outline);
      canvas.drawLine(
        Offset(leftEye.dx + glassR, leftEye.dy),
        Offset(rightEye.dx - glassR, rightEye.dy),
        outline,
      );
    }

    // 6. 统一椭圆橙黄小嘴
    final beak = Rect.fromCenter(
      center: Offset(cx, cy + radiusY * 0.22),
      width: radiusX * 0.34,
      height: radiusY * 0.24,
    );
    canvas.drawOval(beak, beakFill);
    canvas.drawOval(beak, outline);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = Paint()
      ..color = const Color(0xFF5D4A3E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.045).clamp(1.2, 2.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final yellowFill = Paint()..color = const Color(0xFFFFE57F);
    final combFill = Paint()..color = const Color(0xFFEF7A6B);
    final beakFill = Paint()..color = const Color(0xFFF39C4F);
    final cheekFill = Paint()..color = const Color(0xFFF7A8A8).withValues(alpha: 0.65);
    final eyeFill = Paint()..color = const Color(0xFF4A3B32);

    // 纯头像模式（戴眼镜旋钮 / 探头）使用统一头部模板
    if (pose == ChickPose.glassesHead || pose == ChickPose.peeking) {
      drawUnifiedHead(
        canvas,
        center: Offset(w * 0.50, h * 0.56),
        radiusX: w * 0.38,
        radiusY: h * 0.33,
        withGlasses: pose == ChickPose.glassesHead,
        isSleeping: false,
        outline: outline,
        yellowFill: yellowFill,
        combFill: combFill,
        beakFill: beakFill,
        cheekFill: cheekFill,
        eyeFill: eyeFill,
      );
      if (pose == ChickPose.peeking) {
        final pawL = Rect.fromCenter(
            center: Offset(w * 0.24, h * 0.85), width: w * 0.19, height: h * 0.13);
        final pawR = Rect.fromCenter(
            center: Offset(w * 0.76, h * 0.85), width: w * 0.19, height: h * 0.13);
        canvas.drawOval(pawL, yellowFill);
        canvas.drawOval(pawL, outline);
        canvas.drawOval(pawR, yellowFill);
        canvas.drawOval(pawR, outline);
      }
      return;
    }

    // 全身姿态：统一头部锚点 + 圆润梨形身体
    final bodyPath = Path()
      ..moveTo(w * 0.50, h * 0.38)
      ..cubicTo(w * 0.76, h * 0.38, w * 0.84, h * 0.64, w * 0.78, h * 0.82)
      ..cubicTo(w * 0.72, h * 0.92, w * 0.28, h * 0.92, w * 0.22, h * 0.82)
      ..cubicTo(w * 0.16, h * 0.64, w * 0.24, h * 0.38, w * 0.50, h * 0.38)
      ..close();
    canvas.drawPath(bodyPath, yellowFill);
    canvas.drawPath(bodyPath, outline);

    drawUnifiedHead(
      canvas,
      center: Offset(w * 0.50, h * 0.38),
      radiusX: w * 0.27,
      radiusY: h * 0.23,
      withGlasses: false,
      isSleeping: pose == ChickPose.sleeping,
      outline: outline,
      yellowFill: yellowFill,
      combFill: combFill,
      beakFill: beakFill,
      cheekFill: cheekFill,
      eyeFill: eyeFill,
    );

    // 专属道具统一比例
    if (pose == ChickPose.reading || pose == ChickPose.sleeping) {
      final bookPaint = Paint()..color = const Color(0xFF9BB89E);
      final bookRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.70), width: w * 0.42, height: h * 0.26),
        Radius.circular(w * 0.05),
      );
      canvas.drawRRect(bookRect, bookPaint);
      canvas.drawRRect(bookRect, outline);
      canvas.drawLine(Offset(w * 0.50, h * 0.57), Offset(w * 0.50, h * 0.83), outline);
    } else if (pose == ChickPose.alarm) {
      final clockPaint = Paint()..color = const Color(0xFFEF8D7A);
      final clockFace = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(w * 0.40, h * 0.70), w * 0.17, clockPaint);
      canvas.drawCircle(Offset(w * 0.40, h * 0.70), w * 0.17, outline);
      canvas.drawCircle(Offset(w * 0.40, h * 0.70), w * 0.12, clockFace);
      canvas.drawLine(Offset(w * 0.40, h * 0.70), Offset(w * 0.40, h * 0.62), outline);
      canvas.drawLine(Offset(w * 0.40, h * 0.70), Offset(w * 0.46, h * 0.70), outline);
    } else if (pose == ChickPose.heart) {
      final heartFill = Paint()..color = const Color(0xFFEF6B6B);
      final cx = w * 0.50;
      final cy = h * 0.71;
      final r = w * 0.15;
      final heartPath = Path()
        ..moveTo(cx, cy + r * 0.95)
        ..cubicTo(cx - r * 1.45, cy + r * 0.1, cx - r * 0.85, cy - r * 0.95, cx, cy - r * 0.32)
        ..cubicTo(cx + r * 0.85, cy - r * 0.95, cx + r * 1.45, cy + r * 0.1, cx, cy + r * 0.95)
        ..close();
      canvas.drawPath(heartPath, heartFill);
      canvas.drawPath(heartPath, outline);
    } else if (pose == ChickPose.gear) {
      final gearPaint = Paint()..color = const Color(0xFFD5CFC4);
      canvas.drawCircle(Offset(w * 0.42, h * 0.70), w * 0.15, gearPaint);
      canvas.drawCircle(Offset(w * 0.42, h * 0.70), w * 0.15, outline);
      canvas.drawCircle(Offset(w * 0.42, h * 0.70), w * 0.055, yellowFill);
    }
  }

  @override
  bool shouldRepaint(covariant UnifiedChickPainter oldDelegate) => oldDelegate.pose != pose;
}

/// 戴眼镜的小鸡本体作为滑块旋钮（SliderThumbShape）
class ChickSliderThumbShape extends SliderComponentShape {
  final double thumbSize;
  const ChickSliderThumbShape({this.thumbSize = 28.0});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size(thumbSize, thumbSize);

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
    final scale = 1.0 + activationAnimation.value * 0.12;
    final rX = (thumbSize * 0.46) * scale;
    final rY = (thumbSize * 0.40) * scale;

    final outline = Paint()
      ..color = const Color(0xFF5D4A3E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    UnifiedChickPainter.drawUnifiedHead(
      canvas,
      center: Offset(center.dx, center.dy + 2),
      radiusX: rX,
      radiusY: rY,
      withGlasses: true,
      isSleeping: false,
      outline: outline,
      yellowFill: Paint()..color = const Color(0xFFFFE57F),
      combFill: Paint()..color = const Color(0xFFEF7A6B),
      beakFill: Paint()..color = const Color(0xFFF39C4F),
      cheekFill: Paint()..color = const Color(0xFFF7A8A8).withValues(alpha: 0.7),
      eyeFill: Paint()..color = const Color(0xFF4A3B32),
    );
  }
}

/// 日历通用小鸡头轮廓格子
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
