import 'package:flutter/material.dart';
import 'dialogs.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key});
  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  final searchC = TextEditingController();
  String query = '';
  String? deckFilter;

  @override
  void dispose() {
    searchC.dispose();
    super.dispose();
  }

  String _status(Flashcard c) {
    if (c.isNew) return 'new';
    final now = DateTime.now();
    final r = (Scheduler.retrievability(c, now) * 100).round();
    final when = c.due.isAfter(now)
        ? 'due in ${fmtInterval(c.due.difference(now))}'
        : 'due now';
    return '$when · $r% recall';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (deckFilter != null && !store.decks.contains(deckFilter)) deckFilter = null;
        final q = query.trim().toLowerCase();
        final list = store.cards
            .where((c) => deckFilter == null || c.deck == deckFilter)
            .where((c) =>
                q.isEmpty ||
                c.front.toLowerCase().contains(q) ||
                c.back.toLowerCase().contains(q))
            .toList()
          ..sort((a, b) => b.created.compareTo(a.created));

        final header = <Widget>[
          const Heading('your ', accent: 'cards'),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: PillButton(
                text: 'add card',
                icon: Icons.add,
                onPressed: () => showCardDialog(context, deck: deckFilter)),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: searchC,
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(
                hintText: 'Search cards', prefixIcon: Icon(Icons.search)),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            PillChip('all', deckFilter == null, () => setState(() => deckFilter = null)),
            for (final d in store.decks)
              PillChip(d, deckFilter == d, () => setState(() => deckFilter = d)),
          ]),
          SectionLabel('${list.length} cards'),
        ];

        return PageWrap(
          itemCount: header.length + list.length,
          itemBuilder: (context, i) {
            if (i < header.length) return header[i];
            final c = list[i - header.length];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FlatCard(
                padding: const EdgeInsets.all(16),
                onTap: () => showCardDialog(context, card: c),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.front,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: body(16, w: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(c.back,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: body(14, color: P.soft)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Flexible(
                      child: Text(c.deck.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: label(10, color: P.coral)),
                    ),
                    const Spacer(),
                    Text(_status(c), style: body(12, color: P.soft)),
                  ]),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}
