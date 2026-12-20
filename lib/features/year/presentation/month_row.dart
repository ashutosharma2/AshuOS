import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../domain/month_view.dart';

const _names = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Every month is drawn 31 days wide, so the same date is always in the same
/// place.
const _days = 31;
const _cellHeight = 10.0;
const _nameWidth = 44.0;
const _mark = 9.0;

/// How many projects and goals a month shows before it only counts the rest.
const _most = 4;

/// One month of the year: its days, and the projects and goals that fall in
/// it. Tapping it opens the month.
class MonthRow extends StatelessWidget {
  const MonthRow(
    this.view, {
    required this.today,
    required this.onOpen,
    super.key,
  });

  final MonthView view;
  final DateTime today;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isNow =
        view.month.year == today.year && view.month.month == today.month;
    final hidden = view.goals.length + view.projects.length - _most;
    final projects = view.projects.take(
      (_most - view.goals.length).clamp(0, _most),
    );

    return Semantics(
      button: true,
      label: _spoken(context),
      onTap: onOpen,
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.small,
            vertical: AppSpacing.small,
          ),
          child: MediaQuery.withClampedTextScaling(
            // The names share the row with 31 days. The month itself follows
            // the device's text size in full.
            maxScaleFactor: 1.3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _nameWidth,
                  child: Text(
                    _names[view.month.month - 1],
                    style: AppText.label.copyWith(
                      color: isNow ? AppColors.accent : null,
                      height: 1.2,
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, room) {
                      final day = room.maxWidth / _days;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 4),
                          CustomPaint(
                            size: const Size.fromHeight(_cellHeight),
                            painter: _DaysPainter(
                              length: view.length,
                              done: view.doneDays,
                              today: isNow ? today.day : null,
                            ),
                          ),
                          if (view.theme.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.compact,
                              ),
                              child: Text(
                                view.theme,
                                style: AppText.secondary.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          for (final mark in view.goals.take(_most))
                            _GoalLine(mark, dayWidth: day),
                          for (final span in projects)
                            _ProjectLine(span, dayWidth: day),
                          if (hidden > 0)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.micro,
                              ),
                              child: Text(
                                'And $hidden more',
                                style: AppText.metadata,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _spoken(BuildContext context) {
    String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
    return [
      MaterialLocalizations.of(context).formatMonthYear(view.month),
      if (view.theme.isNotEmpty) view.theme,
      if (view.doneDays.isNotEmpty)
        '${count(view.doneDays.length, 'day', 'days')} with something done',
      for (final mark in view.goals)
        mark.isFinished
            ? '${mark.goal.title} finished on day ${mark.day}'
            : '${mark.goal.title} due on day ${mark.day}',
      if (view.projects.isNotEmpty)
        count(view.projects.length, 'project', 'projects'),
    ].join(', ');
  }
}

/// The numbers above the months.
class DayScale extends StatelessWidget {
  const DayScale({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.small + _nameWidth,
        AppSpacing.small,
        AppSpacing.small,
        AppSpacing.micro,
      ),
      child: MediaQuery.withNoTextScaling(
        child: LayoutBuilder(
          builder: (context, room) {
            final width = room.maxWidth / _days;
            return SizedBox(
              height: 16,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final day in const [1, 5, 10, 15, 20, 25, 30])
                    Positioned(
                      left: width * (day - 0.5) - 12,
                      width: 24,
                      child: Text(
                        '$day',
                        textAlign: TextAlign.center,
                        style: AppText.metadata,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// What the marks mean.
class YearLegend extends StatelessWidget {
  const YearLegend({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.standard,
    runSpacing: AppSpacing.compact,
    children: [
      for (final (mark, meaning) in const [
        (
          SizedBox(
            width: _mark,
            height: _cellHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: _cellCorner,
              ),
            ),
          ),
          'Something done',
        ),
        (SizedBox(width: 18, child: _Bar()), 'Project'),
        (_Diamond(AppColors.textPrimary), 'Goal’s target date'),
        (_Diamond(AppColors.gold), 'Goal finished'),
      ])
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            mark,
            const SizedBox(width: AppSpacing.compact),
            Flexible(child: Text(meaning, style: AppText.metadata)),
          ],
        ),
    ],
  );
}

const _cellCorner = BorderRadius.all(Radius.circular(2));

class _DaysPainter extends CustomPainter {
  const _DaysPainter({
    required this.length,
    required this.done,
    required this.today,
  });

  final int length;
  final Set<int> done;
  final int? today;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width / _days;
    for (var day = 1; day <= length; day++) {
      final cell = _cellCorner.toRRect(
        Rect.fromLTWH((day - 1) * width + 1, 0, width - 2, size.height),
      );
      canvas.drawRRect(
        cell,
        Paint()
          ..color = done.contains(day)
              ? AppColors.accent
              : AppColors.surfaceHover,
      );
      if (day == today) {
        canvas.drawRRect(
          cell.inflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = AppColors.textPrimary,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DaysPainter old) =>
      old.length != length ||
      old.today != today ||
      !(old.done.length == done.length && old.done.containsAll(done));
}

/// A project's name, and the days it runs.
class _ProjectLine extends StatelessWidget {
  const _ProjectLine(this.span, {required this.dayWidth});

  final ProjectSpan span;
  final double dayWidth;

  @override
  Widget build(BuildContext context) {
    final left = (span.from - 1) * dayWidth;
    final right = (_days - span.to) * dayWidth;
    final fromRight = span.from > _days / 2;
    final name = span.project.title;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.compact),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // A name starts with its bar, or ends with it when there is no
            // room on the right.
            padding: EdgeInsets.only(
              left: fromRight ? 0 : left,
              right: fromRight ? right : 0,
            ),
            child: Text(
              span.project.isOpen ? name : '$name, finished',
              style: AppText.metadata.copyWith(color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: fromRight ? TextAlign.right : TextAlign.left,
            ),
          ),
          const SizedBox(height: 3),
          Padding(
            padding: EdgeInsets.only(left: left, right: right),
            child: const _Bar(),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 5,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accentMuted,
        borderRadius: AppRadii.pill,
      ),
    ),
  );
}

/// A goal's name beside a mark on its day.
class _GoalLine extends StatelessWidget {
  const _GoalLine(this.mark, {required this.dayWidth});

  final GoalMark mark;
  final double dayWidth;

  @override
  Widget build(BuildContext context) {
    final middle = (mark.day - 0.5) * dayWidth;
    final fromRight = mark.day > _days / 2;
    final name = mark.goal.title;
    final line = [
      _Diamond(mark.isFinished ? AppColors.gold : AppColors.textPrimary),
      const SizedBox(width: AppSpacing.compact),
      Expanded(
        child: Text(
          mark.isFinished ? '$name, finished' : name,
          style: AppText.metadata.copyWith(color: AppColors.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: fromRight ? TextAlign.right : TextAlign.left,
        ),
      ),
    ];
    final room = _days * dayWidth;
    return Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.compact,
        left: fromRight ? 0 : (middle - _mark / 2).clamp(0, room),
        right: fromRight ? (room - middle - _mark / 2).clamp(0, room) : 0,
      ),
      child: Row(children: fromRight ? line.reversed.toList() : line),
    );
  }
}

class _Diamond extends StatelessWidget {
  const _Diamond(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _mark,
    child: CustomPaint(painter: _DiamondPainter(color)),
  );
}

class _DiamondPainter extends CustomPainter {
  const _DiamondPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()..addPolygon([
      size.topCenter(Offset.zero),
      size.centerRight(Offset.zero),
      size.bottomCenter(Offset.zero),
      size.centerLeft(Offset.zero),
    ], true),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_DiamondPainter old) => old.color != color;
}
