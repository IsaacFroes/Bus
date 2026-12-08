// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tabFavorites => 'Favoritos';

  @override
  String get tabNearby => 'Cerca';

  @override
  String get tabLines => 'Líneas';

  @override
  String get tabMap => 'Mapa';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get refresh => 'Actualizar';

  @override
  String get retry => 'Reintentar';

  @override
  String get undo => 'Deshacer';

  @override
  String get ok => 'Aceptar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get myLocation => 'Mi ubicación';

  @override
  String stopNumber(String ref) {
    return 'Parada $ref';
  }

  @override
  String lineNumber(String ref) {
    return 'Línea $ref';
  }

  @override
  String get addFavorite => 'Añadir a favoritos';

  @override
  String get removeFavorite => 'Quitar de favoritos';

  @override
  String get couldNotLoad => 'No se pudieron cargar los datos';

  @override
  String get errTimeout => 'El servidor tardó demasiado en responder';

  @override
  String get errOffline => 'Sin conexión con el servidor de autobuses';

  @override
  String errServer(int code) {
    return 'Error del servidor ($code)';
  }

  @override
  String get errNoData =>
      'El servidor de autobuses no está enviando datos ahora mismo';

  @override
  String get errNoStops => 'No hay paradas disponibles ahora mismo';

  @override
  String get outageTitle =>
      'El servidor de autobuses no está enviando datos en directo';

  @override
  String get outageBody =>
      'Las líneas, paradas y horarios siguen funcionando. Los tiempos de llegada volverán cuando vuelva el servidor.';

  @override
  String get locServicesOff => 'La ubicación está desactivada';

  @override
  String get locDenied => 'Se denegó el permiso de ubicación';

  @override
  String get locOutside => 'Parece que estás fuera de Salamanca';

  @override
  String get locFailed => 'No se pudo obtener tu ubicación';

  @override
  String pickSpotHint(String problem) {
    return '$problem. Toca el mapa para elegir un punto.';
  }

  @override
  String get etaArriving => 'Llegando';

  @override
  String etaIn(int minutes) {
    return 'en $minutes min';
  }

  @override
  String etaAt(String time) {
    return 'a las $time';
  }

  @override
  String get etaNow => 'ahora';

  @override
  String get onTime => 'puntual';

  @override
  String minLate(int minutes) {
    return '$minutes min de retraso';
  }

  @override
  String minEarly(int minutes) {
    return '$minutes min adelantado';
  }

  @override
  String usuallyEarly(int minutes) {
    return 'suele pasar $minutes min antes';
  }

  @override
  String usuallyLate(int minutes) {
    return 'suele pasar $minutes min después';
  }

  @override
  String walk(int minutes) {
    return '$minutes min a pie';
  }

  @override
  String get today => 'hoy';

  @override
  String get tomorrow => 'mañana';

  @override
  String away(String distance) {
    return 'a $distance';
  }

  @override
  String minutesSpan(int minutes) {
    return '$minutes min';
  }

  @override
  String get atTheStop => 'En la parada';

  @override
  String get scheduled => 'Programado';

  @override
  String get followingInNotifications => 'Siguiendo en notificaciones';

  @override
  String thenEta(String eta) {
    return 'luego $eta';
  }

  @override
  String thenEtaScheduled(String eta) {
    return 'luego $eta (programado)';
  }

  @override
  String noBusesIn(String span) {
    return 'No hay autobuses en los próximos $span';
  }

  @override
  String get linesLabel => 'Líneas: ';

  @override
  String notInNext(String span) {
    return 'Ninguno en los próximos $span: ';
  }

  @override
  String removedStop(String name) {
    return 'Quitada $name';
  }

  @override
  String widgetUpdated(String time) {
    return 'Actualizado $time';
  }

  @override
  String get widgetPickTitle => 'Paradas en este widget';

  @override
  String get widgetAllFavorites => 'Todos los favoritos';

  @override
  String get widgetOftenNote =>
      'Se actualiza cada minuto. Permite \"Alarmas y recordatorios\" para que se actualice cada 30 segundos.';

  @override
  String get widgetAllow => 'Permitir';

  @override
  String get noFavoritesTitle => 'Aún no tienes paradas favoritas';

  @override
  String get noFavoritesBody =>
      'Toca la estrella de cualquier parada para ver aquí sus próximos autobuses.';

  @override
  String get stopsNearby => 'Paradas cercanas';

  @override
  String get browseLines => 'Ver líneas';

  @override
  String updatedEvery(String time, int seconds) {
    return 'Actualizado $time · se actualiza cada $seconds s';
  }

  @override
  String get updateFailedOlder =>
      'Error al actualizar, mostrando datos anteriores';

  @override
  String updateFailedFrom(String time) {
    return 'Error al actualizar · datos de las $time';
  }

  @override
  String get pickedPointNotice =>
      'Mostrando paradas alrededor del punto elegido en el mapa';

  @override
  String get findingStops => 'Buscando paradas cerca de ti…';

  @override
  String get metroStopsHeader => 'Paradas metropolitanas · solo horario';

  @override
  String get dayLines => 'Líneas diurnas';

  @override
  String get nightLines => 'Líneas nocturnas';

  @override
  String get specialServices => 'Servicios especiales';

  @override
  String get specialServicesSub => 'Eventos, ferias y rutas de temporada';

  @override
  String get liveMap => 'Mapa en directo';

  @override
  String get showLines => 'Mostrar líneas';

  @override
  String linesCount(int count) {
    return 'Líneas: $count';
  }

  @override
  String get showAllLines => 'Mostrar todas las líneas';

  @override
  String busesLive(int count) {
    return '$count autobuses en directo';
  }

  @override
  String get zoomForStops => 'Acerca el mapa para ver las paradas';

  @override
  String get clear => 'Borrar';

  @override
  String get apply => 'Aplicar';

  @override
  String get osmContributors => 'Colaboradores de OpenStreetMap';

  @override
  String get northLocked => 'Norte fijo · toca para permitir girar';

  @override
  String get northLock => 'Orientar al norte y fijar';

  @override
  String get searchStops => 'Buscar paradas';

  @override
  String get searchHint => 'Nombre o número de parada';

  @override
  String get searchEmpty => 'Escribe una calle o un número de parada';

  @override
  String searchNoMatch(String query) {
    return 'Ninguna parada coincide con «$query»';
  }

  @override
  String toDestination(String destination) {
    return 'Hacia $destination';
  }

  @override
  String lineSummaryBoth(int stops, int buses) {
    return '$stops paradas (ambos sentidos) · $buses autobuses en servicio';
  }

  @override
  String lineSummaryDir(String direction, int stops, int buses) {
    return '$direction · $stops paradas · $buses autobuses en servicio';
  }

  @override
  String get otherStops => 'Otras paradas de esta línea';

  @override
  String stoppedFollowing(String line) {
    return 'Has dejado de seguir el autobús $line';
  }

  @override
  String followingBus(String line) {
    return 'Siguiendo el autobús $line en tus notificaciones';
  }

  @override
  String get allowNotifications =>
      'Permite las notificaciones para seguir autobuses';

  @override
  String get followAndroidOnly =>
      'Seguir autobuses en notificaciones funciona en móviles Android';

  @override
  String get noLiveArrivals => 'Sin llegadas en directo por ahora';

  @override
  String get liveReachNote =>
      'Los tiempos en directo solo llegan hasta ahí; la pantalla de la parada puede mostrar autobuses posteriores.';

  @override
  String get all => 'Todas';

  @override
  String liveReachSchedule(String span) {
    return 'Los tiempos en directo llegan a $span; los grises son del horario';
  }

  @override
  String liveReach(String span) {
    return 'Los tiempos en directo llegan a $span';
  }

  @override
  String get holdToFollow =>
      'Mantén pulsado un autobús para seguirlo en tus notificaciones';

  @override
  String noBusesOfLineIn(String span) {
    return 'No hay autobuses de esta línea en los próximos $span';
  }

  @override
  String get allArrivals => 'Todas las llegadas';

  @override
  String get serviceWeekdays => 'Laborables';

  @override
  String get serviceSchoolDays => 'Días lectivos';

  @override
  String get serviceNoSchool => 'Laborables no lectivos';

  @override
  String get serviceSaturdays => 'Sábados';

  @override
  String get serviceSundays => 'Domingos y festivos';

  @override
  String fromPlace(String place) {
    return 'Desde $place';
  }

  @override
  String nextDeparturesFrom(String place) {
    return 'Próximas salidas desde $place';
  }

  @override
  String estimatedArrivalsAt(String stop) {
    return 'Llegadas estimadas en $stop';
  }

  @override
  String showDeparturesFrom(String place) {
    return 'Ver salidas desde $place';
  }

  @override
  String get noDeparturesWeek => 'Sin salidas en la próxima semana';

  @override
  String get metroTimetableNote =>
      'Salidas programadas; esta línea no tiene seguimiento en directo. Toca una parada para ver la hora estimada de llegada.';

  @override
  String get metroEstimateNote =>
      'Estimado a partir del horario y la distancia por el recorrido, a una velocidad media. El tráfico y las variantes de parada pueden cambiarlo.';

  @override
  String timetableDeparturesFrom(String place) {
    return 'Horario · salidas desde $place';
  }

  @override
  String dayToday(String day) {
    return '$day (hoy)';
  }

  @override
  String get noServiceToday => 'Sin servicio hoy.';

  @override
  String get schoolDaysNote =>
      'Los días lectivos se estiman según el calendario escolar habitual de Castilla y León.';

  @override
  String get stopsHeader => 'Paradas';

  @override
  String timetableFrom(String operator) {
    return 'Horario de $operator';
  }

  @override
  String publishedOn(String date) {
    return ', publicado el $date';
  }

  @override
  String checkSourceForChanges(String source) {
    return ' Consulta $source por si hay cambios.';
  }

  @override
  String get stopLocationsOsm =>
      ' Ubicación de paradas © colaboradores de OpenStreetMap.';

  @override
  String get noDepartures => 'Sin salidas';

  @override
  String get locationNotOnMap => 'Ubicación no disponible en el mapa';

  @override
  String get live => 'En directo';

  @override
  String get metroStopEstimated =>
      'Parada metropolitana · estimado según el horario';

  @override
  String get noBusesSoon => 'Sin autobuses próximamente';

  @override
  String approxAtIn(String time, int minutes) {
    return '≈ $time (en $minutes min)';
  }

  @override
  String approxAt(String time) {
    return '≈ $time';
  }

  @override
  String get thenJoin => ', luego ';

  @override
  String get metroLines => 'Líneas metropolitanas';

  @override
  String get timetablesOnly => 'Solo horarios, sin tiempos en directo';

  @override
  String get avanzaNoSoon => 'Avanza · sin salidas próximamente';

  @override
  String avanzaNext(String place, String time) {
    return 'Avanza · próxima desde $place $time';
  }

  @override
  String get notifChipNow => 'Ya';

  @override
  String notifDue(String time) {
    return 'prevista $time';
  }

  @override
  String notifNoUpdate(String time) {
    return 'sin actualizar desde $time';
  }

  @override
  String get notifStopFollowing => 'Dejar de seguir';

  @override
  String notifReached(String line, String stop) {
    return 'El autobús $line ha llegado a $stop';
  }

  @override
  String notifHeadingTo(String destination) {
    return 'Con destino $destination';
  }

  @override
  String notifLost(String line) {
    return 'Se perdió el rastro del autobús $line';
  }

  @override
  String notifLostText(String stop) {
    return 'Ya no aparece en $stop';
  }

  @override
  String get notifTooLongText => 'Seguido durante 2 horas';

  @override
  String get notifChannel => 'Autobuses seguidos';

  @override
  String get notifChannelDesc =>
      'Hora de llegada y distancia de los autobuses que sigues';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Como el teléfono';

  @override
  String get scheduledTimesTitle => 'Mostrar horarios programados';

  @override
  String get scheduledTimesSub =>
      'Añade autobuses programados donde no llegan o no hay tiempos en directo';

  @override
  String timetableValidUntil(String date) {
    return 'Horario válido hasta el $date';
  }

  @override
  String timetableExpired(String date) {
    return 'El horario caducó el $date';
  }

  @override
  String get exportFavorites => 'Exportar favoritos';

  @override
  String get exportFavoritesSub => 'Comparte o copia tus paradas favoritas';

  @override
  String get importFavorites => 'Importar favoritos';

  @override
  String get importFavoritesSub => 'Pega una lista exportada desde esta app';

  @override
  String favoritesExportText(String stops) {
    return 'Favoritos de Buses de Salamanca: $stops';
  }

  @override
  String get noFavoritesToExport => 'Aún no hay favoritos para exportar';

  @override
  String get copy => 'Copiar';

  @override
  String get share => 'Compartir';

  @override
  String get copied => 'Copiado';

  @override
  String get importHint => 'Pega aquí la lista';

  @override
  String get importAdd => 'Añadir';

  @override
  String get importReplace => 'Reemplazar';

  @override
  String importFound(String stops) {
    return 'Paradas encontradas: $stops';
  }

  @override
  String get importNone => 'No se encontraron números de parada';

  @override
  String importDone(int count) {
    return 'Favoritos: $count';
  }

  @override
  String get about => 'Acerca de';

  @override
  String version(String version) {
    return 'Versión $version';
  }

  @override
  String get author => 'Autor';

  @override
  String get unofficial =>
      'App no oficial, sin relación con Salamanca de Transportes, Avanza ni el Ministerio de Transportes.';

  @override
  String get aiDisclaimerTitle => 'Hecha con IA';

  @override
  String get aiDisclaimer =>
      'Esta app se escribió con la ayuda de un asistente de IA (Claude, de Anthropic). Los tiempos, recorridos y estimaciones pueden fallar: si es importante, mira la pantalla de la parada.';

  @override
  String get dataSources => 'Fuentes de datos';

  @override
  String get sourceLive =>
      'Tiempos y posiciones en directo: Salamanca de Transportes.';

  @override
  String get sourceTimetable =>
      'Horarios programados: horario oficial del Punto de Acceso Nacional (nap.transportes.gob.es), procesado para esta app.';

  @override
  String get sourceMetro => 'Horarios metropolitanos: Avanza.';

  @override
  String get softwareTitle => 'Software';

  @override
  String get softwareText =>
      'Hecha con Flutter. Mapas con flutter_map y OpenStreetMap (© colaboradores de OpenStreetMap).';

  @override
  String get licenses => 'Licencias de código abierto';

  @override
  String get passed => 'Ya pasó';

  @override
  String passedAgo(int minutes) {
    return 'hace $minutes min';
  }

  @override
  String get passedJustNow => 'Ahora mismo';

  @override
  String oneWentByAgo(int minutes) {
    return 'pasó uno hace $minutes min';
  }

  @override
  String get oneWentByNow => 'acaba de pasar uno';

  @override
  String get updatesTitle => 'Actualizaciones';

  @override
  String get updateAutoCheck => 'Buscar actualizaciones automáticamente';

  @override
  String get updateAutoCheckSub => 'Al abrir la app, en su página de GitHub';

  @override
  String get updateCheckNow => 'Buscar ahora';

  @override
  String get updateUpToDate => 'Al día';

  @override
  String updateAvailable(String version) {
    return 'La versión $version está disponible';
  }

  @override
  String get updateInstall => 'Actualizar';

  @override
  String get updateLater => 'Más tarde';

  @override
  String get updateChecking => 'Buscando actualizaciones…';

  @override
  String updateDownloading(int percent) {
    return 'Descargando la actualización… $percent %';
  }

  @override
  String get updateInstalling => 'Instalando la actualización…';

  @override
  String get updateCheckFailed => 'No se pudo buscar actualizaciones';

  @override
  String get updateFailed =>
      'La actualización no se instaló. Inténtalo de nuevo.';

  @override
  String get updateAllowInstalls =>
      'Permite que esta app instale actualizaciones y vuelve a tocar Actualizar.';

  @override
  String get updatedTitle => 'Buses de Salamanca se ha actualizado';

  @override
  String updatedText(String version) {
    return 'Ahora en la versión $version. Toca para abrir.';
  }

  @override
  String get updatesChannel => 'Actualizaciones de la app';

  @override
  String get lookTitle => 'Tema';

  @override
  String get lookClassic => 'Clásico';

  @override
  String get lookClassicSub =>
      'Los colores de OpenStreetMap, claro u oscuro como el móvil';

  @override
  String get lookWestern => 'Oeste';

  @override
  String get lookWesternSub =>
      'Un mapa antiguo del Lejano Oeste, con carretas de caballos';

  @override
  String get lookSpace => 'Espacio';

  @override
  String get lookSpaceSub =>
      'Una carta estelar de la ciudad, con cohetes en vez de autobuses';

  @override
  String get lookMine => 'Vagonetas';

  @override
  String get lookMineSub =>
      'Túneles y raíles bajo tierra, con vagonetas en vez de autobuses';

  @override
  String get lookPixel => 'Píxel';

  @override
  String get lookPixelSub =>
      'Un mundo de videojuego retro en píxeles grandes, con autobuses pixelados';

  @override
  String get lookCyberpunk => 'Cyberpunk';

  @override
  String get lookCyberpunkSub =>
      'Calles de neón de noche, con coches flotantes en vez de autobuses';

  @override
  String get lookSeasons => 'Estaciones';

  @override
  String lookSeasonsSub(String season) {
    return 'Cambia con la época del año; ahora es $season';
  }

  @override
  String get seasonSpring => 'primavera';

  @override
  String get seasonSummer => 'verano';

  @override
  String get seasonAutumn => 'otoño';

  @override
  String get seasonWinter => 'invierno';

  @override
  String get lookAtlantis => 'Atlántida';

  @override
  String get lookAtlantisSub =>
      'Una ciudad hundida bajo el mar, con submarinos en vez de autobuses';

  @override
  String get lookChristmas => 'Navidad';

  @override
  String get lookChristmasSub =>
      'Un pueblo nevado de noche con luces de Navidad, y trineos de renos en vez de autobuses';

  @override
  String get lookHalloween => 'Halloween';

  @override
  String get lookHalloweenSub =>
      'Una ciudad embrujada bajo la luna, con carrozas de calabaza en vez de autobuses';

  @override
  String get lookLegend => 'Leyenda';

  @override
  String get lookLegendSub =>
      'Una tierra de héroes, de praderas y bosques, con hadas en vez de autobuses';

  @override
  String get animationsTitle => 'Animaciones';

  @override
  String get animationsSub =>
      'Nieve, hojas que caen y otros movimientos en los mapas. Desactivarlas ahorra batería';
}
