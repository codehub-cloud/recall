import 'dart:math';

enum Grade { again, hard, good, easy }

DateTime? parseDate(dynamic v) {
  if (v is! String || v.isEmpty) return null;
  return DateTime.tryParse(v)?.toLocal();
}

class Flashcard {
  Flashcard({
    required this.id,
    required this.deck,
    required this.front,
    required this.back,
    this.stability = 0,
    DateTime? due,
    this.lastReview,
    this.reps = 0,
    this.lapses = 0,
    DateTime? created,
    DateTime? updatedAt,
  })  : due = due ?? DateTime.now(),
        created = created ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String id;
  String deck;
  String front;
  String back;

  /// Days until recall probability falls to 90%.
  double stability;
  DateTime due;
  DateTime? lastReview;
  int reps;
  int lapses;
  DateTime created;
  DateTime updatedAt;

  bool get isNew => reps == 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'deck': deck,
        'front': front,
        'back': back,
        'stability': stability,
        'due': due.toUtc().toIso8601String(),
        'lastReview': lastReview?.toUtc().toIso8601String(),
        'reps': reps,
        'lapses': lapses,
        'created': created.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Flashcard.fromJson(Map<String, dynamic> j) => Flashcard(
        id: j['id'] as String,
        deck: (j['deck'] ?? 'Default') as String,
        front: (j['front'] ?? '') as String,
        back: (j['back'] ?? '') as String,
        stability: (j['stability'] as num?)?.toDouble() ?? 0,
        due: parseDate(j['due']),
        lastReview: parseDate(j['lastReview']),
        reps: (j['reps'] as num?)?.toInt() ?? 0,
        lapses: (j['lapses'] as num?)?.toInt() ?? 0,
        created: parseDate(j['created']),
        updatedAt: parseDate(j['updatedAt']),
      );
}

/// Forgetting-curve scheduler.
///
/// Recall probability after t days is R(t) = 0.9^(t / S), where S ("stability")
/// is the number of days it takes recall to fall to 90%. A card is scheduled for
/// the moment R drops to your desired retention. Each successful review makes S
/// grow, and it grows more when the review happens after more forgetting
/// (the spacing effect).
class Scheduler {
  static const double ln90 = -0.10536051565782628;

  static double retrievability(Flashcard c, DateTime now) {
    if (c.lastReview == null || c.stability <= 0) return 0;
    final t = now.difference(c.lastReview!).inSeconds / 86400.0;
    return exp(ln90 * max(0, t) / c.stability);
  }

  static Duration intervalFor(double stability, double desired) {
    final days = stability * log(desired) / ln90;
    return Duration(seconds: (days * 86400).round());
  }

  static ({double stability, Duration next}) outcome(
      Flashcard c, Grade g, DateTime now, double desired) {
    double s;
    if (c.reps == 0) {
      s = switch (g) {
        Grade.again => 0.3,
        Grade.hard => 1.0,
        Grade.good => 2.5,
        Grade.easy => 6.0,
      };
    } else {
      final r = retrievability(c, now).clamp(0.0, 1.0);
      final growth = 2.0 + 4.0 * (1 - r);
      s = switch (g) {
        Grade.again => max(0.2, c.stability * 0.25),
        Grade.hard => c.stability * 1.2,
        Grade.good => c.stability * growth,
        Grade.easy => c.stability * growth * 1.5,
      };
    }
    s = s.clamp(0.1, 3650.0).toDouble();
    final next = g == Grade.again
        ? const Duration(minutes: 10)
        : intervalFor(s, desired);
    return (stability: s, next: next);
  }
}

String fmtInterval(Duration d) {
  final m = d.inMinutes;
  if (m < 60) return '${max(1, m)}m';
  if (d.inHours < 24) return '${d.inHours}h';
  final days = d.inDays;
  if (days < 30) return '${days}d';
  if (days < 365) return '${(days / 30).toStringAsFixed(1)}mo';
  return '${(days / 365).toStringAsFixed(1)}y';
}
