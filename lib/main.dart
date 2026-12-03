import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'firebase_phone_auth.dart';
import 'phone_auth.dart';
import 'phone_auth_gate.dart';
import 'onboarding_gate.dart';
import 'onboarding_store.dart';
import 'active_journey_page.dart';
import 'app_store.dart';
import 'city_journey_page.dart';
import 'discovery_data.dart';
import 'discovery_page.dart';
import 'journey_domain.dart';
import 'journey_session.dart';
import 'map_source.dart';
import 'traffic_page.dart';
import 'transit_pages.dart';
import 'travel_home_page.dart';
import 'travel_journey_pages.dart';
import 'travel_search.dart';
import 'travel_store.dart';
import 'travel_motion.dart';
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
    scrollBehavior: const SmoothScrollBehavior(),
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: travelBlue,
        primary: travelBlue,
        surface: travelCream,
      ),
      scaffoldBackgroundColor: travelCream,
      splashFactory: NoSplash.splashFactory,
      highlightColor: const Color(0x0A000000),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: travelInk,
        displayColor: travelInk,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: travelBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: travelInk,
        side: const BorderSide(color: travelBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: travelInk),
        secondaryLabelStyle: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? travelInk
              : const Color(0xFFB0B0B0),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: travelRose,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: travelInk,
        elevation: 0,
        scrolledUnderElevation: .5,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: travelInk,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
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
          borderSide: const BorderSide(color: travelInk, width: 2),
        ),
        hintStyle: const TextStyle(fontSize: 13, color: travelMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: travelRose,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: travelInk,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          side: const BorderSide(color: travelInk),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: travelInk,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFFDDDDDD),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: travelInk,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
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
  void _select(int index) {
    if (index != _tab) HapticFeedback.selectionClick();
    setState(() => _tab = index);
  }
  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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
      // Content scrolls beneath the floating glass navigation bar.
      extendBody: true,
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const SizedBox(height: 18),
              const Icon(
                Icons.directions_bus_rounded,
                size: 40,
                color: travelRose,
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
          child: FadeIndexedStack(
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
                first: _NavInset(
                  child: CityJourneyPage(
                    store: widget.travelStore,
                    originId: _cityOrigin,
                    destinationId: _cityDestination,
                    onStart: _startJourney,
                    mapSource: widget.mapSource,
                  ),
                ),
                second: TravelJourneysPage(
                  store: widget.travelStore,
                  search: _search,
                ),
              ),
              _NavInset(
                child: WalletPage(
                  store: widget.store,
                  onMenu: () => _scaffold.currentState?.openDrawer(),
                  onCards: () => _open(CardsPage(store: widget.store)),
                ),
              ),
              _NavInset(
                child: TravelerProfilePage(
                  store: widget.travelStore,
                  session: widget.session,
                  auth: widget.phoneAuth,
                  onSavedPlaces: _savedPlaces,
                  onSavedJourneys: _savedJourneys,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Space.sm),
        child: Center(
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 640),
            margin: const EdgeInsets.symmetric(horizontal: Space.page),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 30,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                // Frosted glass: blur what scrolls beneath, tint it white.
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: .78),
                        Colors.white.withValues(alpha: .64),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .7),
                    ),
                  ),
              child: NavigationBar(
                height: travelNavHeight,
                selectedIndex: _tab,
                onDestinationSelected: _select,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                shadowColor: Colors.transparent,
                elevation: 0,
                indicatorColor: Colors.black.withValues(alpha: .06),
                indicatorShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                animationDuration: const Duration(milliseconds: 380),
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                labelBehavior:
                    NavigationDestinationLabelBehavior.alwaysShow,
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (states) => TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: states.contains(WidgetState.selected)
                        ? travelInk
                        : travelMuted,
                    fontWeight: states.contains(WidgetState.selected)
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
                destinations: [
                  NavigationDestination(
                    key: const ValueKey('tab-map'),
                    icon: const Icon(Icons.map_outlined, color: travelMuted),
                    selectedIcon: const BounceIcon(icon: Icons.map_rounded, color: travelRose, selected: true),
                    label: _t('Газрын зураг', 'Map'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-routes'),
                    icon: const Icon(Icons.route_outlined, color: travelMuted),
                    selectedIcon: const BounceIcon(icon: Icons.route_rounded, color: travelRose, selected: true),
                    label: _t('Чиглэл', 'Routes'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-wallet'),
                    icon: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: travelMuted,
                    ),
                    selectedIcon: const BounceIcon(icon: Icons.account_balance_wallet_rounded, color: travelRose, selected: true),
                    label: _t('Хэтэвч', 'Wallet'),
                  ),
                  NavigationDestination(
                    key: const ValueKey('tab-profile'),
                    icon: const Icon(
                      Icons.person_outline_rounded,
                      color: travelMuted,
                    ),
                    selectedIcon: const BounceIcon(icon: Icons.person_rounded, color: travelRose, selected: true),
                    label: _t('Профайл', 'Profile'),
                  ),
                ],
              ),
                ),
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
        leading: Icon(icon, color: travelInk),
        title: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        onTap: () {
          Navigator.pop(context);
          action();
        },
      );
}

/// Pads a tab by the floating navigation bar's height so its content ends
/// above the bar, then hides that padding from the tab's own SafeAreas.
class _NavInset extends StatelessWidget {
  const _NavInset({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    child: MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: child,
    ),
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
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xs),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -.6,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: Row(
              children: [
                _tab(0, Icons.directions_bus_outlined, firstLabel),
                const SizedBox(width: 26),
                _tab(1, Icons.landscape_outlined, secondLabel),
              ],
            ),
          ),
          const Divider(height: 1, color: travelBorder),
          Expanded(
            child: FadeIndexedStack(index: selected, children: [first, second]),
          ),
        ],
      ),
    ),
  );

  Widget _tab(int value, IconData icon, String label) {
    final active = selected == value;
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: () {
          if (!active) HapticFeedback.selectionClick();
          onSelected(value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.only(top: 12, bottom: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? travelInk : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: active ? travelInk : travelMuted),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? travelInk : travelMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
