import 'package:flutter/material.dart';

import 'travel_data.dart';
import 'travel_store.dart';
import 'travel_ui.dart';

typedef TravelSearchAction = void Function(String originId, String? destinationId, TravelMode? mode, DateTime date);

class TravelHomePage extends StatefulWidget {
  const TravelHomePage({super.key, required this.store, required this.onMenu, required this.onSearch});
  final TravelStore store;
  final VoidCallback onMenu;
  final TravelSearchAction onSearch;
  @override
  State<TravelHomePage> createState() => _TravelHomePageState();
}

class _TravelHomePageState extends State<TravelHomePage> {
  String _originId = 'ub';
  String? _destinationId;
  DateTime _date = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  TravelMode? _mode;
  bool get _english => widget.store.english;
  String _t(String mn, String en) => travelText(_english, mn, en);

  Future<void> _pickPlace(bool origin) async {
    final selected = await showModalBottomSheet<String>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (context) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(origin ? _t('Хаанаас хөдлөх вэ?', 'Where are you leaving from?') : _t('Хаашаа аялах вэ?', 'Where would you like to go?'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (!origin) ListTile(leading: const Icon(Icons.explore_outlined), title: Text(_t('Бүх чиглэл', 'All destinations')), onTap: () => Navigator.pop(context, '__all')),
          Flexible(child: SingleChildScrollView(child: Column(children: [
            for (final place in travelPlaces)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_outlined, color: travelInk),
                title: Text(place.name(_english)),
                trailing: (origin ? _originId : _destinationId) == place.id ? const Icon(Icons.check_circle_rounded, color: travelInk) : null,
                onTap: () => Navigator.pop(context, place.id),
              ),
          ]))),
        ]),
      )),
    );
    if (!mounted || selected == null) return;
    setState(() { if (origin) { _originId = selected; } else { _destinationId = selected == '__all' ? null : selected; } });
  }

  Future<void> _pickDate() async {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final date = await showDatePicker(context: context, initialDate: _date.isBefore(today) ? today : _date, firstDate: today, lastDate: today.add(const Duration(days: 365)), helpText: _t('Аялах өдрөө сонгох', 'Choose a travel date'));
    if (mounted && date != null) setState(() => _date = date);
  }

  void _search({String? destination, TravelMode? selectedMode}) {
    final target = destination ?? _destinationId;
    if (_originId == target) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Эхлэх болон очих газар өөр байна.', 'Choose different origin and destination.'))));
      return;
    }
    widget.onSearch(_originId, target, selectedMode ?? _mode, _date);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.store, builder: (context, _) {
    final origin = travelPlaces.firstWhere((p) => p.id == _originId);
    final destination = _destinationId == null ? null : travelPlaces.firstWhere((p) => p.id == _destinationId);
    return SafeArea(bottom: false, child: ListView(padding: const EdgeInsets.fromLTRB(22, 12, 22, 28), children: [
      Row(children: [
        IconButton(onPressed: widget.onMenu, icon: const Icon(Icons.menu_rounded), tooltip: _t('Цэс', 'Menu'), style: IconButton.styleFrom(backgroundColor: Colors.white, side: const BorderSide(color: travelBorder))),
        const Spacer(),
        const Icon(Icons.landscape_outlined, size: 22, color: travelInk),
        const SizedBox(width: 7),
        const Text('UB Transit', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -.4)),
        const Spacer(),
        TextButton(
          onPressed: widget.store.isSaving ? null : () async {
            if (!await widget.store.setEnglish(!_english) && mounted) { ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(widget.store.error ?? _t('Хадгалж чадсангүй.', 'Could not save.')))); }
          },
          style: TextButton.styleFrom(minimumSize: const Size(42, 42), backgroundColor: Colors.white, side: const BorderSide(color: travelBorder)),
          child: Text(_english ? 'MN' : 'EN', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ]),
      const SizedBox(height: 26),
      Text(_t('МОНГОЛ ОРНООР АЯЛЪЯ', 'MONGOLIA, IN MOTION'), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: travelMuted, letterSpacing: 2.2)),
      const SizedBox(height: 8),
      Text(_t('Аялал бүр\nшинэ түүх.', 'Every journey,\na new story.'), style: const TextStyle(fontFamily: 'Georgia', fontSize: 38, height: 1.12, letterSpacing: -1.2, fontWeight: FontWeight.w500, color: travelInk)),
      const SizedBox(height: 10),
      Text(_t('Монголыг өөрийн хэмнэлээр нээгээрэй.', 'Discover Mongolia at your own pace.'), style: const TextStyle(color: travelMuted, fontSize: 13, height: 1.5)),
      const SizedBox(height: 22),
      ClipRRect(borderRadius: BorderRadius.circular(22), child: SizedBox(height: 150, child: Stack(children: [
        const Positioned.fill(child: SteppeLandscape()),
        Positioned(left: 16, bottom: 14, child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .91), borderRadius: BorderRadius.circular(30)), child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.explore_outlined, size: 14, color: travelInk), const SizedBox(width: 6), Text(_t('Хязгааргүй тал. Шинэ зам.', 'Open skies. New roads.'), style: const TextStyle(color: travelInk, fontSize: 10, fontWeight: FontWeight.w600)),
        ]))),
      ]))),
      const SizedBox(height: 22),
      Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: travelBorder), boxShadow: [BoxShadow(color: travelInk.withValues(alpha: .035), blurRadius: 25, offset: const Offset(0, 8))]),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Expanded(child: _PlaceField(label: _t('ХААНААС', 'FROM'), value: origin.name(_english), icon: Icons.trip_origin_rounded, onTap: () => _pickPlace(true))),
            IconButton(tooltip: _t('Чиглэл солих', 'Swap route'), onPressed: _destinationId == null ? null : () => setState(() { final previous = _originId; _originId = _destinationId!; _destinationId = previous; }), icon: const Icon(Icons.swap_horiz_rounded, size: 22)),
            Expanded(child: _PlaceField(label: _t('ХААШАА', 'TO'), value: destination?.name(_english) ?? _t('Хаашаа аялах вэ?', 'Anywhere in Mongolia'), icon: Icons.location_on_outlined, onTap: () => _pickPlace(false))),
          ]),
          const Divider(height: 28, color: travelBorder),
          Row(children: [
            Expanded(child: InkWell(onTap: _pickDate, borderRadius: BorderRadius.circular(12), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [const Icon(Icons.calendar_today_outlined, size: 17), const SizedBox(width: 9), Flexible(child: Text(travelDateLabel(_date, _english), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)))])))),
            FilledButton(onPressed: _search, style: FilledButton.styleFrom(backgroundColor: travelInk, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.search_rounded, size: 18), const SizedBox(width: 6), Text(_t('Хайх', 'Search'))])),
          ]),
        ]),
      ),
      const SizedBox(height: 24),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final mode in TravelMode.values) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Column(children: [
          Semantics(button: true, selected: _mode == mode, label: travelModeName(mode, _english), child: InkWell(onTap: () => setState(() => _mode = _mode == mode ? null : mode), borderRadius: BorderRadius.circular(24), child: AnimatedContainer(duration: const Duration(milliseconds: 160), height: 56, width: 56, decoration: BoxDecoration(color: _mode == mode ? travelInk : Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _mode == mode ? travelInk : travelBorder)), child: Icon(travelModeIcon(mode), size: 24, color: _mode == mode ? travelLime : travelInk)))),
          const SizedBox(height: 8),
          Text(travelModeName(mode, _english), textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: _mode == mode ? FontWeight.w800 : FontWeight.w500, color: _mode == mode ? travelInk : travelMuted)),
        ]))),
      ]),
      const SizedBox(height: 26),
      Row(children: [Expanded(child: Text(_t('Дараагийн зогсоол', 'Your next stop'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.5))), TextButton(onPressed: () { widget.onSearch('ub', null, null, _date); }, child: Text(_t('Бүгд', 'View all'), style: const TextStyle(fontSize: 12)))]),
      Text(_t('Очих газраа сонгоод тээврүүдийг харьцуул.', 'Pick a place. Compare the ways to get there.'), style: const TextStyle(fontSize: 12, color: travelMuted)),
      const SizedBox(height: 14),
      SizedBox(height: 193, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: 3, separatorBuilder: (_, index) => const SizedBox(width: 12), itemBuilder: (context, index) {
        final id = ['kharkhorin', 'murun', 'dalanzadgad'][index];
        final place = travelPlaces.firstWhere((p) => p.id == id);
        final subtitle = [_t('Түүхийн мөрөөр', 'Follow the history'), _t('Хойд зүгийн аялал', 'Head to the north'), _t('Говийн зүг', 'Towards the Gobi')][index];
        return SizedBox(width: 162, child: Material(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: travelBorder)), clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => widget.onSearch('ub', id, null, _date), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(height: 111, child: SteppeLandscape(variant: index)),
          Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(place.name(_english), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))), const Icon(Icons.arrow_outward_rounded, size: 17)]),
            const SizedBox(height: 5), Text(subtitle, style: const TextStyle(fontSize: 10, color: travelMuted)),
          ])),
        ]))));
      })),
      const SizedBox(height: 22),
      TravelSampleNotice(english: _english),
    ]));
  });
}

class _PlaceField extends StatelessWidget {
  const _PlaceField({required this.label, required this.value, required this.icon, required this.onTap});
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: travelMuted, letterSpacing: 1.3)), const SizedBox(height: 8),
    Row(children: [Icon(icon, size: 15, color: travelInk), const SizedBox(width: 6), Expanded(child: Text(value, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, height: 1.35)))]),
  ])));
}
