import 'package:flutter/material.dart';

import 'app_store.dart' show formatTugrik;
import 'travel_data.dart';
import 'travel_ui.dart';

/// Flight presentation uses the existing sample journey data, without implying
/// that an airline, airport, seat or baggage allowance has been confirmed.
class FlightSearchHeader extends StatelessWidget {
  const FlightSearchHeader({
    super.key,
    required this.english,
    required this.origin,
    required this.destination,
    required this.date,
    required this.onEdit,
  });

  final bool english;
  final TravelPlace origin;
  final TravelPlace? destination;
  final DateTime date;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF11294D), Color(0xFF2058A5)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.flight_takeoff_rounded,
                  color: Color(0xFFA8D4FF),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    travelText(english, 'НИСЛЭГ', 'FLIGHTS'),
                    style: const TextStyle(
                      color: Color(0xFFDCEBFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                travelText(
                  english,
                  'Нислэгээ төлөвлөе',
                  'Plan your next flight',
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  letterSpacing: -.6,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              travelText(
                english,
                'Чиглэл, хугацаа, үнийг нэг дор харьцуулаарай.',
                'Compare routes, journey times and fares in one place.',
              ),
              style: const TextStyle(
                color: Color(0xFFDCEBFF),
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _FlightSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _RoutePlace(
                    label: travelText(english, 'Хаанаас', 'From'),
                    value: origin.name(english),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(10, 20, 10, 0),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: travelBlue,
                  ),
                ),
                Expanded(
                  child: _RoutePlace(
                    label: travelText(english, 'Хаашаа', 'To'),
                    value:
                        destination?.name(english) ??
                        travelText(english, 'Бүх чиглэл', 'All destinations'),
                  ),
                ),
              ],
            ),
            const Divider(height: 28, color: travelBorder),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: travelBlue,
                          ),
                        ),
                      ),
                      TextSpan(text: travelDateLabel(date, english)),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: travelInk,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('flight-edit-search'),
                  onPressed: onEdit,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(travelText(english, 'Өөрчлөх', 'Edit search')),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

class FlightJourneyCard extends StatelessWidget {
  const FlightJourneyCard({
    super.key,
    required this.journey,
    required this.date,
    required this.english,
    required this.saved,
    required this.onOpen,
    required this.onSave,
    this.fastest = false,
  });

