import 'package:flutter/material.dart';
import 'journey_domain.dart';
import 'travel_ui.dart';

/// This screen visualises deterministic fixtures, never current UB congestion.
class TrafficPage extends StatefulWidget {
  const TrafficPage({
    super.key,
    required this.english,
    this.baseMinutes = 30,
    this.repository = const SampleTrafficRepository(),
  });
  final bool english;
  final int baseMinutes;
  final TrafficRepository repository;
  @override
  State<TrafficPage> createState() => _TrafficPageState();
}

class _TrafficPageState extends State<TrafficPage> {
  int _weekday = DateTime.now().weekday;
  int _hour = DateTime.now().hour;
  String _t(String mn, String en) => travelText(widget.english, mn, en);
  @override
  Widget build(BuildContext context) {
    final values = widget.repository.hourlyDurations(
      widget.baseMinutes,
      _weekday,
    );
    final selected = values[_hour];
    final maxValue = values.fold<int>(1, (a, b) => a > b ? a : b);
    const mnDays = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
    const enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final days = widget.english ? enDays : mnDays;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('Түгжрэлийн жишээ загвар', 'Synthetic traffic model')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: travelLime,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  _t(
                    'ЗОХИОМОЛ ӨГӨГДӨЛ · Энэ график бодит Улаанбаатарын түгжрэл, түүхэн хэмжилт, AI таамаг биш. Хөдөлгөөний эх сурвалж холбогдоогүй.',
                    'SYNTHETIC DATA · This chart is not live UB traffic, historical observation or an AI forecast. No traffic feed is connected.',
                  ),
                  style: const TextStyle(fontSize: 13, height: 1.6),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _t(
                  'Хөдлөх цагаа туршиж үзэх',
                  'Explore sample departure times',
                ),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var day = 1; day <= 7; day++)
                    ChoiceChip(
                      label: Text(days[day - 1]),
                      selected: day == _weekday,
                      onSelected: (_) => setState(() => _weekday = day),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: travelBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${days[_weekday - 1]} · ${_hour.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(
                        color: travelBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$selected ${_t('мин', 'min')}',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _t(
                        'Жишээ суух хугацаа · Суурь ${widget.baseMinutes} мин',
                        'Sample ride duration · Base ${widget.baseMinutes} min',
                      ),
                      style: const TextStyle(color: travelMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _t(
                        'Суурьтай зөрүү: ${selected - widget.baseMinutes} мин',
                        'Difference from base: ${selected - widget.baseMinutes} min',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 155,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var h = 0; h < 24; h++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: h == _hour,
                                label:
                                    '$h:00, ${values[h]} ${_t('минут, жишээ', 'minutes, sample')}',
                                child: InkWell(
                                  onTap: () => setState(() => _hour = h),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1.5,
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Container(
                                          height: 115 * values[h] / maxValue,
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: h == _hour
                                                ? travelBlue
                                                : travelLime,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          h % 6 == 0 ? '$h' : '',
                                          style: const TextStyle(
                                            fontSize: 9,
                                            color: travelMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Slider(
                      value: _hour.toDouble(),
                      min: 0,
                      max: 23,
                      divisions: 23,
                      label: '${_hour.toString().padLeft(2, '0')}:00',
                      onChanged: (v) => setState(() => _hour = v.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _info(
                Icons.update_rounded,
                _t('Өгөгдлийн шинэчлэл', 'Data freshness'),
                _t(
                  'Хамаарахгүй · давтагдах жишээ загвар',
                  'Not applicable · deterministic fixture',
                ),
              ),
              _info(
                Icons.verified_outlined,
                _t('Итгэлцэл', 'Confidence'),
                _t(
                  'Бодит хэмжилтээр баталгаажаагүй',
                  'Unvalidated against real observations',
                ),
              ),
              _info(
                Icons.insights_rounded,
                _t('Загварын тайлбар', 'Model explanation'),
                _t(
                  'Ажлын өдрийн 07–09, 17–19 цагт зохиомол үржүүлэгч хэрэглэнэ. Амралтын өдрийн загвар өөр. Энэ нь бодит зорчих зөвлөгөө биш.',
                  'Synthetic multipliers are higher at 07–09 and 17–19 on weekdays, with a separate weekend curve. This is not real travel advice.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(IconData icon, String title, String message) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: travelBlue, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(
                message,
                style: const TextStyle(
                  color: travelMuted,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
