import 'dart:ui';

/// A line drawing (see glyphs.dart): [ink] is its lines, [shape] its outline
/// filled, for painting behind the lines. Both fit a [width] x [height] box,
/// y down.
class Glyph {
  const Glyph(this.width, this.height, this._ink, this._shape);

  final double width, height;
  final List<num> _ink, _shape;

  Path get ink => _decode(_ink);
  Path get shape => _decode(_shape);

  /// Paints the drawing [size] high with its top-left at [offset]: [fill]
  /// inside, [line] for the lines; [mirror] flips it left to right.
  void paint(Canvas canvas, Offset offset, double size, {Color? fill, required Color line, bool mirror = false}) {
    final s = size / height;
    canvas.save();
    canvas.translate(offset.dx + (mirror ? width * s : 0), offset.dy);
    canvas.scale(mirror ? -s : s, s);
    if (fill != null) canvas.drawPath(_shapes[this] ??= shape, Paint()..color = fill);
    canvas.drawPath(_inks[this] ??= ink, Paint()..color = line);
    canvas.restore();
  }

  static final _shapes = Expando<Path>();
  static final _inks = Expando<Path>();

  static Path _decode(List<num> d) {
    final path = Path();
    var i = 0;
    double n() => d[i++].toDouble();
    while (i < d.length) {
      switch (d[i++].toInt()) {
        case 0:
          path.moveTo(n(), n());
        case 1:
          path.lineTo(n(), n());
        case 2:
          path.quadraticBezierTo(n(), n(), n(), n());
        case 3:
          path.cubicTo(n(), n(), n(), n(), n(), n());
        case 4:
          path.close();
        default:
          throw FormatException('Unknown drawing step', d);
      }
    }
    return path;
  }
}
