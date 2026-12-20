import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/utils/dates.dart';
import '../domain/measure.dart';
import 'number_text.dart';

const _plotHeight = 190.0;

/// A number over time: a dot for each day it was written down, and a line for
/// the average of the last seven days. Pointing at a day reads its value.
class NumberChart extends StatefulWidget {
  const NumberChart(
    this.measure, {
    required this.from,
    required this.to,
    super.key,
  });

  final Measure measure;
  final DateTime from;
  final DateTime to;

  @override
  State<NumberChart> createState() => _NumberChartState();
}

class _NumberChartState extends State<NumberChart> {
  DateTime? _pointed;

  @override
  Widget build(BuildContext context) {
    final measure = widget.measure;
    final dates = MaterialLocalizations.of(context);
    final shown = [
      for (final entry in measure.entries)
        if (!entry.day.isBefore(widget.from) && !entry.day.isAfter(widget.to))
          entry,
    ];
    if (shown.isEmpty) {
      return const Text(
        'No values in this time. Choose a longer one.',
        style: AppText.secondary,
      );
    }
    final line = [
      for (final entry in shown)
        (day: entry.day, value: measure.averageOn(entry.day)!),
    ];
    final all = [
      for (final entry in shown) entry.value,
      for (final point in line) point.value,
      ?measure.target,
    ];
    final steps = roundSteps(all.reduce(min), all.reduce(max));
    final read =
        shown.where((entry) => entry.day == _pointed).firstOrNull ?? shown.last;
    String say(double value) => measuredText(context, measure, value);

    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    TextPainter words(String text) => TextPainter(
      text: TextSpan(text: text, style: AppText.metadata),
      textScaler: scaler,
      textDirection: TextDirection.ltr,
    )..layout();

    final left = [for (final step in steps) words(numberText(context, step))];
    final gutter = left.map((text) => text.width).reduce(max) + 8;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.small,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(say(read.value), style: AppText.cardTitle),
            Text(
              '${dates.formatShortDate(read.day)}. '
              '7-day average ${say(measure.averageOn(read.day)!)}',
              style: AppText.secondary,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.small),
        Semantics(
          image: true,
          label:
              '${measure.title} from ${dates.formatShortDate(shown.first.day)} '
              'to ${dates.formatShortDate(shown.last.day)}: '
              '${say(shown.first.value)} to ${say(shown.last.value)}. '
              'Every value is listed below.',
          child: LayoutBuilder(
            builder: (context, room) {
              final plot = Rect.fromLTWH(
                gutter,
                6,
                room.maxWidth - gutter - 6,
                _plotHeight,
              );
              void point(Offset at) {
                final nearest = shown.reduce(
                  (a, b) =>
                      (_x(a.day, plot) - at.dx).abs() <=
                          (_x(b.day, plot) - at.dx).abs()
                      ? a
                      : b,
                );
                if (nearest.day != _pointed) {
                  setState(() => _pointed = nearest.day);
                }
              }

              return MouseRegion(
                onHover: (event) => point(event.localPosition),
                onExit: (_) => setState(() => _pointed = null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapDown: (details) => point(details.localPosition),
                  onHorizontalDragUpdate: (details) =>
                      point(details.localPosition),
                  child: CustomPaint(
                    size: Size(room.maxWidth, _plotHeight + 30),
                    painter: _ChartPainter(
                      plot: plot,
                      x: (day) => _x(day, plot),
                      steps: steps,
                      stepNames: left,
                      values: shown,
                      line: line,
                      target: measure.target,
                      targetName: measure.target == null
                          ? null
                          : words('Target ${say(measure.target!)}'),
                      start: words(dates.formatShortMonthDay(widget.from)),
                      end: words(dates.formatShortMonthDay(widget.to)),
                      pointed: _pointed == null ? null : read.day,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        const _Legend(),
      ],
    );
  }

  double _x(DateTime day, Rect plot) {
    final days = daysBetween(widget.from, widget.to);
    final share = days == 0 ? 1 : daysBetween(widget.from, day) / days;
    return plot.left + plot.width * share;
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      spacing: AppSpacing.standard,
      runSpacing: AppSpacing.micro,
      children: [
        for (final (width, height, color, name) in const [
          (7.0, 7.0, AppColors.accentMuted, 'Each day'),
          (16.0, 2.0, AppColors.accent, '7-day average'),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: AppRadii.pill,
                ),
              ),
              const SizedBox(width: AppSpacing.compact),
              Flexible(child: Text(name, style: AppText.metadata)),
            ],
          ),
      ],
    ),
  );
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.plot,
    required this.x,
    required this.steps,
    required this.stepNames,
    required this.values,
    required this.line,
    required this.target,
    required this.targetName,
    required this.start,
    required this.end,
    required this.pointed,
  });

  final Rect plot;
  final double Function(DateTime day) x;
  final List<double> steps;
  final List<TextPainter> stepNames;
  final List<DayValue> values;
  final List<DayValue> line;
  final double? target;
  final TextPainter? targetName;
  final TextPainter start;
  final TextPainter end;
  final DateTime? pointed;

  double _y(double value) =>
      plot.bottom -
      plot.height * (value - steps.first) / (steps.last - steps.first);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (final (i, step) in steps.indexed) {
      final y = _y(step);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      final name = stepNames[i];
      name.paint(
        canvas,
        Offset(plot.left - 8 - name.width, y - name.height / 2),
      );
    }
    final below = plot.bottom + 10;
    start.paint(canvas, Offset(plot.left, below));
    end.paint(canvas, Offset(plot.right - end.width, below));

    if (target case final target?) {
      final y = _y(target);
      final dash = Paint()
        ..color = AppColors.textSecondary
        ..strokeWidth = 1.5;
      for (var at = plot.left; at < plot.right; at += 10) {
        canvas.drawLine(
          Offset(at, y),
          Offset(min(at + 6, plot.right), y),
          dash,
        );
      }
    }
    if (pointed case final day?) {
      canvas.drawLine(
        Offset(x(day), plot.top),
        Offset(x(day), plot.bottom),
        Paint()
          ..color = AppColors.borderStrong
          ..strokeWidth = 1,
      );
    }

    // Smaller when many days share the width, so they stay apart.
    final radius = (plot.width / values.length / 3).clamp(1.5, 3.5);
    for (final entry in values) {
      canvas.drawCircle(
        Offset(x(entry.day), _y(entry.value)),
        radius,
        Paint()..color = AppColors.accentMuted,
      );
    }
    final path = Path();
    for (final (i, point) in line.indexed) {
      final at = Offset(x(point.day), _y(point.value));
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final read =
        values.where((entry) => entry.day == pointed).firstOrNull ??
        values.last;
    final at = Offset(x(read.day), _y(read.value));
    canvas
      ..drawCircle(at, 6.5, Paint()..color = AppColors.surfacePrimary)
      ..drawCircle(at, 4.5, Paint()..color = AppColors.textPrimary);

    // Last, so no dot or line runs through the words.
    if ((target, targetName) case (final target?, final name?)) {
      final y = _y(target);
      final above = y - name.height - 3;
      final corner = Offset(plot.left + 2, above < 0 ? y + 3 : above);
      canvas.drawRect(
        (corner & name.size).inflate(1),
        Paint()..color = AppColors.surfacePrimary,
      );
      name.paint(canvas, corner);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
