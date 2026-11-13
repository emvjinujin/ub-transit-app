import 'package:flutter/material.dart';
import 'active_journey_page.dart';
import 'city_journey_page.dart'
    show cityStopName, journeyClock, TransitEmptyState;
import 'journey_session.dart';
import 'travel_ui.dart';

class ActivityPage extends StatelessWidget {
  const ActivityPage({
    super.key,
    required this.session,
    required this.english,
    required this.onSavedPlaces,
    required this.onSavedJourneys,
    required this.onRequests,
  });
  final JourneySessionStore session;
  final bool english;
  final VoidCallback onSavedPlaces, onSavedJourneys, onRequests;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: session,
    builder: (context, _) {
      final minutes = session.history.fold<int>(
        0,
        (sum, item) => sum + item.totalMinutes,
      );
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              _t('Таны зорчилт', 'Your activity'),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              _t(
                'Энэ төхөөрөмжийн жишээ аяллууд',
                'Sample journeys on this device',
              ),
              style: const TextStyle(color: travelMuted),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              color: travelInk,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: const Icon(
                  Icons.route_rounded,
                  color: Color(0xFFB8D2FF),
                ),
                title: Text(
                  _t('Тээврийн API', 'Transit API'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  _t('2 нээлттэй · 3 хамгаалалттай', '2 public · 3 protected'),
                  style: const TextStyle(color: Color(0xFFCCD9ED)),
                ),
                trailing: const Icon(Icons.chevron_right, color: Colors.white),
                onTap: onRequests,
              ),
            ),
            const SizedBox(height: 12),
            if (session.active != null && !session.completed) ...[
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ActiveJourneyPage(session: session, english: english),
                  ),
                ),
                icon: const Icon(Icons.navigation_rounded),
                label: Text(
                  _t('Жишээ аяллаа үргэлжлүүлэх', 'Resume sample journey'),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                Expanded(
                  child: _metric(
                    '${session.history.length}',
                    _t('Хадгалсан демо', 'Saved demos'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metric(
                    '$minutes ${_t('мин', 'min')}',
                    _t('Жишээ нийт хугацаа', 'Sample time total'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onSavedPlaces,
              icon: const Icon(Icons.bookmarks_outlined),
              label: Text(_t('Хадгалсан газрууд', 'Saved places')),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onSavedJourneys,
              icon: const Icon(Icons.route_outlined),
              label: Text(
                _t('Хадгалсан хот хоорондын аялал', 'Saved intercity journeys'),
              ),
            ),
            const SizedBox(height: 22),
            JourneyPrivacyControls(session: session, english: english),
            const SizedBox(height: 22),
            if (session.history.isEmpty)
              TransitEmptyState(
                title: _t('Аяллын түүх хоосон', 'No journey history yet'),
                message: _t(
                  'Хадгалахыг зөвшөөрөөд жишээ аяллыг дуусгавал энд харагдана. Хадгалахгүйгээр аяллаа туршиж болно.',
                  'Enable history and finish a sample journey to see it here. You can explore without saving.',
                ),
              ),
            for (final item in session.history)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: travelBorder),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${cityStopName(item.originId, english)} → ${cityStopName(item.destinationId, english)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${travelDateLabel(item.completedAt, english)} · ${journeyClock(item.completedAt)}',
                      style: const TextStyle(color: travelMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _t(
                        'Жишээ ${item.totalMinutes} мин · ${item.stopCount} буудал · ${item.transfers} дамжих',
                        'Sample ${item.totalMinutes} min · ${item.stopCount} stops · ${item.transfers} transfers',
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _t(
                        'Бодит хугацаа, төлсөн үнэ хэмжээгүй',
                        'Actual duration and fare paid are not measured',
                      ),
                      style: const TextStyle(fontSize: 11, color: travelMuted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
  Widget _metric(String value, String label) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: travelBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: travelBlue,
            fontWeight: FontWeight.w800,
            fontSize: 25,
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: travelMuted)),
      ],
    ),
  );
}

class JourneyPrivacyControls extends StatelessWidget {
  const JourneyPrivacyControls({
    super.key,
    required this.session,
    required this.english,
  });
  final JourneySessionStore session;
  final bool english;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: session,
    builder: (context, _) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: travelBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: session.historyEnabled,
              title: Text(
                _t('Аяллын түүх хадгалах', 'Save journey history'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                _t(
                  'Сонголтоор · зөвхөн энэ төхөөрөмж',
                  'Optional · on this device only',
                ),
                style: const TextStyle(fontSize: 12),
              ),
              onChanged: session.isSaving
                  ? null
                  : (v) => session.setHistoryEnabled(v),
            ),
          ),
          Text(
            _t(
              'Хамгийн сүүлийн 30 жишээ аяллын хураангуй. GPS замнал цуглуулахгүй. Унтраавал хадгалсан түүх арилна.',
              'Up to 30 completed demo summaries. No GPS trails are collected. Turning this off clears saved history.',
            ),
            style: const TextStyle(
              fontSize: 12,
              color: travelMuted,
              height: 1.6,
            ),
          ),
          TextButton.icon(
            onPressed: session.isSaving ? null : () => session.clearHistory(),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(_t('Түүх цэвэрлэх', 'Clear history')),
          ),
          if (session.saveError != null)
            Text(
              _t(
                'Хадгалж чадсангүй. Дахин оролдоорой.',
                'Could not save. Please try again.',
              ),
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          if (session.pendingHistoryCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              _t(
                '${session.pendingHistoryCount} аяллын хураангуй хадгалагдаагүй байна. Аппыг хаахаас өмнө дахин оролдоорой.',
                '${session.pendingHistoryCount} summaries are waiting to be saved. Retry before closing the app.',
              ),
              style: const TextStyle(
                fontSize: 12,
                color: travelMuted,
                height: 1.5,
              ),
            ),
            TextButton.icon(
              onPressed: session.isSaving
                  ? null
                  : () => session.retryHistorySave(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(_t('Дахин хадгалах', 'Retry saving history')),
            ),
          ],
        ],
      ),
    ),
  );
}
