import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';

class TrendPoint {
  final DateTime date, end;
  final int value, prior;
  const TrendPoint(this.date, this.end, this.value, this.prior);
}

List<TrendPoint> series(Book book, Period range, DocKind kind) {
  final step = range.days <= 31
      ? 1
      : range.days <= 180
          ? 7
          : 30;
  int value(Period p) {
    final f = book.figures(p);
    return [f.sales, f.purchases, f.expenses][kind.index];
  }

  return [
    for (var i = 0; i < range.days; i += step) _bucket(range, i, step, value)
  ];
}

TrendPoint _bucket(Period range, int i, int step, int Function(Period) value) {
  DateTime at(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
  final last = math.min(i + step - 1, range.days - 1);
  return TrendPoint(
      at(range.from, i),
      at(range.from, last),
      value(Period(at(range.from, i), at(range.from, last))),
      value(Period(at(range.previous.from, i), at(range.previous.from, last))));
}

class TrendChart extends StatefulWidget {
  final List<TrendPoint> points;
  final String title, unit;
  final bool compare;
  final VoidCallback? report;
  final ValueChanged<Period>? drill;
  const TrendChart(this.points,
      {super.key,
      required this.title,
      required this.unit,
      this.report,
      this.drill,
      this.compare = false});
  @override
  State<TrendChart> createState() => _TrendState();
}

class _TrendState extends State<TrendChart> {
  int? index;
  bool values = false, active = false;
  @override
  Widget build(BuildContext c) {
    final pts = widget.points;
    if (pts.isEmpty) return Empty(c.t('No data', 'بدون داده'), '');
    final i = index?.clamp(0, pts.length - 1).toInt() ?? pts.length - 1;
    final maxVal = math.max(
        1,
        pts
            .map((p) => widget.compare ? math.max(p.value, p.prior) : p.value)
            .reduce(math.max));
    final minVal = math.min(
        0,
        pts
            .map((p) => widget.compare ? math.min(p.value, p.prior) : p.value)
            .reduce(math.min));
    return Surface(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(widget.title,
          note: widget.unit,
          action: IconButton(
              tooltip: values
                  ? c.t('Show chart', 'نمایش نمودار')
                  : c.t('View values', 'نمایش مقادیر'),
              onPressed: () => setState(() => values = !values),
              icon:
                  Icon(values ? Icons.show_chart : Icons.table_rows_outlined))),
      const SizedBox(height: 14),
      if (values)
        SizedBox(
            height: 220,
            child: ListView(children: [
              for (final p in pts)
                ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.date(p.date)),
                    trailing: Text(c.money(p.value)),
                    subtitle: widget.compare
                        ? Text('${c.t('Previous', 'قبل')}: ${c.money(p.prior)}')
                        : null)
            ]))
      else ...[
        Wrap(spacing: 16, runSpacing: 4, children: [
          Text(c.date(pts[i].date, short: true),
              style: TextStyle(color: c.colors.onSurfaceVariant)),
          Text(c.money(pts[i].value),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (widget.compare)
            Text('${c.t('Previous', 'قبل')}: ${c.money(pts[i].prior)}')
        ]),
        const SizedBox(height: 14),
        SizedBox(
            height: 155,
            child: Row(children: [
              Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.money(maxVal),
                        style: TextStyle(
                            fontSize: 11, color: c.colors.onSurfaceVariant)),
                    Text(c.money(minVal),
                        style: TextStyle(
                            fontSize: 11, color: c.colors.onSurfaceVariant))
                  ]),
              const SizedBox(width: 8),
              Expanded(child: LayoutBuilder(builder: (c, box) {
                void select(double x) {
                  final t = (x / box.maxWidth).clamp(0.0, 1.0);
                  setState(() =>
                      index = ((c.fa ? 1 - t : t) * (pts.length - 1)).round());
                }

                return Focus(
                    onFocusChange: (v) => setState(() => active = v),
                    onKeyEvent: (_, e) {
                      if (e is KeyDownEvent &&
                          (e.logicalKey == LogicalKeyboardKey.arrowRight ||
                              e.logicalKey == LogicalKeyboardKey.arrowLeft)) {
                        final delta =
                            (e.logicalKey == LogicalKeyboardKey.arrowRight
                                    ? 1
                                    : -1) *
                                (c.fa ? -1 : 1);
                        setState(() => index =
                            (i + delta).clamp(0, pts.length - 1).toInt());
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: Semantics(
                        label:
                            '${widget.title}, ${c.date(pts[i].date)}, ${c.money(pts[i].value)}',
                        child: MouseRegion(
                            onHover: (e) => select(e.localPosition.dx),
                            child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: (e) => select(e.localPosition.dx),
                                child: CustomPaint(
                                    size: Size.infinite,
                                    painter: _TrendPainter(
                                        pts,
                                        maxVal,
                                        minVal,
                                        c.colors.primary,
                                        c.colors.outlineVariant,
                                        i,
                                        c.fa,
                                        widget.compare,
                                        active))))));
              }))
            ])),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(c.date(pts.first.date, short: true)),
          Text(c.date(pts.last.date, short: true))
        ])
      ],
      if (widget.report != null || widget.drill != null)
        Wrap(spacing: 8, children: [
          if (widget.report != null)
            TextButton(
                onPressed: widget.report,
                child: Text(c.t('Open report', 'مشاهدهٔ گزارش'))),
          if (widget.drill != null)
            TextButton(
                onPressed: () => widget.drill!(Period(pts[i].date, pts[i].end)),
                child: Text(c.t('Inspect ${c.date(pts[i].date, short: true)}',
                    'بررسی ${c.date(pts[i].date, short: true)}')))
        ]),
      if (widget.compare)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                c.t('Solid: current period    ·    Dashed: preceding period',
                    'خط پیوسته: بازهٔ فعلی    ·    خط‌چین: بازهٔ قبل'),
                style:
                    TextStyle(fontSize: 12, color: c.colors.onSurfaceVariant)))
    ]));
  }
}

