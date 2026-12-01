import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import 'line_page.dart';
import 'metro_line_page.dart';

class LinesScreen extends StatelessWidget {
  const LinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lines')),
      body: CatalogGate(child: Builder(builder: (context) {
        final lines = AppScope.of(context).lines;
        List<BusLine> of(LineKind k) => lines.where((l) => l.kind == k).toList();
        final special = of(LineKind.special);
        return RefreshIndicator(
          onRefresh: AppScope.of(context, listen: false).refreshCatalog,
          child: ReadableWidth(child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const _Header('Day lines'),
              for (final l in of(LineKind.day)) _LineTile(l),
              const _Header('Night lines'),
              for (final l in of(LineKind.night)) _LineTile(l),
              const MetroLinesSection(),
              if (special.isNotEmpty)
                ExpansionTile(
                  title: const Text('Special services'),
                  subtitle: const Text('Events, fairs and seasonal routes'),
                  children: [for (final l in special) _LineTile(l)],
                ),
              const _DataSources(),
            ],
          )),
        );
      })),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

/// Where the data comes from; the timetable's licence requires the
/// "Powered by MITRAMS" credit with a link.
class _DataSources extends StatelessWidget {
  const _DataSources();

  static final _mitrams = Uri.parse('https://www.transportes.gob.es/');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final schedule = AppScope.of(context).schedule;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    String day(DateTime d) => '${d.day}/${d.month}/${d.year}';
    final expired = schedule != null && DateTime.now().isAfter(schedule.validTo.add(const Duration(days: 1)));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Data sources', style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        Text('Live times and positions: Salamanca de Transportes. Unofficial app, not affiliated with the operator.',
            style: muted),
        if (schedule != null) ...[
          const SizedBox(height: 4),
          Text(
            "Scheduled times: official timetable from Spain's National Access Point, processed for this app, "
            '${expired ? 'expired on' : 'valid until'} ${day(schedule.validTo)}.',
            style: expired ? muted?.copyWith(color: theme.colorScheme.error) : muted,
          ),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
            onPressed: () => launchUrl(_mitrams, mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Powered by MITRAMS'),
          ),
        ],
        Text('Metropolitan timetables: Avanza. Maps: © OpenStreetMap contributors.', style: muted),
      ]),
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile(this.line);

  final BusLine line;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: LineBadge(line.ref, size: 40),
      title: Text(line.name),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LinePage(lineRef: line.ref)),
      ),
    );
  }
}
