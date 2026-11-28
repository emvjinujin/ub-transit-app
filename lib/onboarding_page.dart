import 'package:flutter/material.dart';

import 'travel_ui.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    this.english = false,
    required this.onComplete,
  });

  final bool english;
  final Future<bool> Function(bool english) onComplete;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final _sceneMotion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1320),
    value: 1,
  );
  late bool _english = widget.english;
  int _page = 0;
  bool _saving = false;
  bool _saveFailed = false;
  bool? _reduceMotion;

  String _t(String mn, String en) => travelText(_english, mn, en);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    _animateScene();
  }

  @override
  void dispose() {
    _sceneMotion.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _animateScene() {
    if (_reduceMotion == true) {
      _sceneMotion.value = 1;
    } else {
      _sceneMotion.forward(from: 0);
    }
  }

  Animation<double> _motionFor(int page) =>
      _page == page ? _sceneMotion : kAlwaysCompleteAnimation;

  void _changePage(int page) {
    if (_page == page) return;
    setState(() {
      _page = page;
      _saveFailed = false;
    });
    _animateScene();
  }

  Future<void> _complete() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    var saved = false;
    try {
      saved = await widget.onComplete(_english);
    } catch (_) {
      saved = false;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveFailed = !saved;
    });
  }

  Future<void> _next() async {
    if (_saving) return;
    if (_page == 2) {
      await _complete();
      return;
    }
    if (_reduceMotion == true) {
      _pages.jumpToPage(_page + 1);
      return;
    }
    await _pages.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: travelCream,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: travelInk,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.directions_bus_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'UB Smart Transit',
                        maxLines: 2,
                        style: TextStyle(
                          color: travelInk,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      key: const ValueKey('onboarding-language'),
                      onPressed: _saving
                          ? null
                          : () => setState(() => _english = !_english),
                      style: TextButton.styleFrom(
                        foregroundColor: travelInk,
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: Text(
                        _english ? 'MN' : 'EN',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('onboarding-skip'),
                      onPressed: _saving ? null : _complete,
                      style: TextButton.styleFrom(
                        foregroundColor: travelMuted,
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: Text(_t('Алгасах', 'Skip')),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: _saving
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  onPageChanged: _changePage,
                  children: [
                    _IntroSlide(
                      key: const ValueKey('onboarding-page-0'),
                      title: _t(
                        'Газраа хай.\nЗамаа сонго.',
                        'Find a place.\nChoose your route.',
                      ),
                      description: _t(
                        'Буудал, газрын нэрээр хайж, Улаанбаатар дотор очих газраа хялбархан сонгоорой.',
                        'Search by place or stop name and choose where you want to go in Ulaanbaatar.',
                      ),
                      imageLabel: _t(
                        'Жишээ бүдүүвч. Драгоноос Сүхбаатарын талбай хүрэх чиглэл.',
                        'Sample diagram of a route from Dragon to Sukhbaatar Square.',
                      ),
                      scene: _RouteScene(
                        english: _english,
                        motion: _motionFor(0),
                      ),
                    ),
                    _IntroSlide(
                      key: const ValueKey('onboarding-page-1'),
                      title: _t(
                        'Замуудаа\nхарьцуулж сонго.',
                        'Compare your\nways to get there.',
                      ),
                      description: _t(
                        'Жишээ хугацаа, буудлын тоо, дамжин суух болон алхах хэсгээ нэг дор харна.',
                        'Compare sample journey times, stops, transfers and walking in one place.',
                      ),
                      imageLabel: _t(
                        'Хоёр жишээ аяллын харьцуулалт. Шууд болон дамжин суух хувилбар.',
                        'Comparison of two sample journeys, direct and with a transfer.',
                      ),
                      scene: _CompareScene(
                        english: _english,
                        motion: _motionFor(1),
                      ),
                    ),
                    _IntroSlide(
                      key: const ValueKey('onboarding-page-2'),
                      title: _t(
                        'Дараагийн аяллаа\nойр байлга.',
                        'Keep your next\njourney close.',
                      ),
                      description: _t(
                        'Очих газраа хадгалж, аяллын алхмуудаа дагаарай. Аяллын түүхээ хадгалах эсэхээ өөрөө сонгоно.',
                        'Save places and follow journey steps. Choose whether to keep your journey history.',
                      ),
                      imageLabel: _t(
                        'Хадгалсан газрын жишээ болон хоёр буудал үлдсэн аяллын туршилт.',
                        'Sample saved places and a journey simulation with two stops remaining.',
                      ),
                      scene: _SavedScene(
                        english: _english,
                        motion: _motionFor(2),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      label: _t(
                        'Алхам ${_page + 1}, нийт 3',
                        'Step ${_page + 1} of 3',
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var index = 0; index < 3; index++)
                            AnimatedContainer(
                              duration: _reduceMotion == true
                                  ? Duration.zero
                                  : const Duration(milliseconds: 180),
                              width: _page == index ? 28 : 8,
                              height: 6,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: _page == index
                                    ? travelBlue
                                    : travelBorder,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_saveFailed) ...[
                      const SizedBox(height: 14),
                      Text(
                        _t(
                          'Тохиргоог хадгалж чадсангүй. Дахин оролдоорой.',
                          'Could not save your preferences. Please try again.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const ValueKey('onboarding-next'),
                      onPressed: _saving ? null : _next,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 56),
                        backgroundColor: travelBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _page == 2
                                  ? _t('Эхлэх', 'Get started')
                                  : _t('Үргэлжлүүлэх', 'Next'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (_saving)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _IntroSlide extends StatelessWidget {
  const _IntroSlide({
    super.key,
    required this.title,
    required this.description,
    required this.imageLabel,
    required this.scene,
  });

  final String title;
  final String description;
  final String imageLabel;
  final Widget scene;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth - 48;
      final height = (width * .96).clamp(180.0, 330.0);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              image: true,
              label: imageLabel,
              // Illustrations scale as a unit; their summary and the slide
              // headline are available separately at the user's text size.
              child: ExcludeSemantics(
                child: SizedBox(
                  height: height,
                  width: double.infinity,
                  child: FittedBox(
                    alignment: Alignment.topCenter,
                    fit: BoxFit.contain,
                    child: MediaQuery.withNoTextScaling(
                      child: SizedBox(width: 342, height: 328, child: scene),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              title,
              style: const TextStyle(
                color: travelInk,
                fontSize: 31,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -.8,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              description,
              style: const TextStyle(
                color: travelMuted,
                fontSize: 15,
                height: 1.65,
              ),
            ),
          ],
        ),
      );
    },
  );
}

const _sceneLabel = Color(0xFFD1E1FF);
const _routeTeal = Color(0xFF82F3DD);

class _SceneBackdrop extends StatelessWidget {
  const _SceneBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(26),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFF111C34), Color(0xFF142B60), Color(0xFF174CB3)],
          stops: [0, .52, 1],
        ),
      ),
      child: CustomPaint(painter: const _StreetGrid(), child: child),
    ),
  );
}

class _StreetGrid extends CustomPainter {
  const _StreetGrid();

  @override
  void paint(Canvas canvas, Size size) {
    final street = Paint()
      ..color = const Color(0x216C9DFF)
      ..strokeWidth = 1.2;
    for (final position in [.04, .18, .32, .46, .60, .74, .88, 1.02]) {
      canvas.drawLine(
        Offset(size.width * position, 0),
        Offset(size.width * (position - .18), size.height),
        street,
      );
    }
    for (final position in [.02, .17, .32, .47, .62, .77, .92]) {
      canvas.drawLine(
        Offset(0, size.height * position),
        Offset(size.width, size.height * (position + .12)),
        street,
      );
    }
    final sideRoute = Path()
      ..moveTo(0, size.height * .85)
      ..lineTo(size.width * .28, size.height * .85)
      ..lineTo(size.width * .28, size.height * .75)
      ..lineTo(size.width * .64, size.height * .75)
      ..lineTo(size.width * .64, size.height * .64)
      ..lineTo(size.width, size.height * .64);
    canvas.drawPath(
      sideRoute,
      Paint()
        ..color = const Color(0x385A9CFF)
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _StreetGrid oldDelegate) => false;
}

class _RouteScene extends StatelessWidget {
  const _RouteScene({required this.english, required this.motion});
  final bool english;
  final Animation<double> motion;

  @override
  Widget build(BuildContext context) => _SceneBackdrop(
    child: CustomPaint(
      painter: _RoutePainter(motion),
      child: Stack(
        children: [
          Positioned(
            top: 18,
            left: 16,
            right: 16,
            child: _IllustrationCard(
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, size: 19, color: travelBlue),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      travelText(
                        english,
                        'Сүхбаатарын талбай',
                        'Sukhbaatar Square',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: _IllustrationCard(
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: travelLime,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.directions_bus_rounded,
                      color: travelBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              travelText(english, 'Драгон', 'Dragon'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: travelBlue,
                            ),
                            Text(
                              travelText(english, 'Талбай', 'Square'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          travelText(english, 'Жишээ чиглэл', 'Sample route'),
                          style: const TextStyle(
                            color: travelMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const _BusLabel(text: 'Д:1'),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.motion) : super(repaint: motion);

  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width * .2, size.height * .66);
    final middle = Offset(size.width * .46, size.height * .48);
    final finish = Offset(size.width * .78, size.height * .31);
    final route = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(middle.dx, start.dy)
      ..lineTo(middle.dx, middle.dy)
      ..lineTo(finish.dx, middle.dy)
      ..lineTo(finish.dx, finish.dy);
    final pathPaint = Paint()
      ..color = const Color(0xFF487ECF)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(route, pathPaint);

    final metric = route.computeMetrics().first;
    const travel = Interval(.06, .81, curve: Curves.easeInOutCubic);
    final distance = metric.length * travel.transform(motion.value);
    canvas.drawPath(
      metric.extractPath(0, distance),
      pathPaint..color = _routeTeal,
    );
    for (final point in [start, middle, finish]) {
      canvas.drawCircle(point, 7, Paint()..color = const Color(0xFFB5D5FF));
      canvas.drawCircle(point, 4, Paint()..color = const Color(0xFF254784));
    }
    const arrive = Interval(.81, 1, curve: Curves.easeOut);
    final pulse = arrive.transform(motion.value);
    if (pulse > 0 && pulse < 1) {
      canvas.drawCircle(
        finish,
        15 + pulse * 20,
        Paint()
          ..color = _routeTeal.withValues(alpha: (1 - pulse) * .52)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }

    final bus = metric.getTangentForOffset(distance)?.position ?? finish;
    final dark = Paint()..color = const Color(0xFF142B60);
    canvas.drawCircle(bus, 15, dark);
    canvas.drawCircle(bus, 13, Paint()..color = _routeTeal);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: bus, width: 14, height: 15),
        const Radius.circular(3),
      ),
      dark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: bus.translate(0, -2.5), width: 9, height: 4),
        const Radius.circular(1),
      ),
      Paint()..color = _routeTeal,
    );
    for (final x in [-4.0, 4.0]) {
      canvas.drawCircle(bus.translate(x, 6.5), 2.4, dark);
      canvas.drawCircle(
        bus.translate(x, 3.4),
        1.1,
        Paint()..color = _routeTeal,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      oldDelegate.motion != motion;
}

class _CompareScene extends StatelessWidget {
  const _CompareScene({required this.english, required this.motion});
  final bool english;
  final Animation<double> motion;

  @override
  Widget build(BuildContext context) => _SceneBackdrop(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            travelText(english, 'ЖИШЭЭ ХУВИЛБАРУУД', 'SAMPLE OPTIONS'),
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: _sceneLabel,
            ),
          ),
          const SizedBox(height: 12),
          _SlideCard(
            motion: motion,
            interval: const Interval(.08, .54, curve: Curves.easeOutCubic),
            child: _IllustrationCard(
              primary: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          travelText(english, '29 мин', '29 min'),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const _BusLabel(text: 'Д:1'),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    travelText(english, '4 буудал · Шууд', '4 stops · Direct'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    travelText(english, 'Алхах 7 мин', 'Walk 7 min'),
                    style: const TextStyle(fontSize: 11, color: travelMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _SlideCard(
            motion: motion,
            interval: const Interval(.24, .71, curve: Curves.easeOutCubic),
            child: _IllustrationCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          travelText(english, '41 мин', '41 min'),
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          travelText(english, '1 дамжина', '1 transfer'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: travelMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _BusLabel(text: 'Д:1'),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: travelMuted,
                    ),
                  ),
                  const _BusLabel(text: 'Д:2'),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SavedScene extends StatelessWidget {
  const _SavedScene({required this.english, required this.motion});
  final bool english;
  final Animation<double> motion;

  @override
  Widget build(BuildContext context) => _SceneBackdrop(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            travelText(
              english,
              'ХАДГАЛСАН ГАЗРЫН ЖИШЭЭ',
              'SAMPLE SAVED PLACES',
            ),
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
              color: _sceneLabel,
            ),
          ),
          const SizedBox(height: 12),
          _SlideCard(
            motion: motion,
            interval: const Interval(.08, .54, curve: Curves.easeOutCubic),
            child: _IllustrationCard(
              child: Column(
                children: [
                  _SavedPlaceRow(
                    title: travelText(
                      english,
                      'Сүхбаатарын талбай',
                      'Sukhbaatar Square',
                    ),
                    icon: Icons.location_on_outlined,
                  ),
                  const Divider(height: 20, color: travelBorder),
                  _SavedPlaceRow(
                    title: travelText(english, 'МУИС', 'National University'),
                    icon: Icons.school_outlined,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SlideCard(
            motion: motion,
            interval: const Interval(.24, .71, curve: Curves.easeOutCubic),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF192E56),
                border: Border.all(color: const Color(0x5A7DB3FF)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF244C68),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.directions_bus_rounded,
                      color: _routeTeal,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          travelText(
                            english,
                            'Аяллын туршилт',
                            'Journey simulation',
                          ),
                          style: const TextStyle(
                            color: Color(0xFFCCD9ED),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          travelText(
                            english,
                            '2 буудал үлдлээ',
                            '2 stops remaining',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SlideCard extends StatelessWidget {
  const _SlideCard({
    required this.motion,
    required this.interval,
    required this.child,
  });

  final Animation<double> motion;
  final Interval interval;
  final Widget child;

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: motion.drive(
      Tween<Offset>(
        begin: const Offset(0, .08),
        end: Offset.zero,
      ).chain(CurveTween(curve: interval)),
    ),
    child: child,
  );
}

class _SavedPlaceRow extends StatelessWidget {
  const _SavedPlaceRow({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: travelBlue, size: 21),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          maxLines: 2,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
            height: 1.3,
          ),
        ),
      ),
      const SizedBox(width: 8),
      const Icon(Icons.bookmark_rounded, color: travelBlue, size: 19),
    ],
  );
}

class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard({required this.child, this.primary = false});
  final Widget child;
  final bool primary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: primary ? travelBlue : const Color(0xFFDDE6F3),
        width: primary ? 1.5 : 1,
      ),
      boxShadow: [
        BoxShadow(
          color: travelInk.withValues(alpha: .035),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class _BusLabel extends StatelessWidget {
  const _BusLabel({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: travelLime,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: travelBlue,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    ),
  );
}
