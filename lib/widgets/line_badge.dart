import 'package:flutter/material.dart';

import '../themes/app_look.dart';

/// Distinct colour per line, so lines are easy to tell apart on a map.
class LineColors {
  static const _palette = <String, Color>{
    '1': Color(0xFFE53935),
    '2': Color(0xFFD81B60),
    '3': Color(0xFF8E24AA),
    '4': Color(0xFF5E35B1),
    '5': Color(0xFF3949AB),
    '6': Color(0xFF1E88E5),
    '7': Color(0xFF0288D1),
    '8': Color(0xFF00838F),
    '9': Color(0xFF00897B),
    '10': Color(0xFF43A047),
    '11': Color(0xFF7CB342),
    '12': Color(0xFFAFB42B),
    '13': Color(0xFFFFB300),
    '14': Color(0xFFFB8C00),
    '15': Color(0xFFF4511E),
    '26': Color(0xFF6D4C41),
    '28': Color(0xFF546E7A),
    '91': Color(0xFF263238),
    '92': Color(0xFF37474F),
  };

  /// The lines with a colour of their own.
  static Iterable<String> get lines => _palette.keys;

  static Color of(String lineRef) => _palette[lineRef] ?? const Color(0xFF757575);

  static Color onColor(String lineRef) => textOn(of(lineRef));

  static Color textOn(Color background) =>
      background.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
}

class LineBadge extends StatelessWidget {
  const LineBadge(this.lineRef, {super.key, this.size = 32, this.color});

  final String lineRef;
  final double size;

  /// Overrides the city palette, e.g. for metropolitan lines.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final background = color ?? LineColors.of(lineRef);
    final font = AppLook.of(context).numberFont;
    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size * 0.75),
      padding: EdgeInsets.symmetric(horizontal: size * 0.18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      // Size factors keep the badge tight instead of filling a Wrap's width.
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          lineRef,
          softWrap: false,
          style: TextStyle(
            color: LineColors.textOn(background),
            fontFamily: font,
            fontWeight: font == null ? FontWeight.w800 : FontWeight.normal,
            fontSize: size * 0.44,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

/// Lines at a stop with where each is heading: [10] Vistahermosa.
class LineDestinationList extends StatelessWidget {
  const LineDestinationList(this.entries, {super.key, this.size = 20});

  final List<(String, String?)> entries;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      children: [
        for (final (line, dest) in entries)
          Row(mainAxisSize: MainAxisSize.min, children: [
            LineBadge(line, size: size),
            if (dest != null) ...[
              const SizedBox(width: 4),
              Text(dest, style: style),
            ],
          ]),
      ],
    );
  }
}

/// A wrapped row of small line badges.
class LineBadgeRow extends StatelessWidget {
  const LineBadgeRow(this.lineRefs, {super.key, this.size = 22});

  final List<String> lineRefs;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [for (final l in lineRefs) LineBadge(l, size: size)],
    );
  }
}
