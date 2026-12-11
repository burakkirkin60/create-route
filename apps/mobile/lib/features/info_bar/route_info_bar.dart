import 'package:material_ui/material_ui.dart';

/// Displays the total distance and estimated travel duration.
/// Developed for SCRUM-106.
class RouteInfoBar extends StatelessWidget {
  const RouteInfoBar({
    super.key,
    required this.distance,
    required this.duration,
  });

  final String distance;
  final String duration;

  static const Color _primaryColor = Color(0xFF234638);
  static const Color _secondaryColor = Color(0xFF64766B);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final distanceItem = _buildInfoItem(
              icon: Icons.route,
              title: 'Toplam mesafe',
              value: distance,
            );

            final durationItem = _buildInfoItem(
              icon: Icons.schedule,
              title: 'Tahmini süre',
              value: duration,
            );

            final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

            if (constraints.maxWidth < 280 || largeText) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  distanceItem,
                  const Divider(height: 20),
                  durationItem,
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: distanceItem),
                Container(
                  width: 1,
                  height: 48,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                  ),
                  color: const Color(0xFFDCE4DE),
                ),
                Expanded(child: durationItem),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: _secondaryColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: _secondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: _primaryColor,
          ),
        ),
      ],
    );
  }
}
