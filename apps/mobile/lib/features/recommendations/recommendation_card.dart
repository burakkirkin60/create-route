import 'package:material_ui/material_ui.dart';

import '../places/place_models.dart';
import 'recommendation_detour_data.dart';
import 'recommendation_detour_section.dart';
import 'recommendation_add_button.dart';
import 'recommendation_selection_controller.dart';

/// Reusable tourist recommendation card for SCRUM-110.
class RecommendationCard extends StatelessWidget {
  const RecommendationCard({
    super.key,
    required this.place,
    this.detourState = const RecommendationDetourState.pending(),
    this.selectionController,
  });
  final PlaceRecommendation place;
  final RecommendationDetourState detourState;
  final RecommendationSelectionController? selectionController;
  static const Color _primaryColor = Color(0xFF234638);
  static const Color _secondaryColor = Color(0xFF64766B);

  bool _isValidPhotoUrl(String? value) {
    if (value == null || value.trim().isEmpty) {
      return false;
    }

    final uri = Uri.tryParse(value.trim());

    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Widget _placeholder({bool loading = false}) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFDCE7DF),
      child: Center(
        child: loading
            ? const CircularProgressIndicator(
                color: _primaryColor,
                strokeWidth: 2,
              )
            : const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_not_supported_outlined,
                    size: 38,
                    color: _secondaryColor,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Fotoğraf bulunamadı',
                    style: TextStyle(
                      color: _secondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildPhoto() {
    final photoUrl = place.media.photoUrl;

    if (!_isValidPhotoUrl(photoUrl)) {
      return _placeholder();
    }

    return Image.network(
      photoUrl!.trim(),
      width: double.infinity,
      fit: BoxFit.cover,
      semanticLabel: place.name,
      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }

        return _placeholder(loading: true);
      },
      errorBuilder: (context, error, stackTrace) {
        return _placeholder();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final description = place.media.description?.trim();

    final photoCredit = [
      place.media.photoAuthor,
      place.media.photoLicense,
    ]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' • ');

    return Card(
      key: ValueKey('recommendation_card_${place.id}'),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: const Color(0xFFF5F7F3),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(
          color: Color(0xFFDCE4DE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: _buildPhoto(),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description == null || description.isEmpty
                      ? 'Bu mekân için açıklama bulunmamaktadır.'
                      : description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _secondaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                RecommendationDetourSection(
                  state: detourState,
                ),
                if (selectionController != null) ...[
                  const SizedBox(height: 12),
                  RecommendationAddButton(
                    place: place,
                    controller: selectionController!,
                  ),
                ],
                if (photoCredit.isNotEmpty &&
                    _isValidPhotoUrl(place.media.photoUrl)) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Fotoğraf: $photoCredit',
                    style: const TextStyle(
                      fontSize: 11,
                      color: _secondaryColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
