import 'package:flutter/material.dart';

import 'travel_data.dart';
import 'travel_motion.dart';
import 'travel_search.dart';
import 'travel_ui.dart';

class TravelSearchSelection {
  const TravelSearchSelection(this.origin, this.destination, this.date);
  final String origin;
  final String? destination;
  final DateTime date;
}

/// Full-height, step-by-step search (Where → From → When), in the style of
/// a stays app search flow.
Future<TravelSearchSelection?> showTravelSearchSheet(
  BuildContext context, {
  required bool english,
  required String originId,
  required String? destinationId,
  required DateTime date,
}) => showModalBottomSheet<TravelSearchSelection>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  sheetAnimationStyle: travelSheetAnimation,
  backgroundColor: travelSoft,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (context) => FractionallySizedBox(heightFactor: .94, child: _TravelSearchFlow(english: english, origin: originId, destination: destinationId, date: date)),
);

enum _Step { where, from, when }

class _TravelSearchFlow extends StatefulWidget {
  const _TravelSearchFlow({required this.english, required this.origin, required this.destination, required this.date});
  final bool english;
  final String origin;
  final String? destination;
  final DateTime date;
  @override
  State<_TravelSearchFlow> createState() => _TravelSearchFlowState();
}

class _TravelSearchFlowState extends State<_TravelSearchFlow> {
  late String _origin = widget.origin;
  late String? _destination = widget.destination;
  late DateTime _date = widget.date.isBefore(DateUtilsWithoutMaterial.today()) ? DateUtilsWithoutMaterial.today() : widget.date;
  _Step _step = _Step.where;
  String? _error;
  String _t(String mn, String en) => travelText(widget.english, mn, en);

  void _submit() {
    if (_origin == _destination) { setState(() => _error = _t('Хоёр өөр газар сонгоно уу.', 'Choose two different places.')); return; }
    Navigator.pop(context, TravelSearchSelection(_origin, _destination, _date));
  }

  @override
  Widget build(BuildContext context) {
    final places = travelPlaces;
    String nameOf(String? id) => id == null ? _t('Хаана ч хамаагүй', 'Anywhere') : travelPlaceById(id).name(widget.english);
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 6), child: Row(children: [
        TravelCircleButton(icon: Icons.close_rounded, tooltip: _t('Хаах', 'Close'), onPressed: () => Navigator.pop(context)),
        Expanded(child: Center(child: Text(_t('Аялал хайх', 'Search journeys'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)))),
        const SizedBox(width: 40),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 20), children: [
        _card(
          step: _Step.where,
          collapsedLabel: _t('Хаашаа', 'Where'),
          collapsedValue: nameOf(_destination),
          expanded: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_t('Хаашаа аялах вэ?', 'Where to?'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.5)),
            const SizedBox(height: 16),
            SizedBox(height: 150, child: ListView(scrollDirection: Axis.horizontal, children: [
              _placeTile(null, nameOf(null), -1),
              for (final place in places.where((p) => p.id != 'ub')) _placeTile(place.id, place.name(widget.english), travelPlaceVariant(place.id)),
            ])),
          ]),
        ),
        const SizedBox(height: 12),
        _card(
          step: _Step.from,
          collapsedLabel: _t('Хаанаас', 'From'),
          collapsedValue: nameOf(_origin),
          expanded: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_t('Хаанаас хөдлөх вэ?', 'Leaving from?'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.5)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final place in places) ChoiceChip(
                label: Text(place.name(widget.english)),
                selected: _origin == place.id,
                onSelected: (_) => setState(() { _origin = place.id; _error = null; _step = _Step.when; }),
                showCheckmark: false,
                labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _origin == place.id ? Colors.white : travelInk),
                selectedColor: travelInk, backgroundColor: Colors.white,
                side: BorderSide(color: _origin == place.id ? travelInk : travelBorder),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        _card(
          step: _Step.when,
          collapsedLabel: _t('Хэзээ', 'When'),
          collapsedValue: travelShortDate(_date, widget.english),
          expanded: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_t('Хэзээ явах вэ?', 'When are you going?'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.5)),
            Theme(
              data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: travelInk, onPrimary: Colors.white)),
              child: CalendarDatePicker(
                initialDate: _date,
                firstDate: DateUtilsWithoutMaterial.today(),
                lastDate: DateUtilsWithoutMaterial.today().add(const Duration(days: 365)),
                onDateChanged: (value) => setState(() => _date = value),
              ),
            ),
          ]),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: travelRoseDark, fontWeight: FontWeight.w600))),
      ])),
      Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: travelBorder))),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
        child: Row(children: [
          TextButton(
            onPressed: () => setState(() { _origin = 'ub'; _destination = null; _date = DateUtilsWithoutMaterial.today(); _error = null; _step = _Step.where; }),
            style: TextButton.styleFrom(foregroundColor: travelInk, textStyle: const TextStyle(fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
            child: Text(_t('Бүгдийг арилгах', 'Clear all')),
          ),
          const Spacer(),
          TravelRoseButton(label: _t('Хайх', 'Search'), icon: Icons.search_rounded, onPressed: _submit),
        ]),
      ),
    ]);
  }

  Widget _card({required _Step step, required String collapsedLabel, required String collapsedValue, required Widget expanded}) {
    final open = _step == step;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic, alignment: Alignment.topCenter,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(open ? 24 : 16), boxShadow: travelCardShadow),
        child: open
            ? Padding(padding: const EdgeInsets.all(22), child: expanded)
            : InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _step = step),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18), child: Row(children: [
                  Text(collapsedLabel, style: const TextStyle(color: travelMuted, fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(collapsedValue, textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                ])),
              ),
      ),
    );
  }

  Widget _placeTile(String? id, String label, int variant) {
    final selected = _destination == id;
    return Padding(padding: const EdgeInsets.only(right: 12), child: Pressable(
      onTap: () => setState(() { _destination = id; _error = null; _step = _Step.from; }),
      child: SizedBox(width: 118, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160), height: 112, width: 118,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? travelInk : travelBorder, width: selected ? 2 : 1)),
          child: ClipRRect(borderRadius: BorderRadius.circular(14), child: variant < 0
              ? const ColoredBox(color: travelSoft, child: Center(child: Icon(Icons.public_rounded, size: 40, color: travelInk)))
              : SteppeLandscape(variant: variant)),
        ),
        const SizedBox(height: 8),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      ])),
    ));
  }
}
