import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/themes/app_look.dart';
import 'package:salamanca_bus/themes/drift.dart';
import 'package:salamanca_bus/themes/seasons.dart';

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

  testWidgets('drifting snow moves, unless the phone asks for less motion', (tester) async {
    await tester.pumpWidget(const MediaQuery(data: MediaQueryData(disableAnimations: true), child: Drift(bit: _bit)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(const MediaQuery(data: MediaQueryData(), child: Drift(bit: _bit)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);
    // Stops it.
    await tester.pumpWidget(const SizedBox());
  });
}
