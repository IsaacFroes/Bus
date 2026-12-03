import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../format.dart';
import '../i18n.dart';
import '../themes/app_look.dart';
import '../updates.dart';
import '../widgets/common.dart';

/// Language, timetable times, favorites import/export, and about the app.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Shown in About.
  static const author = 'IsaacFroes';

  /// Each language in its own words, so anyone can find theirs.
  static const _languageNames = {'en': 'English', 'es': 'Español', 'pt': 'Português'};

  static final _mitrams = Uri.parse('https://www.transportes.gob.es/');

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = context.t;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final schedule = app.schedule;
    final expired = schedule != null && DateTime.now().isAfter(schedule.validTo.add(const Duration(days: 1)));

    return Scaffold(
      appBar: AppBar(title: Text(t.tabSettings)),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _Header(t.language),
            RadioGroup<String>(
              groupValue: app.language,
              onChanged: (value) => app.setLanguage(value ?? 'system'),
              child: Column(children: [
                RadioListTile<String>(value: 'system', title: Text(t.languageSystem)),
                for (final code in AppState.languages)
                  RadioListTile<String>(value: code, title: Text(_languageNames[code] ?? code)),
              ]),
            ),
            const Divider(),
            _Header(t.lookTitle),
            RadioGroup<String>(
              groupValue: app.look.value.id,
              onChanged: (id) => app.setLook(AppLook.byId(id ?? '')),
              child: Column(children: [
                for (final look in AppLook.all)
                  RadioListTile<String>(
                    value: look.id,
                    title: Text(look.title(t)),
                    subtitle: Text(look.subtitle(t)),
                  ),
              ]),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.animation),
              title: Text(t.animationsTitle),
              subtitle: Text(t.animationsSub),
              value: app.animations,
              onChanged: app.setAnimations,
            ),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.schedule),
              title: Text(t.scheduledTimesTitle),
              subtitle: Text([
                t.scheduledTimesSub,
                if (schedule != null)
                  expired
                      ? t.timetableExpired(formatDate(t, schedule.validTo))
                      : t.timetableValidUntil(formatDate(t, schedule.validTo)),
              ].join('\n')),
              value: app.showSchedule,
              onChanged: app.setShowSchedule,
            ),
            const Divider(),
            _Header(t.tabFavorites),
            ListTile(
              leading: const Icon(Icons.ios_share),
              title: Text(t.exportFavorites),
              subtitle: Text(t.exportFavoritesSub),
              onTap: () => _export(context),
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: Text(t.importFavorites),
              subtitle: Text(t.importFavoritesSub),
              onTap: () => _import(context),
            ),
            if (app.updates.supported) ...[
              const Divider(),
              _Header(t.updatesTitle),
              const _UpdateTile(),
              SwitchListTile(
                secondary: const Icon(Icons.autorenew),
                title: Text(t.updateAutoCheck),
                subtitle: Text(t.updateAutoCheckSub),
                value: app.autoUpdate,
                onChanged: app.setAutoUpdate,
              ),
            ],
            const Divider(),
            _Header(t.about),
            ListTile(
              leading: const Icon(Icons.directions_bus_filled),
              title: const Text('Buses de Salamanca'),
              subtitle: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snap) => Text(snap.hasData ? t.version(snap.data!.version) : ''),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(t.author),
              subtitle: const Text(author),
            ),
            _Paragraph(t.unofficial, style: muted),
            _Paragraph.titled(Icons.auto_awesome_outlined, t.aiDisclaimerTitle, t.aiDisclaimer, style: muted),
            _Paragraph.titled(
              Icons.dataset_outlined,
              t.dataSources,
              [t.sourceLive, if (schedule != null) t.sourceTimetable, t.sourceMetro].join('\n'),
              style: muted,
            ),
            if (schedule != null)
              Padding(
                padding: const EdgeInsets.only(left: 56),
                child: Align(
                  alignment: Alignment.centerLeft,
                  // The timetable's licence requires this credit with a link.
                  child: TextButton.icon(
                    onPressed: () => launchUrl(_mitrams, mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Powered by MITRAMS'),
                  ),
                ),
              ),
            _Paragraph.titled(Icons.code, t.softwareTitle, t.softwareText, style: muted),
            Padding(
              padding: const EdgeInsets.only(left: 56),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => showLicensePage(context: context, applicationName: 'Buses de Salamanca'),
                  child: Text(t.licenses),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _export(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    if (app.favoriteRefs.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(t.noFavoritesToExport)));
      return;
    }
    final text = app.exportFavorites(t);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.exportFavorites),
        content: SelectableText(text),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              Navigator.pop(context);
              messenger.showSnackBar(SnackBar(content: Text(t.copied)));
            },
            child: Text(t.copy),
          ),
          FilledButton.icon(
            onPressed: () {
              final box = context.findRenderObject() as RenderBox?;
              Navigator.pop(context);
              SharePlus.instance.share(ShareParams(
                text: text,
                // iPad needs to know where to anchor the share sheet.
                sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
              ));
            },
            icon: const Icon(Icons.share),
            label: Text(t.share),
          ),
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context) async {
    final app = AppScope.of(context, listen: false);
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    // Start from the clipboard when it holds a list.
    final clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!context.mounted) return;
    final field = TextEditingController(text: app.parseFavorites(clip).isEmpty ? '' : clip);
    final result = await showDialog<({List<String> refs, bool replace})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final refs = app.parseFavorites(field.text);
          return AlertDialog(
            title: Text(t.importFavorites),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: field,
                minLines: 2,
                maxLines: 4,
                autofocus: field.text.isEmpty,
                decoration: InputDecoration(hintText: t.importHint, border: const OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text(refs.isEmpty ? t.importNone : t.importFound(refs.join(', '))),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
              TextButton(
                onPressed: refs.isEmpty ? null : () => Navigator.pop(context, (refs: refs, replace: true)),
                child: Text(t.importReplace),
              ),
              FilledButton(
                onPressed: refs.isEmpty ? null : () => Navigator.pop(context, (refs: refs, replace: false)),
                child: Text(t.importAdd),
              ),
            ],
          );
        },
      ),
    );
    field.dispose();
    if (result == null) return;
    app.importFavorites(result.refs, replace: result.replace);
    messenger.showSnackBar(SnackBar(content: Text(t.importDone(app.favoriteRefs.length))));
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

