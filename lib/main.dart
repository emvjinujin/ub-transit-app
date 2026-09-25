import 'package:flutter/material.dart';

void main() {
  runApp(const UbTransitApp());
}

class UbTransitApp extends StatelessWidget {
  const UbTransitApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF142D2A);
    const green = Color(0xFF197B62);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'УБ Тээвэр',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          onSurface: ink,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
      ),
      home: const RouteHomePage(),
    );
  }
}

class RouteHomePage extends StatefulWidget {
  const RouteHomePage({super.key});

  @override
  State<RouteHomePage> createState() => _RouteHomePageState();
}

class _RouteHomePageState extends State<RouteHomePage> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              sliver: SliverList.list(
                children: [
                  const _TopBar(),
                  const SizedBox(height: 28),
                  const Text(
                    'Хот дотор\nхаашаа явах вэ?',
                    style: TextStyle(
                      color: Color(0xFF142D2A),
                      fontSize: 30,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'Автобус, алхах замаа нэг дороос төлөвлө.',
                    style: TextStyle(
                      color: const Color(0xFF142D2A).withOpacity(0.62),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SearchCard(),
                  const SizedBox(height: 25),
                  const _SectionHeading(
                    title: 'Түгээмэл очих газар',
                    action: 'Бүгд',
                  ),
                  const SizedBox(height: 13),
                  const _PlaceChips(),
                  const SizedBox(height: 28),
                  const _SectionHeading(
                    title: 'Ойролцоох буудлууд',
                    action: 'Газрын зураг',
                  ),
                  const SizedBox(height: 13),
                  const _NearbyStopCard(
                    name: 'Сүхбаатарын талбай',
                    distance: '350 м · 5 минут алхана',
                    routes: ['Ч: 1', 'Ч: 2', 'Ч: 5'],
                  ),
                  const SizedBox(height: 10),
                  const _NearbyStopCard(
                    name: 'Төв номын сан',
                    distance: '620 м · 8 минут алхана',
                    routes: ['Ч: 7', 'Ч: 24'],
                  ),
                  const SizedBox(height: 18),
                  const _DataNote(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route_rounded),
            label: 'Маршрут',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number_rounded),
            label: 'Карт',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Хадгалсан',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Профайл',
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF197B62),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.directions_bus_rounded, color: Colors.white),
        ),
        const SizedBox(width: 11),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'УБ Тээвэр',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'УЛААНБААТАР',
              style: TextStyle(
                color: Color(0xFF74817E),
                fontSize: 10,
                letterSpacing: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const Spacer(),
        IconButton.filledTonal(
          onPressed: () {},
          tooltip: 'Мэдэгдэл',
          icon: const Icon(Icons.notifications_none_rounded),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF142D2A),
          ),
        ),
      ],
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D142D2A),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const _LocationField(
            icon: Icons.my_location_rounded,
            iconColor: Color(0xFF197B62),
            label: 'Хаанаас',
            value: 'Миний байршил',
          ),
          Padding(
            padding: const EdgeInsets.only(left: 13),
            child: Row(
              children: [
                Container(width: 1, height: 18, color: const Color(0xFFDCE5E1)),
                const Spacer(),
                IconButton(
                  onPressed: () {},
                  tooltip: 'Чиглэл солих',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.swap_vert_rounded,
                    color: Color(0xFF197B62),
                  ),
                ),
              ],
            ),
          ),
          const _LocationField(
            icon: Icons.location_on_rounded,
            iconColor: Color(0xFFE47758),
            label: 'Хаашаа',
            value: 'Очих газраа сонгох',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.search_rounded),
              label: const Text(
                'Маршрут хайх',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF197B62),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationField extends StatelessWidget {
  const _LocationField({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF81908B),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF18322E),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.action});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17312D),
            ),
          ),
        ),
        Text(
          action,
          style: const TextStyle(
            color: Color(0xFF197B62),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _PlaceChips extends StatelessWidget {
  const _PlaceChips();

  @override
  Widget build(BuildContext context) {
    const places = [
      (Icons.account_balance_rounded, 'Сүхбаатарын талбай'),
      (Icons.school_rounded, 'МУИС'),
      (Icons.local_hospital_rounded, '1-р эмнэлэг'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final place in places)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7ECE9)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(place.$1, size: 16, color: const Color(0xFF197B62)),
                const SizedBox(width: 7),
                Text(
                  place.$2,
                  style: const TextStyle(
                    color: Color(0xFF344641),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NearbyStopCard extends StatelessWidget {
  const _NearbyStopCard({
    required this.name,
    required this.distance,
    required this.routes,
  });

  final String name;
  final String distance;
  final List<String> routes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EFEC)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3EF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.directions_bus_rounded,
              color: Color(0xFF197B62),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF18322E),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  distance,
                  style: const TextStyle(
                    color: Color(0xFF81908B),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 5,
                  children: [
                    for (final route in routes)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F3),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          route,
                          style: const TextStyle(
                            color: Color(0xFF445751),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA7A2)),
        ],
      ),
    );
  }
}

class _DataNote extends StatelessWidget {
  const _DataNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFFAD7130), size: 18),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Жишээ мэдээлэл. Бодит чиглэл, цагийн хуваарийг дараагийн шатанд холбохоор төлөвлөж байна.',
              style: TextStyle(
                color: Color(0xFF79552C),
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
