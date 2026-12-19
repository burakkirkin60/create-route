import 'dart:async';

/// The place layers of `MapScreen`, from bottom to top (SCRUM-120). A
/// higher [index] means the layer is drawn above the lower ones.
enum PlaceTapLayer { circle, letter, selectedCircle, selectedLetter }

/// One report of a tap on a place annotation by one of the place layers.
class PlaceTapReport {
  const PlaceTapReport(this.placeId, this.layer);

  final String placeId;
  final PlaceTapLayer layer;

  @override
  bool operator ==(Object other) =>
      other is PlaceTapReport &&
      other.placeId == placeId &&
      other.layer == layer;

  @override
  int get hashCode => Object.hash(placeId, layer);

  @override
  String toString() => 'PlaceTapReport($placeId, ${layer.name})';
}

/// Picks the one place a physical tap meant from all [reports] of it.
///
/// The native map reports a tap once for every annotation under the
/// finger, in every place layer, so in a crowded area one tap can name the
/// selected place and its neighbours. Priority:
/// 1. the selected place, [selectedId], if reported: its layers are on top,
///    and the tap then clears the selection;
/// 2. otherwise the place from the top-most layer reported;
/// 3. on a tie, the place reported first.
///
/// Returns null when there are no reports.
String? choosePlaceTap(List<PlaceTapReport> reports, String? selectedId) {
  if (reports.isEmpty) return null;
  if (selectedId != null &&
      reports.any((report) => report.placeId == selectedId)) {
    return selectedId;
  }
  var best = reports.first;
  for (final report in reports) {
    // Strictly higher, so the first report wins a tie.
    if (report.layer.index > best.layer.index) best = report;
  }
  return best.placeId;
}

/// Collects the tap reports that arrive within [window] of the first one
/// and passes them to [onBurst] together, as one physical tap.
///
/// [onBurst] runs from a [Timer], so it never runs inside a native tap
/// callback, and widget tests can control it with `pump(duration)`.
class PlaceTapBurst {
  PlaceTapBurst({required this.onBurst, this.window = defaultWindow});

  static const defaultWindow = Duration(milliseconds: 80);

  final Duration window;
  final void Function(List<PlaceTapReport> reports) onBurst;

  final List<PlaceTapReport> _reports = [];
  Timer? _timer;

  /// Running while place reports are ignored, see [suppress].
  Timer? _suppressTimer;

  /// Whether place reports are being ignored right now.
  bool get isSuppressed => _suppressTimer?.isActive ?? false;

  void add(PlaceTapReport report) {
    if (isSuppressed) return;
    _reports.add(report);
    _timer ??= Timer(window, _flush);
  }

  void _flush() {
    _timer = null;
    final reports = List<PlaceTapReport>.unmodifiable(_reports);
    _reports.clear();
    if (reports.isNotEmpty) onBurst(reports);
  }

  /// Gives the current physical tap to something drawn above the places
  /// (an A/B or waypoint marker, SCRUM-121): drops the pending reports
  /// without calling [onBurst] and ignores new ones for [window], since the
  /// native map may report the places under the finger before or after it.
  void suppress() {
    _timer?.cancel();
    _timer = null;
    _reports.clear();
    _suppressTimer?.cancel();
    _suppressTimer = Timer(window, () => _suppressTimer = null);
  }

  /// Drops any pending reports without calling [onBurst].
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _suppressTimer?.cancel();
    _suppressTimer = null;
    _reports.clear();
  }
}
