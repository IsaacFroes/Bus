import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/themes/ambient.dart';
import 'package:salamanca_bus/themes/app_look.dart';
import 'package:salamanca_bus/themes/drift.dart';
import 'package:salamanca_bus/themes/seasons.dart';
import 'package:salamanca_bus/widgets/bus_map.dart';

void _bit(Canvas canvas, double size, double seed) {}

void main() {
  test('the seasons turn at the equinoxes and solstices', () {
    expect(Season.on(DateTime(2026, 3, 19)), Season.winter);
    expect(Season.on(DateTime(2026, 3, 20)), Season.spring);
    expect(Season.on(DateTime(2026, 6, 20)), Season.spring);
    expect(Season.on(DateTime(2026, 6, 21)), Season.summer);
    expect(Season.on(DateTime(2026, 9, 21)), Season.summer);
    expect(Season.on(DateTime(2026, 9, 22)), Season.autumn);
    expect(Season.on(DateTime(2026, 12, 20)), Season.autumn);
    expect(Season.on(DateTime(2026, 12, 21)), Season.winter);
    expect(Season.on(DateTime(2027, 1, 1)), Season.winter);
  });

  test('Seasons says which season it is, and each season has its own map', () {
    final es = lookupAppLocalizations(const Locale('es'));
    expect(const SeasonsLook(Season.autumn).subtitle(es), contains('otoño'));
    final look = AppLook.byId('seasons') as SeasonsLook;
    expect(look.subtitle(es), contains(look.season.label(es)));
    final ids = {for (final s in Season.values) SeasonsLook(s).mapStyle(Brightness.light).id};
    expect(ids, hasLength(4));
  });

  testWidgets('the map clock runs only when asked to and the phone allows motion', (tester) async {
    late ValueListenable<double> time;
    Widget map({required bool running, bool lessMotion = false}) => MediaQuery(
          data: MediaQueryData(disableAnimations: lessMotion),
          child: AmbientClock(
            running: running,
            child: Builder(builder: (context) {
              time = Ambient.of(context);
              return const Drift(bit: _bit);
            }),
          ),
        );
    // A second of frames as fast as the screen could show them.
    Future<int> second() async {
      var frames = 0;
      for (var i = 0; i < 60; i++) {
        final before = time.value;
        await tester.pump(const Duration(microseconds: 16667));
        if (time.value != before) frames++;
      }
      return frames;
    }

    await tester.pumpWidget(map(running: false));
    expect(await second(), 0);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(map(running: true));
    // About thirty of them move things on, and time keeps up.
    expect(await second(), inInclusiveRange(25, 31));
    await second();
    expect(time.value, closeTo(2, 0.1));

    // Less motion: everything holds still where it is.
    await tester.pumpWidget(map(running: true, lessMotion: true));
    final held = time.value;
    expect(await second(), 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(time.value, held);

    // And goes on from there.
    await tester.pumpWidget(map(running: true));
    await second();
    expect(time.value, closeTo(held + 1, 0.1));
    await tester.pumpWidget(const SizedBox());
  });

  test('every theme but Classic moves', () {
    expect([for (final look in AppLook.all) if (!look.animated) look.id], ['classic']);
  });

  testWidgets('every theme hides a surprise in Plaza Mayor, and it plays through', (tester) async {
    for (final look in [...AppLook.all, for (final season in Season.values) SeasonsLook(season)]) {
      await tester.pumpWidget(MaterialApp(
        theme: look.theme(look.brightness ?? Brightness.light),
        home: AmbientClock(
          running: look.animated,
          child: FlutterMap(
            options: const MapOptions(initialCenter: plazaMayorCentre, initialZoom: 18),
            children: const [PlazaMayorLayer()],
          ),
        ),
      ));
      expect(
        find.descendant(of: find.byType(PlazaMayorLayer), matching: find.byType(CustomPaint)),
        findsWidgets,
        reason: look.id,
      );
      // Ten seconds, through each one's whole act.
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  test('the Plaza Mayor surprise is the size of the square, but never tiny nor huge, and only in town', () {
    expect(PlazaMayorLayer.shown(13), 0);
    expect(PlazaMayorLayer.shown(14.5), inExclusiveRange(0, 1));
    expect(PlazaMayorLayer.shown(15), 1);
    expect(PlazaMayorLayer.side(15), 36);
    // 52 m, at 0.45 m a pixel.
    expect(PlazaMayorLayer.side(18), closeTo(115, 1));
    expect(PlazaMayorLayer.side(20), 320);
  });
}
