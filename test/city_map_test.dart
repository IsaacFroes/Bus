import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/map/city_map.dart';
import 'package:salamanca_bus/map/city_tiles.dart';
import 'package:salamanca_bus/map/map_style.dart';
import 'package:salamanca_bus/themes/app_look.dart';
import 'package:salamanca_bus/themes/seasons.dart';

/// The tile at zoom [z] holding [lat], [lon].
(int, int) tileAt(double lat, double lon, int z) {
  final n = math.pow(2, z);
  final x = ((lon + 180) / 360 * n).floor();
  final s = math.sin(lat * math.pi / 180);
  final y = ((0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * n).floor();
  return (x, y);
}

void main() {
  final map = CityMap.decode(File(CityMap.asset).readAsBytesSync());

  test('the map file holds the city, with its streets named', () {
    expect(map.zoomBits, 28);
    expect(map.featureCount, greaterThan(50000));
    final kinds = {for (var i = 0; i < map.featureCount; i++) MapKind.of(map.kinds[i])};
    expect(kinds, containsAll([MapKind.building, MapKind.water, MapKind.street, MapKind.secondary, MapKind.park]));
    final names = {for (final l in map.labels[17]!) l.text};
    expect(names, containsAll(['Calle Gran Vía', 'Paseo de Canalejas']));
  });

  test('around Plaza Mayor there are buildings and streets', () {
    final (x, y) = tileAt(40.96500, -5.66400, 17);
    final units = 1 << (map.zoomBits - 17);
    final ids = map.query(x * units - map.originX, y * units - map.originY, (x + 1) * units - map.originX, (y + 1) * units - map.originY);
    final kinds = ids.map((i) => MapKind.of(map.kinds[i])).toSet();
    expect(kinds, containsAll([MapKind.building, MapKind.pedestrianArea]));
    // Outside the area: nothing.
    expect(map.query(-900000, -900000, -800000, -800000), isEmpty);
  });

  test('sizes grow with the zoom', () {
    const c = ZoomCurve([(14, 2), (16, 8)]);
    expect(c.at(13), 0);
    expect(c.at(14), 2);
    expect(c.at(15), closeTo(4, 1e-9));
    expect(c.at(17), 16);
    expect(c.capped(10).at(17), 10);
    expect(c.plus(1).at(14), 3);
  });

  test('tiles draw at every zoom, in both brightnesses', () {
    for (final brightness in Brightness.values) {
      final painter = CityTilePainter(map, MapStyle.classic(brightness));
      for (var z = 11; z <= 20; z++) {
        final (x, y) = tileAt(40.96500, -5.66400, z);
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), z, x, y);
        recorder.endRecording().dispose();
      }
    }
  });

  test('every theme draws its map, with its patterns and paper ready', () async {
    // Every season of Seasons, not only today's.
    for (final look in [...AppLook.all, for (final season in Season.values) SeasonsLook(season)]) {
      for (final brightness in [?look.brightness] + (look.brightness == null ? Brightness.values : [])) {
        final style = look.mapStyle(brightness);
        await style.decor?.prepare();
        for (final layer in style.layers) {
          if (layer case AreaLayer(:final pattern?)) {
            expect(style.decor!.pattern(pattern), isNotNull, reason: '${style.id} pattern $pattern');
          }
        }
        final painter = CityTilePainter(map, style);
        for (var z = 11; z <= 20; z++) {
          final (x, y) = tileAt(40.96500, -5.66400, z);
          // As the app does: pixel-art styles take two steps.
          final image = await painter.render(z, x, y, 2);
          expect(image!.width, 512);
          image.dispose();
        }
      }
    }
  });
}
