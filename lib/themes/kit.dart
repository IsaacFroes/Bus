import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'glyph.dart';

/// Text styles for a look: [body] for text, [title] for display, headline
/// and large titles (app bars), each scaled; [bodyHeight] sets the text's
/// line height, for fonts with tall built-in spacing. The styles inherit,
/// as Material's own do, so switching looks can blend them.
TextTheme lookTextTheme({
  required Brightness brightness,
  required String body,
  required String title,
  required Color color,
  double bodyScale = 1,
  double titleScale = 1,
  FontWeight titleWeight = FontWeight.normal,
  double titleSpacing = 0,
  double? bodyHeight,
}) {
  final type = Typography.material2021(platform: defaultTargetPlatform);
  // The sizes (englishLike) are needed here to scale them.
  final base = type.englishLike
      .merge(brightness == Brightness.dark ? type.white : type.black)
      .apply(fontFamily: body, bodyColor: color, displayColor: color);
  TextStyle? text(TextStyle? s) =>
      s?.copyWith(inherit: true, fontSize: (s.fontSize ?? 14) * bodyScale, height: bodyHeight ?? s.height);
  TextStyle? head(TextStyle? s) => s?.copyWith(
        inherit: true,
        fontFamily: title,
        fontSize: (s.fontSize ?? 22) * titleScale,
        fontWeight: titleWeight,
        letterSpacing: titleSpacing,
      );
  return TextTheme(
    displayLarge: head(base.displayLarge),
    displayMedium: head(base.displayMedium),
    displaySmall: head(base.displaySmall),
    headlineLarge: head(base.headlineLarge),
    headlineMedium: head(base.headlineMedium),
    headlineSmall: head(base.headlineSmall),
    titleLarge: head(base.titleLarge),
    titleMedium: text(base.titleMedium),
    titleSmall: text(base.titleSmall),
    bodyLarge: text(base.bodyLarge),
    bodyMedium: text(base.bodyMedium),
    bodySmall: text(base.bodySmall),
    labelLarge: text(base.labelLarge),
    labelMedium: text(base.labelMedium),
    labelSmall: text(base.labelSmall),
  );
}

/// A look's [ThemeData]: its colours and text, with [shape] for cards,
/// chips, buttons, dialogs, sheets and the navigation bar's indicator
/// (null keeps Material's).
ThemeData lookThemeData({
  required ColorScheme scheme,
  required TextTheme text,
  required String font,
  OutlinedBorder? shape,
}) {
  final button = shape == null ? null : ButtonStyle(shape: WidgetStatePropertyAll(shape));
  return ThemeData(
    colorScheme: scheme,
    fontFamily: font,
    textTheme: text,
    scaffoldBackgroundColor: scheme.surface,
    dividerColor: scheme.outlineVariant,
    cardTheme: shape == null ? null : CardThemeData(shape: shape),
    chipTheme: shape == null ? null : ChipThemeData(shape: shape),
    filledButtonTheme: FilledButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button),
    dialogTheme: shape == null ? null : DialogThemeData(shape: shape),
    snackBarTheme: shape == null ? null : SnackBarThemeData(shape: shape, behavior: SnackBarBehavior.floating),
    navigationBarTheme: shape == null ? null : NavigationBarThemeData(indicatorShape: shape),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
  );
}

/// Pixel art: rows of characters, each standing for a colour of a palette;
/// characters missing from the palette are see-through.
class Sprite {
  const Sprite(this.rows);

  final List<String> rows;

  int get width => rows.first.length;
  int get height => rows.length;

  /// Paints it with cells [cell] pixels wide from [offset] (its top-left);
  /// [mirror] flips it left to right.
  void paint(Canvas canvas, Offset offset, double cell, Map<String, Color> palette, {bool mirror = false}) {
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < height; y++) {
      final row = rows[y];
      // Runs of one colour as one rectangle.
      var x = 0;
      while (x < row.length) {
        final ch = row[x];
        var end = x + 1;
        while (end < row.length && row[end] == ch) {
          end++;
        }
        final color = palette[ch];
        if (color != null) {
          final left = mirror ? width - end : x;
          canvas.drawRect(
            Rect.fromLTWH(offset.dx + left * cell, offset.dy + y * cell, (end - x) * cell, cell),
            paint..color = color,
          );
        }
        x = end;
      }
    }
  }

  /// One image pixel per cell, for patterns.
  Future<ui.Image> toImage(Map<String, Color> palette) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), Offset.zero, 1, palette);
    return recorder.endRecording().toImage(width, height);
  }
}

/// Paints [text] centred on [centre], shrunk to fit [maxWidth], with an
/// [outline] around the letters when given.
void paintCentredText(
  Canvas canvas,
  String text,
  Offset centre,
  TextStyle style, {
  double? maxWidth,
  Color? outline,
  double outlineWidth = 2,
  double outlineBlur = 0,
}) {
  TextPainter layout(TextStyle s) =>
      TextPainter(text: TextSpan(text: text, style: s.copyWith(height: 1)), textDirection: TextDirection.ltr)..layout();
  final fill = layout(style);
  final scale = maxWidth == null ? 1.0 : math.min(1.0, maxWidth / fill.width);
  canvas
    ..save()
    ..translate(centre.dx, centre.dy)
    ..scale(scale);
  final at = Offset(-fill.width / 2, -fill.height / 2);
  if (outline != null) {
    layout(style.copyWith(
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineWidth * 2
        ..strokeJoin = StrokeJoin.round
        ..color = outline
        ..maskFilter = outlineBlur > 0 ? MaskFilter.blur(BlurStyle.normal, outlineBlur) : null,
    )).paint(canvas, at);
  }
  fill.paint(canvas, at);
  canvas.restore();
}

