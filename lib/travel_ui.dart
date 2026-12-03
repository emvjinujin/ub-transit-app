import 'package:flutter/material.dart';

import 'app_store.dart' show formatTugrik;
import 'travel_data.dart';
import 'travel_motion.dart';

// Airbnb-inspired palette: clean white surfaces, near-black type and a warm
// rose accent used sparingly for primary actions and selected states.
/// Primary accent. The legacy name is kept so every screen picks up the new
/// rose accent without per-file changes.
const travelBlue = travelRose;
const travelInk = Color(0xFF222222);
const travelMuted = Color(0xFF6A6A6A);
const travelCream = Color(0xFFFFFFFF);
const travelSoft = Color(0xFFF7F7F7);
const travelRose = Color(0xFF1769FF);
const travelRoseDark = Color(0xFF0F4FD6);
const travelLime = Color(0xFFEAF1FF);
const travelBorder = Color(0xFFEBEBEB);
const travelChipGrey = Color(0xFFF1F2F4);

/// Spacing on an 8-point grid (Material 3), with 4 for tight pairs.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal margin for page content.
  static const double page = 16;
}

/// Height of the floating glass navigation bar, including its gap.
const travelNavHeight = 64.0;

/// Bottom space a scrolling page needs so its last item clears the floating
/// navigation bar that content scrolls beneath.
double travelNavInset(BuildContext context) => MediaQuery.paddingOf(context).bottom + Space.lg;

const travelCardShadow = [
  BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6)),
  BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
];

const travelRoseGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFF2F7BFF), Color(0xFF1E6BFF), Color(0xFF0F4FD6)],
);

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
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return english
      ? '${date.day} ${months[date.month - 1]}, ${date.year}'
      : '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
}

String travelShortDate(DateTime date, bool english) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return english ? '${months[date.month - 1]} ${date.day}' : '${date.month}-р сарын ${date.day}';
}

/// Which painted landscape represents each place.
int travelPlaceVariant(String id) => switch (id) {
  'kharkhorin' => 0,
  'murun' => 1,
  'dalanzadgad' => 2,
  'darkhan' => 3,
  'erdenet' => 4,
  'olgii' => 5,
  _ => 0,
};

String travelPlaceTagline(String id, bool english) => switch (id) {
  'kharkhorin' => travelText(english, 'Эртний нийслэл, Орхоны хөндий', 'Ancient capital, Orkhon Valley'),
  'murun' => travelText(english, 'Хөвсгөл нуурын үүд', 'Gateway to Khuvsgul Lake'),
  'dalanzadgad' => travelText(english, 'Говийн элсэн манхан', 'Dunes of the Gobi'),
  'darkhan' => travelText(english, 'Хойд зүгийн тайван хот', 'Calm city of the north'),
  'erdenet' => travelText(english, 'Уул уурхайн хот, ногоон уулс', 'Mining city, green hills'),
  'olgii' => travelText(english, 'Алтайн цаст оргилууд', 'Snowy peaks of the Altai'),
  _ => travelText(english, 'Монголын зүрх', 'Heart of Mongolia'),
};

class TravelSampleNotice extends StatelessWidget {
  const TravelSampleNotice({super.key, required this.english, this.compact = false});
  final bool english;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: travelSoft, borderRadius: BorderRadius.circular(12)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.info_outline_rounded, size: 16, color: travelMuted),
      const SizedBox(width: 10),
      Expanded(child: Text(
        travelText(english,
          compact ? 'Цаг, үнэ нь жишээ өгөгдөл.' : 'Жишээ хуваарь, үнэ. Бодит аяллын мэдээллийг оператороос шалгана уу.',
          compact ? 'Sample times and fares.' : 'Sample schedules and fares. Confirm real travel details with the operator.'),
        style: const TextStyle(fontSize: 12, height: 1.45, color: travelMuted),
      )),
    ]),
  );
}

/// Soft grey chip used for filters and categories.
class TravelChip extends StatelessWidget {
  const TravelChip({super.key, required this.label, required this.onTap, this.icon, this.selected = false, this.dropdown = false});
  final String label;
  final IconData? icon;
  final bool selected;
  final bool dropdown;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true, selected: selected, label: label,
    child: Pressable(
      onTap: onTap, scale: .94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        decoration: BoxDecoration(color: selected ? travelInk : travelChipGrey, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: selected ? Colors.white : travelInk), const SizedBox(width: Space.sm)],
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: selected ? Colors.white : travelInk)),
          if (dropdown) ...[const SizedBox(width: 4), Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: selected ? Colors.white : travelInk)],
        ]),
      ),
    ),
  );
}

