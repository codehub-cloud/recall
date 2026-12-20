import 'package:flutter/material.dart';
import 'files.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController tokenC;
  late final TextEditingController idC;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    tokenC = TextEditingController(text: store.gistToken);
    idC = TextEditingController(text: store.gistId);
  }

  @override
  void dispose() {
    tokenC.dispose();
    idC.dispose();
    super.dispose();
  }

  Future<void> _sync() async {
    final messenger = ScaffoldMessenger.of(context);
    store.saveGistFields(tokenC.text, idC.text);
    setState(() => busy = true);
    try {
      final msg = await store.syncGist();
      idC.text = store.gistId;
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Sync failed: ${e.toString().replaceFirst('Exception: ', '')}')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final last = store.lastSync;
        return PageWrap.list(children: [
          const Heading('little ', accent: 'settings'),
          const SectionLabel('memory'),
          FlatCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Desired recall', style: body(16, w: FontWeight.w700))),
                Text('${(store.retention * 100).round()}%', style: serif(30, color: P.coral)),
              ]),
              Slider(
                min: 0.70,
                max: 0.97,
                divisions: 27,
                value: store.retention.clamp(0.70, 0.97).toDouble(),
                onChanged: store.setRetention,
              ),
              Text('Higher means more reviews and fewer forgotten cards. 90% is a good balance.',
                  style: body(13, color: P.soft)),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(child: Text('New cards per day', style: body(16, w: FontWeight.w700))),
                Text('${store.newPerDay}', style: serif(30, color: P.coral)),
              ]),
              Slider(
                min: 0,
                max: 100,
                divisions: 20,
                value: store.newPerDay.clamp(0, 100).toDouble(),
                onChanged: (v) => store.setNewPerDay(v.round()),
              ),
            ]),
          ),
          const SectionLabel('csv files'),
          FlatCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  'Import a CSV with columns front, back and (optionally) deck. Files without a header are read as front, back, deck. Export includes your review progress, so you can restore it later.',
                  style: body(14, color: P.soft)),
              const SizedBox(height: 16),
              Wrap(spacing: 12, runSpacing: 14, children: [
                PillButton(
                    text: 'import csv',
                    icon: Icons.upload_file,
                    onPressed: () => importCsvFlow(context)),
                PillButton(
                    text: 'export csv',
                    icon: Icons.download,
                    color: P.card,
                    onPressed: () => exportCsvFlow(context)),
              ]),
            ]),
          ),
          const SectionLabel('backup'),
          FlatCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text('Gist sync (optional)', style: body(16, w: FontWeight.w700)),
                subtitle: Text('Off unless you press sync. The app works fully without it.',
                    style: body(12.5, color: P.soft)),
                children: [
                  Text(
                      'Create a token at github.com/settings/tokens with only the gist scope (or the Gists permission on a fine-grained token). Your cards are saved to a private Gist. Syncing merges both sides, so you can use it on phone and desktop.',
                      style: body(13, color: P.soft)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: tokenC,
                    obscureText: true,
                    onChanged: (_) => store.saveGistFields(tokenC.text, idC.text),
                    decoration: const InputDecoration(labelText: 'GitHub token'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: idC,
                    onChanged: (_) => store.saveGistFields(tokenC.text, idC.text),
                    decoration: const InputDecoration(
                        labelText: 'Gist ID (leave blank to create one)'),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    PillButton(
                        text: busy ? 'syncing…' : 'sync now',
                        icon: Icons.sync,
                        small: true,
                        onPressed: busy ? null : _sync),
                    const SizedBox(width: 14),
                    Flexible(
                      child: Text(
                          last == null
                              ? 'Never synced'
                              : 'Last sync ${fmtInterval(DateTime.now().difference(last))} ago',
                          style: body(12.5, color: P.soft)),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ]);
      },
    );
  }
}
