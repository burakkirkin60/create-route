import 'package:create_route/features/map/place_tap_deduper.dart';
import 'package:flutter_test/flutter_test.dart';

// testWidgets runs in fake time, so `pump(duration)` moves the deduper's
// timer forward without waiting.
void main() {
  group('PlaceTapDeduper', () {
    testWidgets('ignores the same place again within the window', (
      tester,
    ) async {
      final deduper = PlaceTapDeduper();
      addTearDown(deduper.dispose);

      expect(deduper.accept('p1'), isTrue);
      // The same physical tap reported by the letter layer.
      expect(deduper.accept('p1'), isFalse);
      await tester.pump(const Duration(milliseconds: 299));
      expect(deduper.accept('p1'), isFalse);
    });

    testWidgets('accepts the same place again after the window', (
      tester,
    ) async {
      final deduper = PlaceTapDeduper();
      addTearDown(deduper.dispose);

      expect(deduper.accept('p1'), isTrue);
      await tester.pump(PlaceTapDeduper.defaultWindow);
      expect(deduper.accept('p1'), isTrue);
    });

    testWidgets('always accepts a different place', (tester) async {
      final deduper = PlaceTapDeduper();
      addTearDown(deduper.dispose);

      expect(deduper.accept('p1'), isTrue);
      expect(deduper.accept('p2'), isTrue);
      expect(deduper.accept('p1'), isTrue);
    });
  });
}
