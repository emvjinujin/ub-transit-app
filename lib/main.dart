import 'package:flutter/material.dart';
import 'app_store.dart';
import 'transit_pages.dart';
import 'wallet_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(UbTransitApp(store: await AppStore.load()));
}

const transitPurple = Color(0xFF9854D8);

class UbTransitApp extends StatelessWidget {
  const UbTransitApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UB Transit',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: transitPurple,
        primary: transitPurple,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F7FB),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF5F3F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
    home: TransitShell(store: store),
  );
}

class TransitShell extends StatefulWidget {
  const TransitShell({super.key, required this.store});
  final AppStore store;
  @override
  State<TransitShell> createState() => _TransitShellState();
}

class _TransitShellState extends State<TransitShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _tab = 0;
  final _visited = <int>{0};

  void _select(int index) => setState(() {
    _tab = index;
    _visited.add(index);
  });
  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => Scaffold(
    key: _scaffold,
    drawer: Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.directions_bus_rounded,
                    color: transitPurple,
                    size: 40,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'UB Transit',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  Text('Өдөр бүрийн аяллын туслах'),
                ],
              ),
            ),
            _drawerItem(
              Icons.credit_card_rounded,
              'Миний картууд',
              () => _open(CardsPage(store: widget.store)),
            ),
            _drawerItem(
              Icons.history_rounded,
              'Гүйлгээний түүх',
              () => _open(HistoryPage(store: widget.store)),
            ),
            _drawerItem(
              Icons.bookmark_outline_rounded,
              'Хадгалсан чиглэл',
              () => _open(SavedRoutesPage(store: widget.store)),
            ),
            _drawerItem(
              Icons.help_outline_rounded,
              'Тусламж',
              () => _open(const HelpPage()),
            ),
            const Divider(height: 32),
            const Text(
              'Туршилтын хувилбар\nБодит мөнгө, UBCard картын системтэй холбогдоогүй.',
              style: TextStyle(color: Color(0xFF726A7D), height: 1.5),
            ),
          ],
        ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: IndexedStack(
          index: _tab,
          children: [
            WalletPage(
              store: widget.store,
              onMenu: () => _scaffold.currentState?.openDrawer(),
              onCards: () => _open(CardsPage(store: widget.store)),
            ),
            if (_visited.contains(1))
              PlannerPage(store: widget.store)
            else
              const SizedBox.shrink(),
            if (_visited.contains(2))
              ExplorePage(store: widget.store)
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: _select,
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFEEDFFA),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded, color: transitPurple),
          label: 'Нүүр',
        ),
        NavigationDestination(
          icon: Icon(Icons.alt_route_rounded),
          selectedIcon: Icon(Icons.alt_route_rounded, color: transitPurple),
          label: 'Замчлуулах',
        ),
        NavigationDestination(
          icon: Icon(Icons.map_outlined),
          selectedIcon: Icon(Icons.map_rounded, color: transitPurple),
          label: 'Чиглэл',
        ),
      ],
    ),
  );

  Widget _drawerItem(IconData icon, String title, VoidCallback action) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: transitPurple),
        title: Text(title),
        onTap: () {
          Navigator.pop(context);
          action();
        },
      );
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Тусламж')),
    body: const SingleChildScrollView(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'UB Transit • Туршилтын хувилбар',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 24),
          Text('Хэтэвч ба QR', style: TextStyle(fontWeight: FontWeight.w700)),
          Text(
            'Цэнэглэх, шилжүүлэх, зорчих үйлдлүүд зөвхөн энэ төхөөрөмж дээрх '
            'жишээ үлдэгдлийг өөрчилнө. QR нь автобусанд уншуулах эрх биш.',
          ),
          SizedBox(height: 20),
          Text('Замчлуулах', style: TextStyle(fontWeight: FontWeight.w700)),
          Text(
            'Эхлэх ба очих буудлаа сонгоод шууд эсвэл нэг удаа дамжих '
            'хувилбарыг харна. Д:1–Д:4 нь зохиомол чиглэл; хугацаа нь жишээ тооцоо.',
          ),
          SizedBox(height: 20),
          Text('Газрын зураг', style: TextStyle(fontWeight: FontWeight.w700)),
          Text(
            'Газрын зургийн суурь OpenStreetMap-ээс интернэтээр ачаална. '
            'Буудлын цэгүүд ойролцоо бөгөөд маршрут дагуух шугам нь буудлуудын '
            'дарааллыг үзүүлнэ. Бодит автобусны GPS холбогдоогүй.',
          ),
          SizedBox(height: 20),
          Text(
            'Интернэтгүй үед',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            'Жишээ чиглэлийн хайлт, зам тооцоолол, хадгалсан чиглэл ажиллана. '
            'Дотоод өгөгдлийг арилгах эсвэл аппыг устгавал хадгалсан зүйлс устаж болно.',
          ),
          SizedBox(height: 20),
          Text(
            'UB Transit нь семестрийн бие даасан төсөл. '
            'UBCard-ийн албан ёсны апп эсвэл төлбөрийн үйлчилгээ биш.',
          ),
        ],
      ),
    ),
  );
}
