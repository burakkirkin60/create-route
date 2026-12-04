import 'package:flutter/material.dart';

import '../routing/route_models.dart';
import 'route_info_bar.dart';

/// Connects route calculation results to the Info Bar.
/// Developed for SCRUM-107.
class RouteInfoBarData extends StatelessWidget {
  const RouteInfoBarData({
    super.key,
    this.result,
    this.isLoading = false,
    this.hasError = false,
  });

  final RouteResult? result;
  final bool isLoading;
  final bool hasError;

  static const Color _primaryColor = Color(0xFF234638);

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildStatus(
        message: 'Rota hesaplanıyor...',
        loading: true,
      );
    }

    if (hasError) {
      return _buildStatus(
        message: 'Rota bilgileri alınamadı.',
        icon: Icons.error_outline,
      );
    }

    final route = result;

    if (route == null) {
      return _buildStatus(
        message: 'Rota bilgileri henüz hazır değil.',
        icon: Icons.info_outline,
      );
    }

    if (route.distanceMeters < 0 || route.durationSeconds < 0) {
      return _buildStatus(
        message: 'Geçersiz rota bilgileri.',
        icon: Icons.warning_amber_rounded,
      );
    }

    return RouteInfoBar(
      distance: route.formattedDistanceKm,
      duration: route.formattedDuration,
    );
  }

  Widget _buildStatus({
    required String message,
    IconData? icon,
    bool loading = false,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (loading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _primaryColor,
                ),
              )
            else
              Icon(
                icon,
                color: _primaryColor,
                size: 24,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _primaryColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
