import 'dart:math';
import 'package:flutter/material.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class CurveScreen extends StatelessWidget {
  const CurveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final avg = store.averageRecall;
        final buckets = store.dueBuckets();
        return PageWrap.list(children: [
          const Heading('forgetting ', accent: 'curve'),
          const SizedBox(height: 8),
          Text(
              'Memory fades along a curve. Each time you recall a card just before it fades, the curve flattens and the next gap grows.',
              style: body(15, color: P.soft)),
          const SizedBox(height: 20),
          FlatCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('what spaced reviews do'.toUpperCase(), style: label(11, color: P.soft)),
              const SizedBox(height: 4),
              Text('Recall at your ${(store.retention * 100).round()}% target',
                  style: serif(26)),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                width: double.infinity,
                child: CustomPaint(painter: CurvePainter(store.retention)),
              ),
              const SizedBox(height: 10),
              Text('Recall after t days = 0.9^(t ÷ stability). Dots are reviews.',
                  style: body(12.5, color: P.soft)),
            ]),
          ),
          const SectionLabel('your garden'),
          FlatCard(
            child: Row(children: [
              _Num(avg == null ? '–' : '${(avg * 100).round()}%', 'recall right now'),
              _Num('${store.learnedCount}', 'cards learned'),
              _Num('${store.matureCount}', 'mature (21d+)'),
            ]),
          ),
          const SectionLabel('due in the next 7 days'),
          FlatCard(
            child: SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(painter: BarsPainter(buckets)),
            ),
          ),
        ]);
      },
    );
  }
}

class _Num extends StatelessWidget {
  const _Num(this.n, this.caption);
  final String n;
  final String caption;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n, style: serif(40)),
          Text(caption.toUpperCase(), style: label(9.5, color: P.soft)),
        ]),
      );
}

void _text(Canvas canvas, String s, Offset o,
    {TextStyle? style, bool center = false, bool right = false}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: style ?? body(10.5, color: P.soft)),
    textDirection: TextDirection.ltr,
  )..layout();
  var dx = o.dx;
  if (center) dx -= tp.width / 2;
  if (right) dx -= tp.width;
  tp.paint(canvas, Offset(dx, o.dy - tp.height / 2));
}

class CurvePainter extends CustomPainter {
  CurvePainter(this.desired);
  final double desired;

  @override
  void paint(Canvas canvas, Size size) {
    const l = 44.0, r = 8.0, t = 10.0, b = 28.0;
    final w = size.width - l - r, h = size.height - t - b;

    final times = <double>[0];
    final stabs = <double>[2.5];
    final k = log(desired) / Scheduler.ln90;
    final growth = 2.0 + 4.0 * (1 - desired);
    for (var i = 0; i < 5; i++) {
      final s = stabs.last;
      times.add(times.last + s * k);
      stabs.add(s * growth);
    }
    final horizon = times.last;
    double x(double d) => l + d / horizon * w;
    double y(double v) => t + (1 - v) * h;

    final grid = Paint()
      ..color = P.outline
      ..strokeWidth = 1;
    for (final v in [1.0, 0.75, 0.5, 0.25, 0.0]) {
      canvas.drawLine(Offset(l, y(v)), Offset(l + w, y(v)), grid);
    }
    for (final v in [1.0, 0.5, 0.0]) {
      _text(canvas, '${(v * 100).round()}%', Offset(l - 8, y(v)), right: true);
    }

    final dash = Paint()
      ..color = P.coral
      ..strokeWidth = 1.5;
    for (var dx = l; dx < l + w; dx += 10) {
      canvas.drawLine(Offset(dx, y(desired)), Offset(min(dx + 5, l + w), y(desired)), dash);
    }

    final path = Path();
    for (var i = 0; i < 5; i++) {
      const steps = 40;
      for (var j = 0; j <= steps; j++) {
        final tt = times[i] + (times[i + 1] - times[i]) * j / steps;
        final rr = exp(Scheduler.ln90 * (tt - times[i]) / stabs[i]);
        final o = Offset(x(tt), y(rr));
        if (i == 0 && j == 0) {
          path.moveTo(o.dx, o.dy);
        } else if (j == 0) {
          path.lineTo(o.dx, y(1.0));
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = P.navy
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);

    for (var i = 0; i < 5; i++) {
      final c = Offset(x(times[i]), y(1.0));
      canvas.drawCircle(c, 6, Paint()..color = P.coral);
      canvas.drawCircle(
          c,
          6,
          Paint()
            ..color = P.navy
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }

    _text(canvas, 'day 0', Offset(l, size.height - 10));
    _text(canvas, 'day ${horizon.round()}', Offset(l + w, size.height - 10), right: true);
  }

  @override
  bool shouldRepaint(CurvePainter old) => old.desired != desired;
}

class BarsPainter extends CustomPainter {
  BarsPainter(this.counts);
  final List<int> counts;

  @override
  void paint(Canvas canvas, Size size) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final maxV = max(1, counts.reduce(max));
    const bottom = 24.0, top = 18.0;
    final slot = size.width / 7;
    final barW = slot * 0.5;
    final avail = size.height - bottom - top;
    final now = DateTime.now();
    for (var i = 0; i < 7; i++) {
      final cx = slot * i + slot / 2;
      final bh = counts[i] / maxV * avail;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - barW / 2, size.height - bottom - bh, barW, max(bh, 3)),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, Paint()..color = counts[i] == 0 ? P.lavender : P.coral);
      _text(canvas, '${counts[i]}', Offset(cx, size.height - bottom - bh - 9),
          center: true, style: body(11, w: FontWeight.w600));
      final wd = now.add(Duration(days: i)).weekday;
      _text(canvas, i == 0 ? 'today' : letters[wd - 1], Offset(cx, size.height - 8),
          center: true);
    }
  }

  @override
  bool shouldRepaint(BarsPainter old) => true;
}
