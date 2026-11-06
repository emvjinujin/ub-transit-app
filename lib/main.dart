import 'package:flutter/material.dart';

import 'app_store.dart';
import 'transit_api_page.dart';
import 'transit_pages.dart';
import 'travel_home_page.dart';
import 'travel_journey_pages.dart';
import 'travel_search.dart';
import 'travel_store.dart';
import 'travel_ui.dart';
import 'traveler_profile_page.dart';
import 'wallet_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final wallet = await AppStore.load();
  final travel = await TravelStore.load();
  runApp(UbTransitApp(store: wallet, travelStore: travel));
}

const transitPurple = Color(0xFF9854D8);

class UbTransitApp extends StatelessWidget {
  const UbTransitApp({super.key, required this.store, required this.travelStore});
  final AppStore store;
  final TravelStore travelStore;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UB Transit',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: travelInk, primary: travelInk, surface: travelCream),
      scaffoldBackgroundColor: travelCream,
      textTheme: ThemeData.light().textTheme.apply(bodyColor: travelInk, displayColor: travelInk),
      appBarTheme: const AppBarTheme(backgroundColor: travelCream, surfaceTintColor: Colors.transparent, foregroundColor: travelInk),
      dividerColor: travelBorder,
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: travelBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: travelBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: travelInk)),
        hintStyle: const TextStyle(fontSize: 13, color: travelMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: travelInk, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: travelInk, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15), side: const BorderSide(color: travelBorder), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: travelCream, surfaceTintColor: Colors.transparent),
      snackBarTheme: const SnackBarThemeData(backgroundColor: travelInk, behavior: SnackBarBehavior.floating),
    ),
    home: TransitShell(store: store, travelStore: travelStore),
  );
}

class TransitShell extends StatefulWidget {
  const TransitShell({super.key, required this.store, required this.travelStore});
  final AppStore store;
  final TravelStore travelStore;
  @override
  State<TransitShell> createState() => _TransitShellState();
}

