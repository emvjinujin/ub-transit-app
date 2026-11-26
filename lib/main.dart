import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'firebase_phone_auth.dart';
import 'phone_auth.dart';
import 'phone_auth_gate.dart';
import 'onboarding_gate.dart';
import 'onboarding_store.dart';
import 'active_journey_page.dart';
import 'activity_page.dart';
import 'app_store.dart';
import 'city_journey_page.dart';
import 'discovery_data.dart';
import 'discovery_page.dart';
import 'journey_domain.dart';
import 'journey_session.dart';
import 'map_source.dart';
import 'transit_api_page.dart';
import 'traffic_page.dart';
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
  final phoneAuth = await _createPhoneAuth();
  final wallet = await AppStore.load();
  final travel = await TravelStore.load();
  final session = await JourneySessionStore.load();
  final onboarding = await OnboardingStore.load();
  runApp(
    UbTransitApp(
      store: wallet,
      travelStore: travel,
      session: session,
      phoneAuth: phoneAuth,
      onboarding: onboarding,
    ),
  );
}

Future<PhoneAuthController> _createPhoneAuth() async {
  const mode = String.fromEnvironment('AUTH_MODE', defaultValue: 'demo');
  if (mode == 'demo') {
    return PhoneAuthController(gateway: DemoPhoneAuthGateway());
  }
  if (mode == 'firebase') {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return PhoneAuthController(
        gateway: FirebasePhoneAuthGateway(FirebaseAuth.instance),
      );
    } catch (_) {
      // A missing platform configuration leaves guest browsing available.
    }
  }
  return PhoneAuthController(gateway: const UnavailablePhoneAuthGateway());
}

class UbTransitApp extends StatelessWidget {
  const UbTransitApp({
    super.key,
    required this.store,
    required this.travelStore,
    required this.session,
    this.phoneAuth,
    this.onboarding,
    this.mapSource = const OpenStreetMapSource(),
  });
  final AppStore store;
  final TravelStore travelStore;
  final JourneySessionStore session;
  final PhoneAuthController? phoneAuth;
  final OnboardingStore? onboarding;
  final MapSource mapSource;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UB Smart Transit',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: travelBlue,
        primary: travelBlue,
        surface: travelCream,
      ),
      scaffoldBackgroundColor: travelCream,
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: travelInk,
        displayColor: travelInk,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: travelCream,
        surfaceTintColor: Colors.transparent,
        foregroundColor: travelInk,
      ),
      dividerColor: travelBorder,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: travelBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: travelBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: travelBlue, width: 2),
        ),
        hintStyle: const TextStyle(fontSize: 13, color: travelMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: travelBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: travelBlue,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          side: const BorderSide(color: travelBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: travelCream,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: travelInk,
        behavior: SnackBarBehavior.floating,
      ),
    ),
    home: _home(),
  );

  Widget _home() {
    final shell = TransitShell(
      store: store,
      travelStore: travelStore,
      session: session,
      mapSource: mapSource,
      phoneAuth: phoneAuth,
    );
    final auth = phoneAuth;
    final home = auth == null
        ? shell
        : PhoneAuthGate(
            controller: auth,
            travelStore: travelStore,
            child: shell,
          );
    final introduction = onboarding;
    return introduction == null
        ? home
        : OnboardingGate(
            store: introduction,
            travelStore: travelStore,
            child: home,
          );
  }
}

class TransitShell extends StatefulWidget {
  const TransitShell({
    super.key,
    required this.store,
    required this.travelStore,
    required this.session,
    required this.mapSource,
    this.phoneAuth,
  });
  final AppStore store;
  final TravelStore travelStore;
  final JourneySessionStore session;
  final MapSource mapSource;
  final PhoneAuthController? phoneAuth;
  @override
  State<TransitShell> createState() => _TransitShellState();
}

