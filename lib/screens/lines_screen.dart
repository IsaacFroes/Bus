import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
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
      appBar: AppBar(title: Text(context.t.tabLines)),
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
              _Header(context.t.dayLines),
              for (final l in of(LineKind.day)) _LineTile(l),
              _Header(context.t.nightLines),
              for (final l in of(LineKind.night)) _LineTile(l),
              const MetroLinesSection(),
              if (special.isNotEmpty)
                ExpansionTile(
                  title: Text(context.t.specialServices),
                  subtitle: Text(context.t.specialServicesSub),
                  children: [for (final l in special) _LineTile(l)],
                ),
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
