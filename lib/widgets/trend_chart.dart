import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../models/portal_models.dart';

class SemesterTrendChart extends StatelessWidget {
  const SemesterTrendChart({
    super.key,
    required this.trend,
    this.selectedSemester,
    this.onTapSemester,
    this.emptyText = '—',
  });

  final List<SemesterTrendItem> trend;
  final String? selectedSemester;
  final ValueChanged<String>? onTapSemester;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (trend.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: Text(
            emptyText,
            style: TextStyle(color: context.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    const stepX = 76.0;
    const padL = 34.0;
    const padR = 26.0;
    const height = 176.0;
    final width = math.max(
      310.0,
      padL + padR + math.max(1, trend.length - 1) * stepX,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: GestureDetector(
        onTapUp: onTapSemester == null
            ? null
            : (details) {
                final x = details.localPosition.dx;
                final pw = width - padL - padR;
                var bestIdx = 0;
                var bestDist = double.infinity;
                for (var i = 0; i < trend.length; i++) {
                  final nx = trend.length == 1
                      ? padL + pw / 2
                      : padL + (i / (trend.length - 1)) * pw;
                  final d = (x - nx).abs();
                  if (d < bestDist) {
                    bestDist = d;
                    bestIdx = i;
                  }
                }
                if (bestDist <= 34) {
                  onTapSemester!(trend[bestIdx].semester);
                }
              },
        child: CustomPaint(
          size: Size(width, height),
          painter: _TrendPainter(
            trend: trend,
            selectedSemester: selectedSemester,
            accent: BegiNingColors.accent,
            secondary: context.lineSecondary,
            border: context.borderColor,
            surface: context.surfaceColor,
            textPrimary: context.textPrimary,
            textSecondary: context.textSecondary,
            textMuted: context.textMuted,
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.trend,
    required this.selectedSemester,
    required this.accent,
    required this.secondary,
    required this.border,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
  });

  final List<SemesterTrendItem> trend;
  final String? selectedSemester;
  final Color accent;
  final Color secondary;
  final Color border;
  final Color surface;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 34.0;
    const padR = 26.0;
    const padT = 24.0;
    const padB = 38.0;
    final pw = size.width - padL - padR;
    final ph = size.height - padT - padB;
    final n = trend.length;

    final gpas = trend.map((e) => e.gpa).whereType<double>().toList();
    final scs = trend.map((e) => e.avgScore).whereType<double>().toList();

    var minG = gpas.isNotEmpty
        ? ((gpas.reduce(math.min) - 0.2) * 10).floor() / 10
        : 2.0;
    var maxG = gpas.isNotEmpty
        ? ((gpas.reduce(math.max) + 0.2) * 10).ceil() / 10
        : 4.0;
    if (maxG - minG < 0.5) {
      minG -= 0.25;
      maxG += 0.25;
    }

    var minS = scs.isNotEmpty
        ? (scs.reduce(math.min) - 3).floorToDouble()
        : 70.0;
    var maxS = scs.isNotEmpty
        ? (scs.reduce(math.max) + 3).ceilToDouble()
        : 95.0;
    if (maxS - minS < 6) {
      minS -= 3;
      maxS += 3;
    }

    double xAt(int i) => n == 1 ? padL + pw / 2 : padL + (i / (n - 1)) * pw;
    double yG(double v) => padT + (1.0 - (v - minG) / (maxG - minG)) * ph;
    double yS(double v) => padT + (1.0 - (v - minS) / (maxS - minS)) * ph;

    // Grid lines and left GPA labels (dashed top/mid, solid baseline)
    final gridPaint = Paint()
      ..color = border
      ..strokeWidth = 1;
    for (var s = 0; s <= 2; s++) {
      final r = s / 2.0;
      final y = padT + r * ph;
      if (s == 2) {
        canvas.drawLine(
          Offset(padL, y),
          Offset(size.width - padR, y),
          gridPaint,
        );
      } else {
        _drawDashedLine(
          canvas,
          Offset(padL, y),
          Offset(size.width - padR, y),
          gridPaint,
          dash: 3,
          gap: 3,
        );
      }
      final labelVal = (maxG - r * (maxG - minG)).toStringAsFixed(1);
      _drawText(
        canvas,
        labelVal,
        Offset(padL - 5, y - 5),
        TextStyle(fontSize: 9.5, color: textMuted),
        alignRight: true,
      );
    }

    final gPts = <Offset>[];
    final sPts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final x = xAt(i);
      final it = trend[i];
      if (it.gpa != null) gPts.add(Offset(x, yG(it.gpa!)));
      if (it.avgScore != null) sPts.add(Offset(x, yS(it.avgScore!)));
    }

    Path buildCurve(List<Offset> pts) {
      final path = Path();
      if (pts.isEmpty) return path;
      path.moveTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final cx = (pts[i].dx + pts[i + 1].dx) / 2;
        path.cubicTo(
          cx,
          pts[i].dy,
          cx,
          pts[i + 1].dy,
          pts[i + 1].dx,
          pts[i + 1].dy,
        );
      }
      return path;
    }

    if (gPts.length >= 2) {
      final linePath = buildCurve(gPts);
      final areaPath = Path.from(linePath)
        ..lineTo(gPts.last.dx, padT + ph)
        ..lineTo(gPts.first.dx, padT + ph)
        ..close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.22),
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, padT, size.width, ph));
      canvas.drawPath(areaPath, fillPaint);
    }

