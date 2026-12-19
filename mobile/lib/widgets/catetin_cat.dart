import "package:flutter/material.dart";

enum CatMood { happy, chill, curious }

/// Adorable vector Catetin cat mascot faithfully crafted from the Figma SVG:
/// warm biscuit cream fur (#E6CBA1), sage outline (#456954), and peach-coral
/// inner ears & rosy blush cheeks (#E9A18C).
class CatetinCat extends StatelessWidget {
  final double size;
  final CatMood mood;

  const CatetinCat({
    super.key,
    this.size = 42,
    this.mood = CatMood.happy,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * (110 / 120),
      child: CustomPaint(
        painter: _CatPainter(mood: mood),
      ),
    );
  }
}

class _CatPainter extends CustomPainter {
  final CatMood mood;

  const _CatPainter({required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    // Original SVG viewBox: 0 0 120 110
    canvas.save();
    canvas.scale(size.width / 120.0, size.height / 110.0);

    const furColor = Color(0xFFE6CBA1);
    const strokeColor = Color(0xFF456954);
    const blushColor = Color(0xFFE9A18C);

    // 1. Head + pointed ears silhouette
    final head = Path()
      ..moveTo(22, 48)
      ..lineTo(20, 17)
      ..lineTo(47, 34)
      ..cubicTo(56, 31, 64, 31, 73, 34)
      ..lineTo(100, 17)
      ..lineTo(98, 48)
      ..cubicTo(119, 91, 95, 103, 60, 103)
      ..cubicTo(25, 103, 1, 91, 22, 48)
      ..close();

    canvas.drawPath(
      head,
      Paint()
        ..color = furColor
        ..style = PaintingStyle.fill,
    );

    // 2. Inner ears (soft coral)
    final leftEar = Path()
      ..moveTo(29, 30)
      ..lineTo(32, 47)
      ..lineTo(43, 38)
      ..close();
    final rightEar = Path()
      ..moveTo(91, 30)
      ..lineTo(88, 47)
      ..lineTo(77, 38)
      ..close();

    final blushPaint = Paint()
      ..color = blushColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(leftEar, blushPaint);
    canvas.drawPath(rightEar, blushPaint);

    // 3. Rosy cheeks
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 76), width: 16, height: 8),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(88, 76), width: 16, height: 8),
      blushPaint,
    );

    // 4. Head outline
    canvas.drawPath(
      head,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // 5. Eyes + nose + smile
    final faceStroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (mood == CatMood.chill) {
      // Relaxed happy curved eyes (^ ^)
      final leftEye = Path()
        ..moveTo(32, 66)
        ..quadraticBezierTo(37, 60, 42, 66);
      final rightEye = Path()
        ..moveTo(78, 66)
        ..quadraticBezierTo(83, 60, 88, 66);
      canvas.drawPath(leftEye, faceStroke);
      canvas.drawPath(rightEye, faceStroke);
    } else if (mood == CatMood.curious) {
      // One raised eye + round dot eyes
      canvas.drawCircle(const Offset(37, 65), 3.0, Paint()..color = strokeColor);
      canvas.drawCircle(const Offset(83, 64), 3.4, Paint()..color = strokeColor);
    } else {
      // Figma signature cute vertical pill eyes
      canvas.drawLine(const Offset(37, 63), const Offset(37, 68), faceStroke);
      canvas.drawLine(const Offset(83, 63), const Offset(83, 68), faceStroke);
    }

    // Little triangle nose
    final nose = Path()
      ..moveTo(57, 73)
      ..lineTo(63, 73)
      ..lineTo(60, 77)
      ..close();
    canvas.drawPath(nose, Paint()..color = strokeColor);

    // Gentle cat smile
    final smile = Path()
      ..moveTo(51, 79)
      ..quadraticBezierTo(60, 87, 69, 79);
    canvas.drawPath(smile, faceStroke);

    // 6. Whiskers
    final whiskerStroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(const Offset(13, 67), const Offset(25, 70), whiskerStroke);
    canvas.drawLine(const Offset(11, 80), const Offset(24, 78), whiskerStroke);
    canvas.drawLine(const Offset(107, 67), const Offset(95, 70), whiskerStroke);
    canvas.drawLine(const Offset(109, 80), const Offset(96, 78), whiskerStroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CatPainter oldDelegate) =>
      oldDelegate.mood != mood;
}
