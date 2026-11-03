# Salamanca Bus

Live arrivals for Salamanca's city buses (Salamanca de Transportes). Flutter app
targeting Android and Windows, with iOS planned.

- **Favorites**: saved stops with every line on its way, the ETA, the next bus,
  and how far the bus is from the stop. Drag to reorder.
- **Nearby**: closest stops to your position, or to any point you tap on the map.
- **Lines**: every line, with its route on a map, its stops in order, and live buses.
- **Map**: every bus in service right now, with an optional line filter.
- **Search**: stops by street name or stop number.

Screenshots are in [docs/renders](docs/renders).

## Data source

No official public API exists. The app uses the JSON endpoints behind
[salamancadetransportes.com](https://salamancadetransportes.com), the same ones
the operator's site uses for its live map. They are undocumented and could change.

| Endpoint | Returns |
| --- | --- |
| `/api/siri/lines` | lines |
| `/api/siri/stops[?line=N]` | stops with coordinates and serving lines |
| `/api/siri/arrivals?stop=N[&line=N]` | live ETAs, bus distance, delay |
| `/api/siri/positions[?line=N]` | live bus positions |
| `/routes/line-N.json` | route shape and ordered stops |

The line and stop catalog is cached locally, so the app starts without a connection.
Map tiles come from OpenStreetMap.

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

## Layout

```
lib/
  api.dart          HTTP client for the endpoints above
  models.dart       lines, stops, arrivals, vehicles, routes
  app_state.dart    catalog cache, favorites, last known location
  location.dart     device location
  screens/          favorites, nearby, lines, line detail, stop detail, live map, search
  widgets/          map helpers, line badges, arrival rows, auto-refresh
```
