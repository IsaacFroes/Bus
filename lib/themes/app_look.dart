import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../map/map_style.dart';
import 'atlantis.dart';
import 'christmas.dart';
import 'classic.dart';
import 'cyberpunk.dart';
import 'halloween.dart';
import 'legend.dart';
import 'mine.dart';
import 'pixel.dart';
import 'seasons.dart';
import 'space.dart';
import 'western.dart';

/// A theme for the whole app: its colours and fonts, its map, and how buses,
/// stops and the compass are drawn on it. Settings picks one.
abstract class AppLook {
  const AppLook();

  /// Every look, the default first.
  static const all = <AppLook>[
    ClassicLook(),
    SeasonsLook(),
    WesternLook(),
    SpaceLook(),
    AtlantisLook(),
    MineLook(),
    PixelLook(),
    CyberpunkLook(),
    LegendLook(),
    ChristmasLook(),
    HalloweenLook(),
  ];

  static AppLook byId(String id) => all.firstWhere((l) => l.id == id, orElse: () => all.first);

  /// The look of the app around [context].
  static AppLook of(BuildContext context) => Theme.of(context).extension<LookTheme>()?.look ?? all.first;

  /// Stored in settings.
  String get id;

  /// Its name in Settings.
  String title(AppLocalizations t);

  /// What it looks like, in a line.
  String subtitle(AppLocalizations t);

  /// Null when it follows the phone's light or dark mode; otherwise the
  /// only brightness it has.
  Brightness? get brightness => null;

  /// Whether its map moves (snow falling, markers bobbing...) while the
  /// user allows animations.
  bool get animated => false;

  ThemeData theme(Brightness brightness);

  /// Font for line numbers on badges, when the text font's digits don't
  /// read well small (null: the text font, bold).
  String? get numberFont => null;

  MapStyle mapStyle(Brightness brightness);

  /// Size of a bus on the map; [heading] when its direction is known.
  Size busSize({required bool heading});

  /// A bus of line [lineRef], going [bearing] degrees clockwise from north
  /// (when known). Drawn upright on the map.
  Widget bus(BuildContext context, String lineRef, double? bearing);

  /// A stop, [size] across, in a line's [color] when given.
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size});

  /// The user's position, or the spot they picked ([manual]).
  Widget user(BuildContext context, {required bool manual});

  /// The face of the map's north button: north points up when [rotation]
  /// (radians) is 0.
  Widget compass(BuildContext context, {required double rotation, required bool locked});

  /// Drawn over the map's base, under its markers (null: nothing).
  Widget? mapOverlay(BuildContext context) => null;

  /// A surprise in Plaza Mayor, the city's heart (null: nothing): filling
  /// the square box it's given (some 50 m on the ground), upright on the
  /// screen, standing on a ground nine tenths of the way down it, which is
  /// the middle of the plaza.
  Widget? plazaMayor(BuildContext context) => null;

  /// [ThemeData] with this look attached, so widgets can find it.
  ThemeData withLook(ThemeData theme) => theme.copyWith(extensions: [...theme.extensions.values, LookTheme(this)]);
}

/// Carries the [AppLook] in the app's [ThemeData].
class LookTheme extends ThemeExtension<LookTheme> {
  const LookTheme(this.look);

  final AppLook look;

  @override
  LookTheme copyWith({AppLook? look}) => LookTheme(look ?? this.look);

  @override
  LookTheme lerp(LookTheme? other, double t) => t < 0.5 || other == null ? this : other;
}
