import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @tabFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get tabFavorites;

  /// No description provided for @tabNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get tabNearby;

  /// No description provided for @tabLines.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get tabLines;

  /// No description provided for @tabMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get tabMap;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @stopNumber.
  ///
  /// In en, this message translates to:
  /// **'Stop {ref}'**
  String stopNumber(String ref);

  /// No description provided for @lineNumber.
  ///
  /// In en, this message translates to:
  /// **'Line {ref}'**
  String lineNumber(String ref);

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @couldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load bus data'**
  String get couldNotLoad;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond'**
  String get errTimeout;

  /// No description provided for @errOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to the bus server'**
  String get errOffline;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Server error ({code})'**
  String errServer(int code);

  /// No description provided for @errNoData.
  ///
  /// In en, this message translates to:
  /// **'The bus server is sending no data right now'**
  String get errNoData;

  /// No description provided for @errNoStops.
  ///
  /// In en, this message translates to:
  /// **'No stops available right now'**
  String get errNoStops;

  /// No description provided for @outageTitle.
  ///
  /// In en, this message translates to:
  /// **'The bus server isn\'t sending live data right now'**
  String get outageTitle;

  /// No description provided for @outageBody.
  ///
  /// In en, this message translates to:
  /// **'Lines, stops and timetables still work. Arrival times come back when the server does.'**
  String get outageBody;

  /// No description provided for @locServicesOff.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off'**
  String get locServicesOff;

  /// No description provided for @locDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied'**
  String get locDenied;

  /// No description provided for @locOutside.
  ///
  /// In en, this message translates to:
  /// **'You seem to be outside Salamanca'**
  String get locOutside;

  /// No description provided for @locFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not get your location'**
  String get locFailed;

  /// No description provided for @pickSpotHint.
  ///
  /// In en, this message translates to:
  /// **'{problem}. Tap the map to pick a spot.'**
  String pickSpotHint(String problem);

  /// No description provided for @etaArriving.
  ///
  /// In en, this message translates to:
  /// **'Arriving'**
  String get etaArriving;

  /// No description provided for @etaIn.
  ///
  /// In en, this message translates to:
  /// **'in {minutes} min'**
  String etaIn(int minutes);

  /// No description provided for @etaAt.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String etaAt(String time);

  /// No description provided for @etaNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get etaNow;

  /// No description provided for @onTime.
  ///
  /// In en, this message translates to:
  /// **'on time'**
  String get onTime;

  /// No description provided for @minLate.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min late'**
  String minLate(int minutes);

  /// No description provided for @minEarly.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min early'**
  String minEarly(int minutes);

  /// A timetabled bus that, measured on weekdays, usually comes this much before its timetabled time (the time shown already includes it).
  ///
  /// In en, this message translates to:
  /// **'usually {minutes} min early'**
  String usuallyEarly(int minutes);

  /// A timetabled bus that usually comes this much after its timetabled time (the time shown already includes it).
  ///
  /// In en, this message translates to:
  /// **'usually {minutes} min late'**
  String usuallyLate(int minutes);

  /// No description provided for @walk.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min walk'**
  String walk(int minutes);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get tomorrow;

  /// No description provided for @away.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String away(String distance);

  /// No description provided for @minutesSpan.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesSpan(int minutes);

  /// No description provided for @atTheStop.
  ///
  /// In en, this message translates to:
  /// **'At the stop'**
  String get atTheStop;

  /// No description provided for @scheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduled;

  /// No description provided for @followingInNotifications.
  ///
  /// In en, this message translates to:
  /// **'Following in notifications'**
  String get followingInNotifications;

  /// No description provided for @thenEta.
  ///
  /// In en, this message translates to:
  /// **'then {eta}'**
  String thenEta(String eta);

  /// No description provided for @thenEtaScheduled.
  ///
  /// In en, this message translates to:
  /// **'then {eta} (scheduled)'**
  String thenEtaScheduled(String eta);

  /// No description provided for @noBusesIn.
  ///
  /// In en, this message translates to:
  /// **'No buses in the next {span}'**
  String noBusesIn(String span);

  /// No description provided for @linesLabel.
  ///
  /// In en, this message translates to:
  /// **'Lines: '**
  String get linesLabel;

  /// No description provided for @notInNext.
  ///
  /// In en, this message translates to:
  /// **'Not in the next {span}: '**
  String notInNext(String span);

  /// No description provided for @removedStop.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String removedStop(String name);

  /// In the home screen widget: when its arrivals were fetched.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String widgetUpdated(String time);

  /// Title of the screen that picks which favorite stops a home screen widget shows.
  ///
  /// In en, this message translates to:
  /// **'Stops in this widget'**
  String get widgetPickTitle;

  /// In that screen: show every favorite stop, also ones added later.
  ///
  /// In en, this message translates to:
  /// **'All favorites'**
  String get widgetAllFavorites;

  /// In the widget stop picker, while the Android permission Alarms & reminders is off; use the name Android shows for it in your language.
  ///
  /// In en, this message translates to:
  /// **'Refreshes every minute. Allow \"Alarms & reminders\" to refresh every 30 seconds.'**
  String get widgetOftenNote;

  /// Button opening that Android setting.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get widgetAllow;

  /// No description provided for @noFavoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorite stops yet'**
  String get noFavoritesTitle;

  /// No description provided for @noFavoritesBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the star on any stop to see its next buses here.'**
  String get noFavoritesBody;

  /// No description provided for @stopsNearby.
  ///
  /// In en, this message translates to:
  /// **'Stops nearby'**
  String get stopsNearby;

  /// No description provided for @browseLines.
  ///
  /// In en, this message translates to:
  /// **'Browse lines'**
  String get browseLines;

  /// No description provided for @updatedEvery.
  ///
  /// In en, this message translates to:
  /// **'Updated {time} · refreshes every {seconds} s'**
  String updatedEvery(String time, int seconds);

  /// No description provided for @updateFailedOlder.
  ///
  /// In en, this message translates to:
  /// **'Update failed, showing older data'**
  String get updateFailedOlder;

  /// No description provided for @updateFailedFrom.
  ///
  /// In en, this message translates to:
  /// **'Update failed · showing data from {time}'**
  String updateFailedFrom(String time);

  /// No description provided for @pickedPointNotice.
  ///
  /// In en, this message translates to:
  /// **'Showing stops around the point you picked on the map'**
  String get pickedPointNotice;

  /// No description provided for @findingStops.
  ///
  /// In en, this message translates to:
  /// **'Finding stops near you…'**
  String get findingStops;

  /// No description provided for @metroStopsHeader.
  ///
  /// In en, this message translates to:
  /// **'Metropolitan stops · timetable only'**
  String get metroStopsHeader;

  /// No description provided for @dayLines.
  ///
  /// In en, this message translates to:
  /// **'Day lines'**
  String get dayLines;

  /// No description provided for @nightLines.
  ///
  /// In en, this message translates to:
  /// **'Night lines'**
  String get nightLines;

  /// No description provided for @specialServices.
  ///
  /// In en, this message translates to:
  /// **'Special services'**
  String get specialServices;

  /// No description provided for @specialServicesSub.
  ///
  /// In en, this message translates to:
  /// **'Events, fairs and seasonal routes'**
  String get specialServicesSub;

  /// No description provided for @liveMap.
  ///
  /// In en, this message translates to:
  /// **'Live map'**
  String get liveMap;

  /// No description provided for @showLines.
  ///
  /// In en, this message translates to:
  /// **'Show lines'**
  String get showLines;

  /// No description provided for @linesCount.
  ///
  /// In en, this message translates to:
  /// **'Lines: {count}'**
  String linesCount(int count);

  /// No description provided for @showAllLines.
  ///
  /// In en, this message translates to:
  /// **'Show all lines'**
  String get showAllLines;

  /// No description provided for @busesLive.
  ///
  /// In en, this message translates to:
  /// **'{count} buses live'**
  String busesLive(int count);

  /// No description provided for @zoomForStops.
  ///
  /// In en, this message translates to:
  /// **'Zoom in to see stops'**
  String get zoomForStops;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @osmContributors.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap contributors'**
  String get osmContributors;

  /// No description provided for @northLocked.
  ///
  /// In en, this message translates to:
  /// **'North locked · tap to allow rotating'**
  String get northLocked;

  /// No description provided for @northLock.
  ///
  /// In en, this message translates to:
  /// **'Turn north up and lock'**
  String get northLock;

  /// No description provided for @searchStops.
  ///
  /// In en, this message translates to:
  /// **'Search stops'**
  String get searchStops;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Stop name or number'**
  String get searchHint;

  /// No description provided for @searchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type a street name or a stop number'**
  String get searchEmpty;

  /// No description provided for @searchNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No stops match \"{query}\"'**
  String searchNoMatch(String query);

  /// No description provided for @toDestination.
  ///
  /// In en, this message translates to:
  /// **'To {destination}'**
  String toDestination(String destination);

  /// No description provided for @lineSummaryBoth.
  ///
  /// In en, this message translates to:
  /// **'{stops} stops (both directions) · {buses} buses running'**
  String lineSummaryBoth(int stops, int buses);

  /// No description provided for @lineSummaryDir.
  ///
  /// In en, this message translates to:
  /// **'{direction} · {stops} stops · {buses} buses running'**
  String lineSummaryDir(String direction, int stops, int buses);

  /// No description provided for @otherStops.
  ///
  /// In en, this message translates to:
  /// **'Other stops on this line'**
  String get otherStops;

  /// No description provided for @stoppedFollowing.
  ///
  /// In en, this message translates to:
  /// **'Stopped following bus {line}'**
  String stoppedFollowing(String line);

  /// No description provided for @followingBus.
  ///
  /// In en, this message translates to:
  /// **'Following bus {line} in your notifications'**
  String followingBus(String line);

  /// No description provided for @allowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to follow buses'**
  String get allowNotifications;

  /// No description provided for @followAndroidOnly.
  ///
  /// In en, this message translates to:
  /// **'Following buses in notifications works on Android phones'**
  String get followAndroidOnly;

  /// No description provided for @noLiveArrivals.
  ///
  /// In en, this message translates to:
  /// **'No live arrivals for now'**
  String get noLiveArrivals;

  /// No description provided for @liveReachNote.
  ///
  /// In en, this message translates to:
  /// **'Live times only reach that far; the stop\'s own screen may show later buses.'**
  String get liveReachNote;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @liveReachSchedule.
  ///
  /// In en, this message translates to:
  /// **'Live times reach {span}; grey ones are from the timetable'**
  String liveReachSchedule(String span);

  /// No description provided for @liveReach.
  ///
  /// In en, this message translates to:
  /// **'Live times reach {span}'**
  String liveReach(String span);

  /// No description provided for @holdToFollow.
  ///
  /// In en, this message translates to:
  /// **'Hold a bus to follow it in your notifications'**
  String get holdToFollow;

  /// No description provided for @noBusesOfLineIn.
  ///
  /// In en, this message translates to:
  /// **'No buses of this line in the next {span}'**
  String noBusesOfLineIn(String span);

  /// No description provided for @allArrivals.
  ///
  /// In en, this message translates to:
  /// **'All arrivals'**
  String get allArrivals;

  /// No description provided for @serviceWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get serviceWeekdays;

  /// No description provided for @serviceSchoolDays.
  ///
  /// In en, this message translates to:
  /// **'School days'**
  String get serviceSchoolDays;

  /// No description provided for @serviceNoSchool.
  ///
  /// In en, this message translates to:
  /// **'Weekdays, no school'**
  String get serviceNoSchool;

  /// No description provided for @serviceSaturdays.
  ///
  /// In en, this message translates to:
  /// **'Saturdays'**
  String get serviceSaturdays;

  /// No description provided for @serviceSundays.
  ///
  /// In en, this message translates to:
  /// **'Sundays & holidays'**
  String get serviceSundays;

  /// No description provided for @fromPlace.
  ///
  /// In en, this message translates to:
  /// **'From {place}'**
  String fromPlace(String place);

  /// No description provided for @nextDeparturesFrom.
  ///
  /// In en, this message translates to:
  /// **'Next departures from {place}'**
  String nextDeparturesFrom(String place);

  /// No description provided for @estimatedArrivalsAt.
  ///
  /// In en, this message translates to:
  /// **'Estimated arrivals at {stop}'**
  String estimatedArrivalsAt(String stop);

  /// No description provided for @showDeparturesFrom.
  ///
  /// In en, this message translates to:
  /// **'Show departures from {place}'**
  String showDeparturesFrom(String place);

  /// No description provided for @noDeparturesWeek.
  ///
  /// In en, this message translates to:
  /// **'No departures in the next week'**
  String get noDeparturesWeek;

  /// No description provided for @metroTimetableNote.
  ///
  /// In en, this message translates to:
  /// **'Timetabled departures; this line has no live tracking. Tap a stop for estimated arrival times there.'**
  String get metroTimetableNote;

  /// No description provided for @metroEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated from the timetable and the distance along the route, at an average bus speed. Traffic and stop variants can change it.'**
  String get metroEstimateNote;

  /// No description provided for @timetableDeparturesFrom.
  ///
  /// In en, this message translates to:
  /// **'Timetable · departures from {place}'**
  String timetableDeparturesFrom(String place);

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'{day} (today)'**
  String dayToday(String day);

  /// No description provided for @noServiceToday.
  ///
  /// In en, this message translates to:
  /// **'No service today.'**
  String get noServiceToday;

  /// No description provided for @schoolDaysNote.
  ///
  /// In en, this message translates to:
  /// **'School days are estimated from the usual Castilla y León school calendar.'**
  String get schoolDaysNote;

  /// No description provided for @stopsHeader.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get stopsHeader;

  /// No description provided for @timetableFrom.
  ///
  /// In en, this message translates to:
  /// **'Timetable from {operator}'**
  String timetableFrom(String operator);

  /// No description provided for @publishedOn.
  ///
  /// In en, this message translates to:
  /// **', published {date}'**
  String publishedOn(String date);

  /// No description provided for @checkSourceForChanges.
  ///
  /// In en, this message translates to:
  /// **' Check {source} for changes.'**
  String checkSourceForChanges(String source);

  /// No description provided for @stopLocationsOsm.
  ///
  /// In en, this message translates to:
  /// **' Stop locations © OpenStreetMap contributors.'**
  String get stopLocationsOsm;

  /// No description provided for @noDepartures.
  ///
  /// In en, this message translates to:
  /// **'No departures'**
  String get noDepartures;

  /// No description provided for @locationNotOnMap.
  ///
  /// In en, this message translates to:
  /// **'Location not on the map'**
  String get locationNotOnMap;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @metroStopEstimated.
  ///
  /// In en, this message translates to:
  /// **'Metropolitan stop · estimated from the timetable'**
  String get metroStopEstimated;

  /// No description provided for @noBusesSoon.
  ///
  /// In en, this message translates to:
  /// **'No buses soon'**
  String get noBusesSoon;

  /// No description provided for @approxAtIn.
  ///
  /// In en, this message translates to:
  /// **'≈ {time} (in {minutes} min)'**
  String approxAtIn(String time, int minutes);

  /// No description provided for @approxAt.
  ///
  /// In en, this message translates to:
  /// **'≈ {time}'**
  String approxAt(String time);

  /// No description provided for @thenJoin.
  ///
  /// In en, this message translates to:
  /// **', then '**
  String get thenJoin;

  /// No description provided for @metroLines.
  ///
  /// In en, this message translates to:
  /// **'Metropolitan lines'**
  String get metroLines;

  /// No description provided for @timetablesOnly.
  ///
  /// In en, this message translates to:
  /// **'Timetables only, no live times'**
  String get timetablesOnly;

  /// No description provided for @avanzaNoSoon.
  ///
  /// In en, this message translates to:
  /// **'Avanza · no departures soon'**
  String get avanzaNoSoon;

  /// No description provided for @avanzaNext.
  ///
  /// In en, this message translates to:
  /// **'Avanza · next from {place} {time}'**
  String avanzaNext(String place, String time);

  /// No description provided for @notifChipNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get notifChipNow;

  /// No description provided for @notifDue.
  ///
  /// In en, this message translates to:
  /// **'due {time}'**
  String notifDue(String time);

  /// No description provided for @notifNoUpdate.
  ///
  /// In en, this message translates to:
  /// **'no update since {time}'**
  String notifNoUpdate(String time);

  /// No description provided for @notifStopFollowing.
  ///
  /// In en, this message translates to:
  /// **'Stop following'**
  String get notifStopFollowing;

  /// No description provided for @notifReached.
  ///
  /// In en, this message translates to:
  /// **'Bus {line} has reached {stop}'**
  String notifReached(String line, String stop);

  /// No description provided for @notifHeadingTo.
  ///
  /// In en, this message translates to:
  /// **'Heading to {destination}'**
  String notifHeadingTo(String destination);

  /// No description provided for @notifLost.
  ///
  /// In en, this message translates to:
  /// **'Lost track of bus {line}'**
  String notifLost(String line);

  /// No description provided for @notifLostText.
  ///
  /// In en, this message translates to:
  /// **'It\'s no longer listed for {stop}'**
  String notifLostText(String stop);

  /// No description provided for @notifTooLongText.
  ///
  /// In en, this message translates to:
  /// **'Followed for 2 hours'**
  String get notifTooLongText;

  /// No description provided for @notifChannel.
  ///
  /// In en, this message translates to:
  /// **'Followed buses'**
  String get notifChannel;

  /// No description provided for @notifChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Arrival time and distance of the buses you follow'**
  String get notifChannelDesc;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get languageSystem;

  /// No description provided for @scheduledTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show timetable times'**
  String get scheduledTimesTitle;

  /// No description provided for @scheduledTimesSub.
  ///
  /// In en, this message translates to:
  /// **'Add scheduled buses where live times don\'t reach or aren\'t available'**
  String get scheduledTimesSub;

  /// No description provided for @timetableValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Timetable valid until {date}'**
  String timetableValidUntil(String date);

  /// No description provided for @timetableExpired.
  ///
  /// In en, this message translates to:
  /// **'Timetable expired on {date}'**
  String timetableExpired(String date);

  /// No description provided for @exportFavorites.
  ///
  /// In en, this message translates to:
  /// **'Export favorites'**
  String get exportFavorites;

  /// No description provided for @exportFavoritesSub.
  ///
  /// In en, this message translates to:
  /// **'Share or copy your favorite stops'**
  String get exportFavoritesSub;

  /// No description provided for @importFavorites.
  ///
  /// In en, this message translates to:
  /// **'Import favorites'**
  String get importFavorites;

  /// No description provided for @importFavoritesSub.
  ///
  /// In en, this message translates to:
  /// **'Paste a list exported from this app'**
  String get importFavoritesSub;

  /// No description provided for @favoritesExportText.
  ///
  /// In en, this message translates to:
  /// **'Buses de Salamanca favorites: {stops}'**
  String favoritesExportText(String stops);

  /// No description provided for @noFavoritesToExport.
  ///
  /// In en, this message translates to:
  /// **'No favorites to export yet'**
  String get noFavoritesToExport;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @importHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the list here'**
  String get importHint;

  /// No description provided for @importAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get importAdd;

  /// No description provided for @importReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get importReplace;

  /// No description provided for @importFound.
  ///
  /// In en, this message translates to:
  /// **'Stops found: {stops}'**
  String importFound(String stops);

  /// No description provided for @importNone.
  ///
  /// In en, this message translates to:
  /// **'No stop numbers found'**
  String get importNone;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Favorites: {count}'**
  String importDone(int count);

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get author;

  /// No description provided for @unofficial.
  ///
  /// In en, this message translates to:
  /// **'Unofficial app, not affiliated with Salamanca de Transportes, Avanza or the Ministry of Transport.'**
  String get unofficial;

  /// No description provided for @aiDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Made with AI'**
  String get aiDisclaimerTitle;

  /// No description provided for @aiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This app was written with the help of an AI assistant (Claude, by Anthropic). Times, routes and estimates can be wrong: when it matters, check the screen at the stop.'**
  String get aiDisclaimer;

  /// No description provided for @dataSources.
  ///
  /// In en, this message translates to:
  /// **'Data sources'**
  String get dataSources;

  /// No description provided for @sourceLive.
  ///
  /// In en, this message translates to:
  /// **'Live times and positions: Salamanca de Transportes.'**
  String get sourceLive;

  /// No description provided for @sourceTimetable.
  ///
  /// In en, this message translates to:
  /// **'Scheduled times: official timetable from Spain\'s National Access Point (nap.transportes.gob.es), processed for this app.'**
  String get sourceTimetable;

  /// No description provided for @sourceMetro.
  ///
  /// In en, this message translates to:
  /// **'Metropolitan timetables: Avanza.'**
  String get sourceMetro;

  /// No description provided for @softwareTitle.
  ///
  /// In en, this message translates to:
  /// **'Software'**
  String get softwareTitle;

  /// No description provided for @softwareText.
  ///
  /// In en, this message translates to:
  /// **'Built with Flutter. Maps with flutter_map and OpenStreetMap (© OpenStreetMap contributors).'**
  String get softwareText;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licenses;

  /// No description provided for @passed.
  ///
  /// In en, this message translates to:
  /// **'Gone by'**
  String get passed;

  /// No description provided for @passedAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String passedAgo(int minutes);

  /// No description provided for @passedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get passedJustNow;

  /// No description provided for @oneWentByAgo.
  ///
  /// In en, this message translates to:
  /// **'one went by {minutes} min ago'**
  String oneWentByAgo(int minutes);

  /// No description provided for @oneWentByNow.
  ///
  /// In en, this message translates to:
  /// **'one just went by'**
  String get oneWentByNow;

  /// No description provided for @updatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updatesTitle;

  /// No description provided for @updateAutoCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates automatically'**
  String get updateAutoCheck;

  /// No description provided for @updateAutoCheckSub.
  ///
  /// In en, this message translates to:
  /// **'At each start, on the app\'s GitHub page'**
  String get updateAutoCheckSub;

  /// No description provided for @updateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckNow;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get updateUpToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateInstall;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updateChecking;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update… {percent}%'**
  String updateDownloading(int percent);

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing the update…'**
  String get updateInstalling;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates'**
  String get updateCheckFailed;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update didn\'t install. Try again.'**
  String get updateFailed;

  /// No description provided for @updateAllowInstalls.
  ///
  /// In en, this message translates to:
  /// **'Allow this app to install updates, then tap Update again.'**
  String get updateAllowInstalls;

  /// No description provided for @updatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Buses de Salamanca was updated'**
  String get updatedTitle;

  /// No description provided for @updatedText.
  ///
  /// In en, this message translates to:
  /// **'Now on version {version}. Tap to open.'**
  String updatedText(String version);

  /// No description provided for @updatesChannel.
  ///
  /// In en, this message translates to:
  /// **'App updates'**
  String get updatesChannel;

  /// No description provided for @lookTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get lookTitle;

  /// No description provided for @lookClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get lookClassic;

  /// No description provided for @lookClassicSub.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap\'s colours, light or dark like your phone'**
  String get lookClassicSub;

  /// No description provided for @lookWestern.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get lookWestern;

  /// No description provided for @lookWesternSub.
  ///
  /// In en, this message translates to:
  /// **'An old map of the Wild West, with horse-drawn wagons'**
  String get lookWesternSub;

  /// No description provided for @lookSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get lookSpace;

  /// No description provided for @lookSpaceSub.
  ///
  /// In en, this message translates to:
  /// **'A star chart of the city, with buses as rockets'**
  String get lookSpaceSub;

  /// No description provided for @lookMine.
  ///
  /// In en, this message translates to:
  /// **'Mine carts'**
  String get lookMine;

  /// No description provided for @lookMineSub.
  ///
  /// In en, this message translates to:
  /// **'Tunnels and rails underground, with buses as mine carts'**
  String get lookMineSub;

  /// No description provided for @lookPixel.
  ///
  /// In en, this message translates to:
  /// **'Pixel'**
  String get lookPixel;

  /// No description provided for @lookPixelSub.
  ///
  /// In en, this message translates to:
  /// **'A retro game world in big pixels, with pixel buses'**
  String get lookPixelSub;

  /// No description provided for @lookCyberpunk.
  ///
  /// In en, this message translates to:
  /// **'Cyberpunk'**
  String get lookCyberpunk;

  /// No description provided for @lookCyberpunkSub.
  ///
  /// In en, this message translates to:
  /// **'Neon streets at night, with buses as hover cars'**
  String get lookCyberpunkSub;

  /// No description provided for @lookSeasons.
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get lookSeasons;

  /// No description provided for @lookSeasonsSub.
  ///
  /// In en, this message translates to:
  /// **'Changes with the time of year; it\'s {season} now'**
  String lookSeasonsSub(String season);

  /// No description provided for @seasonSpring.
  ///
  /// In en, this message translates to:
  /// **'spring'**
  String get seasonSpring;

  /// No description provided for @seasonSummer.
  ///
  /// In en, this message translates to:
  /// **'summer'**
  String get seasonSummer;

  /// No description provided for @seasonAutumn.
  ///
  /// In en, this message translates to:
  /// **'autumn'**
  String get seasonAutumn;

  /// No description provided for @seasonWinter.
  ///
  /// In en, this message translates to:
  /// **'winter'**
  String get seasonWinter;

  /// No description provided for @lookAtlantis.
  ///
  /// In en, this message translates to:
  /// **'Atlantis'**
  String get lookAtlantis;

  /// No description provided for @lookAtlantisSub.
  ///
  /// In en, this message translates to:
  /// **'A sunken city under the sea, with buses as submarines'**
  String get lookAtlantisSub;

  /// No description provided for @lookChristmas.
  ///
  /// In en, this message translates to:
  /// **'Christmas'**
  String get lookChristmas;

  /// No description provided for @lookChristmasSub.
  ///
  /// In en, this message translates to:
  /// **'A snowy town at night with fairy lights, and buses as reindeer sleighs'**
  String get lookChristmasSub;

  /// No description provided for @lookHalloween.
  ///
  /// In en, this message translates to:
  /// **'Halloween'**
  String get lookHalloween;

  /// No description provided for @lookHalloweenSub.
  ///
  /// In en, this message translates to:
  /// **'A haunted town under the moon, with buses as pumpkin coaches'**
  String get lookHalloweenSub;

  /// No description provided for @lookLegend.
  ///
  /// In en, this message translates to:
  /// **'Legend'**
  String get lookLegend;

  /// No description provided for @lookLegendSub.
  ///
  /// In en, this message translates to:
  /// **'A hero\'s land of meadows and forests, with buses as fairies'**
  String get lookLegendSub;

  /// No description provided for @animationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Animations'**
  String get animationsTitle;

  /// No description provided for @animationsSub.
  ///
  /// In en, this message translates to:
  /// **'Snow, falling leaves and other movement on the maps. Turning them off saves battery'**
  String get animationsSub;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
