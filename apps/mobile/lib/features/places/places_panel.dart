import 'package:material_ui/material_ui.dart';

import '../routing/route_models.dart';
import 'place_models.dart';
import 'places_service.dart';

class PlacesPanel extends StatefulWidget {
  const PlacesPanel({
    super.key,
    required this.route,
    required this.service,
  });

  final RouteResult route;
  final PlacesService service;

  @override
  State<PlacesPanel> createState() => _PlacesPanelState();
}

class _PlacesPanelState extends State<PlacesPanel> {
  late Future<RoutePlacesResult> _future;

  String _category = 'all';

  @override
  void initState() {
    super.initState();
    _future = widget.service.fetchForRoute(widget.route);
  }

  @override
  void didUpdateWidget(covariant PlacesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.route != widget.route ||
        oldWidget.service != widget.service) {
      _category = 'all';
      _future = widget.service.fetchForRoute(widget.route);
    }
  }

  void _retry() {
    setState(() {
      _future = widget.service.fetchForRoute(widget.route);
    });
  }

  Widget _categoryButton(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _category == value,
      onSelected: (_) {
        setState(() {
          _category = value;
        });
      },
    );
  }

  String _formatDistance(int meters) {
    if (meters < 1000) {
      return '$meters m';
    }

    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  void _openDetails(PlaceRecommendation place) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.85,
        child: PlaceDetails(
          place: place,
          service: widget.service,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RoutePlacesResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Rotaya yakın yerler aranıyor...'),
              ],
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Mekânlar yüklenemedi.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _retry,
                  child: const Text('Tekrar dene'),
                ),
              ],
            ),
          );
        }

        final result = snapshot.data!;

        final places = result.places.where((place) {
          return _category == 'all' || place.category == _category;
        }).toList();

        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Rotana yakın keşifler',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                _categoryButton('Tümü', 'all'),
                _categoryButton('Tarihi', 'historical'),
                _categoryButton('Turistik', 'touristic'),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text('${places.length} mekân bulundu'),
            ),
            if (!result.coverageComplete)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Arama kısmen tamamlandı.',
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            Expanded(
              child: places.isEmpty
                  ? const Center(
                      child: Text('Uygun mekân bulunamadı.'),
                    )
                  : ListView.separated(
                      itemCount: places.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final place = places[index];

                        return ListTile(
                          leading: Icon(
                            place.isHistorical
                                ? Icons.account_balance
                                : Icons.place_outlined,
                            color: const Color(0xFF234638),
                          ),
                          title: Text(place.name),
                          subtitle: Text(
                            'Rotaya uzaklık: '
                            '${_formatDistance(place.distanceFromRouteMeters)}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openDetails(place),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class PlaceDetails extends StatefulWidget {
  const PlaceDetails({
    super.key,
    required this.place,
    required this.service,
  });

  final PlaceRecommendation place;
  final PlacesService service;

  @override
  State<PlaceDetails> createState() => _PlaceDetailsState();
}

class _PlaceDetailsState extends State<PlaceDetails> {
  late Future<PlaceMedia> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.service.fetchMedia(widget.place);
  }

  void _retry() {
    setState(() {
      _future = widget.service.fetchMedia(widget.place);
    });
  }

  Widget _placeholder() {
    return Container(
      height: 200,
      width: double.infinity,
      color: const Color(0xFFF6F2E9),
      child: const Icon(
        Icons.image_not_supported_outlined,
        size: 64,
        color: Color(0xFF656E65),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                place.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Text(
          place.isHistorical ? 'Tarihi yer' : 'Gezilip görülecek yer',
        ),
        const SizedBox(height: 8),
        if (place.address != null) Text(place.address!),
        const SizedBox(height: 16),
        FutureBuilder<PlaceMedia>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Column(
                children: [
                  _placeholder(),
                  const Text('Mekân detayları yüklenemedi.'),
                  TextButton(
                    onPressed: _retry,
                    child: const Text('Tekrar dene'),
                  ),
                ],
              );
            }

            final media = snapshot.data ?? place.media;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (media.photoUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      media.photoUrl!,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          _placeholder(),
                    ),
                  )
                else
                  _placeholder(),
                if (media.photoUrl != null) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    'Fotoğraf: ${media.photoAuthor ?? "-"}\n'
                    'Lisans: ${media.photoLicense ?? "-"}\n'
                    'Kaynak: ${media.photoSourceUrl ?? "-"}\n'
                    '${media.photoLicenseUrl ?? ""}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Mekân hakkında',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  media.description ?? 'Bu mekân için açıklama bulunamadı.',
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                if (media.description != null) ...[
                  const SizedBox(height: 12),
                  SelectableText(
                    'Kaynak: ${media.descriptionSourceUrl ?? "-"}\n'
                    'Lisans: ${media.descriptionLicense ?? "-"}\n'
                    '${media.descriptionLicenseUrl ?? ""}\n'
                    'Kısaltılmış makale özeti',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
                if (place.attribution != null) ...[
                  const SizedBox(height: 16),
                  SelectableText(
                    'Mekân verisi: ${place.attribution}\n'
                    '${place.sourceLicense ?? ""}\n'
                    '${place.sourceUrl ?? ""}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