/// A paragraph lined up with the list tiles, optionally with an icon and title.
class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text, {this.style}) : icon = null, title = null;

  const _Paragraph.titled(IconData this.icon, String this.title, this.text, {this.style});

  final IconData? icon;
  final String? title;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 40, child: icon == null ? null : Icon(icon, color: theme.colorScheme.onSurfaceVariant)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) Text(title!, style: theme.textTheme.titleSmall),
            if (title != null) const SizedBox(height: 2),
            Text(text, style: style),
          ]),
        ),
      ]),
    );
  }
}

/// Where updates stand, with the button for the next step.
class _UpdateTile extends StatelessWidget {
  const _UpdateTile();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final updates = app.updates;
    final t = context.t;
    final check = TextButton(onPressed: app.checkForUpdates, child: Text(t.updateCheckNow));
    final install = FilledButton(onPressed: () => updates.install(t), child: Text(t.updateInstall));
    final (String title, Widget? action) = switch (updates.status) {
      UpdateStatus.idle => (t.updatesTitle, check),
      UpdateStatus.checking => (t.updateChecking, null),
      UpdateStatus.upToDate => (t.updateUpToDate, check),
      UpdateStatus.checkFailed => (t.updateCheckFailed, check),
      UpdateStatus.available =>
        (updates.needsPermission ? t.updateAllowInstalls : t.updateAvailable(updates.latest?.version ?? ''), install),
      UpdateStatus.downloading => (t.updateDownloading((updates.progress * 100).round()), null),
      UpdateStatus.installing => (t.updateInstalling, null),
      UpdateStatus.failed => (t.updateFailed, install),
    };
    final installed = updates.installed;
    return ListTile(
      leading: const Icon(Icons.system_update),
      title: Text(title),
      subtitle: updates.status == UpdateStatus.downloading
          ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(value: updates.progress),
            )
          : installed == null
              ? null
              : Text(t.version(installed)),
      trailing: action,
    );
  }
}
