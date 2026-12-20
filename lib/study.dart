import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key, this.deck});
  final String? deck;
  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  late final List<Flashcard> queue;
  late final int total;
  int done = 0;
  int relearned = 0;
  bool flipped = false;
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    queue = store.buildQueue(widget.deck);
    total = queue.length;
  }

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  void flip() {
    if (!flipped && queue.isNotEmpty) setState(() => flipped = true);
  }

  void grade(Grade g) {
    if (!flipped || queue.isEmpty) return;
    final c = queue.removeAt(0);
    store.review(c, g);
    setState(() {
      if (g == Grade.again) {
        queue.add(c);
        relearned++;
      } else {
        done++;
      }
      flipped = false;
    });
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter) {
      flipped ? grade(Grade.good) : flip();
      return KeyEventResult.handled;
    }
    if (flipped) {
      if (k == LogicalKeyboardKey.digit1) { grade(Grade.again); return KeyEventResult.handled; }
      if (k == LogicalKeyboardKey.digit2) { grade(Grade.hard); return KeyEventResult.handled; }
      if (k == LogicalKeyboardKey.digit3) { grade(Grade.good); return KeyEventResult.handled; }
      if (k == LogicalKeyboardKey.digit4) { grade(Grade.easy); return KeyEventResult.handled; }
    }
    return KeyEventResult.ignored;
  }

  Widget _gradeButton(Flashcard c, Grade g, String text, Color color) {
    final o = Scheduler.outcome(c, g, DateTime.now(), store.retention);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(fmtInterval(o.next), style: body(12, color: P.soft, w: FontWeight.w600)),
          const SizedBox(height: 6),
          PillButton(text: text, small: true, fill: true, color: color, onPressed: () => grade(g)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = queue.isEmpty ? null : queue.first;
    return Scaffold(
      backgroundColor: P.cream,
      body: SafeArea(
        child: Focus(
          focusNode: focus,
          autofocus: true,
          onKeyEvent: _key,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(children: [
                  Row(children: [
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: P.navy)),
                    Expanded(child: ProgressBar(total == 0 ? 0 : done / total)),
                    const SizedBox(width: 12),
                    Text('$done/$total', style: label(11.5)),
                  ]),
                  const SizedBox(height: 16),
                  Expanded(child: c == null ? _finished() : _cardFace(c)),
                  if (c != null) ...[
                    const SizedBox(height: 16),
                    if (!flipped)
                      PillButton(text: 'show answer', fill: true, onPressed: flip)
                    else
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        _gradeButton(c, Grade.again, 'again', P.card),
                        _gradeButton(c, Grade.hard, 'hard', P.card),
                        _gradeButton(c, Grade.good, 'good', P.coral),
                        _gradeButton(c, Grade.easy, 'easy', P.lavender),
                      ]),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardFace(Flashcard c) => GestureDetector(
        onTap: flip,
        child: FlatCard(
          padding: const EdgeInsets.all(28),
          child: SizedBox(
            height: double.infinity,
            child: Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(c.deck.toUpperCase(), style: label(10.5, color: P.soft)),
                  const SizedBox(height: 18),
                  Text(c.front, textAlign: TextAlign.center, style: serif(36)),
                  if (flipped) ...[
                    const SizedBox(height: 24),
                    Container(height: 1.5, width: 60, color: P.coral),
                    const SizedBox(height: 24),
                    Text(c.back,
                        textAlign: TextAlign.center,
                        style: body(20, w: FontWeight.w500)),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _finished() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Heading('all ', accent: 'done', size: 56),
          const SizedBox(height: 12),
          Text(
            total == 0
                ? 'Nothing is due right now.'
                : 'You reviewed $total cards${relearned > 0 ? ' and gave $relearned another look' : ''}.',
            textAlign: TextAlign.center,
            style: body(16, color: P.soft),
          ),
          const SizedBox(height: 24),
          PillButton(text: 'back to today', onPressed: () => Navigator.pop(context)),
        ]),
      );
}
