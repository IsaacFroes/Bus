// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tabFavorites => 'Favorites';

  @override
  String get tabNearby => 'Nearby';

  @override
  String get tabLines => 'Lines';

  @override
  String get tabMap => 'Map';

  @override
  String get tabSettings => 'Settings';

  @override
  String get refresh => 'Refresh';

  @override
  String get retry => 'Retry';

  @override
  String get undo => 'Undo';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get myLocation => 'My location';

  @override
  String stopNumber(String ref) {
    return 'Stop $ref';
  }

  @override
  String lineNumber(String ref) {
    return 'Line $ref';
  }

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String get couldNotLoad => 'Could not load bus data';

  @override
  String get errTimeout => 'The server took too long to respond';

  @override
  String get errOffline => 'No connection to the bus server';

  @override
  String errServer(int code) {
    return 'Server error ($code)';
  }

  @override
  String get errNoData => 'The bus server is sending no data right now';

  @override
  String get errNoStops => 'No stops available right now';

  @override
  String get outageTitle => 'The bus server isn\'t sending live data right now';

  @override
  String get outageBody =>
      'Lines, stops and timetables still work. Arrival times come back when the server does.';

  @override
  String get locServicesOff => 'Location services are turned off';

  @override
  String get locDenied => 'Location permission was denied';

  @override
  String get locOutside => 'You seem to be outside Salamanca';

  @override
  String get locFailed => 'Could not get your location';

  @override
  String pickSpotHint(String problem) {
    return '$problem. Tap the map to pick a spot.';
  }

  @override
  String get etaArriving => 'Arriving';

  @override
  String etaIn(int minutes) {
    return 'in $minutes min';
  }

  @override
  String etaAt(String time) {
    return 'at $time';
  }

  @override
  String get etaNow => 'now';

  @override
  String get onTime => 'on time';

  @override
  String minLate(int minutes) {
    return '$minutes min late';
  }

  @override
  String minEarly(int minutes) {
    return '$minutes min early';
  }

  @override
  String usuallyEarly(int minutes) {
    return 'usually $minutes min early';
  }

  @override
  String usuallyLate(int minutes) {
    return 'usually $minutes min late';
  }

  @override
  String walk(int minutes) {
    return '$minutes min walk';
  }

  @override
  String get today => 'today';

  @override
  String get tomorrow => 'tomorrow';

  @override
  String away(String distance) {
    return '$distance away';
  }

  @override
  String minutesSpan(int minutes) {
    return '$minutes min';
  }

  @override
  String get atTheStop => 'At the stop';

  @override
  String get scheduled => 'Scheduled';

  @override
  String get followingInNotifications => 'Following in notifications';

  @override
  String thenEta(String eta) {
    return 'then $eta';
  }

  @override
  String thenEtaScheduled(String eta) {
    return 'then $eta (scheduled)';
  }

  @override
  String noBusesIn(String span) {
    return 'No buses in the next $span';
  }

  @override
  String get linesLabel => 'Lines: ';

  @override
  String notInNext(String span) {
    return 'Not in the next $span: ';
  }

  @override
  String removedStop(String name) {
    return 'Removed $name';
  }

  @override
  String widgetUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get widgetPickTitle => 'Stops in this widget';

  @override
  String get widgetAllFavorites => 'All favorites';

  @override
  String get widgetOftenNote =>
      'Refreshes every minute. Allow \"Alarms & reminders\" to refresh every 30 seconds.';

  @override
  String get widgetAllow => 'Allow';

  @override
  String get noFavoritesTitle => 'No favorite stops yet';

  @override
  String get noFavoritesBody =>
      'Tap the star on any stop to see its next buses here.';

  @override
  String get stopsNearby => 'Stops nearby';

  @override
  String get browseLines => 'Browse lines';

  @override
  String updatedEvery(String time, int seconds) {
    return 'Updated $time · refreshes every $seconds s';
  }

  @override
  String get updateFailedOlder => 'Update failed, showing older data';

  @override
  String updateFailedFrom(String time) {
    return 'Update failed · showing data from $time';
  }

  @override
  String get pickedPointNotice =>
      'Showing stops around the point you picked on the map';

  @override
  String get findingStops => 'Finding stops near you…';

  @override
  String get metroStopsHeader => 'Metropolitan stops · timetable only';

  @override
  String get dayLines => 'Day lines';

  @override
  String get nightLines => 'Night lines';

  @override
  String get specialServices => 'Special services';

  @override
  String get specialServicesSub => 'Events, fairs and seasonal routes';

  @override
  String get liveMap => 'Live map';

  @override
  String get showLines => 'Show lines';

  @override
  String linesCount(int count) {
    return 'Lines: $count';
  }

  @override
  String get showAllLines => 'Show all lines';

  @override
  String busesLive(int count) {
    return '$count buses live';
  }

  @override
  String get zoomForStops => 'Zoom in to see stops';

  @override
  String get clear => 'Clear';

  @override
  String get apply => 'Apply';

  @override
  String get osmContributors => 'OpenStreetMap contributors';

  @override
  String get northLocked => 'North locked · tap to allow rotating';

  @override
  String get northLock => 'Turn north up and lock';

  @override
  String get searchStops => 'Search stops';

  @override
  String get searchHint => 'Stop name or number';

  @override
  String get searchEmpty => 'Type a street name or a stop number';

  @override
  String searchNoMatch(String query) {
    return 'No stops match \"$query\"';
  }

  @override
  String toDestination(String destination) {
    return 'To $destination';
  }

  @override
  String lineSummaryBoth(int stops, int buses) {
    return '$stops stops (both directions) · $buses buses running';
  }

  @override
  String lineSummaryDir(String direction, int stops, int buses) {
    return '$direction · $stops stops · $buses buses running';
  }

  @override
  String get otherStops => 'Other stops on this line';

  @override
  String stoppedFollowing(String line) {
    return 'Stopped following bus $line';
  }

  @override
  String followingBus(String line) {
    return 'Following bus $line in your notifications';
  }

  @override
  String get allowNotifications => 'Allow notifications to follow buses';

  @override
  String get followAndroidOnly =>
      'Following buses in notifications works on Android phones';

  @override
  String get noLiveArrivals => 'No live arrivals for now';

  @override
  String get liveReachNote =>
      'Live times only reach that far; the stop\'s own screen may show later buses.';

  @override
  String get all => 'All';

  @override
  String liveReachSchedule(String span) {
    return 'Live times reach $span; grey ones are from the timetable';
  }

  @override
  String liveReach(String span) {
    return 'Live times reach $span';
  }

  @override
  String get holdToFollow => 'Hold a bus to follow it in your notifications';

  @override
  String noBusesOfLineIn(String span) {
    return 'No buses of this line in the next $span';
  }

  @override
  String get allArrivals => 'All arrivals';

  @override
  String get serviceWeekdays => 'Weekdays';

  @override
  String get serviceSchoolDays => 'School days';

  @override
  String get serviceNoSchool => 'Weekdays, no school';

  @override
  String get serviceSaturdays => 'Saturdays';

  @override
  String get serviceSundays => 'Sundays & holidays';

  @override
  String fromPlace(String place) {
    return 'From $place';
  }

  @override
  String nextDeparturesFrom(String place) {
    return 'Next departures from $place';
  }

  @override
  String estimatedArrivalsAt(String stop) {
    return 'Estimated arrivals at $stop';
  }

  @override
  String showDeparturesFrom(String place) {
    return 'Show departures from $place';
  }

  @override
  String get noDeparturesWeek => 'No departures in the next week';

  @override
  String get metroTimetableNote =>
      'Timetabled departures; this line has no live tracking. Tap a stop for estimated arrival times there.';

  @override
  String get metroEstimateNote =>
      'Estimated from the timetable and the distance along the route, at an average bus speed. Traffic and stop variants can change it.';

  @override
  String timetableDeparturesFrom(String place) {
    return 'Timetable · departures from $place';
  }

  @override
  String dayToday(String day) {
    return '$day (today)';
  }

  @override
  String get noServiceToday => 'No service today.';

  @override
  String get schoolDaysNote =>
      'School days are estimated from the usual Castilla y León school calendar.';

  @override
  String get stopsHeader => 'Stops';

  @override
  String timetableFrom(String operator) {
    return 'Timetable from $operator';
  }

  @override
  String publishedOn(String date) {
    return ', published $date';
  }

  @override
  String checkSourceForChanges(String source) {
    return ' Check $source for changes.';
  }

  @override
  String get stopLocationsOsm =>
      ' Stop locations © OpenStreetMap contributors.';

  @override
  String get noDepartures => 'No departures';

  @override
  String get locationNotOnMap => 'Location not on the map';

  @override
  String get live => 'Live';

  @override
  String get metroStopEstimated =>
      'Metropolitan stop · estimated from the timetable';

  @override
  String get noBusesSoon => 'No buses soon';

  @override
  String approxAtIn(String time, int minutes) {
    return '≈ $time (in $minutes min)';
  }

  @override
  String approxAt(String time) {
    return '≈ $time';
  }

  @override
  String get thenJoin => ', then ';

  @override
  String get metroLines => 'Metropolitan lines';

  @override
  String get timetablesOnly => 'Timetables only, no live times';

  @override
  String get avanzaNoSoon => 'Avanza · no departures soon';

  @override
  String avanzaNext(String place, String time) {
    return 'Avanza · next from $place $time';
  }

  @override
  String get notifChipNow => 'Now';

  @override
  String notifDue(String time) {
    return 'due $time';
  }

  @override
  String notifNoUpdate(String time) {
    return 'no update since $time';
  }

  @override
  String get notifStopFollowing => 'Stop following';

  @override
  String notifReached(String line, String stop) {
    return 'Bus $line has reached $stop';
  }

  @override
  String notifHeadingTo(String destination) {
    return 'Heading to $destination';
  }

  @override
  String notifLost(String line) {
    return 'Lost track of bus $line';
  }

  @override
  String notifLostText(String stop) {
    return 'It\'s no longer listed for $stop';
  }

  @override
  String get notifTooLongText => 'Followed for 2 hours';

  @override
  String get notifChannel => 'Followed buses';

  @override
  String get notifChannelDesc =>
      'Arrival time and distance of the buses you follow';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Same as the phone';

  @override
  String get scheduledTimesTitle => 'Show timetable times';

  @override
  String get scheduledTimesSub =>
      'Add scheduled buses where live times don\'t reach or aren\'t available';

  @override
  String timetableValidUntil(String date) {
    return 'Timetable valid until $date';
  }

  @override
  String timetableExpired(String date) {
    return 'Timetable expired on $date';
  }

  @override
  String get exportFavorites => 'Export favorites';

  @override
  String get exportFavoritesSub => 'Share or copy your favorite stops';

  @override
  String get importFavorites => 'Import favorites';

  @override
  String get importFavoritesSub => 'Paste a list exported from this app';

  @override
  String favoritesExportText(String stops) {
    return 'Buses de Salamanca favorites: $stops';
  }

  @override
  String get noFavoritesToExport => 'No favorites to export yet';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get copied => 'Copied';

  @override
  String get importHint => 'Paste the list here';

  @override
  String get importAdd => 'Add';

  @override
  String get importReplace => 'Replace';

  @override
  String importFound(String stops) {
    return 'Stops found: $stops';
  }

  @override
  String get importNone => 'No stop numbers found';

  @override
  String importDone(int count) {
    return 'Favorites: $count';
  }

  @override
  String get about => 'About';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get author => 'Author';

  @override
  String get unofficial =>
      'Unofficial app, not affiliated with Salamanca de Transportes, Avanza or the Ministry of Transport.';

  @override
  String get aiDisclaimerTitle => 'Made with AI';

  @override
  String get aiDisclaimer =>
      'This app was written with the help of an AI assistant (Claude, by Anthropic). Times, routes and estimates can be wrong: when it matters, check the screen at the stop.';

  @override
  String get dataSources => 'Data sources';

  @override
  String get sourceLive =>
      'Live times and positions: Salamanca de Transportes.';

  @override
  String get sourceTimetable =>
      'Scheduled times: official timetable from Spain\'s National Access Point (nap.transportes.gob.es), processed for this app.';

  @override
  String get sourceMetro => 'Metropolitan timetables: Avanza.';

  @override
  String get softwareTitle => 'Software';

  @override
  String get softwareText =>
      'Built with Flutter. Maps with flutter_map and OpenStreetMap (© OpenStreetMap contributors).';

  @override
  String get licenses => 'Open-source licences';

  @override
  String get passed => 'Gone by';

  @override
  String passedAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String get passedJustNow => 'Just now';

  @override
  String oneWentByAgo(int minutes) {
    return 'one went by $minutes min ago';
  }

  @override
  String get oneWentByNow => 'one just went by';

  @override
  String get updatesTitle => 'Updates';

  @override
  String get updateAutoCheck => 'Check for updates automatically';

  @override
  String get updateAutoCheckSub => 'At each start, on the app\'s GitHub page';

  @override
  String get updateCheckNow => 'Check now';

  @override
  String get updateUpToDate => 'Up to date';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String get updateInstall => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String updateDownloading(int percent) {
    return 'Downloading the update… $percent%';
  }

  @override
  String get updateInstalling => 'Installing the update…';

  @override
  String get updateCheckFailed => 'Couldn\'t check for updates';

  @override
  String get updateFailed => 'The update didn\'t install. Try again.';

  @override
  String get updateAllowInstalls =>
      'Allow this app to install updates, then tap Update again.';

  @override
  String get updatedTitle => 'Buses de Salamanca was updated';

  @override
  String updatedText(String version) {
    return 'Now on version $version. Tap to open.';
  }

  @override
  String get updatesChannel => 'App updates';

  @override
  String get lookTitle => 'Theme';

  @override
  String get lookClassic => 'Classic';

  @override
  String get lookClassicSub =>
      'OpenStreetMap\'s colours, light or dark like your phone';

  @override
  String get lookWestern => 'Western';

  @override
  String get lookWesternSub =>
      'An old map of the Wild West, with horse-drawn wagons';

  @override
  String get lookSpace => 'Space';

  @override
  String get lookSpaceSub => 'A star chart of the city, with buses as rockets';

  @override
  String get lookMine => 'Mine carts';

  @override
  String get lookMineSub =>
      'Tunnels and rails underground, with buses as mine carts';

  @override
  String get lookPixel => 'Pixel';

  @override
  String get lookPixelSub =>
      'A retro game world in big pixels, with pixel buses';

  @override
  String get lookCyberpunk => 'Cyberpunk';

  @override
  String get lookCyberpunkSub =>
      'Neon streets at night, with buses as hover cars';

  @override
  String get lookSeasons => 'Seasons';

  @override
  String lookSeasonsSub(String season) {
    return 'Changes with the time of year; it\'s $season now';
  }

  @override
  String get seasonSpring => 'spring';

  @override
  String get seasonSummer => 'summer';

  @override
  String get seasonAutumn => 'autumn';

  @override
  String get seasonWinter => 'winter';

  @override
  String get lookAtlantis => 'Atlantis';

  @override
  String get lookAtlantisSub =>
      'A sunken city under the sea, with buses as submarines';

  @override
  String get lookChristmas => 'Christmas';

  @override
  String get lookChristmasSub =>
      'A snowy town at night with fairy lights, and buses as reindeer sleighs';

  @override
  String get lookHalloween => 'Halloween';

  @override
  String get lookHalloweenSub =>
      'A haunted town under the moon, with buses as pumpkin coaches';

  @override
  String get lookLegend => 'Legend';

  @override
  String get lookLegendSub =>
      'A hero\'s land of meadows and forests, with buses as fairies';

  @override
  String get animationsTitle => 'Animations';

  @override
  String get animationsSub =>
      'Snow, falling leaves and other movement on the maps. Turning them off saves battery';
}