class _TransitShellState extends State<TransitShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  final _search = TravelSearch();
  int _tab = 0;
  String _t(String mn, String en) => travelText(widget.travelStore.english, mn, en);
  void _select(int index) => setState(() => _tab = index);
  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  void _openWallet() => _open(Scaffold(
    appBar: AppBar(title: Text(_t('Хотын демо хэтэвч', 'City demo wallet'))),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: WalletPage(store: widget.store, onMenu: () => Navigator.of(context).pop(), onCards: () => _open(CardsPage(store: widget.store))))),
  ));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.travelStore, builder: (context, _) => Scaffold(
    key: _scaffold,
    drawer: Drawer(backgroundColor: travelCream, child: SafeArea(child: ListView(padding: const EdgeInsets.all(22), children: [
      const SizedBox(height: 20), const Icon(Icons.landscape_outlined, color: travelInk, size: 44), const SizedBox(height: 12),
      const Text('UB Transit', style: TextStyle(fontFamily: 'Georgia', fontSize: 30)), const SizedBox(height: 7), Text(_t('Монголыг өөрийн хэмнэлээр.', 'Mongolia at your own pace.'), style: const TextStyle(color: travelMuted, fontSize: 13)),
      const SizedBox(height: 26),
      _drawerItem(Icons.explore_outlined, _t('Аялал хайх', 'Find a journey'), () => _select(1)),
      _drawerItem(Icons.bookmarks_outlined, _t('Хадгалсан аяллууд', 'Saved journeys'), () => _select(2)),
      _drawerItem(Icons.person_outline_rounded, _t('Миний профайл', 'My profile'), () => _select(3)),
      const Divider(height: 32),
      Text(_t('ХОТЫН ТЭЭВРИЙН ДЕМО', 'CITY TRANSIT DEMO'), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1, color: travelMuted)), const SizedBox(height: 8),
      _drawerItem(Icons.account_balance_wallet_outlined, _t('Хэтэвч, QR', 'Wallet & QR'), _openWallet),
      _drawerItem(Icons.alt_route_rounded, _t('Хотын замчлуулах', 'City journey planner'), () => _open(Scaffold(appBar: AppBar(title: Text(_t('Хотын замчлуулах', 'City journey planner'))), body: PlannerPage(store: widget.store)))),
      _drawerItem(Icons.map_outlined, _t('Хотын чиглэлүүд', 'City routes'), () => _open(Scaffold(appBar: AppBar(title: Text(_t('Хотын чиглэлүүд', 'City routes'))), body: ExplorePage(store: widget.store)))),
      _drawerItem(Icons.credit_card_rounded, _t('Миний картууд', 'Demo cards'), () => _open(CardsPage(store: widget.store))),
      _drawerItem(Icons.history_rounded, _t('Гүйлгээний түүх', 'Demo transactions'), () => _open(HistoryPage(store: widget.store))),
      _drawerItem(
        Icons.code_rounded,
        _t('API туршилт', 'API demo'),
        () => _open(TransitApiPage(english: widget.travelStore.english)),
      ),
      const Divider(height: 28),
      _drawerItem(Icons.help_outline_rounded, _t('Аяллын тусламж', 'Travel help'), () => _open(HelpPage(english: widget.travelStore.english))),
      const SizedBox(height: 18), TravelSampleNotice(english: widget.travelStore.english),
    ]))),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: IndexedStack(index: _tab, children: [
      TravelHomePage(store: widget.travelStore, onMenu: () => _scaffold.currentState?.openDrawer(), onSearch: (origin, destination, mode, date) {
        _search.configure(originId: origin, destinationId: destination, mode: mode, date: date); _select(1);
      }),
      TravelJourneysPage(store: widget.travelStore, search: _search),
      SavedJourneysPage(store: widget.travelStore, onExplore: () => _select(1)),
      TravelerProfilePage(store: widget.travelStore),
    ]))),
    bottomNavigationBar: Container(decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: travelBorder))), child: SafeArea(top: false, child: Center(heightFactor: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: NavigationBar(
      height: 72, selectedIndex: _tab, onDestinationSelected: _select, backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, indicatorColor: travelLime,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(fontSize: 10, color: states.contains(WidgetState.selected) ? travelInk : travelMuted, fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500)),
      destinations: [
        NavigationDestination(icon: const Icon(Icons.home_outlined, size: 23), selectedIcon: const Icon(Icons.home_rounded, size: 23, color: travelInk), label: _t('Нүүр', 'Home')),
        NavigationDestination(icon: const Icon(Icons.route_outlined, size: 23), selectedIcon: const Icon(Icons.route_rounded, size: 23, color: travelInk), label: _t('Аялал', 'Journeys')),
        NavigationDestination(icon: const Icon(Icons.bookmark_border_rounded, size: 23), selectedIcon: const Icon(Icons.bookmark_rounded, size: 23, color: travelInk), label: _t('Хадгалсан', 'Saved')),
        NavigationDestination(icon: const Icon(Icons.person_outline_rounded, size: 23), selectedIcon: const Icon(Icons.person_rounded, size: 23, color: travelInk), label: _t('Профайл', 'Profile')),
      ],
    ))))),
  ));

  Widget _drawerItem(IconData icon, String title, VoidCallback action) => ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon, color: travelInk), title: Text(title, style: const TextStyle(fontSize: 14)), onTap: () { Navigator.pop(context); action(); });
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key, this.english = false});
  final bool english;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(travelText(english, 'Аяллын тусламж', 'Travel help'))), body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: ListView(padding: const EdgeInsets.all(24), children: [
    Text(travelText(english, 'Аяллаа төлөвлөе', 'Plan your next journey'), style: const TextStyle(fontFamily: 'Georgia', fontSize: 30)), const SizedBox(height: 22),
    TravelSampleNotice(english: english), const SizedBox(height: 22),
    _section(travelText(english, 'Тээврийн төрлөө харьцуулах', 'Compare your transport'), travelText(english, 'Хаанаас, хаашаа, аялах өдрөө сонгоно. Автобус, галт тэрэг, нислэг, автомашины жишээ сонголтуудыг хугацаа, үнэ, явах цагаар эрэмбэлнэ. Огноо нь жишээ хуваарийг тухайн өдөр дээр үзүүлнэ; операторын хуваарь болон суудлын нөөцийг шалгахгүй.', 'Choose an origin, destination and date. Compare sample bus, train, flight and car options by duration, fare or departure. Dates illustrate the sample schedule on that day; operator schedules and available seats are not checked.')),
    _section(travelText(english, 'Хугацааг ойлгох', 'Understanding journey times'), travelText(english, 'Хугацаа нь зөвхөн жишээ зорчих хугацаа. Нисэх буудал руу очих, бүртгүүлэх, хүлээх хугацаа ороогүй. +1, +2 тэмдэг нь очих өдөр хойшилсныг заана. Цаг нь нэг жишээ цагийн суурьтай, газар бүрийн цагийн бүсийг тооцоогүй.', 'Durations are sample travel times. Airport transfers, check-in and waiting are excluded. +1 or +2 indicates a later arrival day. The prototype uses one clock basis without local timezone conversion.')),
    _section(travelText(english, 'Бүртгэл болон хадгалалт', 'Profiles and saved journeys'), travelText(english, 'Бүртгэлгүйгээр хайж, аяллаа хадгалж болно. Профайлын нэр, хэл, хадгалсан аялал нь энэ төхөөрөмж эсвэл браузерт хадгалагдана. Профайл нь серверийн аккаунт биш. Хадгалсан жагсаалт тасалбар эсвэл захиалга үүсгэхгүй.', 'Browse and save without an account. Your nickname, language and saved journeys stay on this device or browser. The profile is not a server account. Saving does not create a ticket or reservation.')),
    _section(travelText(english, 'Бодит хуваарь болон тасалбар', 'Actual schedules and tickets'), travelText(english, 'Аяллын дэлгэрэнгүйгээс операторын сайтад орно. Үйлчилгээ, явах/очих газар, өдөр, хөдлөх цаг болон үнийг оператороос баталгаажуулна. Автомашины сонголт нь жолооч, машин түрээсийн үйлчилгээтэй холбогдоогүй.', 'Open the operator website from journey details. Confirm the service, terminals, date, departure time and fare there. Car examples are not connected to a driver or rental service.')),
    _section(travelText(english, 'Хотын тээврийн демо', 'City transit demo'), travelText(english, 'Цэс дэх хэтэвч, QR, карт, Д:1–Д:4 хотын чиглэлүүд нь өмнөх локал демо. Бодит төлбөр, UBCard, автобусны GPS холбогдоогүй. QR нь автобусанд зорчих эрх биш.', 'The drawer contains the earlier local wallet, QR, card and Д:1–Д:4 city-route demo. Real payments, UBCard and bus GPS are not connected. The QR is not a valid travel ticket.')),
  ]))));
  Widget _section(String title, String body) => Padding(padding: const EdgeInsets.only(bottom: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 10), Text(body, style: const TextStyle(fontSize: 13, height: 1.6, color: travelMuted))]));
}
