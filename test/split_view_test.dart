import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/widgets/split_view.dart';

void main() {
  testWidgets('the divider follows the finger even with several moves per frame', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const mapKey = Key('map');
    await tester.pumpWidget(const MaterialApp(
      home: MapListSplit(
        id: 'test',
        mapFraction: 0.25,
        map: SizedBox.expand(key: mapKey),
        list: SizedBox.expand(),
      ),
    ));
    expect(tester.getSize(find.byKey(mapKey)).height, 200);

    // Grab the handle just below the map and move it in small steps
    // without pumping in between, as fast pointer events do.
    final gesture = await tester.startGesture(const Offset(200, 208));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 15));
    }
    await gesture.up();
    await tester.pump();

    expect(tester.getSize(find.byKey(mapKey)).height, closeTo(350, 1));
    // Let the double-tap (reset) detector's timer expire.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the list stays clear of the home indicator', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);

    const listKey = Key('list');
    await tester.pumpWidget(const MaterialApp(
      home: MapListSplit(id: 'safe', map: SizedBox.expand(), list: SizedBox.expand(key: listKey)),
    ));
    expect(tester.getBottomLeft(find.byKey(listKey)).dy, 800 - 34);
  });
}
