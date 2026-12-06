import 'package:flutter/material.dart';
import '../../models/app_config.dart';
import '../../models/course.dart';
import '../../models/timetable_state.dart';
import '../theme/app_theme.dart';

class WeekScreen extends StatefulWidget {
  final TimetableData data;
  final AppRemoteConfig config;
  final void Function(CourseItem course) onCourseTap;
  final VoidCallback onSyncTap;

  const WeekScreen({
    super.key,
    required this.data,
    required this.config,
    required this.onCourseTap,
    required this.onSyncTap,
  });

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  late PageController _pageController;
  late int _selectedWeek;

  static const double _rowHeight = 62.0;
  static const double _timeColWidth = 42.0;
  static const _weekdays = ['', '一', '二', '三', '四', '五', '六', '日'];

  int get _currentRealWeek => widget.data.clampedWeekForDate(DateTime.now());

  @override
  void initState() {
    super.initState();
    _selectedWeek = _currentRealWeek;
    _pageController = PageController(initialPage: _selectedWeek - 1);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToWeek(int week) {
    final target = week.clamp(1, widget.data.totalWeeks);
    setState(() => _selectedWeek = target);
    _pageController.animateToPage(
      target - 1,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _showWeekPicker() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '切换教学周',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(widget.data.totalWeeks, (i) {
                    final wk = i + 1;
                    final isSelected = wk == _selectedWeek;
                    final isCurrent = wk == _currentRealWeek;
                    return ChoiceChip(
                      label: Text(isCurrent ? '第$wk周(本周)' : '第$wk周'),
                      selected: isSelected,
                      onSelected: (_) {
                        Navigator.of(ctx).pop();
                        _jumpToWeek(wk);
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.data.hasAnyCourses) {
      return Center(
        child: FilledButton.icon(
          onPressed: widget.onSyncTap,
          icon: const Icon(Icons.sync_rounded),
          label: const Text('同步教务课表后查看整周网格'),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final isCurrent = _selectedWeek == _currentRealWeek;

    return Column(
      children: [
        // Week switcher bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed:
                    _selectedWeek > 1 ? () => _jumpToWeek(_selectedWeek - 1) : null,
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _showWeekPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '第 $_selectedWeek 周',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '本周',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      const Icon(Icons.arrow_drop_down_rounded, size: 20),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: _selectedWeek < widget.data.totalWeeks
                    ? () => _jumpToWeek(_selectedWeek + 1)
                    : null,
              ),
              const Spacer(),
              if (!isCurrent)
                TextButton(
                  onPressed: () => _jumpToWeek(_currentRealWeek),
                  child: const Text('回本周'),
                ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.data.totalWeeks,
            onPageChanged: (idx) => setState(() => _selectedWeek = idx + 1),
            itemBuilder: (context, idx) => _buildWeekGrid(context, idx + 1),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekGrid(BuildContext context, int week) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();

    final visibleCourses = widget.data.courses.where((c) {
      if (c.isHidden) return false;
      if (c.weeks.contains(week)) return true;
      return widget.data.showNonCurrentWeekInGrid;
    }).toList();

    // Auto-hide Sat & Sun when no visible courses fall on weekend -> wider Mon-Fri columns
    final hasWeekend = visibleCourses.any((c) => c.dayOfWeek >= 6);
    final dayCount = hasWeekend ? 7 : 5;
    final maxPeriod = visibleCourses.fold<int>(
      10,
      (prev, c) => c.endPeriod > prev ? c.endPeriod : prev,
    );

    final mondayDate = widget.data.dateForWeekAndDay(week, 1);

    return Column(
      children: [
        // Day header row
        Container(
          padding: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
              ),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: _timeColWidth,
                child: Center(
                  child: Text(
                    '${mondayDate.month}月',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              ...List.generate(dayCount, (i) {
                final dow = i + 1;
                final date = widget.data.dateForWeekAndDay(week, dow);
                final isToday = date.year == now.year &&
                    date.month == now.month &&
                    date.day == now.day;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: isToday
                        ? BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          )
                        : null,
                    child: Column(
                      children: [
                        Text(
                          '周${_weekdays[dow]}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isToday ? scheme.onPrimary : scheme.onSurface,
                          ),
                        ),
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 11,
                            color: isToday
                                ? scheme.onPrimary.withValues(alpha: 0.9)
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // Scrollable timetable body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final gridWidth = constraints.maxWidth - _timeColWidth;
                final colWidth = gridWidth / dayCount;
                final totalHeight = maxPeriod * _rowHeight;

                return SizedBox(
                  height: totalHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left bell-time column
                      SizedBox(
                        width: _timeColWidth,
                        child: Column(
                          children: List.generate(maxPeriod, (i) {
                            final p = i + 1;
                            final bell = widget.config.periodOf(p);
                            return SizedBox(
                              height: _rowHeight,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$p',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (bell != null)
                                    Text(
                                      bell.start,
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),

                      // Course grid stack
                      SizedBox(
                        width: gridWidth,
                        height: totalHeight,
                        child: Stack(
                          children: [
                            // Subtle horizontal grid lines
                            ...List.generate(maxPeriod, (i) {
                              return Positioned(
                                top: i * _rowHeight,
                                left: 0,
                                right: 0,
                                child: Divider(
                                  height: 1,
                                  thickness: 0.6,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : Colors.black.withValues(alpha: 0.05),
                                ),
                              );
                            }),

                            // Render non-current week courses underneath active ones
                            ...visibleCourses
                                .where((c) => !c.weeks.contains(week))
                                .map(
                                  (c) => _buildPositionedCard(
                                    context,
                                    c,
                                    colWidth: colWidth,
                                    isCurrentWeek: false,
                                  ),
                                ),
                            ...visibleCourses
                                .where((c) => c.weeks.contains(week))
                                .map(
                                  (c) => _buildPositionedCard(
                                    context,
                                    c,
                                    colWidth: colWidth,
                                    isCurrentWeek: true,
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPositionedCard(
    BuildContext context,
    CourseItem c, {
    required double colWidth,
    required bool isCurrentWeek,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = CoursePalette.of(c.colorIndex);
    final top = (c.startPeriod - 1) * _rowHeight + 2;
    final span = (c.endPeriod - c.startPeriod + 1).clamp(1, 11);
    final height = span * _rowHeight - 4;
    final left = (c.dayOfWeek - 1) * colWidth + 2;
    final width = colWidth - 4;

    final bgColor = isCurrentWeek
        ? (isDark ? palette.bgDark : palette.bgLight)
        : (isDark ? const Color(0xFF1E222B) : const Color(0xFFECEFF4));
    final fgColor = isCurrentWeek
        ? (isDark ? palette.fgDark : palette.fgLight)
        : Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.65);

    return Positioned(
      top: top,
      left: left,
      width: width,
      height: height,
      child: GestureDetector(
        onTap: () => widget.onCourseTap(c),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border(
              left: BorderSide(
                color: isCurrentWeek ? palette.accent : Colors.grey.shade400,
                width: 3,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.name,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                  height: 1.2,
                ),
                maxLines: span >= 3 ? 4 : 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (c.location.isNotEmpty) ...[
                const SizedBox(height: 3),
                Expanded(
                  child: Text(
                    '@${c.location}',
                    style: TextStyle(
                      fontSize: 10,
                      color: fgColor.withValues(alpha: 0.85),
                      height: 1.15,
                    ),
                    maxLines: span >= 3 ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (!isCurrentWeek)
                Text(
                  '非本周',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
