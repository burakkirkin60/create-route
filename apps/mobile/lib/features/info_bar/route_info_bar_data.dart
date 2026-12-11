import 'package:material_ui/material_ui.dart';

import '../routing/route_models.dart';
import 'route_info_bar.dart';

/// Displays route information and preserves the last valid
/// result during route recalculation (SCRUM-108).
class RouteInfoBarData extends StatefulWidget {
  const RouteInfoBarData({
    super.key,
    this.result,
    this.isLoading = false,
    this.hasError = false,
  });

  final RouteResult? result;
  final bool isLoading;
  final bool hasError;

  @override
  State<RouteInfoBarData> createState() => _RouteInfoBarDataState();
}

class _RouteInfoBarDataState extends State<RouteInfoBarData> {
  static const Color _primaryColor = Color(0xFF234638);

  RouteResult? _lastValidResult;

  @override
  void initState() {
    super.initState();
    _updateLastValidResult();
  }

  @override
  void didUpdateWidget(covariant RouteInfoBarData oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateLastValidResult();
  }

  bool _isValid(RouteResult? route) {
    return route != null &&
        route.distanceMeters >= 0 &&
        route.durationSeconds >= 0;
  }

  void _updateLastValidResult() {
    if (widget.isLoading || widget.hasError) {
      return;
    }

    if (widget.result == null) {
      _lastValidResult = null;
      return;
    }

    if (_isValid(widget.result)) {
      _lastValidResult = widget.result;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return _buildWithPreviousResult(
        message: _lastValidResult == null
            ? 'Rota hesaplanıyor...'
            : 'Rota yeniden hesaplanıyor...',
        loading: true,
      );
    }

    if (widget.hasError) {
      return _buildWithPreviousResult(
        message: 'Rota bilgileri alınamadı.',
        icon: Icons.error_outline,
      );
    }

    final route = widget.result;

    if (route == null) {
      return _buildStatus(
        message: 'Rota bilgileri henüz hazır değil.',
        icon: Icons.info_outline,
      );
    }

    if (!_isValid(route)) {
      return _buildWithPreviousResult(
        message: 'Geçersiz rota bilgileri.',
        icon: Icons.warning_amber_rounded,
      );
    }

    return _buildRouteInfo(route);
  }

  Widget _buildRouteInfo(RouteResult route) {
    return RouteInfoBar(
      distance: route.formattedDistanceKm,
      duration: route.formattedDuration,
    );
  }

  Widget _buildWithPreviousResult({
    required String message,
    IconData? icon,
    bool loading = false,
  }) {
    final previous = _lastValidResult;

    if (previous == null) {
      return _buildStatus(
        message: message,
        icon: icon,
        loading: loading,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRouteInfo(previous),
        const SizedBox(height: 8),
        _buildStatus(
          message: message,
          icon: icon,
          loading: loading,
          showPrevious: true,
        ),
      ],
    );
  }

  Widget _buildStatus({
    required String message,
    IconData? icon,
    bool loading = false,
    bool showPrevious = false,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _primaryColor,
                    ),
                  ),
                  if (showPrevious) ...[
                    const SizedBox(height: 4),
                    const Text(
                      'Önceki geçerli rota bilgileri gösteriliyor.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64766B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
