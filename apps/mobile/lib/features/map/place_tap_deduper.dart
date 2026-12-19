import 'dart:async';

/// Lets one physical tap on a place marker through only once.
///
/// A place is drawn as two annotations (a circle and its category letter,
/// SCRUM-119), and the native map can report one tap through both layers.
/// Handled twice, a tap on the selected marker would clear the selection
/// and select it again at once, and trigger two redraws in a row.
///
/// The same place id is ignored until [window] has passed since it was
/// accepted; a different id is always accepted. A [Timer] (not the wall
/// clock) ends the window, so widget tests can move time with `pump`.
class PlaceTapDeduper {
  PlaceTapDeduper({this.window = defaultWindow});

  static const defaultWindow = Duration(milliseconds: 300);

  final Duration window;

  String? _lastId;
  Timer? _timer;

  /// Whether a tap on [placeId] should be handled.
  bool accept(String placeId) {
    if (placeId == _lastId) return false;
    _lastId = placeId;
    _timer?.cancel();
    _timer = Timer(window, () => _lastId = null);
    return true;
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _lastId = null;
  }
}