  final TravelJourney journey;
  final DateTime date;
  final bool english;
  final bool saved;
  final VoidCallback onOpen;
  final VoidCallback? onSave;
  final bool fastest;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: travelBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('flight-card-${journey.id}'),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: travelLime,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.flight_rounded,
                    color: travelBlue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        journey.operatorName(english),
                        style: const TextStyle(
                          color: travelInk,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        travelDateLabel(date, english),
                        style: const TextStyle(
                          color: travelMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey('flight-save-${journey.id}'),
                  onPressed: onSave,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  isSelected: saved,
                  tooltip: saved
                      ? travelText(
                          english,
                          'Хадгалснаас хасах',
                          'Remove from saved',
                        )
                      : travelText(english, 'Аяллыг хадгалах', 'Save journey'),
                  icon: const Icon(
                    Icons.bookmark_border_rounded,
                    color: travelBlue,
                  ),
                  selectedIcon: const Icon(
                    Icons.bookmark_rounded,
                    color: travelBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            FlightSchedule(journey: journey, english: english),
            const Divider(height: 32, color: travelBorder),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatTugrik(journey.price),
                      style: const TextStyle(
                        color: travelInk,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      travelText(
                        english,
                        'Нэг хүний жишээ үнэ',
                        'Sample fare per person',
                      ),
                      style: const TextStyle(color: travelMuted, fontSize: 12),
                    ),
                  ],
                ),
                if (fastest)
                  _FlightTag(
                    text: travelText(
                      english,
                      'Хамгийн богино',
                      'Shortest duration',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    travelText(
                      english,
                      'Дэлгэрэнгүй харах',
                      'View flight details',
                    ),
                    style: const TextStyle(
                      color: travelBlue,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: travelBlue,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Flexible endpoints retain legible text at narrow widths and large text sizes.
class FlightSchedule extends StatelessWidget {
  const FlightSchedule({
    super.key,
    required this.journey,
    required this.english,
    this.date,
  });
  final TravelJourney journey;
  final bool english;
  final DateTime? date;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final vertical =
          constraints.maxWidth < 240 ||
          (constraints.maxWidth < 340 &&
              MediaQuery.textScalerOf(context).scale(26) > 34);
      Widget endpoint(bool departure) {
        final endpointDate = date == null
            ? null
            : DateTime(
                date!.year,
                date!.month,
                date!.day + (departure ? 0 : journey.arrivalDayOffset),
              );
        return Column(
          crossAxisAlignment: !vertical && !departure
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              travelText(
                english,
                departure ? 'Явах' : 'Очих',
                departure ? 'Departure' : 'Arrival',
              ),
              style: const TextStyle(color: travelMuted, fontSize: 12),
            ),
            const SizedBox(height: 5),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  departure ? journey.departureLabel : journey.arrivalLabel,
                  style: const TextStyle(
                    color: travelInk,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -.7,
                  ),
                ),
                if (!departure && journey.arrivalDayOffset > 0)
                  Text(
                    '+${journey.arrivalDayOffset}',
                    style: const TextStyle(
                      color: travelBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              (departure ? journey.origin : journey.destination).name(english),
              textAlign: !vertical && !departure
                  ? TextAlign.end
                  : TextAlign.start,
              style: const TextStyle(
                color: travelInk,
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (endpointDate != null) ...[
              const SizedBox(height: 4),
              Text(
                travelDateLabel(endpointDate, english),
                style: const TextStyle(color: travelMuted, fontSize: 12),
              ),
            ],
          ],
        );
      }

      final route = Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            const ExcludeSemantics(
              child: Row(
                children: [
                  Icon(
                    Icons.radio_button_unchecked_rounded,
                    size: 10,
                    color: travelBlue,
                  ),
                  Expanded(
                    child: Divider(
                      indent: 6,
                      endIndent: 10,
                      color: travelBorder,
                    ),
                  ),
                  Icon(
                    Icons.flight_takeoff_rounded,
                    size: 20,
                    color: travelBlue,
                  ),
                  Expanded(
                    child: Divider(
                      indent: 10,
                      endIndent: 6,
                      color: travelBorder,
                    ),
                  ),
                  Icon(Icons.location_on_outlined, size: 14, color: travelBlue),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              travelText(
                english,
                '${journey.durationLabel(false)} · жишээ хугацаа',
                '${journey.durationLabel(true)} · sample duration',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: travelMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (vertical) ...[
            endpoint(true),
            route,
            endpoint(false),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: endpoint(true)),
                const SizedBox(width: 16),
                Expanded(child: endpoint(false)),
              ],
            ),
            route,
          ],
        ],
      );
    },
  );
}

class FlightJourneyOverview extends StatelessWidget {
  const FlightJourneyOverview({
    super.key,
    required this.journey,
    required this.date,
    required this.english,
  });
  final TravelJourney journey;
  final DateTime date;
  final bool english;

  @override
  Widget build(BuildContext context) => _FlightSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.flight_rounded, color: travelBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                journey.operatorName(english),
                style: const TextStyle(
                  color: travelInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        FlightSchedule(journey: journey, english: english, date: date),
        const Divider(height: 24, color: travelBorder),
        Text(
          travelText(english, 'Нэг хүний жишээ үнэ', 'Sample fare per person'),
          style: const TextStyle(color: travelMuted, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Text(
          formatTugrik(journey.price),
          style: const TextStyle(
            color: travelInk,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -.7,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          journey.note(english),
          style: const TextStyle(color: travelMuted, fontSize: 13, height: 1.5),
        ),
      ],
    ),
  );
}

class FlightPreparationNotice extends StatelessWidget {
  const FlightPreparationNotice({super.key, required this.english});
  final bool english;

  @override
  Widget build(BuildContext context) => _FlightSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            travelText(english, 'Нисэхээсээ өмнө', 'Before you fly'),
            style: const TextStyle(
              color: travelInk,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 20),
        _FlightInfo(
          icon: Icons.schedule_rounded,
          title: travelText(
            english,
            'Нийт хугацаагаа тооцоолоорой',
            'Allow time for the airport',
          ),
          text: travelText(
            english,
            'Нисэх буудал руу очих, бүртгүүлэх болон хүлээх хугацаа жишээ нислэгийн хугацаанд ороогүй.',
            'Airport transfers, check-in and waiting are excluded from the sample flight duration.',
          ),
        ),
        const SizedBox(height: 20),
        _FlightInfo(
          icon: Icons.luggage_outlined,
          title: travelText(
            english,
            'Нөхцөлийг оператороос шалгаарай',
            'Check with the operator',
          ),
          text: travelText(
            english,
            'Явах цаг, терминал, ачааны нөхцөл, бодит үнэ болон суудлын боломжийг баталгаажуулаарай.',
            'Confirm departure time, terminal, baggage rules, actual fare and seat availability.',
          ),
        ),
      ],
    ),
  );
}

class FlightEmptyState extends StatelessWidget {
  const FlightEmptyState({
    super.key,
    required this.english,
    required this.onReset,
  });
  final bool english;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => _FlightSurface(
    child: Column(
      children: [
        const Icon(Icons.travel_explore_rounded, size: 40, color: travelBlue),
        const SizedBox(height: 16),
        Text(
          travelText(
            english,
            'Жишээ нислэг олдсонгүй',
            'No sample flights found',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: travelInk,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          travelText(
            english,
            'Хайлтаа арилгаж Улаанбаатараас гарах жишээ нислэгүүдийг харна уу. Энэ нь бодит суудлын мэдээлэл биш.',
            'Clear your search to explore sample flights from Ulaanbaatar. This does not indicate actual seat availability.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: travelMuted, fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: onReset,
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(
            travelText(
              english,
              'Жишээ нислэгүүдийг харах',
              'Explore sample flights',
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

class _RoutePlace extends StatelessWidget {
  const _RoutePlace({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: travelMuted, fontSize: 12)),
      const SizedBox(height: 6),
      Text(
        value,
        style: const TextStyle(
          color: travelInk,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    ],
  );
}

class _FlightSurface extends StatelessWidget {
  const _FlightSurface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: travelBorder),
    ),
    child: child,
  );
}

class _FlightTag extends StatelessWidget {
  const _FlightTag({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: travelLime,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Color(0xFF194B95),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _FlightInfo extends StatelessWidget {
  const _FlightInfo({
    required this.icon,
    required this.title,
    required this.text,
  });
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: travelBlue, size: 22),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: travelInk,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              text,
              style: const TextStyle(
                color: travelMuted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
