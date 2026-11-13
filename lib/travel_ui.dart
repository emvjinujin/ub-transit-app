import 'package:flutter/material.dart';

import 'travel_data.dart';

const travelBlue = Color(0xFF1769FF);
const travelInk = Color(0xFF172033);
const travelMuted = Color(0xFF687386);
const travelCream = Color(0xFFF6F8FB);
// Legacy name retained so existing travel screens share the new accent surface.
const travelLime = Color(0xFFE8F0FF);
const travelBorder = Color(0xFFE2E7EF);

String travelText(bool english, String mn, String en) => english ? en : mn;

IconData travelModeIcon(TravelMode mode) => switch (mode) {
  TravelMode.bus => Icons.directions_bus_rounded,
  TravelMode.train => Icons.train_rounded,
  TravelMode.flight => Icons.flight_rounded,
  TravelMode.car => Icons.directions_car_rounded,
};

String travelModeName(TravelMode mode, bool english) => switch (mode) {
  TravelMode.bus => travelText(english, 'Автобус', 'Bus'),
  TravelMode.train => travelText(english, 'Галт тэрэг', 'Train'),
  TravelMode.flight => travelText(english, 'Нислэг', 'Flight'),
  TravelMode.car => travelText(english, 'Автомашин', 'Car'),
};

String travelDateLabel(DateTime date, bool english) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return english
      ? '${date.day} ${months[date.month - 1]}, ${date.year}'
      : '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
}

class TravelSampleNotice extends StatelessWidget {
  const TravelSampleNotice({
    super.key,
    required this.english,
    this.compact = false,
  });
  final bool english;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: travelLime,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, size: 16, color: travelInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            travelText(
              english,
              compact
                  ? 'Цаг, үнэ нь жишээ өгөгдөл.'
                  : 'Жишээ хуваарь, үнэ. Бодит аяллын мэдээллийг оператороос шалгана уу.',
              compact
                  ? 'Sample times and fares.'
                  : 'Sample schedules and fares. Confirm real travel details with the operator.',
            ),
            style: const TextStyle(fontSize: 12, height: 1.4, color: travelInk),
          ),
        ),
      ],
    ),
  );
}

/// An original, code-drawn landscape; it needs no remote image connection.
class SteppeLandscape extends StatelessWidget {
  const SteppeLandscape({super.key, this.variant = 0});
  final int variant;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SteppePainter(variant),
    child: const SizedBox.expand(),
  );
}

class _SteppePainter extends CustomPainter {
  _SteppePainter(this.variant);
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final desert = variant == 2;
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: desert
            ? [const Color(0xFFF1DCC0), const Color(0xFFF7EAD7)]
            : [const Color(0xFFC6DECE), const Color(0xFFE2EEDB)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);
    canvas.drawCircle(
      Offset(w * .79, h * .24),
      h * .12,
      Paint()..color = const Color(0xFFFFF7DB),
    );
    Path ridge(List<Offset> points) {
      final path = Path()..moveTo(0, h);
      for (final point in points) {
        path.lineTo(point.dx * w, point.dy * h);
      }
      return path
        ..lineTo(w, h)
        ..close();
    }

    canvas.drawPath(
      ridge([
        const Offset(0, .63),
        const Offset(.2, .24),
        const Offset(.38, .58),
        const Offset(.61, .29),
        const Offset(.81, .62),
        const Offset(1, .44),
      ]),
      Paint()
        ..color = desert ? const Color(0xFFC7AD89) : const Color(0xFF91B2A1),
    );
    if (!desert) {
      canvas.drawPath(
        Path()
          ..moveTo(w * .12, h * .40)
          ..lineTo(w * .2, h * .24)
          ..lineTo(w * .29, h * .42)
          ..lineTo(w * .21, h * .36)
          ..close(),
        Paint()..color = const Color(0xFFE9F0E4),
      );
      canvas.drawPath(
        Path()
          ..moveTo(w * .53, h * .43)
          ..lineTo(w * .61, h * .29)
          ..lineTo(w * .69, h * .44)
          ..lineTo(w * .62, h * .39)
          ..close(),
        Paint()..color = const Color(0xFFE9F0E4),
      );
    }
    final middle = Path()
      ..moveTo(0, h * .74)
      ..quadraticBezierTo(w * .3, h * .47, w * .62, h * .70)
      ..quadraticBezierTo(w * .8, h * .76, w, h * .60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      middle,
      Paint()
        ..color = desert ? const Color(0xFFD7BB8E) : const Color(0xFF679181),
    );
    final front = Path()
      ..moveTo(0, h * .84)
      ..quadraticBezierTo(w * .28, h * .72, w * .53, h * .84)
      ..quadraticBezierTo(w * .75, h * .99, w, h * .80)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      front,
      Paint()
        ..color = desert ? const Color(0xFFAC8659) : const Color(0xFF355F50),
    );
    if (variant == 1) {
      final river = Path()
        ..moveTo(w * .42, h * .69)
        ..quadraticBezierTo(w * .26, h * .83, w * .58, h)
        ..lineTo(w * .79, h)
        ..quadraticBezierTo(w * .32, h * .85, w * .45, h * .69)
        ..close();
      canvas.drawPath(river, Paint()..color = const Color(0xFFA7C9B7));
    } else {
      final road = Path()
        ..moveTo(w * .61, h * .7)
        ..quadraticBezierTo(w * .49, h * .8, w * .69, h)
        ..lineTo(w * .76, h)
        ..quadraticBezierTo(w * .55, h * .82, w * .64, h * .7)
        ..close();
      canvas.drawPath(
        road,
        Paint()
          ..color = desert ? const Color(0xFFE5CEA6) : const Color(0xFF9CAE84),
      );
    }
    final ger = Offset(w * .22, h * .81);
    final gerWidth = h * .18;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: ger, width: gerWidth, height: gerWidth * .48),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFF2ECD7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(ger.dx - gerWidth / 2, ger.dy - gerWidth * .22)
        ..lineTo(ger.dx, ger.dy - gerWidth * .52)
        ..lineTo(ger.dx + gerWidth / 2, ger.dy - gerWidth * .22)
        ..close(),
      Paint()..color = const Color(0xFFFFF9E7),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(ger.dx, ger.dy + gerWidth * .07),
        width: gerWidth * .17,
        height: gerWidth * .34,
      ),
      Paint()..color = const Color(0xFF8A7358),
    );
  }

  @override
  bool shouldRepaint(covariant _SteppePainter oldDelegate) =>
      variant != oldDelegate.variant;
}