/// Horizontal row of transport chips ("All", bus, train...).
class TravelModeTabs extends StatelessWidget {
  const TravelModeTabs({super.key, required this.english, required this.selected, required this.onChanged, this.leading});
  final bool english;
  final TravelMode? selected;
  final ValueChanged<TravelMode?> onChanged;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.page, Space.sm),
      children: [
        if (leading != null) Padding(padding: const EdgeInsets.only(right: Space.sm), child: leading),
        Padding(padding: const EdgeInsets.only(right: Space.sm), child: TravelChip(label: travelText(english, 'Бүгд', 'All'), icon: Icons.tune_rounded, selected: selected == null, onTap: () => onChanged(null))),
        for (final mode in TravelMode.values) Padding(padding: const EdgeInsets.only(right: Space.sm), child: TravelChip(label: travelModeName(mode, english), icon: travelModeIcon(mode), selected: selected == mode, onTap: () => onChanged(mode))),
      ],
    ),
  );
}

/// Floating pill button (e.g. "Map" / "List") hovering over content.
class TravelFloatingPill extends StatelessWidget {
  const TravelFloatingPill({super.key, required this.icon, required this.label, required this.onTap, this.dark = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dark;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true, label: label,
    child: Pressable(
      onTap: onTap, scale: .93,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        decoration: BoxDecoration(
          color: dark ? travelInk : travelRose,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 20, color: Colors.white),
          const SizedBox(width: Space.sm),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: .1)),
        ]),
      ),
    ),
  );
}

/// Small dark pill label, e.g. "1 of 9" or a distance tag on a map.
class TravelDarkPill extends StatelessWidget {
  const TravelDarkPill({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: travelInk.withValues(alpha: .88), borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
  );
}

/// White round button used on photos (save, directions...).
class TravelPhotoButton extends StatelessWidget {
  const TravelPhotoButton({super.key, required this.child, required this.onPressed, required this.tooltip});
  final Widget child;
  final VoidCallback? onPressed;
  final String tooltip;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true, label: tooltip,
      child: Pressable(
        onTap: onPressed, scale: .88,
        child: Container(
          width: 40, height: 40, alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .95), shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 2))]),
          child: child,
        ),
      ),
    ),
  );
}

/// A tiny painted route map shown in the corner of photo cards.
class TravelMiniMap extends StatelessWidget {
  const TravelMiniMap({super.key, this.seed = 0, this.size = 64});
  final int seed;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 2.5), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(10), child: CustomPaint(painter: _MiniMapPainter(seed))),
  );
}

class _MiniMapPainter extends CustomPainter {
  _MiniMapPainter(this.seed);
  final int seed;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEFF2EC));
    final park = Paint()..color = const Color(0xFFD6E8CF);
    canvas.drawCircle(Offset(w * (.2 + (seed % 3) * .25), h * .7), w * .28, park);
    final road = Paint()..color = Colors.white..strokeWidth = 3..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, h * .35), Offset(w, h * (.25 + (seed % 2) * .2)), road);
    canvas.drawLine(Offset(w * .6, 0), Offset(w * .45, h), road);
    final a = (seed % 4) * .08;
    final route = Path()
      ..moveTo(w * .15, h * (.8 - a))
      ..cubicTo(w * .3, h * .3, w * .55, h * (.9 - a), w * .7, h * .45)
      ..quadraticBezierTo(w * .8, h * .2, w * .88, h * (.25 + a));
    canvas.drawPath(route, Paint()..color = Colors.white..strokeWidth = 5..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
    canvas.drawPath(route, Paint()..color = travelRose..strokeWidth = 3..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
    canvas.drawCircle(Offset(w * .15, h * (.8 - a)), 3.5, Paint()..color = travelInk);
    canvas.drawCircle(Offset(w * .88, h * (.25 + a)), 3.5, Paint()..color = travelRose);
  }
  @override
  bool shouldRepaint(covariant _MiniMapPainter old) => old.seed != seed;
}

