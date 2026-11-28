import 'package:flutter/material.dart';

import 'travel_ui.dart';

enum PhoneAuthHeroStep { login, signup, verify, complete }

/// A decorative city scene that extends from the navigation bar to the form.
class PhoneAuthHero extends StatefulWidget {
  const PhoneAuthHero({super.key, required this.step});

  static const topColor = Color(0xFF111C34);
  final PhoneAuthHeroStep step;

  @override
  State<PhoneAuthHero> createState() => _PhoneAuthHeroState();
}

class _PhoneAuthHeroState extends State<PhoneAuthHero>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1480),
    value: 1,
  );
  bool? _reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    _play();
  }

  @override
  void didUpdateWidget(covariant PhoneAuthHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) _play();
  }

  void _play() {
    if (_reduceMotion == true) {
      _motion.value = 1;
    } else {
      _motion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact =
        widget.step == PhoneAuthHeroStep.verify ||
        widget.step == PhoneAuthHeroStep.complete;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          height: compact ? 126 : 184,
          width: double.infinity,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  PhoneAuthHero.topColor,
                  Color(0xFF193768),
                  Color(0xFF31558A),
                ],
                stops: [0, .69, 1],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _CityIllustration(_motion),
                      ),
                    ),
                  ),
                ),
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: 31,
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x00F6F8FB),
                            Color(0xA0F6F8FB),
                            travelCream,
                          ],
                          stops: [0, .55, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CityIllustration extends CustomPainter {
  _CityIllustration(this.motion) : super(repaint: motion);

  final Animation<double> motion;
  static const _mint = Color(0xFF9DF3E1);
  static const _night = Color(0xFF152748);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 390, size.height / 184);
    _drawSkyline(canvas);
    _drawRoute(canvas);
    canvas.restore();
  }

  void _drawSkyline(Canvas canvas) {
    final sun = Paint()..color = const Color(0x334C86D4);
    canvas.drawCircle(const Offset(296, 49), 34, sun);
    canvas.drawCircle(
      const Offset(296, 49),
      18,
      Paint()..color = const Color(0x405C9BED),
    );

    final distant = Path()
      ..moveTo(0, 79)
      ..lineTo(49, 42)
      ..lineTo(67, 54)
      ..lineTo(97, 30)
      ..lineTo(134, 67)
      ..lineTo(159, 49)
      ..lineTo(224, 87)
      ..lineTo(284, 63)
      ..lineTo(312, 72)
      ..lineTo(355, 47)
      ..lineTo(390, 69)
      ..lineTo(390, 157)
      ..lineTo(0, 157)
      ..close();
    canvas.drawPath(distant, Paint()..color = const Color(0xFF28508A));
    final nearest = Path()
      ..moveTo(0, 99)
      ..lineTo(43, 78)
      ..lineTo(81, 96)
      ..lineTo(118, 65)
      ..lineTo(182, 108)
      ..lineTo(238, 83)
      ..lineTo(285, 102)
      ..lineTo(326, 80)
      ..lineTo(390, 95)
      ..lineTo(390, 161)
      ..lineTo(0, 161)
      ..close();
    canvas.drawPath(nearest, Paint()..color = const Color(0xFF203F73));

    const buildings = [
      Rect.fromLTWH(21, 91, 27, 44),
      Rect.fromLTWH(52, 77, 29, 58),
      Rect.fromLTWH(85, 101, 17, 34),
      Rect.fromLTWH(112, 94, 33, 41),
      Rect.fromLTWH(154, 80, 25, 55),
      Rect.fromLTWH(318, 82, 27, 53),
      Rect.fromLTWH(350, 68, 28, 67),
    ];
    final wall = Paint()..color = const Color(0xFF1A315C);
    final window = Paint()..color = const Color(0xFF4C76A9);
    for (final building in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(building, const Radius.circular(2)),
        wall,
      );
      for (var x = building.left + 6; x < building.right - 3; x += 8) {
        for (var y = building.top + 7; y < 122; y += 10) {
          canvas.drawRect(Rect.fromLTWH(x, y, 3, 4), window);
        }
      }
    }
    canvas.drawRect(
      const Rect.fromLTWH(0, 133, 390, 51),
      Paint()..color = const Color(0xFF182E55),
    );
  }

  void _drawRoute(Canvas canvas) {
    final path = Path()
      ..moveTo(0, 151)
      ..cubicTo(82, 151, 92, 133, 152, 134)
      ..cubicTo(230, 136, 274, 150, 390, 128);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      path,
      stroke
        ..strokeWidth = 13
        ..color = const Color(0x524DEBCF),
    );
    canvas.drawPath(
      path,
      stroke
        ..strokeWidth = 2.4
        ..color = _mint,
    );
    final metric = path.computeMetrics().first;
    for (final stop in [.12, .43, .83]) {
      final center = metric.getTangentForOffset(metric.length * stop)!.position;
      canvas.drawCircle(center, 4, Paint()..color = _mint);
      canvas.drawCircle(center, 1.8, Paint()..color = _night);
    }

    final position = .24 + .48 * Curves.easeOutCubic.transform(motion.value);
    final bus = metric.getTangentForOffset(metric.length * position)!;
    canvas.save();
    canvas.translate(bus.position.dx, bus.position.dy - 3);
    _drawBus(canvas);
    canvas.restore();
  }

  void _drawBus(Canvas canvas) {
    final dark = Paint()..color = _night;
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-44, -40, 88, 34),
      const Radius.circular(8),
    );
    canvas.drawOval(
      const Rect.fromLTWH(-48, -8, 99, 12),
      Paint()..color = const Color(0x55111C34),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF59DCC5));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-40, -35, 79, 17),
        const Radius.circular(4),
      ),
      dark,
    );
    final reflection = Paint()..color = const Color(0xFF6AC9D6);
    for (final x in [-34.0, -15.0, 4.0, 22.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, -32, 12, 10),
          const Radius.circular(2),
        ),
        reflection,
      );
    }
    canvas.drawLine(
      const Offset(-38, -14),
      const Offset(40, -14),
      Paint()
        ..color = const Color(0xFFC6FFF3)
        ..strokeWidth = 2,
    );
    for (final x in [-27.0, 27.0]) {
      canvas.drawCircle(Offset(x, -6), 7, dark);
      canvas.drawCircle(Offset(x, -6), 2.8, Paint()..color = _mint);
    }
    canvas.drawCircle(
      const Offset(42, -15),
      2,
      Paint()..color = const Color(0xFFFFF4C3),
    );
  }

  @override
  bool shouldRepaint(covariant _CityIllustration oldDelegate) =>
      oldDelegate.motion != motion;
}
