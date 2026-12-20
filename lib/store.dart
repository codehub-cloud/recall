import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'csv.dart';
import 'gist.dart';
import 'models.dart';

final AppStore store = AppStore();

String newId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    Random().nextInt(1 << 20).toRadixString(36);

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class AppStore extends ChangeNotifier {
  List<Flashcard> cards = [];
  Map<String, DateTime> tombstones = {};
  Map<String, int> log = {};

  double retention = 0.9;
  int newPerDay = 20;
  String gistToken = '';
  String gistId = '';
  DateTime? lastSync;
  String newDay = '';
  int newToday = 0;

  File? _file;

  Future<void> load() async {
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/recall_garden.json');
    if (await _file!.exists()) {
      try {
        final m = jsonDecode(await _file!.readAsString()) as Map<String, dynamic>;
        cards = ((m['cards'] as List?) ?? [])
            .map((e) => Flashcard.fromJson(e as Map<String, dynamic>))
            .toList();
        _readTombstones(m['tombstones']);
        log = {
          for (final e in ((m['log'] as Map?) ?? {}).entries)
            e.key as String: (e.value as num).toInt()
        };
        final s = (m['settings'] as Map?) ?? {};
        retention = (s['retention'] as num?)?.toDouble() ?? 0.9;
        newPerDay = (s['newPerDay'] as num?)?.toInt() ?? 20;
        gistToken = (s['gistToken'] as String?) ?? '';
        gistId = (s['gistId'] as String?) ?? '';
        lastSync = parseDate(s['lastSync']);
        newDay = (s['newDay'] as String?) ?? '';
        newToday = (s['newToday'] as num?)?.toInt() ?? 0;
      } catch (_) {}
    }
    notifyListeners();
  }

  void _readTombstones(dynamic raw) {
    for (final e in ((raw as Map?) ?? {}).entries) {
      final d = parseDate(e.value);
      if (d != null) tombstones[e.key as String] = d;
    }
  }

  Map<String, dynamic> _toMap({required bool withSettings}) => {
        'version': 1,
        'cards': cards.map((c) => c.toJson()).toList(),
        'tombstones': {
          for (final e in tombstones.entries) e.key: e.value.toUtc().toIso8601String()
        },
        'log': log,
        if (withSettings)
          'settings': {
            'retention': retention,
            'newPerDay': newPerDay,
            'gistToken': gistToken,
            'gistId': gistId,
            'lastSync': lastSync?.toUtc().toIso8601String(),
            'newDay': newDay,
            'newToday': newToday,
          },
      };

  Future<void> _save() async {
    final f = _file;
    if (f == null) return;
    try {
      await f.writeAsString(jsonEncode(_toMap(withSettings: true)));
    } catch (_) {}
  }

  void changed() {
    _save();
    notifyListeners();
  }

  // ---------- queries ----------
  List<String> get decks {
    final s = cards.map((c) => c.deck).toSet().toList();
    s.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return s;
  }

  int get newAllowed {
    final used = newDay == dayKey(DateTime.now()) ? newToday : 0;
    return max(0, newPerDay - used);
  }

  int get reviewedToday => log[dayKey(DateTime.now())] ?? 0;

  Iterable<Flashcard> _pool(String? deck) =>
      cards.where((c) => deck == null || c.deck == deck);

  int dueCount(String? deck) {
    final now = DateTime.now();
    return _pool(deck).where((c) => !c.isNew && !c.due.isAfter(now)).length;
  }

  int newCount(String? deck) =>
      min(_pool(deck).where((c) => c.isNew).length, newAllowed);

  int totalIn(String? deck) => _pool(deck).length;

  DateTime? nextDue() {
    final now = DateTime.now();
    DateTime? best;
    for (final c in cards) {
      if (c.isNew || !c.due.isAfter(now)) continue;
      if (best == null || c.due.isBefore(best)) best = c.due;
    }
    return best;
  }

  List<Flashcard> buildQueue(String? deck) {
    final now = DateTime.now();
    final pool = _pool(deck);
    final due = pool.where((c) => !c.isNew && !c.due.isAfter(now)).toList()
      ..sort((a, b) => a.due.compareTo(b.due));
    final fresh = pool.where((c) => c.isNew).toList()
      ..sort((a, b) => a.created.compareTo(b.created));
    return [...due, ...fresh.take(newAllowed)];
  }

  double? get averageRecall {
    final now = DateTime.now();
    final rev = cards.where((c) => !c.isNew).toList();
    if (rev.isEmpty) return null;
    final sum = rev.fold<double>(0, (a, c) => a + Scheduler.retrievability(c, now));
    return sum / rev.length;
  }

  int get learnedCount => cards.where((c) => !c.isNew).length;
  int get matureCount => cards.where((c) => !c.isNew && c.stability >= 21).length;

  List<int> dueBuckets() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final out = List<int>.filled(7, 0);
    for (final c in cards) {
      if (c.isNew) continue;
      final dd = DateTime(c.due.year, c.due.month, c.due.day);
      final idx = max(0, dd.difference(today).inDays);
      if (idx < 7) out[idx]++;
    }
    return out;
  }

  // ---------- actions ----------
  void review(Flashcard c, Grade g) {
    final now = DateTime.now();
    final o = Scheduler.outcome(c, g, now, retention);
    final wasNew = c.isNew;
    c.stability = o.stability;
    c.lastReview = now;
    c.due = now.add(o.next);
    c.reps++;
    if (g == Grade.again && !wasNew) c.lapses++;
    c.updatedAt = now;
    final key = dayKey(now);
    if (wasNew) {
      if (newDay != key) {
        newDay = key;
        newToday = 0;
      }
      newToday++;
    }
    log[key] = (log[key] ?? 0) + 1;
    changed();
  }

  void addCard(String deck, String front, String back) {
    final now = DateTime.now();
    cards.add(Flashcard(
        id: newId(),
        deck: deck.trim().isEmpty ? 'Default' : deck.trim(),
        front: front.trim(),
        back: back.trim(),
        created: now,
        updatedAt: now));
    changed();
  }

  void updateCard(Flashcard c, String deck, String front, String back) {
    c.deck = deck.trim().isEmpty ? 'Default' : deck.trim();
    c.front = front.trim();
    c.back = back.trim();
    c.updatedAt = DateTime.now();
    changed();
  }

  void deleteCard(Flashcard c) {
    cards.removeWhere((x) => x.id == c.id);
    tombstones[c.id] = DateTime.now();
    changed();
  }

  void setRetention(double v) {
    retention = v;
    changed();
  }

  void setNewPerDay(int v) {
    newPerDay = v;
    changed();
  }

  void saveGistFields(String token, String id) {
    gistToken = token.trim();
    gistId = id.trim();
    _save();
  }

  // ---------- CSV ----------
  String exportCsv() {
    final rows = <List<String>>[
      ['deck', 'front', 'back', 'stability', 'due', 'last_review', 'reps', 'lapses']
    ];
    for (final c in cards) {
      rows.add([
        c.deck,
        c.front,
        c.back,
        c.isNew ? '' : c.stability.toStringAsFixed(3),
        c.isNew ? '' : c.due.toUtc().toIso8601String(),
        c.lastReview?.toUtc().toIso8601String() ?? '',
        c.reps.toString(),
        c.lapses.toString(),
      ]);
    }
    return toCsv(rows);
  }

  ({int added, int updated, int skipped}) importCsv(String text) {
    final rows = parseCsv(text);
    if (rows.isEmpty) return (added: 0, updated: 0, skipped: 0);
    final head = rows.first.map((e) => e.trim().toLowerCase()).toList();
    int idx(List<String> names) {
      for (final n in names) {
        final i = head.indexOf(n);
        if (i >= 0) return i;
      }
      return -1;
    }

    var fi = idx(['front', 'question', 'term', 'prompt']);
    var bi = idx(['back', 'answer', 'definition', 'response']);
    var di = idx(['deck', 'category', 'subject']);
    final hasHeader = fi >= 0 && bi >= 0;
    var si = -1, ui = -1, li = -1, ri = -1, ai = -1;
    if (hasHeader) {
      si = idx(['stability']);
      ui = idx(['due']);
      li = idx(['last_review']);
      ri = idx(['reps']);
      ai = idx(['lapses']);
    } else {
      fi = 0;
      bi = 1;
      di = rows.first.length > 2 ? 2 : -1;
    }
    String cell(List<String> r, int i) => (i >= 0 && i < r.length) ? r[i].trim() : '';

    final body = hasHeader ? rows.skip(1) : rows;
    final now = DateTime.now();
    String keyOf(String deck, String front) =>
        '${deck.toLowerCase()}\u0000${front.toLowerCase()}';
    final index = {for (final c in cards) keyOf(c.deck, c.front): c};
    var added = 0, updated = 0, skipped = 0;

    for (final r in body) {
      final front = cell(r, fi), back = cell(r, bi);
      if (front.isEmpty || back.isEmpty) {
        skipped++;
        continue;
      }
      var deck = cell(r, di);
      if (deck.isEmpty) deck = 'Default';
      final stab = double.tryParse(cell(r, si));
      final reps = int.tryParse(cell(r, ri)) ?? 0;
      final existing = index[keyOf(deck, front)];
      if (existing != null) {
        existing.back = back;
        existing.updatedAt = now;
        if (stab != null && reps > existing.reps) {
          existing.stability = stab;
          existing.reps = reps;
          existing.lapses = int.tryParse(cell(r, ai)) ?? existing.lapses;
          existing.lastReview = parseDate(cell(r, li));
          existing.due = parseDate(cell(r, ui)) ?? now;
        }
        updated++;
        continue;
      }
      final c = Flashcard(
          id: newId(), deck: deck, front: front, back: back, created: now, updatedAt: now);
      if (stab != null && reps > 0) {
        c.stability = stab;
        c.reps = reps;
        c.lapses = int.tryParse(cell(r, ai)) ?? 0;
        c.lastReview = parseDate(cell(r, li));
        c.due = parseDate(cell(r, ui)) ?? now;
      }
      cards.add(c);
      index[keyOf(deck, front)] = c;
      added++;
    }
    changed();
    return (added: added, updated: updated, skipped: skipped);
  }

  // ---------- optional Gist sync (manual only) ----------
  void _merge(Map<String, dynamic> m) {
    _readTombstonesMerge(m['tombstones']);
    final byId = {for (final c in cards) c.id: c};
    for (final e in ((m['cards'] as List?) ?? [])) {
      final rc = Flashcard.fromJson(e as Map<String, dynamic>);
      final local = byId[rc.id];
      if (local == null || rc.updatedAt.isAfter(local.updatedAt)) byId[rc.id] = rc;
    }
    byId.removeWhere((id, c) {
      final t = tombstones[id];
      return t != null && !t.isBefore(c.updatedAt);
    });
    cards = byId.values.toList();
    for (final e in ((m['log'] as Map?) ?? {}).entries) {
      final k = e.key as String;
      log[k] = max(log[k] ?? 0, (e.value as num).toInt());
    }
  }

  void _readTombstonesMerge(dynamic raw) {
    for (final e in ((raw as Map?) ?? {}).entries) {
      final d = parseDate(e.value);
      if (d == null) continue;
      final cur = tombstones[e.key as String];
      if (cur == null || d.isAfter(cur)) tombstones[e.key as String] = d;
    }
  }

  Future<String> syncGist() async {
    if (gistToken.isEmpty) {
      throw Exception('Add a GitHub token first.');
    }
    var pulled = false;
    if (gistId.isNotEmpty) {
      final remote = await GistApi.pull(gistToken, gistId);
      if (remote != null) {
        _merge(jsonDecode(remote) as Map<String, dynamic>);
        pulled = true;
      }
    }
    final id = await GistApi.push(
        gistToken, gistId.isEmpty ? null : gistId, jsonEncode(_toMap(withSettings: false)));
    gistId = id;
    lastSync = DateTime.now();
    changed();
    return pulled ? 'Synced. Merged with your Gist and saved.' : 'Backed up to a new private Gist.';
  }
}
