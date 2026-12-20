import 'package:flutter/material.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> showCardDialog(BuildContext context, {Flashcard? card, String? deck}) =>
    showDialog(context: context, builder: (_) => CardDialog(card: card, deck: deck));

class CardDialog extends StatefulWidget {
  const CardDialog({super.key, this.card, this.deck});
  final Flashcard? card;
  final String? deck;
  @override
  State<CardDialog> createState() => _CardDialogState();
}

class _CardDialogState extends State<CardDialog> {
  late final TextEditingController deckC;
  final frontC = TextEditingController();
  final backC = TextEditingController();
  final frontFocus = FocusNode();
  bool showErr = false;

  @override
  void initState() {
    super.initState();
    final c = widget.card;
    deckC = TextEditingController(
        text: c?.deck ?? widget.deck ?? (store.decks.isNotEmpty ? store.decks.first : 'Default'));
    frontC.text = c?.front ?? '';
    backC.text = c?.back ?? '';
  }

  @override
  void dispose() {
    deckC.dispose();
    frontC.dispose();
    backC.dispose();
    frontFocus.dispose();
    super.dispose();
  }

  bool _valid() {
    final ok = frontC.text.trim().isNotEmpty && backC.text.trim().isNotEmpty;
    if (!ok) setState(() => showErr = true);
    return ok;
  }

  void _save({required bool another}) {
    if (!_valid()) return;
    final c = widget.card;
    if (c == null) {
      store.addCard(deckC.text, frontC.text, backC.text);
    } else {
      store.updateCard(c, deckC.text, frontC.text, backC.text);
    }
    if (another && c == null) {
      setState(() {
        frontC.clear();
        backC.clear();
        showErr = false;
      });
      frontFocus.requestFocus();
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete this card?', style: serif(28)),
        content: Text('This can’t be undone.', style: body(15)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('CANCEL', style: label(12))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('DELETE', style: label(12, color: P.coral))),
        ],
      ),
    );
    if (ok == true && mounted) {
      store.deleteCard(widget.card!);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.card != null;
    return AlertDialog(
      title: Heading(editing ? 'edit ' : 'new ', accent: 'card', size: 32),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 6),
              TextField(controller: deckC, decoration: const InputDecoration(labelText: 'Deck')),
              if (store.decks.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in store.decks.take(8))
                      PillChip(d, deckC.text == d, () => setState(() => deckC.text = d)),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: frontC,
                focusNode: frontFocus,
                autofocus: true,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(
                    labelText: 'Front (question)',
                    errorText: showErr && frontC.text.trim().isEmpty ? 'Needed' : null),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: backC,
                minLines: 2,
                maxLines: 6,
                decoration: InputDecoration(
                    labelText: 'Back (answer)',
                    errorText: showErr && backC.text.trim().isEmpty ? 'Needed' : null),
              ),
            ],
          ),
        ),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: [
        if (editing)
          TextButton(onPressed: _delete, child: Text('DELETE', style: label(12, color: P.coral))),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: label(12))),
        if (!editing)
          TextButton(
              onPressed: () => _save(another: true),
              child: Text('SAVE + NEXT', style: label(12))),
        PillButton(text: 'save', small: true, onPressed: () => _save(another: false)),
      ],
    );
  }
}