/// White circular icon button floating over imagery.
class TravelCircleButton extends StatelessWidget {
  const TravelCircleButton({super.key, required this.icon, required this.onPressed, required this.tooltip, this.color = travelInk, this.animate = false});
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color color;
  /// Pops the icon when it changes (used for the save heart).
  final bool animate;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white, shape: const CircleBorder(), elevation: 2, shadowColor: Colors.black26,
    child: IconButton(
      onPressed: onPressed, tooltip: tooltip,
      icon: animate
          ? AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              switchInCurve: Curves.elasticOut,
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: Icon(icon, key: ValueKey(icon), size: 20, color: color),
            )
          : Icon(icon, size: 20, color: color),
      constraints: const BoxConstraints.tightFor(width: 40, height: 40), padding: EdgeInsets.zero,
    ),
  );
}

/// Primary call-to-action with the rose gradient.
class TravelRoseButton extends StatelessWidget {
  const TravelRoseButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onPressed,
    scale: .95,
    child: Opacity(
    opacity: onPressed == null ? .5 : 1,
    child: DecoratedBox(
      decoration: BoxDecoration(gradient: travelRoseGradient, borderRadius: BorderRadius.circular(10)),
      child: Semantics(button: true, enabled: onPressed != null, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15), child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: Colors.white), const SizedBox(width: 8)],
          Flexible(child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
        ]))),
    ),
  ));
}

/// Small white label pill shown on top of a photo-like card.
class TravelBadge extends StatelessWidget {
  const TravelBadge({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: travelCardShadow),
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: travelInk)),
  );
}

/// Price line: bold amount followed by muted unit.
class TravelPriceText extends StatelessWidget {
  const TravelPriceText({super.key, required this.price, required this.unit, this.prefix, this.size = 15});
  final int price;
  final String unit;
  final String? prefix;
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
    if (prefix != null) TextSpan(text: '$prefix ', style: TextStyle(fontSize: size - 1, color: travelMuted)),
    TextSpan(text: formatTugrik(price), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: travelInk)),
    TextSpan(text: ' $unit', style: TextStyle(fontSize: size - 1, color: travelInk)),
  ]));
}

/// An original, code-drawn landscape; it needs no remote image connection.
class SteppeLandscape extends StatelessWidget {
  const SteppeLandscape({super.key, this.variant = 0});
  final int variant;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _SteppePainter(variant), child: const SizedBox.expand());
}

class _Palette {
  const _Palette(this.sky, this.sun, this.ridge, this.middle, this.front, this.path, {this.snow = true, this.river = false});
  final List<Color> sky;
  final Color sun;
  final Color ridge;
  final Color middle;
  final Color front;
  final Color path;
  final bool snow;
  final bool river;
}

const _palettes = <_Palette>[
  // 0 Kharkhorin — green steppe valley
  _Palette([Color(0xFF9FC8E6), Color(0xFFDDEEF2)], Color(0xFFFFF7DB), Color(0xFF7FA493), Color(0xFF5C8F6E), Color(0xFF2F5E45), Color(0xFFB8C98E)),
  // 1 Murun — lake and river
  _Palette([Color(0xFF7FB2E0), Color(0xFFD6E9F5)], Color(0xFFFFF7DB), Color(0xFF6F8FA8), Color(0xFF4F8A6A), Color(0xFF2C5A44), Color(0xFF8EC3E0), river: true),
  // 2 Dalanzadgad — Gobi dunes
  _Palette([Color(0xFFF4B98A), Color(0xFFFBE3C6)], Color(0xFFFFF1D0), Color(0xFFC99A6B), Color(0xFFE0B57E), Color(0xFFB0794A), Color(0xFFF0D1A2), snow: false),
  // 3 Darkhan — golden-hour fields
  _Palette([Color(0xFFF7A97B), Color(0xFFFCD9B8)], Color(0xFFFFE9C2), Color(0xFF9E8F79), Color(0xFFB8A55A), Color(0xFF6E7A3A), Color(0xFFE8D79A), snow: false),
  // 4 Erdenet — dusk over green hills
  _Palette([Color(0xFF8E9BD6), Color(0xFFE6D4E6)], Color(0xFFFFE8D9), Color(0xFF7D86AE), Color(0xFF5F8670), Color(0xFF2E4F43), Color(0xFFA8B98C)),
  // 5 Olgii — Altai high mountains
  _Palette([Color(0xFF5E9BD6), Color(0xFFCFE4F5)], Color(0xFFFFFFFF), Color(0xFF7D93AA), Color(0xFF6F8F7C), Color(0xFF3F5E50), Color(0xFFC7D3A3)),
];