    if (sPts.length >= 2) {
      final sPaint = Paint()
        ..color = secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      _drawDashedPath(canvas, buildCurve(sPts), sPaint, dash: 4, gap: 3);
    }

    if (gPts.length >= 2) {
      final gPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4;
      canvas.drawPath(buildCurve(gPts), gPaint);
    }

    for (var i = 0; i < n; i++) {
      final it = trend[i];
      final x = xAt(i);
      final sel = selectedSemester != null && selectedSemester == it.semester;
      final shortSem = it.semester.replaceFirstMapped(
        RegExp(r'^20(\d{2})-20(\d{2})[-\s]*'),
        (m) => '${m.group(1)}-${m.group(2)}·',
      );

      if (it.avgScore != null) {
        final ys = yS(it.avgScore!);
        canvas.drawCircle(Offset(x, ys), 3.4, Paint()..color = surface);
        canvas.drawCircle(
          Offset(x, ys),
          3.4,
          Paint()
            ..color = secondary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        _drawText(
          canvas,
          it.avgScore!.toStringAsFixed(1),
          Offset(x, ys + 5),
          TextStyle(fontSize: 9.5, color: secondary),
          alignCenter: true,
        );
      }

      if (it.gpa != null) {
        final yg = yG(it.gpa!);
        final r = sel ? 5.5 : 4.2;
        canvas.drawCircle(Offset(x, yg), r, Paint()..color = surface);
        canvas.drawCircle(
          Offset(x, yg),
          r,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = sel ? 2.8 : 2.2,
        );
        _drawText(
          canvas,
          it.gpa!.toStringAsFixed(2),
          Offset(x, yg - 17),
          TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          alignCenter: true,
        );
      }

      _drawText(
        canvas,
        shortSem,
        Offset(x, padT + ph + 8),
        TextStyle(
          fontSize: 10,
          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
          color: sel ? accent : textSecondary,
        ),
        alignCenter: true,
      );
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final total = (end - start).distance;
    if (total <= 0) return;
    final dir = (end - start) / total;
    var d = 0.0;
    while (d < total) {
      final next = math.min(total, d + dash);
      canvas.drawLine(start + dir * d, start + dir * next, paint);
      d = next + gap;
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(metric.length, distance + dash);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos,
    TextStyle style, {
    bool alignCenter = false,
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = pos.dx;
    if (alignCenter) dx -= tp.width / 2;
    if (alignRight) dx -= tp.width;
    tp.paint(canvas, Offset(dx, pos.dy));
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.trend != trend ||
        oldDelegate.selectedSemester != selectedSemester ||
        oldDelegate.surface != surface;
  }
}
