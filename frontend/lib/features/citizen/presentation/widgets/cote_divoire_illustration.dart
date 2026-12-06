import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class CoteDIvoireIllustration extends StatelessWidget {
  const CoteDIvoireIllustration({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CoteDIvoirePainter(),
    child: const SizedBox.expand(),
  );
}

class _CoteDIvoirePainter extends CustomPainter {
  static const _designSize = Size(320, 270);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / _designSize.width,
      size.height / _designSize.height,
    );
    final offset = Offset(
      (size.width - _designSize.width * scale) / 2,
      (size.height - _designSize.height * scale) / 2,
    );
    canvas
      ..save()
      ..translate(offset.dx, offset.dy)
      ..scale(scale);

    final country = _countryPath();
    canvas.drawShadow(
      country.shift(const Offset(0, 8)),
      const Color(0x402E7D32),
      16,
      true,
    );
    canvas.drawPath(
      country,
      Paint()
        ..color = const Color(0xFFB8D4C1)
        ..style = PaintingStyle.fill,
    );
    canvas.translate(0, -3);
    final innerCountry = country.shift(const Offset(0, 0));
    canvas.save();
    canvas.clipPath(innerCountry);
    _drawLandscape(canvas);
    canvas.restore();
    canvas.drawPath(
      innerCountry,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawPath(
      innerCountry,
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _drawAccents(canvas);
    canvas.restore();
  }

  Path _countryPath() => Path()
    ..moveTo(43, 34)
    ..cubicTo(88, 30, 145, 34, 190, 27)
    ..lineTo(228, 35)
    ..lineTo(255, 40)
    ..lineTo(273, 61)
    ..lineTo(276, 91)
    ..lineTo(267, 113)
    ..lineTo(262, 139)
    ..lineTo(251, 162)
    ..lineTo(238, 181)
    ..lineTo(223, 199)
    ..lineTo(205, 215)
    ..lineTo(188, 231)
    ..lineTo(168, 240)
    ..lineTo(145, 236)
    ..lineTo(127, 229)
    ..lineTo(107, 226)
    ..lineTo(91, 216)
    ..lineTo(76, 207)
    ..lineTo(64, 190)
    ..lineTo(56, 173)
    ..lineTo(47, 159)
    ..lineTo(45, 141)
    ..lineTo(39, 125)
    ..lineTo(36, 104)
    ..lineTo(39, 81)
    ..lineTo(37, 59)
    ..close();

  void _drawLandscape(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 320, 270),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDDF2F7), Color(0xFFF9F7E9)],
        ).createShader(const Rect.fromLTWH(0, 0, 320, 270)),
    );
    canvas.drawCircle(
      const Offset(222, 81),
      24,
      Paint()..color = const Color(0xFFFFE6A6),
    );
    _drawCloud(canvas, const Offset(89, 73), 0.75);
    _drawCloud(canvas, const Offset(177, 56), 0.55);

    final distantHill = Path()
      ..moveTo(0, 150)
      ..cubicTo(55, 121, 82, 145, 123, 130)
      ..cubicTo(172, 111, 210, 135, 320, 112)
      ..lineTo(320, 220)
      ..lineTo(0, 220)
      ..close();
    canvas.drawPath(distantHill, Paint()..color = const Color(0xFF9BC6A0));

    final nearHill = Path()
      ..moveTo(0, 173)
      ..cubicTo(62, 145, 103, 169, 155, 151)
      ..cubicTo(207, 135, 258, 153, 320, 135)
      ..lineTo(320, 234)
      ..lineTo(0, 234)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = const Color(0xFF68A86D));
    _drawHut(canvas, const Offset(101, 151), 0.82);
    _drawHut(canvas, const Offset(132, 160), 0.62);
    _drawPalm(canvas, const Offset(71, 193), 0.85);
    _drawPalm(canvas, const Offset(247, 185), 1.05);

    canvas.drawOval(
      const Rect.fromLTWH(83, 201, 168, 39),
      Paint()..color = const Color(0xFF478E52),
    );
    _drawHealthWorker(canvas);
    _drawPhoneInterface(canvas);
    _drawPulseBadge(canvas);
    _drawNetworkSignals(canvas);
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final paint = Paint()..color = const Color(0xDFFFFFFF);
    canvas
      ..drawCircle(center.translate(-9 * scale, 0), 8 * scale, paint)
      ..drawCircle(center.translate(0, -4 * scale), 11 * scale, paint)
      ..drawCircle(center.translate(10 * scale, 1 * scale), 7 * scale, paint)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(1 * scale, 4 * scale),
            width: 26 * scale,
            height: 9 * scale,
          ),
          Radius.circular(5 * scale),
        ),
        paint,
      );
  }

  void _drawHut(Canvas canvas, Offset origin, double scale) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    canvas.drawRect(
      const Rect.fromLTWH(0, 12, 39, 28),
      Paint()..color = const Color(0xFFE6C58A),
    );
    final roof = Path()
      ..moveTo(-5, 14)
      ..lineTo(19, 0)
      ..lineTo(44, 14)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF9A5E3B));
    canvas.drawRect(
      const Rect.fromLTWH(15, 25, 9, 15),
      Paint()..color = const Color(0xFF78503A),
    );
    canvas.drawRect(
      const Rect.fromLTWH(4, 19, 7, 7),
      Paint()..color = const Color(0xFFB7DCE0),
    );
    canvas.restore();
  }

  void _drawPalm(Canvas canvas, Offset base, double scale) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.scale(scale);
    final trunk = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(7, -34, -1, -64);
    canvas.drawPath(
      trunk,
      Paint()
        ..color = const Color(0xFF795438)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    final crown = const Offset(-1, -63);
    for (final angle in [-2.8, -2.2, -1.55, -0.9, -0.25, 0.35]) {
      final end = Offset(
        crown.dx + math.cos(angle) * 30,
        crown.dy + math.sin(angle) * 19,
      );
      final frond = Path()
        ..moveTo(crown.dx, crown.dy)
        ..quadraticBezierTo(
          crown.dx + math.cos(angle) * 17,
          crown.dy + math.sin(angle) * 20,
          end.dx,
          end.dy,
        );
      canvas.drawPath(
        frond,
        Paint()
          ..color = const Color(0xFF28764A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  void _drawHealthWorker(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(154, 218, 52, 8),
      Paint()..color = const Color(0x3030472E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(160, 185, 17, 38),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF274C67),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(180, 185, 17, 38),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF274C67),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(155, 146, 47, 47),
        const Radius.circular(15),
      ),
      Paint()..color = const Color(0xFFFAFCF9),
    );
    final coat = Path()
      ..moveTo(157, 151)
      ..lineTo(168, 144)
      ..lineTo(177, 157)
      ..lineTo(186, 144)
      ..lineTo(200, 151)
      ..lineTo(197, 190)
      ..lineTo(160, 190)
      ..close();
    canvas.drawPath(coat, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(
      coat,
      Paint()
        ..color = const Color(0xFFB9D7D1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawPath(
      Path()
        ..moveTo(168, 146)
        ..lineTo(177, 159)
        ..lineTo(186, 146)
        ..lineTo(183, 183)
        ..lineTo(171, 183)
        ..close(),
      Paint()..color = const Color(0xFF42A99B),
    );
    canvas.drawCircle(
      const Offset(177, 132),
      12,
      Paint()..color = const Color(0xFF754B37),
    );
    canvas.drawArc(
      const Rect.fromLTWH(164, 119, 26, 19),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFF1F3541)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(173, 132),
      1.2,
      Paint()..color = const Color(0xFF172B4D),
    );
    canvas.drawCircle(
      const Offset(181, 132),
      1.2,
      Paint()..color = const Color(0xFF172B4D),
    );
    canvas.drawPath(
      Path()
        ..moveTo(158, 153)
        ..quadraticBezierTo(149, 163, 156, 175)
        ..lineTo(165, 165),
      Paint()
        ..color = const Color(0xFFFAFCF9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(194, 154),
      const Offset(205, 165),
      Paint()
        ..color = const Color(0xFFFAFCF9)
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(201, 158, 12, 20),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF1769AA),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(203, 161, 8, 13),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFEAF7FC),
    );
    canvas.drawCircle(
      const Offset(189, 162),
      3.5,
      Paint()..color = const Color(0xFFE9B99D),
    );
  }

  void _drawPulseBadge(Canvas canvas) {
    final badge = RRect.fromRectAndRadius(
      const Rect.fromLTWH(216, 79, 45, 31),
      const Radius.circular(12),
    );
    canvas.drawRRect(badge, Paint()..color = const Color(0xF5FFFFFF));
    canvas.drawRRect(
      badge,
      Paint()
        ..color = const Color(0xFFE7F3E8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final pulse = Path()
      ..moveTo(223, 95)
      ..lineTo(230, 95)
      ..lineTo(234, 88)
      ..lineTo(239, 101)
      ..lineTo(244, 92)
      ..lineTo(248, 95)
      ..lineTo(254, 95);
    canvas.drawPath(
      pulse,
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawPhoneInterface(Canvas canvas) {
    final phone = RRect.fromRectAndRadius(
      const Rect.fromLTWH(198, 155, 20, 31),
      const Radius.circular(4),
    );
    canvas.drawRRect(phone, Paint()..color = const Color(0xFF102A43));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(200.5, 158, 15, 24.5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF7FBF8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(203, 161, 10, 3),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFF2E7D32),
    );
    canvas.drawCircle(
      const Offset(208, 169),
      3.2,
      Paint()
        ..color = const Color(0xFFEAF5EC)
        ..style = PaintingStyle.fill,
    );
    canvas.drawLine(
      const Offset(204, 169),
      const Offset(212, 169),
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..strokeWidth = 0.8,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(203, 174, 10, 5),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFF1769AA),
    );
  }

  void _drawNetworkSignals(Canvas canvas) {
    final networkPaint = Paint()
      ..color = const Color(0xA02E7D32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawLine(
      const Offset(218, 170),
      const Offset(239, 137),
      networkPaint,
    );
    canvas.drawLine(
      const Offset(239, 137),
      const Offset(267, 116),
      networkPaint,
    );
    canvas.drawLine(
      const Offset(239, 137),
      const Offset(258, 151),
      networkPaint,
    );

    for (final node in const [
      Offset(218, 170),
      Offset(239, 137),
      Offset(267, 116),
      Offset(258, 151),
    ]) {
      canvas.drawCircle(
        node,
        6,
        Paint()
          ..color = const Color(0xEFFFFFFF)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        node,
        3,
        Paint()
          ..color = const Color(0xFF13B8A6)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        node,
        7.5,
        Paint()
          ..color = const Color(0x5513B8A6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(252, 84, 24, 17),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xF5FFFFFF),
    );
    canvas.drawCircle(
      const Offset(264, 92.5),
      4.5,
      Paint()
        ..color = const Color(0xFF1769AA)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      const Offset(264, 92.5),
      1.5,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.fill,
    );
  }

  void _drawAccents(Canvas canvas) {
    canvas.drawCircle(
      const Offset(35, 183),
      4,
      Paint()..color = const Color(0xFFF9A825),
    );
    canvas.drawCircle(
      const Offset(280, 132),
      3,
      Paint()..color = const Color(0xFF1769AA),
    );
  }

  @override
  bool shouldRepaint(covariant _CoteDIvoirePainter oldDelegate) => false;
}
