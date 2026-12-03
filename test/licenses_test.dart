import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fonts, drawings and map data have their licences', () async {
    final entries = await bundledLicenses().toList();
    final packages = entries.expand((e) => e.packages).toList();
    expect(packages, containsAll(['Rye font', 'IM FELL English font', 'OpenStreetMap map data']));
    expect(packages.where((p) => p.startsWith('Noto Emoji')), hasLength(1));
    for (final entry in entries) {
      final text = entry.paragraphs.map((p) => p.text).join(' ');
      expect(
        text,
        anyOf(contains('SIL OPEN FONT LICENSE'), contains('Apache License'), contains('Open Database Licence')),
        reason: '${entry.packages}',
      );
    }
  });
}
