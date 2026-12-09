# Buses de Salamanca

**When's my bus coming?** Live arrival times for Salamanca's city buses, and a map showing every
bus moving through the city right now. Free, with no ads and no account, in English, Spanish
and Portuguese.

<p align="center">
  <img src="docs/screenshots/favorites.jpg" width="240" alt="Favorites: a saved stop with its next buses, minutes away and how far each bus is">
  <img src="docs/screenshots/stop.jpg" width="240" alt="A stop's page: a map of the stop and the buses on their way, with how far away and how late each one is">
  <img src="docs/screenshots/map.jpg" width="240" alt="The live map: every bus in service, labelled with its line">
</p>

<p align="center">
  <a href="https://github.com/IsaacFroes/Bus/releases/latest"><b>Download for Android</b></a>
  (Android 7.0 or later) · <a href="#install-it">How to install it</a>
</p>

> This is an independent app, not made by Salamanca de Transportes, but it shows the same live
> data as their website.

## What it does

- **Your stops at a glance.** Tap the star on the stops you use, and **Favorites** shows the next
  buses at each: how many minutes away, how far the bus is, and whether it's running late. Drag
  them into the order you like.
- **Every bus on a map.** **Map** shows all the buses running right now, moving along their
  routes. Pick lines to see only those.
- **Stops near you.** **Nearby** lists the closest stops, with their lines and the buses coming.
  Without location, tap anywhere on the map to see the stops around that spot.
- **Each stop's next buses.** A stop's page lists every bus on its way. Grey ones come from the
  official timetable, for buses the live data doesn't show yet. On weekdays they show when the
  bus usually comes, which at some stops is several minutes off the timetable. Pick a line to see
  its route and all its buses.
- **Lines.** Every city line, with its route on a map, its stops in order and its buses. The
  metropolitan lines (Avanza to Santa Marta, 20 and 29, and Villamayor, 23/34, 26 and N34) have
  their published timetables, as there's no live data for them.
- **Search** stops by street name or stop number.

<p align="center">
  <img src="docs/screenshots/nearby.jpg" width="240" alt="Nearby: the stops around a spot picked on the map, with their lines and live buses on the map">
  <img src="docs/screenshots/line.jpg" width="240" alt="A line's page: line 4's route on the map with its two buses, and its stops in order">
</p>

### Follow your bus from the notifications (Android)

Waiting for a bus? Hold it on a stop's page, and the app keeps it in your notifications: minutes
to go, how far away it is and a bar showing it getting closer. It updates every 15 seconds, even
with the app closed, and says when the bus has arrived. On Android 16 it's a Live Update, also in
the status bar and on the lock screen.

<p align="center">
  <img src="docs/screenshots/follow-notification.jpg" width="420" alt="A notification following line 4: in 10 minutes, 2.3 km away, due at 23:15 at C/ Gran Vía 38, with a progress bar">
</p>

### Themes

Settings > Theme changes the look of the whole app: its colours, its map and its buses. Classic
is the default. All the others move a little: snow falls, wheels turn, lanterns flicker. And each
one hides a surprise in Plaza Mayor: zoom in to find it.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/theme-seasons.jpg" width="150" alt="Seasons theme"><br>Seasons</td>
    <td align="center"><img src="docs/screenshots/theme-western.jpg" width="150" alt="Western theme"><br>Western</td>
    <td align="center"><img src="docs/screenshots/theme-space.jpg" width="150" alt="Space theme"><br>Space</td>
    <td align="center"><img src="docs/screenshots/theme-atlantis.jpg" width="150" alt="Atlantis theme"><br>Atlantis</td>
    <td align="center"><img src="docs/screenshots/theme-mine.jpg" width="150" alt="Mine carts theme"><br>Mine carts</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/theme-pixel.jpg" width="150" alt="Pixel theme"><br>Pixel</td>
    <td align="center"><img src="docs/screenshots/theme-cyberpunk.jpg" width="150" alt="Cyberpunk theme"><br>Cyberpunk</td>
    <td align="center"><img src="docs/screenshots/theme-legend.jpg" width="150" alt="Legend theme"><br>Legend</td>
    <td align="center"><img src="docs/screenshots/theme-christmas.jpg" width="150" alt="Christmas theme"><br>Christmas</td>
    <td align="center"><img src="docs/screenshots/theme-halloween.jpg" width="150" alt="Halloween theme"><br>Halloween</td>
  </tr>
</table>

Seasons changes with the time of year. Western has horse-drawn wagons on an old map, Space has
rockets on a star chart and Atlantis has submarines in a sunken city. Mine carts and Pixel are
pixel-art game worlds. Cyberpunk is neon at night, and Legend has fairies over an adventure
game's overworld. Christmas has reindeer sleighs in a snowy town, and Halloween pumpkin coaches
under the moon. If you'd rather the maps stayed still, turn off Settings > Animations; that also
saves battery.