class _SteppePainter extends CustomPainter {
  _SteppePainter(this.variant);
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = _palettes[variant % _palettes.length];
    final sky = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: p.sky).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);
    canvas.drawCircle(Offset(w * .79, h * .22), h * .1, Paint()..color = p.sun);
    canvas.drawCircle(Offset(w * .79, h * .22), h * .16, Paint()..color = p.sun.withValues(alpha: .25));

    Path ridge(List<Offset> points) {
      final path = Path()..moveTo(0, h);
      for (final point in points) { path.lineTo(point.dx * w, point.dy * h); }
      return path..lineTo(w, h)..close();
    }

    final tall = variant == 5;
    canvas.drawPath(ridge([Offset(0, .63), Offset(.2, tall ? .16 : .26), const Offset(.38, .58), Offset(.61, tall ? .2 : .3), const Offset(.81, .62), const Offset(1, .44)]), Paint()..color = p.ridge);
    if (p.snow) {
      final snow = Paint()..color = Colors.white.withValues(alpha: .92);
      final a = tall ? .16 : .26;
      final b = tall ? .2 : .3;
      canvas.drawPath(Path()..moveTo(w * .12, h * (a + .14))..lineTo(w * .2, h * a)..lineTo(w * .28, h * (a + .16))..lineTo(w * .22, h * (a + .11))..lineTo(w * .17, h * (a + .15))..close(), snow);
      canvas.drawPath(Path()..moveTo(w * .53, h * (b + .14))..lineTo(w * .61, h * b)..lineTo(w * .69, h * (b + .15))..lineTo(w * .63, h * (b + .1))..lineTo(w * .58, h * (b + .14))..close(), snow);
    }
    final middle = Path()..moveTo(0, h * .74)..quadraticBezierTo(w * .3, h * .47, w * .62, h * .70)..quadraticBezierTo(w * .8, h * .76, w, h * .60)..lineTo(w, h)..lineTo(0, h)..close();
    canvas.drawPath(middle, Paint()..color = p.middle);
    final front = Path()..moveTo(0, h * .84)..quadraticBezierTo(w * .28, h * .72, w * .53, h * .84)..quadraticBezierTo(w * .75, h * .99, w, h * .80)..lineTo(w, h)..lineTo(0, h)..close();
    canvas.drawPath(front, Paint()..color = p.front);
    if (p.river) {
      final river = Path()..moveTo(w * .42, h * .69)..quadraticBezierTo(w * .26, h * .83, w * .58, h)..lineTo(w * .79, h)..quadraticBezierTo(w * .32, h * .85, w * .45, h * .69)..close();
      canvas.drawPath(river, Paint()..color = p.path);
    } else {
      final road = Path()..moveTo(w * .61, h * .7)..quadraticBezierTo(w * .49, h * .8, w * .69, h)..lineTo(w * .76, h)..quadraticBezierTo(w * .55, h * .82, w * .64, h * .7)..close();
      canvas.drawPath(road, Paint()..color = p.path);
    }
    final ger = Offset(w * .22, h * .81);
    final gerWidth = h * .18;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: ger, width: gerWidth, height: gerWidth * .48), const Radius.circular(3)), Paint()..color = const Color(0xFFF7F2E4));
    canvas.drawPath(Path()..moveTo(ger.dx - gerWidth / 2, ger.dy - gerWidth * .22)..lineTo(ger.dx, ger.dy - gerWidth * .52)..lineTo(ger.dx + gerWidth / 2, ger.dy - gerWidth * .22)..close(), Paint()..color = const Color(0xFFFFFBF0));
    canvas.drawRect(Rect.fromCenter(center: Offset(ger.dx, ger.dy + gerWidth * .07), width: gerWidth * .17, height: gerWidth * .34), Paint()..color = const Color(0xFFD9534F));
  }

  @override
  bool shouldRepaint(covariant _SteppePainter oldDelegate) => variant != oldDelegate.variant;
}
