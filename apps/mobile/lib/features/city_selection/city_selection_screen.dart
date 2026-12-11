import 'package:material_ui/material_ui.dart';
import 'turkey_cities.dart';
import 'city_validation.dart';
import '../splash/splash_screen.dart';

const _green = Color(0xFF234638);
const _cream = Color(0xFFF6F2E9);
const _orange = Color(0xFFE7A76C);
const _muted = Color(0xFF656E65);

class RouteCitySelection {
  final String? startCity;
  final String? destinationCity;

  const RouteCitySelection({this.startCity, this.destinationCity});
}

class CitySelectionScreen extends StatefulWidget {
  final ValueChanged<RouteCitySelection>? onSelectionChanged;
  final Future<void> Function(RouteCitySelection)? onRouteRequested;

  const CitySelectionScreen({
    super.key,
    this.onSelectionChanged,
    this.onRouteRequested,
  });

  @override
  State<CitySelectionScreen> createState() => _CitySelectionScreenState();
}

class _CitySelectionScreenState extends State<CitySelectionScreen> {
  String? startCity;
  String? destinationCity;
  bool _showValidation = false;
  bool _isLoading = false;

  Future<void> validateAndRequestRoute() async {
    if (_isLoading) return;

    setState(() {
      _showValidation = true;
    });

    final error = validateCitySelection(startCity, destinationCity);

    if (error != null) return;

    final selection = RouteCitySelection(
      startCity: startCity,
      destinationCity: destinationCity,
    );

    final requestRoute = widget.onRouteRequested;

    if (requestRoute == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Şehir seçimi geçerli. Rota servisi henüz bağlı değil.',
          ),
          backgroundColor: _green,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await requestRoute(selection);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rota oluşturulamadı. Lütfen tekrar dene.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> selectCity(bool isStart) async {
    final selectedCity = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: 0.85,
            child: _CityPicker(
              title: isStart ? 'Başlangıç şehri' : 'Varış şehri',
              selectedCity: isStart ? startCity : destinationCity,
            ),
          ),
        );
      },
    );

    if (!mounted || selectedCity == null) return;

    setState(() {
      if (isStart) {
        startCity = selectedCity;
      } else {
        destinationCity = selectedCity;
      }
    });

    widget.onSelectionChanged?.call(
      RouteCitySelection(
        startCity: startCity,
        destinationCity: destinationCity,
      ),
    );
  }

  void clearCity(bool isStart) {
    setState(() {
      if (isStart) {
        startCity = null;
      } else {
        destinationCity = null;
      }
    });

    widget.onSelectionChanged?.call(
      RouteCitySelection(
        startCity: startCity,
        destinationCity: destinationCity,
      ),
    );
  }

  Widget cityField({
    required String label,
    required String placeholder,
    required String? city,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      leading: Icon(icon, color: iconColor, size: 26),
      title: Text(label, style: const TextStyle(color: _muted, fontSize: 13)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text(
          city ?? placeholder,
          style: TextStyle(
            color: city == null ? _muted : _green,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      trailing: city == null
          ? const Icon(Icons.chevron_right, color: _green)
          : IconButton(
              icon: const Icon(Icons.close, color: _muted, size: 20),
              tooltip: '$label seçimini temizle',
              onPressed: onClear,
            ),
      onTap: onTap,
    );
  }

  @override
  @override
  Widget build(BuildContext context) {
    final validationError = validateCitySelection(startCity, destinationCity);
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: CustomPaint(painter: RouteLogoPainter()),
                      ),
                      const SizedBox(width: 12),

                      const Expanded(
                        child: Text(
                          'Create Route',
                          style: TextStyle(
                            color: _green,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 48),

                  const Text(
                    'Sıradaki keşfin neresi?',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: _green,
                      letterSpacing: -1,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Yolculuğunun başlangıç ve varış '
                    'noktalarını belirle.',
                    style: TextStyle(color: _muted, fontSize: 16, height: 1.5),
                  ),

                  const SizedBox(height: 32),

                  Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: Color(0xFFDDE3D9)),
                    ),
                    child: Column(
                      children: [
                        cityField(
                          label: 'Nereden',
                          placeholder: 'Başlangıç şehri seç',
                          city: startCity,
                          icon: Icons.radio_button_checked,
                          iconColor: _orange,
                          onTap: () => selectCity(true),
                          onClear: () => clearCity(true),
                        ),

                        const Divider(
                          height: 1,
                          indent: 58,
                          endIndent: 18,
                          color: Color(0xFFDDE3D9),
                        ),

                        cityField(
                          label: 'Nereye',
                          placeholder: 'Varış şehri seç',
                          city: destinationCity,
                          icon: Icons.location_on_outlined,
                          iconColor: _green,
                          onTap: () => selectCity(false),
                          onClear: () => clearCity(false),
                        ),
                      ],
                    ),
                  ),

                  if (validationError != null &&
                      (_showValidation ||
                          (startCity != null && startCity == destinationCity)))
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9E8E3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE7C4BC)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Color(0xFFA63E32),
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              validationError,
                              style: const TextStyle(
                                color: Color(0xFFA63E32),
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: _isLoading ? null : validateAndRequestRoute,
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _green,
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                     
child: _isLoading
    ? const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 10),
          Flexible(
            child: Text(
              'Rota hazırlanıyor...',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      )
    : const Text(
        'Rota Oluştur',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),

                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CityPicker extends StatefulWidget {
  final String title;
  final String? selectedCity;

  const _CityPicker({required this.title, required this.selectedCity});

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  final searchController = TextEditingController();
  List<String> filteredCities = turkeyCities;

  void filterCities(String value) {
    setState(() {
      filteredCities = searchCities(value);
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFBCC5B9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            const SizedBox(height: 22),

            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _green,
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: searchController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: filterCities,
              decoration: InputDecoration(
                hintText: 'Şehir ara...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    searchController.clear();
                    filterCities('');
                  },
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              '${filteredCities.length} şehir bulundu',
              style: const TextStyle(color: _muted, fontSize: 13),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: filteredCities.isEmpty
                  ? const Center(
                      child: Text(
                        'Aramana uygun şehir bulunamadı.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredCities.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final city = filteredCities[index];

                        return ListTile(
                          leading: const Icon(
                            Icons.location_on_outlined,
                            color: _green,
                          ),
                          title: Text(
                            city,
                            style: const TextStyle(color: _green, fontSize: 16),
                          ),
                          trailing: Icon(
                            city == widget.selectedCity
                                ? Icons.check_circle
                                : Icons.chevron_right,
                            color: _green,
                          ),
                          onTap: () {
                            Navigator.pop(context, city);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