### And also

- **A home screen widget** (Android). Long-press the home screen, tap Widgets and add
  "Favorite stops". It shows the next buses at your favorite stops, or only the ones you pick
  for it, so you can have one for home and one for work. Tap a stop to open it in the app. On
  Android 12 and later, long-press it and tap the pencil to change its stops. It refreshes every
  minute while the screen is on, or every 30 seconds if you allow "Alarms & reminders" (its stop
  list has a button for it).
- **The map works offline.** The city's map is built into the app, so only the live times need
  a connection.
- **Updates itself** (Android). When there's a new version, a strip above the tabs offers it.
  Tap Update and it installs; your favorites and settings are kept.
- **Share your favorites.** Settings exports them as text, to send to someone or move to a new
  phone, and imports them back.
- **Choose what you see.** Settings switches the language and can hide the timetable times.
  Maps stay north-up; the compass button lets you turn them.
- **Tabs keep your place.** A stop or line opens inside its tab, with the tabs still along the
  bottom, and is still there when you come back. Tap the tab again to go back to its start.
- Lists refresh on their own; pull one down to refresh it now.

## Install it

**Android**
1. On your phone, open the [latest release](https://github.com/IsaacFroes/Bus/releases/latest)
   and tap the `.apk` file under **Assets** to download it.
2. Open the downloaded file. The first time, Android asks you to let your browser (or file
   manager) install apps: allow it, go back, and tap **Install**.
3. As the app isn't from the Play Store, Google Play Protect may ask to scan it first. You can
   let it scan, or install without scanning.

New versions then arrive inside the app (see "Updates itself" above), so there's no need to come
back here.

**iPhone and iPad.** There's no App Store version. You can install it yourself from a Windows PC
with a free Apple ID, but it has to be reinstalled every 7 days; see
[iPhone and iPad](#iphone-and-ipad) below.

**Windows.** Build it from the source; see [Development](#development).

## Questions

**Where do the times come from?** From the same live data Salamanca de Transportes uses on
[its website](https://salamancadetransportes.com). The operator doesn't offer it officially, so
if they change their site the app may stop showing live times until it's updated. The timetable
times come from the official timetable the Ministry of Transport publishes.

**Why are some times grey?** The live data only covers buses due within about 30 minutes, and
not always the ones about to set off. Grey times fill those gaps from the official timetable.

**What about my privacy?** Your location stays on your phone; the app only uses it to find the
stops near you. There's no account, no ads and no tracking. The app only connects to
salamancadetransportes.com, for lines, stops and times, and to GitHub, to check for new
versions (you can turn that off in Settings > Updates).

**Found a problem, or have an idea?** [Open an issue](https://github.com/IsaacFroes/Bus/issues).

---

**For developers.** The rest of this page is about how the app works: where its data comes from,
how the map, themes and moving buses are drawn, and how to build and release it. It's a Flutter
app for Android and Windows; iPhone builds come from GitHub Actions.

## Data source

No official public API exists. The app uses the JSON endpoints behind
[salamancadetransportes.com](https://salamancadetransportes.com), the same ones
the operator's site uses for its live map. They are undocumented and could change.

| Endpoint | Returns |
| --- | --- |
| `/api/siri/lines` | lines |
| `/api/siri/stops[?line=N]` | stops with coordinates and serving lines |
| `/api/siri/arrivals?stop=N[&line=N]` | live ETAs, bus distance (bare metres since late 2026), delay, timetabled time; only buses due within about 30 minutes |
| `/api/siri/positions[?line=N]` | live bus positions, bearing (45° steps), speed (m/s) |
| `/routes/line-N.json` | route shape and ordered stops |

The app ships with a copy of the line and stop catalog ([assets/catalog.json](assets/catalog.json),
rebuilt with [tool/build_catalog.py](tool/build_catalog.py)). It downloads a fresh one at startup
and keeps the last good download, so it opens without a connection.

During outages the server sometimes answers with empty lists, with no lines, stops, arrivals or
positions. The app treats that as a failure, not as a city with no buses: it keeps its catalog and
shows a notice that live data is missing. It checks again on every refresh until the data
returns.

The base map is built into the app from OpenStreetMap data (see "Offline map").

### Scheduled times (official timetable)

The live feed only lists buses due within about 30 minutes, and leaves out buses it doesn't
track yet, often ones about to start their trip. The stops' own screens still show those. To
fill the gaps, the app bundles the official timetable:
[assets/schedule.json](assets/schedule.json), read by [lib/schedule.dart](lib/schedule.dart).

How it shows on a stop page and in Favorites:
- **Window:** timetabled buses for the next 90 minutes appear in grey as "Scheduled", next to the
  live ones.
- **No doubles:** a live bus reports its trip's timetabled time, so the matching scheduled entry
  is dropped. In a check on 1 Dec 2026, 45 of 46 live buses matched to the minute and one was 2
  minutes off. The app allows ±2 minutes.
- **Lateness:** a scheduled bus inherits the delay of late live buses ahead of it in the same
  direction.
- **Outages:** the timetable still shows when the live server sends nothing.
- **Passed buses:** buses often run early (line 10 at stop 39 passes 2 to 9 minutes before its
  timetabled time), so a timetabled bus may already have gone. The app hides it when:
  - it was live at the stop until it reached it. The feed lists a bus until it gets there, and
    a moment after at a negative distance. A bus that drops out further away may just have been
    lost by the feed, so its timetable entry stays.
  - it's already past the stop. For timetabled buses due within 10 minutes that aren't live,
    the app asks for that line's buses at a stop up to 10 minutes further along the route
    (`BusSchedule.ahead`). There, each bus reports its road distance to that stop and its
    timetabled time, which identifies its trip (`BusSchedule.earlierCall`). If a bus is closer
    to that stop than the sum of straight lines between the stops in between, it's past yours.
    That's one request per line, kept for 30 seconds and shared between stops, and none once
    the bus is found. Checked live on 2 Dec 2026 at 14:00 on 7 busy stops: every bus found this
    way was 200 to 950 m past the stop.
  - a later trip in the same direction is live, and it's within 10 minutes of its timetabled
    time (it would be ahead of that bus). This is a fallback for buses the feed never tracks.

  A bus known to have gone by (either of the first two ways) stays in the stop's list for 5
  minutes as "Gone by · 2 min ago". Favorites show "one went by 2 min ago" under the next bus.
  The stop ahead also tells this after reopening the app, so it covers trips timetabled up to 5
  minutes ago as well. The time is estimated from how far along the bus is.
- **Settings:** the "Show timetable times" switch turns all of this off.

**Real times vs the timetable.** At some stops the timetable is off from reality. For example,
line 10 at stop 39 is timetabled at :08/:28/:48, but on weekday mornings it passes some 7 minutes
earlier: it leaves its first stop on time and gains time all the way, as the timetable allows too
long between stops. Line 8 to Aldehuela runs about 7 minutes early along its whole route.

So on weekdays with the full weekday service, scheduled buses show when they usually come, as
"Scheduled · usually 7 min early". Trips are still told apart by their timetabled time, which is
what live buses report. A live bus ahead running late still makes the ones behind it late too, now
counted from when it usually comes. Saturdays, Sundays and holidays have other timetables that
weren't measured, so they show the timetable as it is.

- **Recording.** [tool/watch_buses.py](tool/watch_buses.py) records every bus's position every 20
  seconds, as one request like the live map, into `tool/.cache/watch/`. Start it with
  `tool/watch_start.cmd` and pause it with `tool/watch_stop.cmd`, e.g. before turning the PC off.
  Restarting appends to the same files and never runs two copies. The corrections come from
  Wednesday 2 to Friday 4 December 2026, 7:00 to midnight.
- **Building.** [tool/build_corrections.py](tool/build_corrections.py) works out when each bus
  passed each stop of its line (within 30 m; at a trip's first stop, when it left). It only counts
  a pass for a direction when the bus also passed the stop before or after it in that direction.
  It matches the passes to the timetabled calls in order, and keeps, per line, destination, stop
  and hour, the median of how far off they were. That median is rounded down to whole minutes, as
  missing a bus costs more than waiting a minute. The result is `assets/schedule_corrections.json`
  (30 KB, 592 stops). The app goes in a straight line between hours, and uses the first and last
  hour measured before 7:00 and after midnight.
- **How much it helps.** `python tool/build_corrections.py --check` builds the corrections from two
  of the days and measures them on the third. Buses were 3.1 to 3.3 minutes off the timetable on
  average, and 2.6 to 2.8 off the corrected times. Buses gone over a minute before the time shown
  went from 40-42% to 24-26%.
- **When the timetable changes** much, record a few weekdays again and rerun the tool.

**Source.** The timetable is the GTFS feed "Salamanca de Transportes" from Spain's National Access
Point, [nap.transportes.gob.es](https://nap.transportes.gob.es). A free account is needed to
download it. Each file covers about a month. Its licence (*Licencia de datos abiertos del
Ministerio de Transportes y Movilidad Sostenible*) requires the credit "Powered by MITRAMS" with a
link to transportes.gob.es. The app shows it in Settings > About, under "Data sources".

**Monthly update:**
1. Log in to the NAP and download the new zip.
2. Put it in `assets/`. Git ignores zips there.
3. Run `python tool/build_schedule.py`, which uses the newest zip.
4. Rebuild the app.

Outside the period a timetable covers, the app shows live times only, and Settings says when the
timetable expired.

### Offline map

The maps don't download images from a tile server. [tool/build_map.py](tool/build_map.py)
turns OpenStreetMap data for Salamanca and the metropolitan towns (Geofabrik's Castilla y León
extract) into `assets/map/salamanca.map`, about 2 MB: water, parks and other land use, buildings,
roads by class (with bridges and tunnels), railways, and names. It also places the street,
river, park and place names for each zoom from 11 to 18, so they don't overlap. Sidewalks,
mapped as footpaths along most streets here, only show from zoom 17.

```sh
pip install osmium               # pyosmium, only to read the OSM extract
python tool/build_map.py         # uses tool/.cache: the extract and the area cut from it
python tool/build_map.py --refresh  # downloads the extract again
```

The app draws the tiles itself ([lib/map](lib/map)): `CityMap` reads the file and indexes it
on a grid, `CityTileProvider` gives flutter_map tiles rendered from it, one per event-loop turn,
and `MapStyle` decides colours, line widths, drawing order and fonts. The Classic style is close
to OpenStreetMap's own map, with a real dark version. A tile takes 1 to 3 ms to draw on a PC.
Areas outside the map file (`cityMapBounds`) show the style's background. The data is
© OpenStreetMap contributors under the ODbL, which is why the attribution stays on every map.

### Themes

A theme (`AppLook`, in [lib/themes](lib/themes)) is the whole skin: the app's `ThemeData`
(colours and fonts), its `MapStyle`, and the widgets for buses, stops, the user's spot and the
compass. Settings picks one; it's kept in the app's preferences and carried in the theme
(`AppLook.of(context)`), so maps and markers follow it. Adding a theme means a new `AppLook`
subclass, its entry in `AppLook.all`, and its name and description in the translations.
[lib/themes/kit.dart](lib/themes/kit.dart) has what they share: text and component themes,
pixel-art sprites, centred labels, drawings and compass needles for markers.

Every theme but Classic is animated, gently, so the buses stay the point. Each map has one clock
([lib/themes/ambient.dart](lib/themes/ambient.dart)) that its scenery and markers move by. It
runs at most 30 frames a second, and only while the map is on screen, the theme moves, the
Animations switch in Settings is on, and the phone doesn't ask for less motion; otherwise
everything holds still where it is. A marker's moving parts (wheels, a flame, a lantern) are
drawn by their own painter over or under the still drawing, which isn't redrawn for them; a
marker that moves as a whole (a bobbing ghost, a trotting reindeer) is moved without being
redrawn. While anything moves the whole map is redrawn, fifty buses and all, so markers draw their
glows with gradients and layered strokes (`paintGlow`, `paintHalo` in kit.dart), not blurs: a
blur is costly to draw, and blurred hover cars made Cyberpunk stutter on a phone.
[lib/themes/drift.dart](lib/themes/drift.dart) makes things drift over the map, blown by gusts
of wind (snow, petals, leaves, bubbles, rain, dust, motes of light). The occasional passers-by
(fish, a butterfly, a shooting star, a tumbleweed, a rooster) cross the screen for a few seconds every half minute
or so.

Each theme hides a surprise in Plaza Mayor (`AppLook.plazaMayor`, put on the map by
`PlazaMayorLayer` in [lib/widgets/bus_map.dart](lib/widgets/bus_map.dart)). It stands in the
middle of the square, upright on the screen and rising over the square's northern half, so the
square's name to the south stays readable. It's some 50 m tall on the ground, but never smaller
than 36 pixels nor bigger than 320, and it fades in as the map zooms in on the city centre. It
sits under the scenery and the markers, and taps go through it to the map. One for each theme:
Classic, a frog on a lily pad (for the one on the University's façade); Seasons, tulips with a
bee, a beach umbrella with a bouncing ball, a hedgehog by a pile of leaves, or a penguin skating
round an ice rink; Western, a wind pump filling a trough; Space, an astronaut drifting (as on
the New Cathedral); Mine carts, a canary in its cage, hopping and singing; Pixel, a treasure
chest that springs open to show off a coin; Cyberpunk, a hologram of a cat; Legend, a
legendary sword in its pedestal, in a shaft of light, its runes glowing; Atlantis, an
octopus between fronds of seaweed; Christmas, a big tree, lit, with presents; and Halloween, a
cauldron bubbling over a fire.

- **Classic**: Material blue, OpenStreetMap's colours, light or dark like the phone.
- **Seasons**: light, in Nunito with Fredoka for titles. It follows the date: spring from 20
  March, summer from 21 June, autumn from 22 September, winter from 21 December, and Settings
  says which it is. Each season has its own colours and map (blossom in the parks and pink
  avenues; sunny yellow roads and glinting water; russet roads and fallen leaves; snow, pines
  and ice). Buses are buses seen from the side, dressed for the season on the roof (flowers, a
  surfboard, leaves, snow); stops are flowers, suns, leaves or snowflakes; petals, leaves or
  snow drift over the map in spring, autumn and winter, and the sun glares in summer.
  Moving: the buses' wheels turn; a butterfly now and then in spring, clouds' shadows drifting
  over the town in summer; the user's sign turns (blossom, sun), sways (leaf) or rocks
  (snowman).
- **Western**: light only. The UI is parchment and ink, set in IM Fell English with Rye for
  titles and line numbers. The map uses the same data drawn by hand: lines wobble slightly
  (noise in map coordinates, so it lines up across tiles), fields, woods, water and buildings
  get engraved patterns, and a paper texture and a vignette lie over it. Buses are covered
  wagons in the line's colour pulled by a horse that faces the way they're going; stops are
  inked rings, the picked spot a star, and the compass a compass rose. Moving: the wheels turn
  and the horse trots, the star gleams, and now and then a tumbleweed bounces by.
- **Space**: dark. Exo 2, with Orbitron for titles and numbers. Stars behind the map, glowing
  light lanes down the main roads, water as a violet nebula. Buses are rockets in the line's
  colour pointing where they're heading, their number in a porthole; stops are beacons, the
  user a ringed planet, the compass a heading dial. Moving: the exhaust flickers, the planet
  floats, stars twinkle, and a shooting star crosses now and then.
- **Mine carts**: dark, in Pixelify Sans. The map is pixel art in 4-pixel blocks, as a mine:
  streets are tunnels (lit, with rails along the main ones), buildings rock with ore in it,
  parks moss, water underground lakes. Buses are mine carts carrying ore in the line's colour,
  facing the way they go; the user is a lantern. Moving, in steps as pixel art does: the carts
  jolt on their rails puffing dust, the lantern flickers, the darkness at the edges wavers with
  the torches, and dust floats.
- **Pixel**: dark menus like a retro game's, in VT323 with Press Start 2P for titles and
  numbers. The map is a game's world map in 4-pixel blocks: a grassy town with sand streets,
  red roofs, pixel trees and waves. Buses are pixel buses; the user is a heart. Moving, in
  steps: the buses bob on their wheels, the heart beats, clouds drift over.
- **Cyberpunk**: dark, in Chakra Petch, with cut corners. A grid under the map, neon edges on
  the main roads and landmarks, scanlines over it. Buses are hover cars trailing light along
  their heading; stops are hexagons, the user a targeting reticle. Moving: the glow under the
  cars breathes and their thrusters flicker, the reticle turns, a scan sweeps down the screen,
  and a light neon rain falls.
- **Legend**: light, in Nunito with Almendra for titles and place names. A land of legend, as an
  adventure game's overworld: meadows with patches of light and shade, dirt roads, round trees
  in the woods, flowers in the parks, red roofs, castle stone for the landmarks, bright blue
  water. Buses are fairies, orbs of light in the line's colour carrying its number; stops are
  waypoint stones with a rune ring, the user a heart container, a picked spot a pillar of
  light, the compass an adventurer's, gold-ringed. Moving: the fairies bob, their wings beat
  and sparkles trail behind them, the heart beats, motes of light drift up, and now and then a
  rooster dashes across, stopping to peck.
- **Atlantis**: dark, in Nunito with Cinzel for titles. The city on the sea floor: sand roads,
  ruins edged in sea light, kelp in the parks, golden temples for landmarks, the river a
  glowing trench, light rippling over everything (a texture made on the phone) and slanting
  down from the surface, bubbles rising. Buses are submarines with their number in a porthole;
  stops are portholes, the user a jellyfish, the compass a trident. Moving: the propellers turn,
  trailing bubbles, the jellyfish pulses, the light sways, and now and then a shoal of fish
  passes in the gloom.
- **Christmas**: dark, in Nunito with Mountains of Christmas for titles. A snowy town at night:
  white roofs, cleared streets between snowbanks, fairy lights in four colours along the main
  streets, landmarks lit gold, a frozen river, snow falling. Buses are sleighs pulled by a
  reindeer; stops are baubles, the user a Christmas tree (a present for a picked spot). Moving:
  the reindeer trot, the tree's lights twinkle, and the snow blows in gusts.
- **Halloween**: dark, in Nunito with Creepster for titles. A haunted town: lanterns down the
  main streets, lit windows, graveyards and bare trees, murky water glowing at its edges, fog,
  and the full moon. Buses are pumpkin coaches; stops are tombstones, the user a ghost (a
  jack-o'-lantern for a picked spot). Moving: bats flit round the moon and wisps of cloud cross
  it, the coaches' lanterns swing and flicker with magic sparkling behind, and the ghost
  floats.

`MapStyle` adds, besides colours and widths: fill patterns, dashes, glows (blurred lines,
outlines and name halos), a `wobble` amount, `pixel` (draw the map in blocks, one pixel each,
then scale it up sharply, with the names drawn crisp on top), and a `MapDecor` that makes
pattern shaders and paints under and over each tile. Lines can start partway into their dash
pattern, so lines dashed alike take turns (the fairy lights). Pixel-art styles take their
patterns from sprites, one cell per block ([lib/themes/pixel_decor.dart](lib/themes/pixel_decor.dart));
smooth ones draw theirs as vectors, optionally with a seamless texture made off the main thread
(fog, caustics) and bits scattered on each tile ([lib/themes/vector_decor.dart](lib/themes/vector_decor.dart)).

The drawings come from Noto Emoji's monochrome font: [tool/build_art.py](tool/build_art.py)
extracts glyphs as path data into `lib/themes/glyphs.dart` (`pip install fonttools numpy
pillow scipy`, then `python tool/build_art.py`); where a drawing's lines leave nothing to fill
behind them, its silhouette is traced from a rasterised copy. Everything else (wagons, rockets,
carts, sleighs, submarines, sprites, patterns) is drawn in code. Fonts are in `assets/fonts`,
unmodified from Google Fonts; Mountains of Christmas is under the Apache License 2.0, and all
the others, and Noto Emoji, under the SIL Open Font License. The licence texts are in
`assets/licenses`, and the app shows them, with the OpenStreetMap notice, under Settings >
Open-source licences.

### Moving buses

Each bus's position updates every 5 to 30 seconds. Between updates,
[lib/bus_tracker.dart](lib/bus_tracker.dart) moves it on along its route at its estimated speed.
The estimate combines the speed the feed reports with the distance covered since the last
update. The bus stops at its next stop, and stops moving after about one update interval, so it
doesn't run far ahead if it actually stopped. When a new position arrives the bus eases into it.

The route shapes aren't drawn in travel order, so the bus's heading decides which way along the
shape it moves. In a replay of two minutes of live data (66 buses, polled every 10 s), the
median distance between the drawn bus and its next real position was 43 m, against 69 m for
buses left at their last position.

### Following a bus in notifications

On Android, holding an arrival on a stop page starts
[BusFollowService](android/app/src/main/kotlin/com/isaac/salamanca_bus/BusFollowService.kt).
This foreground service (type `dataSync`) polls that stop's arrivals every 15 s and keeps one
notification per bus. Each shows the arrival time, distance, due time, and a progress bar from
where following began. The notification turns into "has reached" when the bus leaves the stop's
list, or "lost track" if it vanishes early. Following also stops on "Stop following", on dismissal,
or after 2 hours. Tapping a notification opens the stop. The Flutter side is
[lib/follow.dart](lib/follow.dart), over the `salamanca_bus/follow` method channel.

On Android 16 the notifications are **Live Updates**: a status bar chip ("5 min"), pinned at the
top of the shade, and on the lock screen. The app requests promotion with the
`android.requestPromotedOngoing` extra and sets `android.shortCriticalText`. It also uses
`Notification.ProgressStyle` with the bus moving towards the stop. Pixel's **At a Glance** isn't
open to other apps; it only shows Google's own sources. Live Updates are the closest equivalent.

iPhone can't refresh a notification from the background without a push server, so following is
Android-only.

Tested on Google Play emulator images:
- **Android 15:** a plain ongoing notification with a progress bar.
- **Android 16 QPR2 (36.1):** promoted to a Live Update (`PROMOTED_ONGOING`), with the chip,
  ProgressStyle bar and lock screen card.
- **Android 17:** promoted as well.

The "has reached" notification is posted under its own tag (`ended`). Otherwise, removing the
service's notification when the last bus ends could take it away too.

### App bubbles

Android 17 can open any app as a floating bubble (long-press the app icon, then "Bubble"). The
main activity is resizeable and handles size changes itself, so it moves into a bubble without
restarting. Tested in a bubble on the Android 17 emulator: browsing, search with the keyboard,
following a bus, and reopening from the notification all stay inside the bubble.

A followed bus's notification opens its stop in the tab showing, but only pushes the page if that
stop isn't already on top there (`StopPage.isRouteFor`).

### Home screen widget

`FavoritesWidget` (Kotlin, no plugin) is an app widget. The app sends it the favorites in order,
their names, the line colours and its texts in the app's language, over the `salamanca_bus/widget`
channel (`FavoritesWidgetSync` in [lib/favorites_widget.dart](lib/favorites_widget.dart)), whenever
they change. The widget then fetches `/api/siri/arrivals?stop=N` itself, one request per stop any
widget shows:
- when it's added;
- when its refresh button is tapped;
- every 30 minutes (Android's shortest `updatePeriodMillis`);
- while the screen is on and battery saver is off, from non-wakeup alarms: every 30 seconds when
  the user allows exact alarms ("Alarms & reminders", `SCHEDULE_EXACT_ALARM`; each exact alarm
  sets the next), or else every minute, the shortest repeating alarm Android allows. The widget's
  stop picker has a button to that setting while it's off, and the first time OK is tapped there
  with it off, it opens the setting itself (Android has no permission dialog for it). The widget
  switches to 30 seconds as soon as it's allowed
  (`ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED`).

It shows live buses only (no timetabled times), grouped by line and destination like Favorites, as
many stops and rows as its size fits (it lays them out again when resized).

`FavoritesWidgetConfigure` picks a widget's stops when it's added, and again from the widget's
settings (`reconfigurable`, Android 12+). It runs in the launcher's task: launched into a task of
its own, the launcher gets "cancelled" at once and drops the new widget. Picked stops that are no
longer favorites are left out; with none left, the widget shows all favorites. Tested on the
Android 16 emulator and on a Pixel 10 Pro XL with Android 17.

### City line directions

The route files list a line's stops along its corridor with both directions mixed together.
[tool/build_city_directions.py](tool/build_city_directions.py) builds `assets/city_directions.json`
with each direction's stops in travel order: from OpenStreetMap's route relations, which carry
the city stop numbers, plus live arrivals (each bus reports its direction) for stops OSM is
missing. Reinforcement lines 26 and 28 take their directions from lines 13 and 10. Run it during
the day, when buses are running, and again when the operator changes a route; stops it doesn't
know about still appear in the app, under "Other stops".

### Metropolitan timetables

Avanza only publishes timetables as images on
[salamanca.avanzagrupo.com](https://salamanca.avanzagrupo.com/lineas-y-horarios/todas-las-lineas),
and they list departures from each end of the line only. They are transcribed by hand into
[tool/metro_source.json](tool/metro_source.json), together with each line's official stop list
and footnote rules (school days only, August service, Thursday/Saturday nights).
[tool/build_metro.py](tool/build_metro.py) then adds route shapes and stop coordinates from
OpenStreetMap, matching stops by name, and writes `assets/metro.json`:

```sh
python tool/build_metro.py            # uses cached OSM downloads in tool/.cache
python tool/build_metro.py --refresh  # downloads them again
```

It prints a report of every stop match. Stops it can't place confidently are left off the map.

It also estimates when the bus reaches each stop: the distance along the route from the stop the
timetable refers to, at an average 18 km/h (`AVG_SPEED_KMH`). Legs where the OSM route takes a
much longer variant are replaced by the straight distance × 1.3, and unmapped stops are
interpolated between their neighbours. The app labels these times as estimates (≈).
`tool/ocr.ps1` (Windows OCR) and `tool/ocr_columns.py` help cross-check a transcription
against the image, and `tool/crop.ps1` crops and upscales a part of one.

Holidays and school days come from an approximate calendar in
[lib/metro.dart](lib/metro.dart): national, Castilla y León and Salamanca city holidays,
and the usual school year. Towns' own local holidays aren't included, so the line page lets
you pick a different timetable.

## Development

Flutter SDK: `C:\Users\Isaac\dev\flutter` (add `bin` to `PATH`).

```sh
flutter run -d windows        # desktop
flutter run                   # connected Android device / emulator
flutter build windows         # build\windows\x64\runner\Release\salamanca_bus.exe
flutter build apk             # build\app\outputs\flutter-apk\app-release.apk
flutter test
```

On Windows, Developer Mode must be on (Flutter plugins need symlinks).

### Updates and releases

New versions are published as GitHub releases of this repository, with the APK attached. At
each start (unless turned off in Settings > Updates), the Android app asks GitHub's API for the
latest release (`/repos/IsaacFroes/Bus/releases/latest`, no sign-in, so the repository must be
public). That API answers only 60 requests an hour from one address, and phones on mobile data
often share theirs; when it refuses, the app asks the website instead
(`github.com/IsaacFroes/Bus/releases/latest` redirects to the latest tag) and takes the APK by
its usual name. If the tag (`v1.2.0`) is newer than the installed version, a strip above the tabs
offers it: **Later** hides it for a day, **Update** installs it. Settings > Updates also has
**Check now**.

Updating ([lib/updates.dart](lib/updates.dart), [AppUpdater.kt](android/app/src/main/kotlin/com/isaac/salamanca_bus/AppUpdater.kt)):

1. The first time, Android asks to let the app install apps ("Install unknown apps"), and on
   Android 13+ to send notifications. After allowing, tap Update again.
2. The APK downloads straight into an Android install session, with the progress in the strip.
3. Android installs it. On Android 12+ an app updating itself doesn't need the user to confirm
   (`UPDATE_PACKAGES_WITHOUT_USER_ACTION`), even when it was first installed from a browser or
   file manager. Older versions ask "Update this app?" each time. Google Play Protect may still
   ask to scan a version it hasn't seen ("Install without scanning" skips it).
4. The app closes while it's replaced, and a notification says it was updated, with the new
   version.

The new APK must be signed with the same key as the installed one, otherwise Android refuses it
and the strip says the update didn't install. Windows and iPhone builds don't update
themselves.

**Release key.** `flutter build apk` signs with the release key when `android/key.properties`
exists (not in git, nor is the keystore it names):

```properties
storeFile=C:/path/to/salamanca-bus-release.jks
storePassword=...
keyAlias=release
keyPassword=...
```

Without it, builds are signed with the debug key and can't update an installed release. Keep a
backup of the keystore and its password somewhere safe: if it's lost, no future version can
update the installed app. Everyone would have to uninstall and install again, losing their
favorites unless they export them first.

**Publishing a release:**

1. Raise `version:` in [pubspec.yaml](pubspec.yaml), both the version and the build number
   (`1.2.0+3`). Android won't install a lower build number over a higher one.
2. `flutter build apk`, then check the signature:
   `apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk`.
3. On GitHub, draft a new release tagged `v1.2.0`, attach the APK named
   `BusesDeSalamanca-1.2.0.apk` (the API takes any name ending in `.apk`, but the website
   fallback expects this one) and publish it. Drafts and pre-releases aren't offered.
   The app takes the release GitHub labels **Latest**. Editing an older release can move that
   label back to it ("Set as the latest release"), so check it afterwards.

**Testing an update** without publishing: serve a JSON shaped like GitHub's answer plus the
APKs, and point a debug build at it (debug builds allow plain `http`):

```sh
flutter run --dart-define=UPDATES_FEED=http://10.0.2.2:8765/latest.json
```

```json
{"tag_name": "v1.2.0", "assets": [{"name": "app.apk", "size": 59017053,
  "browser_download_url": "http://10.0.2.2:8765/app.apk"}]}
```

`10.0.2.2` is the PC as seen from the Android emulator. The APK served must have a higher
version than the one running and be signed with the same (debug) key; build it with
`flutter build apk --debug --build-name=1.2.0 --build-number=3`.

### Translations

Texts live in [lib/l10n](lib/l10n): `app_en.arb` (the template), `app_es.arb` and `app_pt.arb`.
Flutter generates `AppLocalizations` from them on every build, or with `flutter gen-l10n`; code
uses `context.t.someKey`. The Android notification gets its texts from the app, in the chosen
language (`BusFollower.notificationLabels`). Data stays as published: stop names, and the
metropolitan timetables' notes, which are in English.

### iPhone and iPad

iOS apps can only be built on a Mac, so [.github/workflows/ios.yml](.github/workflows/ios.yml)
builds one on GitHub Actions. It runs on every push to `main` that changes the app; it can also
be started by hand from the Actions tab ("Run workflow"). It takes about 10 minutes. The result is
an unsigned `BusesDeSalamanca.ipa`, downloaded from the run's **Artifacts** section (as a zip).

To install it from Windows with a free Apple ID:

1. Install [Sideloadly](https://sideloadly.io), plus iTunes and iCloud from Apple's website
   (not the Microsoft Store versions, which Sideloadly can't use).
2. Connect the iPhone or iPad by USB and tap "Trust this computer" on it.
3. In Sideloadly, pick the `.ipa`, enter the Apple ID, and press Start.
4. On the device, go to Settings > General > VPN & Device Management and trust your Apple ID.
   On iOS 16 or later, also turn on Settings > Privacy & Security > Developer Mode (the device
   restarts).

Apps signed with a free Apple ID stop opening after 7 days. Installing again with Sideloadly
renews them and keeps the app's data (favorites). A paid Apple Developer account ($99/year)
removes the limit and allows TestFlight.

## Layout

```
lib/
  api.dart          HTTP client for the endpoints above
  models.dart       lines, stops, arrivals, vehicles, routes
  app_state.dart    catalog cache, favorites, last known location
  updates.dart      new versions from GitHub releases; installing them (Android)
  location.dart     device location
  metro.dart        metropolitan lines, timetable rules, holiday/school calendar
  map/              offline base map: file reader, tile renderer, styles
  themes/           app themes (AppLook): Classic, Seasons, Western, Space, Atlantis, Mine
                    carts, Pixel, Cyberpunk, Legend, Christmas, Halloween; their shared kit,
                    decor and drawings
  screens/          favorites, nearby, lines, line detail, stop detail, live map, search
  widgets/          map helpers, line badges, arrival rows, auto-refresh
```

## License

The app's code is under the [MIT License](LICENSE). The rest keeps its own terms:
- the fonts and Noto Emoji drawings: SIL Open Font License or Apache License 2.0, with the texts in `assets/licenses`;
- the timetable: the Ministry of Transport's open data licence, which requires the credit "Powered by MITRAMS";
- the maps: © OpenStreetMap contributors, under the ODbL;
- live arrivals and bus positions: Salamanca de Transportes, which the app reads but doesn't own.
