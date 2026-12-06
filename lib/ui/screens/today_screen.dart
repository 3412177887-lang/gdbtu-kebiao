import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/app_config.dart';
import '../../models/course.dart';
import '../../models/timetable_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tactile_tap.dart';

class TodayScreen extends StatefulWidget {
  final TimetableData data;
  final AppRemoteConfig config;
  final VoidCallback onSyncTap;
  final VoidCallback onAddManualTap;
  final void Function(CourseItem course) onCourseTap;

  const TodayScreen({
    super.key,
    required this.data,
    required this.config,
    required this.onSyncTap,
    required this.onAddManualTap,
    required this.onCourseTap,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  int? _manualDayOffset;

  static const _weekdays = ['', '周一', '周二', '周三', '周四', '周五', '周六', '周日'];

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  DayScheduleView _resolveView() {
    if (_manualDayOffset == null) {
      return widget.data.resolvePrimaryDay(_now, widget.config);
    }
    final base = DateTime(_now.year, _now.month, _now.day)
        .add(Duration(days: _manualDayOffset!));
    return DayScheduleView(
      date: base,
      weekNumber: widget.data.weekNumberForDate(base),
      isTomorrowPreview: _manualDayOffset == 1,
      courses: widget.data.coursesForDate(base),
    );
  }

  String _formatCountdown(int diffMinutes) {
    if (diffMinutes <= 0) return '即将开始';
    final h = diffMinutes ~/ 60;
    final m = diffMinutes % 60;
    if (h == 0) return '$m 分钟后';
    if (m == 0) return '$h 小时后';
    return '$h 小时 $m 分后';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.data.hasAnyCourses) {
      return _buildEmptyOnboarding(context);
    }

    final view = _resolveView();
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final nowMin = _now.hour * 60 + _now.minute;
    final showingTomorrow = view.isTomorrowPreview;
    final dow = _weekdays[view.date.weekday];
    final weekLabel =
        view.weekNumber >= 1 && view.weekNumber <= widget.data.totalWeeks
            ? '第 ${view.weekNumber} 周'
            : (view.weekNumber < 1 ? '未开学' : '已结课');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      children: [
        // Quiet editorial date header + gliding Today/Tomorrow switch
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${view.date.month}月${view.date.day}日 $dow',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${showingTomorrow ? '明日预告 · ' : ''}$weekLabel · 共 ${view.courses.length} 门课',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _buildGlideDaySwitch(context, showingTomorrow ? 1 : 0),
          ],
        ),
        const SizedBox(height: 16),

        AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) {
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(showingTomorrow ? 0.04 : -0.04, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            );
          },
          child: Column(
            key: ValueKey('${view.date.toIso8601String()}_${view.courses.length}'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFocusCard(context, view, nowMin),
              if (view.courses.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
                  child: Row(
                    children: [
                      Text(
                        showingTomorrow ? '明日安排' : '今日安排',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      if (widget.data.lastSyncedAt != null)
                        Text(
                          '本机离线缓存',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                          ),
                        ),
                    ],
                  ),
                ),
                ...List.generate(
                  view.courses.length,
                  (idx) => _buildTimelineRow(
                    context,
                    view.courses[idx],
                    index: idx,
                    isTomorrow: showingTomorrow,
                    nowMin: nowMin,
                    reduceMotion: reduceMotion,
                  ),
                ),
              ],
            ],
          ),
        ),

        if (widget.data.unslottedCourses.isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildUnslottedSection(context),
        ],
      ],
    );
  }

  Widget _buildGlideDaySwitch(BuildContext context, int selectedIdx) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Container(
      width: 106,
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt(context),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment:
                selectedIdx == 0 ? Alignment.centerLeft : Alignment.centerRight,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Container(
              width: 50,
              height: 28,
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _manualDayOffset = 0);
                  },
                  child: Center(
                    child: Text(
                      '今天',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selectedIdx == 0 ? FontWeight.w600 : FontWeight.w500,
                        color: selectedIdx == 0
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _manualDayOffset = 1);
                  },
                  child: Center(
                    child: Text(
                      '明天',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selectedIdx == 1 ? FontWeight.w600 : FontWeight.w500,
                        color: selectedIdx == 1
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFocusCard(
    BuildContext context,
    DayScheduleView view,
    int nowMin,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final accent = AppColors.accent(context);

    if (view.courses.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              view.isTomorrowPreview ? '明天没有排课' : '今天没有排课',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              '可以自由安排自习或休息时间',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    CourseItem? focusCourse;
    var isOngoing = false;
    var allFinishedToday = false;

    if (view.isTomorrowPreview) {
      focusCourse = view.courses.first;
    } else {
      for (final c in view.courses) {
        final sMin = widget.config.periodOf(c.startPeriod)?.startMinutes ?? 480;
        final eMin = widget.config.periodOf(c.endPeriod)?.endMinutes ?? 580;
        if (nowMin >= sMin && nowMin < eMin) {
          focusCourse = c;
          isOngoing = true;
          break;
        }
        if (nowMin < sMin) {
          focusCourse = c;
          break;
        }
      }
      if (focusCourse == null) {
        allFinishedToday = true;
      }
    }

    if (allFinishedToday) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '今日课程已全部结束',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              '点右上角切到「明天」可提前查看明日早课',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    final c = focusCourse!;
    final startBell = widget.config.periodOf(c.startPeriod);
    final endBell = widget.config.periodOf(c.endPeriod);
    final sMin = startBell?.startMinutes ?? 480;
    final eMin = endBell?.endMinutes ?? 580;

    final statusText = view.isTomorrowPreview
        ? '明日第一节 · ${startBell?.start ?? ''}'
        : isOngoing
            ? '正在上课 · 还剩 ${eMin - nowMin} 分钟下课'
            : '下一节 · ${_formatCountdown(sMin - nowMin)}';

    final periodLabel = c.startPeriod == c.endPeriod
        ? '第${c.startPeriod}节'
        : '${c.startPeriod}-${c.endPeriod}节';

    final progress = isOngoing && eMin > sMin
        ? ((nowMin - sMin) / (eMin - sMin)).clamp(0.0, 1.0)
        : null;

    return TactileTap(
      onTap: () => widget.onCourseTap(c),
      pressedScale: 0.985,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 7),
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
                Text(
                  periodLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              c.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              c.location.isEmpty ? '教室待定' : c.location,
              style: TextStyle(
                fontSize: 13.5,
                color: scheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              [
                widget.config.timeRangeLabel(c.startPeriod, c.endPeriod),
                if (c.teacher.isNotEmpty) c.teacher,
              ].join(' · '),
              style: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (_, val, __) => LinearProgressIndicator(
                    value: val,
                    minHeight: 3,
                    backgroundColor: AppColors.surfaceAlt(context),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineRow(
    BuildContext context,
    CourseItem course, {
    required int index,
    required bool isTomorrow,
    required int nowMin,
    required bool reduceMotion,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final palette = CoursePalette.of(course.colorIndex);
    final startBell = widget.config.periodOf(course.startPeriod);
    final endBell = widget.config.periodOf(course.endPeriod);
    final eMin = endBell?.endMinutes ?? 580;
    final isPast = !isTomorrow && nowMin >= eMin;

    final periodLabel = course.startPeriod == course.endPeriod
        ? '第${course.startPeriod}节'
        : '${course.startPeriod}-${course.endPeriod}节';

    final bg = isDark ? palette.bgDark : palette.bgLight;
    final fg = isDark ? palette.fgDark : palette.fgLight;

    final row = Opacity(
      opacity: isPast ? 0.45 : 1.0,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 48,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      startBell?.start ?? '--:--',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      endBell?.end ?? '--:--',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TactileTap(
                onTap: () => widget.onCourseTap(course),
                pressedScale: 0.978,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              course.name,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: fg,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            course.source == CourseSource.manual
                                ? '手动'
                                : (course.isRetake ? '重修' : periodLabel),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: fg.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        [
                          course.location.isEmpty ? '地点待定' : course.location,
                          if (course.teacher.isNotEmpty) course.teacher,
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: fg.withValues(alpha: 0.8),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (reduceMotion) return row;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 200 + (index.clamp(0, 5) * 30)),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: child,
        ),
      ),
      child: row,
    );
  }

  Widget _buildUnslottedSection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        title: Text(
          '无固定时间课程（${widget.data.unslottedCourses.length}）',
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: widget.data.unslottedCourses.map((u) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (u.timeLocation.isNotEmpty)
                        Text(
                          u.timeLocation,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (u.credits.isNotEmpty)
                  Text(
                    '${u.credits} 学分',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyOnboarding(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt(context),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.calendar_today_outlined,
                size: 30,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '打开即看今日课表',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              '首次登录学校统一身份认证即可自动同步整学期课表与校历。\n数据仅保存在本机，之后无需登录离线秒开。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: widget.onSyncTap,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('登录并同步教务课表'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: widget.onAddManualTap,
              child: const Text('先手动添加课程'),
            ),
          ],
        ),
      ),
    );
  }
}
