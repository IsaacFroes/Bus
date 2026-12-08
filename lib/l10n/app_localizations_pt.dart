// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get tabFavorites => 'Favoritos';

  @override
  String get tabNearby => 'Perto';

  @override
  String get tabLines => 'Linhas';

  @override
  String get tabMap => 'Mapa';

  @override
  String get tabSettings => 'Configurações';

  @override
  String get refresh => 'Atualizar';

  @override
  String get retry => 'Tentar de novo';

  @override
  String get undo => 'Desfazer';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancelar';

  @override
  String get myLocation => 'Minha localização';

  @override
  String stopNumber(String ref) {
    return 'Parada $ref';
  }

  @override
  String lineNumber(String ref) {
    return 'Linha $ref';
  }

  @override
  String get addFavorite => 'Adicionar aos favoritos';

  @override
  String get removeFavorite => 'Remover dos favoritos';

  @override
  String get couldNotLoad => 'Não foi possível carregar os dados';

  @override
  String get errTimeout => 'O servidor demorou demais para responder';

  @override
  String get errOffline => 'Sem conexão com o servidor de ônibus';

  @override
  String errServer(int code) {
    return 'Erro do servidor ($code)';
  }

  @override
  String get errNoData => 'O servidor de ônibus não está enviando dados agora';

  @override
  String get errNoStops => 'Nenhuma parada disponível agora';

  @override
  String get outageTitle =>
      'O servidor de ônibus não está enviando dados ao vivo';

  @override
  String get outageBody =>
      'Linhas, paradas e horários continuam funcionando. Os tempos de chegada voltam quando o servidor voltar.';

  @override
  String get locServicesOff => 'A localização está desativada';

  @override
  String get locDenied => 'A permissão de localização foi negada';

  @override
  String get locOutside => 'Parece que você está fora de Salamanca';

  @override
  String get locFailed => 'Não foi possível obter sua localização';

  @override
  String pickSpotHint(String problem) {
    return '$problem. Toque no mapa para escolher um ponto.';
  }

  @override
  String get etaArriving => 'Chegando';

  @override
  String etaIn(int minutes) {
    return 'em $minutes min';
  }

  @override
  String etaAt(String time) {
    return 'às $time';
  }

  @override
  String get etaNow => 'agora';

  @override
  String get onTime => 'no horário';

  @override
  String minLate(int minutes) {
    return '$minutes min atrasado';
  }

  @override
  String minEarly(int minutes) {
    return '$minutes min adiantado';
  }

  @override
  String usuallyEarly(int minutes) {
    return 'costuma passar $minutes min antes';
  }

  @override
  String usuallyLate(int minutes) {
    return 'costuma passar $minutes min depois';
  }

  @override
  String walk(int minutes) {
    return '$minutes min a pé';
  }

  @override
  String get today => 'hoje';

  @override
  String get tomorrow => 'amanhã';

  @override
  String away(String distance) {
    return 'a $distance';
  }

  @override
  String minutesSpan(int minutes) {
    return '$minutes min';
  }

  @override
  String get atTheStop => 'Na parada';

  @override
  String get scheduled => 'Programado';

  @override
  String get followingInNotifications => 'Acompanhando nas notificações';

  @override
  String thenEta(String eta) {
    return 'depois $eta';
  }

  @override
  String thenEtaScheduled(String eta) {
    return 'depois $eta (programado)';
  }

  @override
  String noBusesIn(String span) {
    return 'Nenhum ônibus nos próximos $span';
  }

  @override
  String get linesLabel => 'Linhas: ';

  @override
  String notInNext(String span) {
    return 'Nenhum nos próximos $span: ';
  }

  @override
  String removedStop(String name) {
    return 'Removida $name';
  }

  @override
  String widgetUpdated(String time) {
    return 'Atualizado $time';
  }

  @override
  String get widgetPickTitle => 'Paradas neste widget';

  @override
  String get widgetAllFavorites => 'Todos os favoritos';

  @override
  String get widgetOftenNote =>
      'Atualiza a cada minuto. Permita \"Alarmes e lembretes\" para atualizar a cada 30 segundos.';

  @override
  String get widgetAllow => 'Permitir';

  @override
  String get noFavoritesTitle => 'Ainda não há paradas favoritas';

  @override
  String get noFavoritesBody =>
      'Toque na estrela de qualquer parada para ver aqui os próximos ônibus.';

  @override
  String get stopsNearby => 'Paradas próximas';

  @override
  String get browseLines => 'Ver linhas';

  @override
  String updatedEvery(String time, int seconds) {
    return 'Atualizado $time · atualiza a cada $seconds s';
  }

  @override
  String get updateFailedOlder =>
      'Falha ao atualizar, mostrando dados anteriores';

  @override
  String updateFailedFrom(String time) {
    return 'Falha ao atualizar · dados das $time';
  }

  @override
  String get pickedPointNotice =>
      'Mostrando paradas ao redor do ponto escolhido no mapa';

  @override
  String get findingStops => 'Procurando paradas perto de você…';

  @override
  String get metroStopsHeader => 'Paradas metropolitanas · só horário';

  @override
  String get dayLines => 'Linhas diurnas';

  @override
  String get nightLines => 'Linhas noturnas';

  @override
  String get specialServices => 'Serviços especiais';

  @override
  String get specialServicesSub => 'Eventos, feiras e rotas sazonais';

  @override
  String get liveMap => 'Mapa ao vivo';

  @override
  String get showLines => 'Mostrar linhas';

  @override
  String linesCount(int count) {
    return 'Linhas: $count';
  }

  @override
  String get showAllLines => 'Mostrar todas as linhas';

  @override
  String busesLive(int count) {
    return '$count ônibus ao vivo';
  }

  @override
  String get zoomForStops => 'Aproxime o mapa para ver as paradas';

  @override
  String get clear => 'Limpar';

  @override
  String get apply => 'Aplicar';

  @override
  String get osmContributors => 'Colaboradores do OpenStreetMap';

  @override
  String get northLocked => 'Norte fixo · toque para permitir girar';

  @override
  String get northLock => 'Orientar para o norte e fixar';

  @override
  String get searchStops => 'Buscar paradas';

  @override
  String get searchHint => 'Nome ou número da parada';

  @override
  String get searchEmpty => 'Digite uma rua ou um número de parada';

  @override
  String searchNoMatch(String query) {
    return 'Nenhuma parada corresponde a \"$query\"';
  }

  @override
  String toDestination(String destination) {
    return 'Para $destination';
  }

  @override
  String lineSummaryBoth(int stops, int buses) {
    return '$stops paradas (ambos sentidos) · $buses ônibus em serviço';
  }

  @override
  String lineSummaryDir(String direction, int stops, int buses) {
    return '$direction · $stops paradas · $buses ônibus em serviço';
  }

  @override
  String get otherStops => 'Outras paradas desta linha';

  @override
  String stoppedFollowing(String line) {
    return 'Você parou de acompanhar o ônibus $line';
  }

  @override
  String followingBus(String line) {
    return 'Acompanhando o ônibus $line nas suas notificações';
  }

  @override
  String get allowNotifications =>
      'Permita as notificações para acompanhar ônibus';

  @override
  String get followAndroidOnly =>
      'Acompanhar ônibus nas notificações funciona em celulares Android';

  @override
  String get noLiveArrivals => 'Sem chegadas ao vivo por enquanto';

  @override
  String get liveReachNote =>
      'Os tempos ao vivo só chegam até aí; a tela da parada pode mostrar ônibus posteriores.';

  @override
  String get all => 'Todas';

  @override
  String liveReachSchedule(String span) {
    return 'Os tempos ao vivo chegam a $span; os cinzas são do horário';
  }

  @override
  String liveReach(String span) {
    return 'Os tempos ao vivo chegam a $span';
  }

  @override
  String get holdToFollow =>
      'Toque e segure um ônibus para acompanhá-lo nas notificações';

  @override
  String noBusesOfLineIn(String span) {
    return 'Nenhum ônibus desta linha nos próximos $span';
  }

  @override
  String get allArrivals => 'Todas as chegadas';

  @override
  String get serviceWeekdays => 'Dias úteis';

  @override
  String get serviceSchoolDays => 'Dias letivos';

  @override
  String get serviceNoSchool => 'Dias úteis sem aulas';

  @override
  String get serviceSaturdays => 'Sábados';

  @override
  String get serviceSundays => 'Domingos e feriados';

  @override
  String fromPlace(String place) {
    return 'De $place';
  }

  @override
  String nextDeparturesFrom(String place) {
    return 'Próximas partidas de $place';
  }

  @override
  String estimatedArrivalsAt(String stop) {
    return 'Chegadas estimadas em $stop';
  }

  @override
  String showDeparturesFrom(String place) {
    return 'Ver partidas de $place';
  }

  @override
  String get noDeparturesWeek => 'Sem partidas na próxima semana';

  @override
  String get metroTimetableNote =>
      'Partidas programadas; esta linha não tem acompanhamento ao vivo. Toque numa parada para ver a hora estimada de chegada.';

  @override
  String get metroEstimateNote =>
      'Estimado a partir do horário e da distância pelo percurso, a uma velocidade média. O trânsito e variantes de parada podem alterá-lo.';

  @override
  String timetableDeparturesFrom(String place) {
    return 'Horário · partidas de $place';
  }

  @override
  String dayToday(String day) {
    return '$day (hoje)';
  }

  @override
  String get noServiceToday => 'Sem serviço hoje.';

  @override
  String get schoolDaysNote =>
      'Os dias letivos são estimados pelo calendário escolar habitual de Castilla y León.';

  @override
  String get stopsHeader => 'Paradas';

  @override
  String timetableFrom(String operator) {
    return 'Horário de $operator';
  }

  @override
  String publishedOn(String date) {
    return ', publicado em $date';
  }

  @override
  String checkSourceForChanges(String source) {
    return ' Consulte $source para ver alterações.';
  }

  @override
  String get stopLocationsOsm =>
      ' Localização das paradas © colaboradores do OpenStreetMap.';

  @override
  String get noDepartures => 'Sem partidas';

  @override
  String get locationNotOnMap => 'Localização não disponível no mapa';

  @override
  String get live => 'Ao vivo';

  @override
  String get metroStopEstimated =>
      'Parada metropolitana · estimado pelo horário';

  @override
  String get noBusesSoon => 'Sem ônibus em breve';

  @override
  String approxAtIn(String time, int minutes) {
    return '≈ $time (em $minutes min)';
  }

  @override
  String approxAt(String time) {
    return '≈ $time';
  }

  @override
  String get thenJoin => ', depois ';

  @override
  String get metroLines => 'Linhas metropolitanas';

  @override
  String get timetablesOnly => 'Só horários, sem tempos ao vivo';

  @override
  String get avanzaNoSoon => 'Avanza · sem partidas em breve';

  @override
  String avanzaNext(String place, String time) {
    return 'Avanza · próxima de $place $time';
  }

  @override
  String get notifChipNow => 'Agora';

  @override
  String notifDue(String time) {
    return 'prevista $time';
  }

  @override
  String notifNoUpdate(String time) {
    return 'sem atualização desde $time';
  }

  @override
  String get notifStopFollowing => 'Parar de acompanhar';

  @override
  String notifReached(String line, String stop) {
    return 'O ônibus $line chegou a $stop';
  }

  @override
  String notifHeadingTo(String destination) {
    return 'Com destino a $destination';
  }

  @override
  String notifLost(String line) {
    return 'Perdemos o rastro do ônibus $line';
  }

  @override
  String notifLostText(String stop) {
    return 'Já não aparece em $stop';
  }

  @override
  String get notifTooLongText => 'Acompanhado por 2 horas';

  @override
  String get notifChannel => 'Ônibus acompanhados';

  @override
  String get notifChannelDesc =>
      'Hora de chegada e distância dos ônibus que você acompanha';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Igual ao celular';

  @override
  String get scheduledTimesTitle => 'Mostrar horários programados';

  @override
  String get scheduledTimesSub =>
      'Adiciona ônibus programados onde os tempos ao vivo não chegam ou não existem';

  @override
  String timetableValidUntil(String date) {
    return 'Horário válido até $date';
  }

  @override
  String timetableExpired(String date) {
    return 'O horário expirou em $date';
  }

  @override
  String get exportFavorites => 'Exportar favoritos';

  @override
  String get exportFavoritesSub =>
      'Compartilhe ou copie suas paradas favoritas';

  @override
  String get importFavorites => 'Importar favoritos';

  @override
  String get importFavoritesSub => 'Cole uma lista exportada deste app';

  @override
  String favoritesExportText(String stops) {
    return 'Favoritos do Buses de Salamanca: $stops';
  }

  @override
  String get noFavoritesToExport => 'Ainda não há favoritos para exportar';

  @override
  String get copy => 'Copiar';

  @override
  String get share => 'Compartilhar';

  @override
  String get copied => 'Copiado';

  @override
  String get importHint => 'Cole a lista aqui';

  @override
  String get importAdd => 'Adicionar';

  @override
  String get importReplace => 'Substituir';

  @override
  String importFound(String stops) {
    return 'Paradas encontradas: $stops';
  }

  @override
  String get importNone => 'Nenhum número de parada encontrado';

  @override
  String importDone(int count) {
    return 'Favoritos: $count';
  }

  @override
  String get about => 'Sobre';

  @override
  String version(String version) {
    return 'Versão $version';
  }

  @override
  String get author => 'Autor';

  @override
  String get unofficial =>
      'App não oficial, sem vínculo com a Salamanca de Transportes, a Avanza ou o Ministério dos Transportes.';

  @override
  String get aiDisclaimerTitle => 'Feito com IA';

  @override
  String get aiDisclaimer =>
      'Este app foi escrito com a ajuda de um assistente de IA (Claude, da Anthropic). Tempos, percursos e estimativas podem estar errados: quando for importante, confira a tela da parada.';

  @override
  String get dataSources => 'Fontes de dados';

  @override
  String get sourceLive =>
      'Tempos e posições ao vivo: Salamanca de Transportes.';

  @override
  String get sourceTimetable =>
      'Horários programados: horário oficial do Ponto de Acesso Nacional da Espanha (nap.transportes.gob.es), processado para este app.';

  @override
  String get sourceMetro => 'Horários metropolitanos: Avanza.';

  @override
  String get softwareTitle => 'Software';

  @override
  String get softwareText =>
      'Feito com Flutter. Mapas com flutter_map e OpenStreetMap (© colaboradores do OpenStreetMap).';

  @override
  String get licenses => 'Licenças de código aberto';

  @override
  String get passed => 'Já passou';

  @override
  String passedAgo(int minutes) {
    return 'há $minutes min';
  }

  @override
  String get passedJustNow => 'Agora mesmo';

  @override
  String oneWentByAgo(int minutes) {
    return 'passou um há $minutes min';
  }

  @override
  String get oneWentByNow => 'acabou de passar um';

  @override
  String get updatesTitle => 'Atualizações';

  @override
  String get updateAutoCheck => 'Verificar atualizações automaticamente';

  @override
  String get updateAutoCheckSub => 'Ao abrir o app, na página dele no GitHub';

  @override
  String get updateCheckNow => 'Verificar agora';

  @override
  String get updateUpToDate => 'Atualizado';

  @override
  String updateAvailable(String version) {
    return 'A versão $version está disponível';
  }

  @override
  String get updateInstall => 'Atualizar';

  @override
  String get updateLater => 'Mais tarde';

  @override
  String get updateChecking => 'Verificando atualizações…';

  @override
  String updateDownloading(int percent) {
    return 'Baixando a atualização… $percent%';
  }

  @override
  String get updateInstalling => 'Instalando a atualização…';

  @override
  String get updateCheckFailed => 'Não foi possível verificar atualizações';

  @override
  String get updateFailed => 'A atualização não foi instalada. Tente de novo.';

  @override
  String get updateAllowInstalls =>
      'Permita que este app instale atualizações e toque em Atualizar de novo.';

  @override
  String get updatedTitle => 'O Buses de Salamanca foi atualizado';

  @override
  String updatedText(String version) {
    return 'Agora na versão $version. Toque para abrir.';
  }

  @override
  String get updatesChannel => 'Atualizações do app';

  @override
  String get lookTitle => 'Tema';

  @override
  String get lookClassic => 'Clássico';

  @override
  String get lookClassicSub =>
      'As cores do OpenStreetMap, claro ou escuro como o celular';

  @override
  String get lookWestern => 'Faroeste';

  @override
  String get lookWesternSub =>
      'Um mapa antigo do Velho Oeste, com carroças puxadas a cavalo';

  @override
  String get lookSpace => 'Espaço';

  @override
  String get lookSpaceSub =>
      'Um mapa estelar da cidade, com foguetes no lugar dos ônibus';

  @override
  String get lookMine => 'Vagonetes';

  @override
  String get lookMineSub =>
      'Túneis e trilhos subterrâneos, com vagonetes no lugar dos ônibus';

  @override
  String get lookPixel => 'Pixel';

  @override
  String get lookPixelSub =>
      'Um mundo de videogame retrô em pixels grandes, com ônibus de pixel';

  @override
  String get lookCyberpunk => 'Cyberpunk';

  @override
  String get lookCyberpunkSub =>
      'Ruas de neon à noite, com carros flutuantes no lugar dos ônibus';

  @override
  String get lookSeasons => 'Estações';

  @override
  String lookSeasonsSub(String season) {
    return 'Muda com a época do ano; agora é $season';
  }

  @override
  String get seasonSpring => 'primavera';

  @override
  String get seasonSummer => 'verão';

  @override
  String get seasonAutumn => 'outono';

  @override
  String get seasonWinter => 'inverno';

  @override
  String get lookAtlantis => 'Atlântida';

  @override
  String get lookAtlantisSub =>
      'Uma cidade submersa no fundo do mar, com submarinos no lugar dos ônibus';

  @override
  String get lookChristmas => 'Natal';

  @override
  String get lookChristmasSub =>
      'Uma cidade com neve à noite e luzes de Natal, com trenós de renas no lugar dos ônibus';

  @override
  String get lookHalloween => 'Halloween';

  @override
  String get lookHalloweenSub =>
      'Uma cidade assombrada sob a lua, com carruagens de abóbora no lugar dos ônibus';

  @override
  String get lookLegend => 'Lenda';

  @override
  String get lookLegendSub =>
      'Uma terra de heróis, de campos e florestas, com fadas no lugar dos ônibus';

  @override
  String get animationsTitle => 'Animações';

  @override
  String get animationsSub =>
      'Neve, folhas caindo e outros movimentos nos mapas. Desligá-las economiza bateria';
}
