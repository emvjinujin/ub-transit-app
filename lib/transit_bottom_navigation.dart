import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'travel_ui.dart';

class TransitBottomNavigation extends StatelessWidget {
  const TransitBottomNavigation({
    super.key,
    required this.english,
    required this.selectedIndex,
    required this.onSelected,
  });

  final bool english;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (
      key: 'tab-map',
      mn: 'Газрын зураг',
      en: 'Map',
      icon: Icons.map_outlined,
      selectedIcon: Icons.map_rounded,
    ),
    (
      key: 'tab-routes',
      mn: 'Чиглэл',
      en: 'Routes',
      icon: Icons.route_outlined,
      selectedIcon: Icons.route_rounded,
    ),
    (
      key: 'tab-wallet',
      mn: 'Хэтэвч',
      en: 'Wallet',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
    (
      key: 'tab-activity',
      mn: 'Идэвх',
      en: 'Activity',
      icon: Icons.history_rounded,
      selectedIcon: Icons.history_rounded,
    ),
    (
      key: 'tab-profile',
      mn: 'Профайл',
      en: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final useCupertino = Theme.of(context).platform == TargetPlatform.iOS;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: travelBorder)),
      ),
      child: SafeArea(
        top: false,
        // CupertinoTabBar reserves its own space for the home indicator.
        bottom: !useCupertino,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: useCupertino ? _cupertinoBar() : _materialBar(),
          ),
        ),
      ),
    );
  }

  Widget _cupertinoBar() => LayoutBuilder(
    builder: (context, constraints) {
      final items = [
        for (final tab in _tabs)
          BottomNavigationBarItem(
            label: english ? tab.en : tab.mn,
            icon: Icon(tab.icon, key: ValueKey(tab.key)),
            activeIcon: Icon(tab.selectedIcon, key: ValueKey(tab.key)),
          ),
      ];
      const iconSize = 23.0;
      final labelStyle = CupertinoTheme.of(context).textTheme.tabLabelTextStyle;
      final measure = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      var labelHeight = 0.0;
      for (final item in items) {
        measure.text = TextSpan(
          text: item.label,
          style: MediaQuery.boldTextOf(context)
              ? labelStyle.merge(const TextStyle(fontWeight: FontWeight.bold))
              : labelStyle,
        );
        measure.layout(maxWidth: constraints.maxWidth / items.length);
        labelHeight = math.max(labelHeight, measure.height);
      }
      measure.dispose();

      return CupertinoTabBar(
        currentIndex: selectedIndex,
        onTap: onSelected,
        items: items,
        iconSize: iconSize,
        // Let long translated labels wrap at the user's text size.
        height: math.max(50, iconSize + 10 + labelHeight),
        backgroundColor: Colors.white,
        activeColor: travelBlue,
        inactiveColor: travelMuted,
        border: null,
      );
    },
  );

  Widget _materialBar() => NavigationBar(
    height: 72,
    selectedIndex: selectedIndex,
    onDestinationSelected: onSelected,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    indicatorColor: travelLime,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontSize: 10,
        color: states.contains(WidgetState.selected) ? travelBlue : travelMuted,
        fontWeight: FontWeight.w600,
      ),
    ),
    destinations: [
      for (final tab in _tabs)
        NavigationDestination(
          key: ValueKey(tab.key),
          icon: Icon(tab.icon),
          selectedIcon: Icon(tab.selectedIcon, color: travelBlue),
          label: english ? tab.en : tab.mn,
        ),
    ],
  );
}