class _TransitShellState extends State<TransitShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  final _search = TravelSearch();
  int _tab = 0;
  int _journeySection = 0;
  String _cityOrigin = 'dragon', _cityDestination = 'sukhbaatar';
  String _t(String mn, String en) =>
      travelText(widget.travelStore.english, mn, en);
  void _select(int index) => setState(() => _tab = index);
  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  void _openTransitApi() =>
      _open(TransitApiPage(english: widget.travelStore.english));
  void _cityDirections(String from, String to) => setState(() {
    _cityOrigin = from;
    _cityDestination = to;
    _journeySection = 0;
    _tab = 1;
  });
  void _intercity(String? destination) {
    final now = DateTime.now();
    _search.configure(
      originId: 'ub',
      destinationId: destination,
      date: DateTime(now.year, now.month, now.day),
    );
    setState(() {
      _journeySection = 1;
      _tab = 1;
    });
  }

  void _showPlace(DiscoveryPlace place) => showDiscoveryPlaceDetails(
    context,
    place: place,
    store: widget.travelStore,
    onCityDirections: (from, to) {
      Navigator.pop(context);
      _cityDirections(from, to);
    },
    onIntercity: (destination) {
      Navigator.pop(context);
      _intercity(destination);
    },
  );
  void _savedPlaces() => _open(
    Scaffold(
      appBar: AppBar(title: Text(_t('Хадгалсан газрууд', 'Saved places'))),
      body: SavedPlacesPage(
        store: widget.travelStore,
        onOpen: _showPlace,
        onExplore: () {
          Navigator.pop(context);
          _select(0);
        },
      ),
    ),
  );
  void _savedJourneys() => _open(
    Scaffold(
      appBar: AppBar(title: Text(_t('Хадгалсан аяллууд', 'Saved journeys'))),
      body: SavedJourneysPage(
        store: widget.travelStore,
        onExplore: () {
          Navigator.pop(context);
          _intercity(null);
        },
      ),
    ),
  );
  Future<void> _startJourney(JourneyEstimate estimate) async {
    if (widget.session.active != null && !widget.session.completed) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            _t(
              'Одоогийн жишээ аяллыг солих уу?',
              'Replace your active sample journey?',
            ),
          ),
          content: Text(
            _t(
              'Одоогийн явц дууссан түүхэнд хадгалагдахгүй.',
              'Current progress will not be saved as a completed journey.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Буцах', 'Back')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_t('Солих', 'Replace')),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    widget.session.start(estimate);
    _open(
      ActiveJourneyPage(
        session: widget.session,
        english: widget.travelStore.english,
      ),
    );
  }

  void _inspiration() => _open(
    Scaffold(
      appBar: AppBar(title: Text(_t('Монголын аялал', 'Travel Mongolia'))),
      body: TravelHomePage(
        store: widget.travelStore,
        onMenu: () => Navigator.pop(context),
        onSearch: (origin, destination, mode, date) {
          Navigator.pop(context);
          _search.configure(
            originId: origin,
            destinationId: destination,
            mode: mode,
            date: date,
          );
          setState(() {
            _journeySection = 1;
            _tab = 1;
          });
        },
      ),
    ),
  );
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([widget.travelStore, widget.session]),
    builder: (context, _) => Scaffold(
      key: _scaffold,
      drawer: Drawer(
        backgroundColor: travelCream,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const SizedBox(height: 18),
              const Icon(
                Icons.directions_bus_rounded,
                size: 42,
                color: travelBlue,
              ),
              const SizedBox(height: 12),
              const Text(
                'UB Smart Transit',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 7),
              Text(
                _t(
                  'Өдөр бүрийн замаа хялбарчилъя',
                  'A clearer way through your day',
                ),
                style: const TextStyle(color: travelMuted, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _drawerItem(
                Icons.map_outlined,
                _t('Газрын зураг', 'Map'),
                () => _select(0),
              ),
              _drawerItem(
                Icons.alt_route_rounded,
                _t('Хотын чиглэл', 'City routes'),
                () => setState(() {
                  _journeySection = 0;
                  _tab = 1;
                }),
              ),
              _drawerItem(
                Icons.bar_chart_rounded,
                _t('Жишээ түгжрэлийн график', 'Synthetic traffic chart'),
                () => _open(TrafficPage(english: widget.travelStore.english)),
              ),
              _drawerItem(
                Icons.bookmarks_outlined,
                _t('Хадгалсан газрууд', 'Saved places'),
                _savedPlaces,
              ),
              _drawerItem(
                Icons.feedback_outlined,
                _t('Тээврийн API', 'Transit API'),
                _openTransitApi,
              ),
              _drawerItem(
                Icons.route_outlined,
                _t('Хот хоорондын аялал', 'Intercity journeys'),
                () => _intercity(null),
              ),
              _drawerItem(
                Icons.landscape_outlined,
                _t('Монголын аяллын санаа', 'Travel Mongolia'),
                _inspiration,
              ),
              const Divider(height: 28),
              _drawerItem(
                Icons.credit_card_rounded,
                _t('Демо картууд', 'Demo cards'),
                () => _open(CardsPage(store: widget.store)),
              ),
              _drawerItem(
                Icons.history_rounded,
                _t('Демо гүйлгээнүүд', 'Demo transactions'),
                () => _open(HistoryPage(store: widget.store)),
              ),
              _drawerItem(
                Icons.directions_bus_outlined,
                _t(
                  'Жишээ шугам, буудлын лавлах',
                  'Sample route & stop directory',
                ),
                () => _open(
                  Scaffold(
                    appBar: AppBar(
                      title: Text(_t('Жишээ чиглэлүүд', 'Sample routes')),
                    ),
                    body: ExplorePage(store: widget.store),
                  ),
                ),
              ),
              _drawerItem(
                Icons.help_outline_rounded,
                _t('Тусламж ба өгөгдөл', 'Help & data'),
                () => _open(HelpPage(english: widget.travelStore.english)),
              ),
              const SizedBox(height: 16),
              CitySampleNotice(english: widget.travelStore.english),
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
              DiscoveryPage(
                store: widget.travelStore,
                onMenu: () => _scaffold.currentState?.openDrawer(),
                onCityDirections: _cityDirections,
                onIntercity: _intercity,
                onAllJourneys: () => _intercity(null),
                mapSource: widget.mapSource,
              ),
              _SectionHub(
                title: _t('Очих замаа сонгоё', 'Find your way'),
                firstLabel: _t('Хот дотор', 'City'),
                secondLabel: _t('Хот хооронд', 'Intercity'),
                selected: _journeySection,
                onSelected: (v) => setState(() => _journeySection = v),
                first: CityJourneyPage(
                  store: widget.travelStore,
                  originId: _cityOrigin,
                  destinationId: _cityDestination,
                  onStart: _startJourney,
                  mapSource: widget.mapSource,
                ),
                second: TravelJourneysPage(
                  store: widget.travelStore,
                  search: _search,
                ),
              ),
              WalletPage(
                store: widget.store,
                onMenu: () => _scaffold.currentState?.openDrawer(),
                onCards: () => _open(CardsPage(store: widget.store)),
              ),
              ActivityPage(
                session: widget.session,
                english: widget.travelStore.english,
                onSavedPlaces: _savedPlaces,
                onSavedJourneys: _savedJourneys,
                onRequests: _openTransitApi,
              ),
              TravelerProfilePage(
                store: widget.travelStore,
                session: widget.session,
                auth: widget.phoneAuth,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: travelBorder)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: NavigationBar(
                height: 72,
                selectedIndex: _tab,
                onDestinationSelected: _select,
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                indicatorColor: travelLime,
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (states) => TextStyle(
                    fontSize: 10,
                    color: states.contains(WidgetState.selected)
                        ? travelBlue
                        : travelMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                destinations: [
                  NavigationDestination(
                    key: const ValueKey('tab-map'),
                    icon: const Icon(Icons.map_outlined),
                    selectedIcon: const Icon(
                      Icons.map_rounded,
                      color: travelBlue,
                    ),
                    label: _t('Газрын зураг', 'Map'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-routes'),
                    icon: const Icon(Icons.route_outlined),
                    selectedIcon: const Icon(
                      Icons.route_rounded,
                      color: travelBlue,
                    ),
                    label: _t('Чиглэл', 'Routes'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-wallet'),
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    selectedIcon: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: travelBlue,
                    ),
                    label: _t('Хэтэвч', 'Wallet'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-activity'),
                    icon: const Icon(Icons.history_rounded),
                    selectedIcon: const Icon(
                      Icons.history_rounded,
                      color: travelBlue,
                    ),
                    label: _t('Идэвх', 'Activity'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-profile'),
                    icon: const Icon(Icons.person_outline_rounded),
                    selectedIcon: const Icon(
                      Icons.person_rounded,
                      color: travelBlue,
                    ),
                    label: _t('Профайл', 'Profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _drawerItem(IconData icon, String title, VoidCallback action) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: travelBlue),
        title: Text(title, style: const TextStyle(fontSize: 14)),
        onTap: () {
          Navigator.pop(context);
          action();
        },
      );
}

class _SectionHub extends StatelessWidget {
  const _SectionHub({
    required this.title,
    required this.firstLabel,
    required this.secondLabel,
    required this.selected,
    required this.onSelected,
    required this.first,
    required this.second,
  });
  final String title, firstLabel, secondLabel;
  final int selected;
  final ValueChanged<int> onSelected;
  final Widget first, second;
  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 0, label: Text(firstLabel)),
                  ButtonSegment(value: 1, label: Text(secondLabel)),
                ],
                selected: {selected},
                onSelectionChanged: (v) => onSelected(v.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: travelBlue,
                  selectedForegroundColor: Colors.white,
                  foregroundColor: travelInk,
                  minimumSize: const Size(0, 44),
                  side: const BorderSide(color: travelBorder),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(index: selected, children: [first, second]),
        ),
      ],
    ),
  );
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key, this.english = false});
  final bool english;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t('Тусламж ба өгөгдөл', 'Help & data'))),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            CitySampleNotice(english: english),
            const SizedBox(height: 24),
            _section(
              _t('Аяллаа турших', 'Try a journey'),
              _t(
                'Газраа хайж сонгоод “Жишээ замуудыг харьцуулах” дарна. Хугацаа, буудал, дамжих тоог харьцуулаад аяллаа эхлүүлнэ. Үе шат, буудал бүрийг товчоор гараар ахиулна.',
                'Search a place, compare sample routes, review stops and transfers, then start a journey. Advance each stage and stop manually.',
              ),
            ),
            _section(
              _t('Байршил ба сүлжээ', 'Location & connectivity'),
              _t(
                'GPS зөвшөөрөл шаардахгүй. Эхлэх газраа өөрөө сонгоно. Газрын зургийн зураглал интернэттэй үед ачаална. Газрын жагсаалт, замын жишээ тооцоо, аяллын дараалал сүлжээгүй ч ажиллана.',
                'No GPS permission is required. Choose your origin manually. Basemap tiles need a connection; the directory, sample route calculation and journey instructions work offline.',
              ),
            ),
            _section(
              _t('Үнэ ба хэтэвч', 'Fares & wallet'),
              _t(
                'Чиглэлийн бодит тариф баталгаажаагүй үед үнэ тодорхойгүй гэж харуулна. Хэтэвч нь тусдаа локал төлбөрийн туршилт. Демо 1,000₮ нь албан ёсны тариф биш. QR бодит тасалбар биш.',
                'Routes show Fare unavailable until a tariff is verified. The wallet is a separate local payment simulation. Its 1,000₮ fixture is not an official tariff. QR codes are not valid tickets.',
              ),
            ),
            _section(
              _t('Нууцлал', 'Privacy'),
              _t(
                'Түүх хадгалах нь анх унтраалттай. Зөвшөөрвөл хамгийн сүүлийн 30 дууссан демо аяллын хураангуйг энэ төхөөрөмжид хадгална. GPS замнал, банкны картын мэдээлэл цуглуулахгүй.',
                'History is off by default. Opt in to save up to 30 completed demo summaries on this device. No GPS trails or payment card credentials are collected.',
              ),
            ),
            _section(
              _t('Эх сурвалж', 'Sources'),
              _t(
                'Суурь газрын зураг: © OpenStreetMap contributors. Д:1–Д:4 шугам, аяллын хугацаа, хүлээлт, түгжрэлийн график нь зохиомол. Албан ёсны чиглэл, хуваарь, бодит автобусны GPS, төлбөрийн операторын API холбогдоогүй.',
                'Basemap: © OpenStreetMap contributors. Д:1–Д:4 routes, times, waits and traffic charts are synthetic. Official routes, timetables, vehicle GPS and payment operator APIs are not connected.',
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _section(String title, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          style: const TextStyle(fontSize: 13, height: 1.7, color: travelMuted),
        ),
      ],
    ),
  );
}
