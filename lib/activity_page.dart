import 'package:flutter/material.dart';
import 'active_journey_page.dart';
import 'city_journey_page.dart'
    show cityStopName, journeyClock, TransitEmptyState;
import 'journey_session.dart';
import 'travel_ui.dart';

/// Journey activity shown inside the profile tab: active journey, totals,
/// saved lists, history privacy and completed sample journeys.
class ActivitySection extends StatelessWidget {
  const ActivitySection({
    super.key,
    required this.session,
    required this.english,
    required this.onSavedPlaces,
    required this.onSavedJourneys,
  });
  final JourneySessionStore session;
  final bool english;
  final VoidCallback onSavedPlaces, onSavedJourneys;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: session,
    builder: (context, _) {
      final minutes = session.history.fold<int>(
        0,
        (sum, item) => sum + item.totalMinutes,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
            Text(
              _t('Миний зорчилт', 'My activity'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: Space.xs),
            Text(
              _t(
                'Энэ төхөөрөмжийн жишээ аяллууд',
                'Sample journeys on this device',
              ),
              style: const TextStyle(color: travelMuted, fontSize: 14),
            ),
            const SizedBox(height: Space.lg),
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
                    _t('Дууссан аялал', 'Trips completed'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metric(
                    '$minutes ${_t('мин', 'min')}',
                    _t('Нийт аялсан хугацаа', 'Total travel time'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: travelBorder),
              ),
              child: Column(
                children: [
                  _row(
                    Icons.favorite_border_rounded,
                    _t('Хадгалсан газрууд', 'Saved places'),
                    onSavedPlaces,
                  ),
                  const Divider(height: 1, indent: 56, color: travelBorder),
                  _row(
                    Icons.route_outlined,
                    _t('Хадгалсан хот хоорондын аялал', 'Saved intercity journeys'),
                    onSavedJourneys,
                  ),
                ],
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
      );
    },
  );
  Widget _row(IconData icon, String label, VoidCallback onTap) => ListTile(
    onTap: onTap,
    minTileHeight: 56,
    contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
    leading: Icon(icon, color: travelInk),
    title: Text(
      label,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: travelMuted),
  );

  Widget _metric(String value, String label) => Container(
    padding: const EdgeInsets.all(Space.lg),
    decoration: BoxDecoration(
      color: travelSoft,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: travelInk,
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: Space.xs),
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
