import 'package:flutter/material.dart';

import 'discovery_data.dart';
import 'journey_domain.dart';
import 'journey_session.dart';
import 'travel_ui.dart';

/// Explicit manual simulation: no timers masquerade as live vehicle progress.
class ActiveJourneyPage extends StatelessWidget {
  const ActiveJourneyPage({
    super.key,
    required this.session,
    required this.english,
  });
  final JourneySessionStore session;
  final bool english;
  String _t(String mn, String en) => travelText(english, mn, en);
  String _stop(String? id) => id == null
      ? _t('Очих газар', 'Destination')
      : discoveryPlaceById(id)?.name(english) ?? id;

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Туршилтын аяллыг зогсоох уу?', 'End this simulation?')),
        content: Text(
          _t(
            'Дуусаагүй аяллыг түүхэнд хадгалахгүй.',
            'An unfinished simulation is not added to history.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Үргэлжлүүлэх', 'Continue')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('Зогсоох', 'End')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      session.cancel();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: session,
    builder: (context, _) {
      final journey = session.active;
      final step = session.currentStep;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            _t('Аяллын туршилт', 'Journey simulation'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          actions: [
            if (journey != null && !session.completed)
              IconButton(
                tooltip: _t('Аяллыг зогсоох', 'End journey'),
                onPressed: () => _cancel(context),
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: journey == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.route_outlined,
                              size: 48,
                              color: travelMuted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _t(
                                'Эхэлсэн аялал алга',
                                'No journey has started',
                              ),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                _t('Чиглэл сонгох', 'Choose a route'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(22),
                      children: [
                        _notice(context),
                        const SizedBox(height: 18),
                        Text(
                          '${_stop(journey.plan.legs.first.from.id)} → ${_stop(journey.plan.legs.last.to.id)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (session.completed)
                          ..._completed(context, journey)
                        else if (step != null) ...[
                          Semantics(
                            label: _t(
                              'Алхам ${session.stepIndex + 1}, нийт ${journey.steps.length}',
                              'Step ${session.stepIndex + 1} of ${journey.steps.length}',
                            ),
                            child: LinearProgressIndicator(
                              value: session.stepIndex / journey.steps.length,
                              borderRadius: BorderRadius.circular(8),
                              minHeight: 7,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _stage(context, step),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: const ValueKey('journey-advance'),
                              onPressed: session.isSaving
                                  ? null
                                  : () async {
                                      await session.advance();
                                    },
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: Text(_advanceLabel(step)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _t(
                              'Товч дарж жишээ явцыг урагшлуулна. Бодит байршил дагахгүй.',
                              'Tap to advance the sample. Your actual location is not tracked.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: travelMuted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 26),
                          Text(
                            _t('Бүх алхам', 'All steps'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (
                            var index = 0;
                            index < journey.steps.length;
                            index++
                          )
                            _timeline(context, journey.steps[index], index),
                        ],
                        if (session.saveError != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0E8),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _t(
                                    'Түүхийг хадгалж чадсангүй. Аппыг хаахаас өмнө дахин оролдоорой.',
                                    'History could not be saved. Retry before closing the app.',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                                if (session.pendingHistoryCount > 0)
                                  TextButton(
                                    onPressed: session.isSaving
                                        ? null
                                        : () async {
                                            await session.retryHistorySave();
                                          },
                                    child: Text(
                                      _t(
                                        'Хадгалахыг дахин оролдох',
                                        'Retry saving history',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      );
    },
  );

  Widget _notice(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.science_outlined,
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            _t(
              'ЖИШЭЭ ГОРИМ · Бодит автобусны ирэх цаг, GPS, төлбөр холбогдоогүй.',
              'SAMPLE MODE · No live arrivals, vehicle GPS or payments are connected.',
            ),
            style: const TextStyle(fontSize: 11, height: 1.5),
          ),
        ),
      ],
    ),
  );

  List<Widget> _completed(BuildContext context, JourneyEstimate journey) => [
    Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: travelBorder),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF16845B),
            size: 60,
          ),
          const SizedBox(height: 16),
          Text(
            _t('Туршилт дууслаа', 'Simulation complete'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            _t(
              'Жишээ тооцоо: ${journey.totalMinutes} мин · ${journey.stopCount} буудал · ${journey.transfers} дамжих',
              'Sample estimate: ${journey.totalMinutes} min · ${journey.stopCount} stops · ${journey.transfers} transfers',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: travelMuted,
              fontSize: 13,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _t(
              'Бодит зорчсон хугацаа хэмжээгүй. Хэтэвчээс мөнгө суутгаагүй.',
              'Actual travel time was not measured. No wallet balance was deducted.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: travelMuted,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    Text(
      session.historyEnabled
          ? session.pendingHistoryCount > 0
                ? _t(
                    'Жишээ аяллын түүх хадгалагдахыг хүлээж байна.',
                    'Sample history is waiting to be saved.',
                  )
                : _t(
                    'Жишээ аяллыг энэ төхөөрөмжийн түүхэнд хадгаллаа.',
                    'The sample journey was saved on this device.',
                  )
          : _t(
              'Аяллын түүх хадгалах тохиргоо унтраалттай.',
              'Journey history is turned off.',
            ),
      style: const TextStyle(fontSize: 12, color: travelMuted, height: 1.5),
    ),
    const SizedBox(height: 18),
    FilledButton(
      key: const ValueKey('journey-done'),
      onPressed: () => Navigator.pop(context),
      child: Text(_t('Дуусгах', 'Done')),
    ),
  ];

  Widget _stage(BuildContext context, JourneyStep step) {
    final riding = step.kind == JourneyStepKind.ride;
    final remaining = session.stopsRemaining;
    final currentStop = riding && step.stopIds.isNotEmpty
        ? step.stopIds[session.rideStopIndex]
        : null;
    final approaching = riding && remaining == 1;
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: travelBorder),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _icon(step.kind),
                size: 30,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _t(
                    'Алхам ${session.stepIndex + 1}',
                    'Step ${session.stepIndex + 1}',
                  ),
                  style: const TextStyle(
                    color: travelMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _t('Жишээ ${step.minutes} мин', 'Sample ${step.minutes} min'),
                style: const TextStyle(fontSize: 11, color: travelMuted),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            _title(step),
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _description(step),
            style: const TextStyle(
              fontSize: 13,
              color: travelMuted,
              height: 1.6,
            ),
          ),
          if (riding) ...[
            const SizedBox(height: 24),
            Text(
              _t('ҮЛДСЭН БУУДАЛ', 'STOPS REMAINING'),
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 1.2,
                color: travelMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                '$remaining',
                key: const ValueKey('stops-remaining'),
                style: TextStyle(
                  fontSize: 58,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _t(
                'Жишээ байрлал: ${_stop(currentStop)}',
                'Sample position: ${_stop(currentStop)}',
              ),
              style: const TextStyle(fontSize: 12, height: 1.5),
            ),
            if (remaining > 0)
              Text(
                _t(
                  'Дараагийн буудал: ${_stop(step.stopIds[session.rideStopIndex + 1])}',
                  'Next stop: ${_stop(step.stopIds[session.rideStopIndex + 1])}',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: travelMuted,
                ),
              ),
            if (approaching || remaining == 0) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5DE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        size: 20,
                        color: Color(0xFF976000),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          approaching
                              ? _t(
                                  'Дараагийн буудалд бууна. Буухад бэлдээрэй. (Жишээ)',
                                  'Get ready to exit at the next stop. (Sample)',
                                )
                              : _t(
                                  '${_stop(step.toStopId)} буудалд бууна. (Жишээ)',
                                  'Get off at ${_stop(step.toStopId)}. (Sample)',
                                ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _timeline(BuildContext context, JourneyStep step, int index) {
    final done = index < session.stepIndex;
    final selected = index == session.stepIndex;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: selected
            ? Border.all(color: Theme.of(context).colorScheme.primary)
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : _icon(step.kind),
            size: 20,
            color: done
                ? const Color(0xFF16845B)
                : selected
                ? Theme.of(context).colorScheme.primary
                : travelMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _title(step),
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: done ? travelMuted : travelInk,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _t('${step.minutes} мин', '${step.minutes} min'),
            style: const TextStyle(fontSize: 11, color: travelMuted),
          ),
        ],
      ),
    );
  }

  String _title(JourneyStep step) => switch (step.kind) {
    JourneyStepKind.walk =>
      step.toStopId != null
          ? _t(
              '${_stop(step.toStopId)} руу алхах',
              'Walk to ${_stop(step.toStopId)}',
            )
          : _t('Очих газар руу алхах', 'Walk to your destination'),
    JourneyStepKind.wait => _t('Автобусаа хүлээх', 'Wait for the bus'),
    JourneyStepKind.ride => _t(
      '${step.routeCode} автобусаар явах',
      'Ride bus ${step.routeCode}',
    ),
    JourneyStepKind.transfer => _t(
      '${_stop(step.toStopId)} дээр дамжих',
      'Transfer at ${_stop(step.toStopId)}',
    ),
  };

  String _description(JourneyStep step) => switch (step.kind) {
    JourneyStepKind.walk => _t(
      'Жишээ ${step.distanceMeters} м алхалт. Зам дагасан алхах чиглэл холбогдоогүй.',
      'Sample ${step.distanceMeters} m walk. Street-following walking directions are not connected.',
    ),
    JourneyStepKind.wait => _t(
      '${_stop(step.fromStopId)} · Жишээ хүлээлт ${step.minutes} мин. Бодит ирэх цаг тодорхойгүй.',
      '${_stop(step.fromStopId)} · Sample wait ${step.minutes} min. Live arrival is unavailable.',
    ),
    JourneyStepKind.ride =>
      '${_stop(step.fromStopId)} → ${_stop(step.toStopId)}',
    JourneyStepKind.transfer => _t(
      'Дараагийн автобус руу дамжина. Хүлээлтийг багтаасан жишээ ${step.minutes} мин.',
      'Change to the next bus. Sample ${step.minutes} min includes the transfer wait.',
    ),
  };

  String _advanceLabel(JourneyStep step) => switch (step.kind) {
    JourneyStepKind.walk =>
      step.toStopId != null
          ? _t('Буудалд очлоо · Жишээ', 'At the stop · Sample')
          : _t('Очлоо · Туршилтыг дуусгах', 'Arrived · Finish simulation'),
    JourneyStepKind.wait => _t('Автобусанд суух · Жишээ', 'Board bus · Sample'),
    JourneyStepKind.ride =>
      session.stopsRemaining == 0
          ? _t('Автобуснаас буух · Жишээ', 'Get off · Sample')
          : _t('Дараагийн буудал · Жишээ', 'Next stop · Sample'),
    JourneyStepKind.transfer => _t(
      'Дараагийн автобусанд суух · Жишээ',
      'Board next bus · Sample',
    ),
  };

  IconData _icon(JourneyStepKind kind) => switch (kind) {
    JourneyStepKind.walk => Icons.directions_walk_rounded,
    JourneyStepKind.wait => Icons.schedule_rounded,
    JourneyStepKind.ride => Icons.directions_bus_rounded,
    JourneyStepKind.transfer => Icons.transfer_within_a_station_rounded,
  };
}
