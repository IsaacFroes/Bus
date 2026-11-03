import 'package:flutter/material.dart';

import '../app_state.dart';
import '../location.dart';
import '../format.dart';
import '../models.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import 'stop_page.dart';

class StopSearchButton extends StatelessWidget {
  const StopSearchButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Search stops',
      icon: const Icon(Icons.search),
      onPressed: () => showSearch<void>(
        context: context,
        delegate: StopSearchDelegate(AppScope.of(context, listen: false)),
      ),
    );
  }
}

/// Lower-cases and strips Spanish accents so "jose" finds "José".
String _fold(String s) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñç';
  const to = 'aaaaeeeeiiiioooouuuunc';
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    out.write(i >= 0 ? to[i] : ch);
  }
  return out.toString();
}

/// Search stops by street name or stop number.
class StopSearchDelegate extends SearchDelegate<void> {
  StopSearchDelegate(this.app) : super(searchFieldLabel: 'Stop name or number');

  final AppState app;

  List<BusStop> _results() {
    final q = _fold(query.trim());
    if (q.isEmpty) return const [];
    final words = q.split(RegExp(r'\s+'));
    final matches = app.stops.where((s) {
      if (s.ref == q) return true;
      final name = _fold(s.name);
      return words.every(name.contains);
    }).toList();
    final here = app.userLocation;
    matches.sort((a, b) {
      if (a.ref == q) return -1;
      if (b.ref == q) return 1;
      if (here != null) {
        return distanceMeters(here, a.position).compareTo(distanceMeters(here, b.position));
      }
      return a.name.compareTo(b.name);
    });
    return matches.take(50).toList();
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty) IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];

  @override
  Widget buildLeading(BuildContext context) => const BackButton();

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.trim().isEmpty) {
      return const MessageView(icon: Icons.search, title: 'Type a street name or a stop number');
    }
    final results = _results();
    if (results.isEmpty) {
      return MessageView(icon: Icons.search_off, title: 'No stops match "$query"');
    }
    final here = app.userLocation;
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) {
        final s = results[i];
        return ListTile(
          title: Text(s.name),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                here == null ? '#${s.ref}' : '#${s.ref} · ${formatDistance(distanceMeters(here, s.position))}',
              ),
              const SizedBox(height: 4),
              LineDestinationList(app.destinationsAt(s.ref), size: 18),
            ]),
          ),
          trailing: FavoriteButton(stopRef: s.ref),
          onTap: () => openStop(context, s.ref),
        );
      },
    );
  }
}