class _TrendPainter extends CustomPainter {
  final List<TrendPoint> points;
  final int high, low, selected;
  final Color ink, grid;
  final bool rtl, compare, focused;
  _TrendPainter(this.points, this.high, this.low, this.ink, this.grid,
      this.selected, this.rtl, this.compare, this.focused);
  @override
  void paint(Canvas c, Size s) {
    final pad = 5.0;
    double x(int i) =>
        pad +
        (rtl
                ? 1 - i / math.max(points.length - 1, 1)
                : i / math.max(points.length - 1, 1)) *
            (s.width - 2 * pad);
    double y(int v) => pad + (high - v) / (high - low) * (s.height - 2 * pad);
    final line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final dy = pad + (s.height - 2 * pad) * i / 3;
      c.drawLine(Offset(0, dy), Offset(s.width, dy), line);
    }
    final p = Path()..moveTo(x(0), y(points.first.value));
    for (var i = 1; i < points.length; i++) {
      p.lineTo(x(i), y(points[i].value));
    }
    final fill = Path.from(p)
      ..lineTo(x(points.length - 1), y(0))
      ..lineTo(x(0), y(0))
      ..close();
    c.drawPath(fill, Paint()..color = ink.withValues(alpha: .055));
    if (compare) {
      final other = Path()..moveTo(x(0), y(points.first.prior));
      for (var i = 1; i < points.length; i++) {
        other.lineTo(x(i), y(points[i].prior));
      }
      for (final metric in other.computeMetrics()) {
        for (double pos = 0; pos < metric.length; pos += 9) {
          c.drawPath(
              metric.extractPath(pos, math.min(metric.length, pos + 5)),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2
                ..color = ink.withValues(alpha: .45));
        }
      }
    }
    c.drawPath(
        p,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round);
    final here = Offset(x(selected), y(points[selected].value));
    c.drawLine(Offset(here.dx, pad), Offset(here.dx, s.height - pad),
        Paint()..color = ink.withValues(alpha: .2));
    c.drawCircle(here, 4, Paint()..color = ink);
    if (focused)
      c.drawRect(
          Offset.zero & s,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}
