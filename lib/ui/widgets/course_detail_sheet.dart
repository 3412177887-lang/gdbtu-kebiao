import 'package:flutter/material.dart';
import '../../models/app_config.dart';
import '../../models/course.dart';
import '../theme/app_theme.dart';

class CourseDetailSheet extends StatelessWidget {
  final CourseItem course;
  final AppRemoteConfig config;
  final VoidCallback onEdit;
  final VoidCallback onHideOrDelete;

  const CourseDetailSheet({
    super.key,
    required this.course,
    required this.config,
    required this.onEdit,
    required this.onHideOrDelete,
  });

  static const _weekdays = ['', '周一', '周二', '周三', '周四', '周五', '周六', '周日'];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = CoursePalette.of(course.colorIndex);
    final scheme = Theme.of(context).colorScheme;
    final periodLabel = course.startPeriod == course.endPeriod
        ? '第${course.startPeriod}节'
        : '第${course.startPeriod}-${course.endPeriod}节';
    final timeRange =
        config.timeRangeLabel(course.startPeriod, course.endPeriod);

    final sourceLabel = course.source == CourseSource.manual
        ? '手动添加'
        : course.isEditedByUser
            ? '教务同步 · 已微调'
            : '教务同步';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 6,
                  height: 44,
                  margin: const EdgeInsets.only(top: 2, right: 12),
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? palette.bgDark : palette.bgLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sourceLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? palette.fgDark : palette.fgLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _infoRow(
              context,
              Icons.schedule_rounded,
              '时间',
              '${_weekdays[course.dayOfWeek]} · $periodLabel（$timeRange）',
            ),
            _infoRow(
              context,
              Icons.location_on_outlined,
              '教室',
              course.location.isEmpty ? '未填写地点' : course.location,
            ),
            if (course.teacher.isNotEmpty)
              _infoRow(context, Icons.person_outline_rounded, '教师', course.teacher),
            _infoRow(
              context,
              Icons.date_range_rounded,
              '周次',
              course.weeksText.isEmpty
                  ? CourseItem.formatWeeksLabel(course.weeks)
                  : course.weeksText,
            ),
            if (course.credits.isNotEmpty || course.courseCode.isNotEmpty)
              _infoRow(
                context,
                Icons.school_outlined,
                '课程信息',
                [
                  if (course.courseCode.isNotEmpty) '代码 ${course.courseCode}',
                  if (course.credits.isNotEmpty) '${course.credits} 学分',
                ].join(' · '),
              ),
            if (course.note.isNotEmpty)
              _infoRow(context, Icons.sticky_note_2_outlined, '备注', course.note),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onHideOrDelete();
                    },
                    icon: Icon(
                      course.source == CourseSource.manual
                          ? Icons.delete_outline_rounded
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                    label: Text(
                      course.source == CourseSource.manual ? '删除课程' : '隐藏此课',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('微调 / 编辑'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