/// [color] made lighter (positive [amount]) or darker (negative), in HSL.
Color shade(Color color, double amount) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

/// A paint that glows: [color], blurred by [blur].
Paint glow(Color color, double blur) => Paint()
  ..color = color
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

/// A glow round [shape]'s edge in [color], [spread] wide each way: strokes
/// fading outwards (fill the shape after). Like a blurred copy ([glow]) but
/// far cheaper, for markers drawn by the dozen.
void paintHalo(Canvas canvas, Path shape, Color color, {double spread = 4}) {
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  for (final (k, a) in const [(1.0, 0.1), (0.78, 0.16), (0.56, 0.24), (0.34, 0.36), (0.14, 0.5)]) {
    canvas.drawPath(
      shape,
      stroke
        ..strokeWidth = 2 * spread * k
        ..color = color.withValues(alpha: color.a * a),
    );
  }
}

/// A soft glow round [centre], [color] fading out by [radius]: like a
/// blurred circle ([glow]) but much cheaper, for things drawn by the dozen
/// or every frame. [solid] is how far out (a fraction of [radius]) it keeps
/// its full colour, for a glow round a disc.
void paintGlow(Canvas canvas, Offset centre, double radius, Color color, {double solid = 0}) => canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..shader = solid > 0
            ? ui.Gradient.radial(centre, radius, [color, color, color.withValues(alpha: 0)], [0, solid, 1])
            : ui.Gradient.radial(centre, radius, [color, color.withValues(alpha: color.a * 0.6), color.withValues(alpha: 0)], [0, 0.35, 1]),
    );

/// A darkening at the map's edges, in [color].
Widget vignette(Color color, {double from = 0.6, double radius = 0.95}) => IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: radius,
            colors: [color.withValues(alpha: 0), color.withValues(alpha: 0), color],
            stops: [0, from, 1],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );

/// The heading of something going [bearing] degrees from north, as drawn
/// on a map turned [mapRotation] radians: radians clockwise from screen up.
double screenHeading(double bearing, double mapRotation) => bearing * math.pi / 180 + mapRotation;

/// Whether something going [bearing] degrees from north (east when unknown)
/// heads right on a map turned [mapRotation] radians: side views face that
/// way.
bool facesRight(double? bearing, double mapRotation) => math.sin(screenHeading(bearing ?? 90, mapRotation)) >= 0;

/// A line drawing ([Glyph]) filled with [fill] and drawn in [ink], centred
/// and [scale] of the space high (or wide), on a soft [halo] when given.
class GlyphPainter extends CustomPainter {
  const GlyphPainter(this.glyph, {required this.fill, required this.ink, this.halo, this.haloBlur = 4, this.scale = 0.9});

  final Glyph glyph;
  final Color fill, ink;
  final Color? halo;
  final double haloBlur, scale;

  @override
  void paint(Canvas canvas, Size size) {
    final (at, s) = frame(glyph, size, scale: scale);
    if (halo != null) canvas.drawCircle(size.center(Offset.zero), size.shortestSide * 0.4, glow(halo!, haloBlur));
    glyph.paint(canvas, at, glyph.height * s, fill: fill, line: ink);
  }

  /// Where it puts [glyph] in [size]: the drawing's top-left, and how many
  /// pixels to its unit (to find a spot on it).
  static (Offset, double) frame(Glyph glyph, Size size, {double scale = 0.9}) {
    final s = math.min(size.height * scale / glyph.height, size.width * scale / glyph.width);
    return (Offset((size.width - glyph.width * s) / 2, (size.height - glyph.height * s) / 2), s);
  }

  @override
  bool shouldRepaint(GlyphPainter old) =>
      old.glyph != glyph || old.fill != fill || old.ink != ink || old.halo != halo || old.scale != scale;
}

/// A compass needle: [north] and [south] halves, each split light and dark,
/// on a [face] when given.
class NeedlePainter extends CustomPainter {
  const NeedlePainter({required this.north, required this.south, this.face, this.rim, this.pin});

  final Color north, south;
  final Color? face, rim, pin;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    if (face != null) canvas.drawCircle(c, r, Paint()..color = face!);
    if (rim != null) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = rim!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    final w = r * 0.3, tip = r * 0.82;
    for (final (dir, color) in [(-1.0, north), (1.0, south)]) {
      final end = c + Offset(0, dir * tip);
      canvas
        ..drawPath(Path()..addPolygon([c - Offset(w, 0), end, c], true), Paint()..color = color)
        ..drawPath(Path()..addPolygon([c + Offset(w, 0), end, c], true), Paint()..color = shade(color, -0.12));
    }
    canvas.drawCircle(c, r * 0.12, Paint()..color = pin ?? shade(south, -0.3));
  }

  @override
  bool shouldRepaint(NeedlePainter old) =>
      old.north != north || old.south != south || old.face != face || old.rim != rim || old.pin != pin;
}
