import 'package:flutter/material.dart';
import 'dialogs.dart';
import 'files.dart';
import 'models.dart';
import 'store.dart';
import 'study.dart';
import 'theme.dart';
import 'widgets.dart';

void openStudy(BuildContext context, String? deck) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => StudyScreen(deck: deck)));
}

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final due = store.dueCount(null);
        final fresh = store.newCount(null);
        final done = store.reviewedToday;
        final remaining = due + fresh;
        final total = done + remaining;
        final next = store.nextDue();

        final children = <Widget>[
          const Heading('today’s ', accent: 'garden'),
          const SizedBox(height: 8),
          Text('Cards come back right as you’re about to forget them.',
              style: body(15, color: P.soft)),
          const SizedBox(height: 22),
        ];

        if (store.cards.isEmpty) {
          children.add(FlatCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('plant your first cards', style: serif(30)),
                const SizedBox(height: 8),
                Text('Add cards one at a time, or bring in a CSV with front, back and deck columns.',
                    style: body(15, color: P.soft)),
                const SizedBox(height: 18),
                Wrap(spacing: 12, runSpacing: 14, children: [
                  PillButton(
                      text: 'add a card',
                      icon: Icons.add,
                      onPressed: () => showCardDialog(context)),
                  PillButton(
                      text: 'import csv',
                      icon: Icons.upload_file,
                      color: P.card,
                      onPressed: () => importCsvFlow(context)),
                ]),
              ],
            ),
          ));
        } else {
          children.add(FlatCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  _Stat('$due', 'due'),
                  _Stat('$fresh', 'new'),
                  _Stat('$done', 'done today'),
                ]),
                const SizedBox(height: 16),
                ProgressBar(total == 0 ? 0 : done / total),
                const SizedBox(height: 20),
                if (remaining > 0)
                  PillButton(
                      text: 'study now',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => openStudy(context, null))
                else
                  Text(
                    next == null
                        ? 'All caught up.'
                        : 'All caught up. Next review in ${fmtInterval(next.difference(DateTime.now()))}.',
                    style: body(15, w: FontWeight.w600),
                  ),
              ],
            ),
          ));
          children.add(const SectionLabel('decks'));
          for (final d in store.decks) {
            final dd = store.dueCount(d), nn = store.newCount(d);
            children.add(Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FlatCard(
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d, style: serif(28)),
                        const SizedBox(height: 4),
                        Text('$dd due · $nn new · ${store.totalIn(d)} cards',
                            style: body(13, color: P.soft)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PillButton(
                      text: 'study',
                      small: true,
                      onPressed: (dd + nn) > 0 ? () => openStudy(context, d) : null),
                ]),
              ),
            ));
          }
        }
        return PageWrap.list(children: children);
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.n, this.caption);
  final String n;
  final String caption;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n, style: serif(46)),
          Text(caption.toUpperCase(), style: label(10.5, color: P.soft)),
        ]),
      );
}
