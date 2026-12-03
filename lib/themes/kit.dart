import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
