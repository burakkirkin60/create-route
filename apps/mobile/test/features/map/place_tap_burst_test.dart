import 'package:create_route/features/map/place_tap_burst.dart';
import 'package:flutter_test/flutter_test.dart';

const _circle = PlaceTapLayer.circle;
const _letter = PlaceTapLayer.letter;
const _selectedCircle = PlaceTapLayer.selectedCircle;
const _selectedLetter = PlaceTapLayer.selectedLetter;

void main() {
  group('choosePlaceTap', () {
    test('returns null for no reports', () {
      expect(choosePlaceTap(const [], null), isNull);
      expect(choosePlaceTap(const [], 'p1'), isNull);
    });

    test('prefers the selected place over neighbours', () {
      expect(
        choosePlaceTap(const [
          PlaceTapReport('p2', _letter),
          PlaceTapReport('p1', _circle),
          PlaceTapReport('p3', _letter),
        ], 'p1'),
        'p1',
      );
    });

    test('otherwise uses the top-most layer', () {
      expect(
        choosePlaceTap(const [
          PlaceTapReport('p1', _circle),
          PlaceTapReport('p2', _letter),
          PlaceTapReport('p3', _circle),
        ], null),
        'p2',
      );
      expect(
        choosePlaceTap(const [
          PlaceTapReport('p1', _letter),
          PlaceTapReport('p2', _selectedLetter),
          PlaceTapReport('p3', _selectedCircle),
        ], 'missing'),
        'p2',
      );
    });

    test('uses the first report on a tie', () {
      expect(
        choosePlaceTap(const [
          PlaceTapReport('p1', _circle),
          PlaceTapReport('p2', _circle),
        ], null),
        'p1',
      );
    });

    test('the layers are ordered bottom to top', () {
      expect(PlaceTapLayer.values, [
        _circle,
        _letter,
        _selectedCircle,
        _selectedLetter,
      ]);
    });
  });

  group('PlaceTapBurst', () {
    testWidgets('passes all reports within the window together', (
      tester,
    ) async {
      final bursts = <List<PlaceTapReport>>[];
      final burst = PlaceTapBurst(onBurst: bursts.add);
      addTearDown(burst.dispose);

      burst.add(const PlaceTapReport('p1', _circle));
      await tester.pump(const Duration(milliseconds: 40));
      burst.add(const PlaceTapReport('p2', _letter));
      expect(bursts, isEmpty);

      await tester.pump(const Duration(milliseconds: 40));
      expect(bursts, [
        const [PlaceTapReport('p1', _circle), PlaceTapReport('p2', _letter)],
      ]);
    });

    testWidgets('reports after the window start a new burst', (tester) async {
      final bursts = <List<PlaceTapReport>>[];
      final burst = PlaceTapBurst(onBurst: bursts.add);
      addTearDown(burst.dispose);

      burst.add(const PlaceTapReport('p1', _circle));
      await tester.pump(PlaceTapBurst.defaultWindow);
      burst.add(const PlaceTapReport('p2', _circle));
      await tester.pump(PlaceTapBurst.defaultWindow);

      expect(bursts, [
        const [PlaceTapReport('p1', _circle)],
        const [PlaceTapReport('p2', _circle)],
      ]);
    });

    testWidgets('dispose drops pending reports', (tester) async {
      final bursts = <List<PlaceTapReport>>[];
      final burst = PlaceTapBurst(onBurst: bursts.add);

      burst.add(const PlaceTapReport('p1', _circle));
      burst.dispose();
      await tester.pump(PlaceTapBurst.defaultWindow);

      expect(bursts, isEmpty);
    });

    group('suppress (SCRUM-121)', () {
      testWidgets('drops pending reports', (tester) async {
        final bursts = <List<PlaceTapReport>>[];
        final burst = PlaceTapBurst(onBurst: bursts.add);
        addTearDown(burst.dispose);

        burst.add(const PlaceTapReport('p1', _circle));
        burst.suppress();
        await tester.pump(PlaceTapBurst.defaultWindow);

        expect(bursts, isEmpty);
      });

      testWidgets('ignores reports for one window, then accepts again', (
        tester,
      ) async {
        final bursts = <List<PlaceTapReport>>[];
        final burst = PlaceTapBurst(onBurst: bursts.add);
        addTearDown(burst.dispose);

        burst.suppress();
        expect(burst.isSuppressed, isTrue);
        burst.add(const PlaceTapReport('p1', _letter));
        await tester.pump(PlaceTapBurst.defaultWindow);
        expect(bursts, isEmpty);
        expect(burst.isSuppressed, isFalse);

        burst.add(const PlaceTapReport('p2', _circle));
        await tester.pump(PlaceTapBurst.defaultWindow);
        expect(bursts, [
          const [PlaceTapReport('p2', _circle)],
        ]);
      });
    });
  });
}
