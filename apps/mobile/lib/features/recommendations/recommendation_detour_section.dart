import 'package:material_ui/material_ui.dart';

import 'recommendation_detour_data.dart';

/// Displays calculated detour metrics for SCRUM-111.
class RecommendationDetourSection extends StatelessWidget {
  const RecommendationDetourSection({
    super.key,
    required this.state,
  });

  final RecommendationDetourState state;

  static const Color _primaryColor = Color(0xFF234638);
  static const Color _secondaryColor = Color(0xFF64766B);

  Widget _metricBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFDCE7DF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _secondaryColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: _primaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusMessage(
    String message, {
    required IconData icon,
    bool loading = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEE9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (loading)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _primaryColor,
              ),
            )
          else
            Icon(
              icon,
              color: _secondaryColor,
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _primaryColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetrics(
    RecommendationDetourMetrics metrics,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tahmini toplam araç yolculuğu',
          style: TextStyle(
            color: _secondaryColor,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          metrics.formattedTotalDuration,
          style: const TextStyle(
            color: _primaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

            final sideBySide = constraints.maxWidth >= 260 * textScale;

            final timeBox = _metricBox(
              'Ek yol süresi',
              metrics.formattedExtraDuration,
            );

            final distanceBox = _metricBox(
              'Ek yol mesafesi',
              metrics.formattedExtraDistance,
            );

            if (!sideBySide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  timeBox,
                  const SizedBox(height: 8),
                  distanceBox,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: timeBox),
                const SizedBox(width: 8),
                Expanded(child: distanceBox),
              ],
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;

    switch (state.status) {
      case RecommendationDetourStatus.pending:
        content = _statusMessage(
          'Süre ve mesafe henüz hesaplanmadı.',
          icon: Icons.schedule,
        );
        break;

      case RecommendationDetourStatus.loading:
        content = _statusMessage(
          'Ek yol süresi ve mesafesi hesaplanıyor...',
          icon: Icons.schedule,
          loading: true,
        );
        break;

      case RecommendationDetourStatus.error:
        content = _statusMessage(
          'Süre ve mesafe bilgisi alınamadı.',
          icon: Icons.error_outline,
        );
        break;

      case RecommendationDetourStatus.ready:
        content = _buildMetrics(state.metrics!);
        break;
    }

    final visitDuration = state.metrics?.formattedVisitDuration;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(color: Color(0xFFDCE4DE)),
        const SizedBox(height: 8),
        content,
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.directions_walk,
              size: 18,
              color: _secondaryColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Gezi süresi: '
                '${visitDuration ?? "Bilgi bulunmuyor."}',
                style: const TextStyle(
                  color: _secondaryColor,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
