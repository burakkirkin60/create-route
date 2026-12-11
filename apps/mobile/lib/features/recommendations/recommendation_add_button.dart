import 'package:material_ui/material_ui.dart';

import '../places/place_models.dart';
import 'recommendation_selection_controller.dart';

/// Reusable route addition action for SCRUM-112.
class RecommendationAddButton extends StatelessWidget {
  const RecommendationAddButton({
    super.key,
    required this.place,
    required this.controller,
  });

  final PlaceRecommendation place;
  final RecommendationSelectionController controller;

  static const Color _primaryColor = Color(0xFF234638);
  static const Color _secondaryColor = Color(0xFF64766B);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final isAdding = controller.isAdding(place.id);
        final isAdded = controller.isAdded(place.id);

        final hasError =
            controller.hasError && controller.selectedPlaceId == place.id;

        final disabled = controller.isLoading || isAdded;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              key: ValueKey(
                'recommendation_add_${place.id}',
              ),
              onPressed: disabled
                  ? null
                  : () async {
                      await controller.addPlace(place);
                    },
              style: FilledButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFDCE7DF),
                disabledForegroundColor: _secondaryColor,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.all(12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: isAdding
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _primaryColor,
                      ),
                    )
                  : Icon(
                      isAdded
                          ? Icons.check_circle_outline
                          : Icons.add_location_alt_outlined,
                    ),
              label: Text(
                isAdding
                    ? 'Rota hesaplanıyor...'
                    : isAdded
                        ? 'Rotaya eklendi'
                        : hasError
                            ? 'Tekrar Dene'
                            : 'Rotaya Ekle',
                textAlign: TextAlign.center,
              ),
            ),
            if (isAdded) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: const Text(
                  'Mekân rotaya başarıyla eklendi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
            if (hasError) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: const Text(
                  'Rota güncellenemedi. '
                  'Mevcut rota bilgileri korundu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFB3261E),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
