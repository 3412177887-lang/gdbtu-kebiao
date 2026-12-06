import 'package:flutter/material.dart';
import '../../models/app_config.dart';
import '../../models/timetable_state.dart';
import '../widgets/rubber_segment.dart';

class SettingsScreen extends StatelessWidget {
  final TimetableData data;
  final AppRemoteConfig config;
  final ValueChanged<bool> onReminderToggled;
  final ValueChanged<int> onReminderMinutesChanged;
  final ValueChanged<bool> onShowNonCurrentWeekChanged;
  final ValueChanged<String> onStartMondayChanged;
  final ValueChanged<String> onUnexemptCourse;
  final VoidCallback onRestoreHiddenCourses;
  final VoidCallback onCheckRemoteConfig;
  final VoidCallback onResync;
  final VoidCallback onReplayOnboarding;
  final VoidCallback onClearData;

  const SettingsScreen({
    super.key,
    required this.data,
    required this.config,
    required this.onReminderToggled,
    required this.onReminderMinutesChanged,
    required this.onShowNonCurrentWeekChanged,
    required this.onStartMondayChanged,
    required this.onUnexemptCourse,
    required this.onRestoreHiddenCourses,
    required this.onCheckRemoteConfig,
    required this.onResync,
    required this.onReplayOnboarding,
    required this.onClearData,
  });

  Future<void> _pickStartMonday(BuildContext context) async {
    final initial = data.startMondayDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2032, 12, 31),
      helpText: '选择本学期第 1 周的周一日期',
    );
    if (picked == null) return;
    // Snap to Monday of the picked week
    final monday = picked.subtract(Duration(days: picked.weekday - 1));
    final formatted =
        '${monday.year.toString().padLeft(4, '0')}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
    onStartMondayChanged(formatted);
  }

  void _showBellScheduleSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const Text(
                '学校作息时间表（第 1–11 节）',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ...config.bellSchedule.map(
                (b) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 14,
                    child: Text(
                      '${b.period}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  title: Text('${b.section} ${b.label}'),
                  trailing: Text(
                    '${b.start} - ${b.end}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hiddenCount = data.courses.where((c) => c.isHidden).length;
    final syncedTime = data.lastSyncedAt;
    final syncedLabel = syncedTime == null
        ? '尚未同步'
        : '${syncedTime.month}月${syncedTime.day}日 '
            '${syncedTime.hour.toString().padLeft(2, '0')}:${syncedTime.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('课表设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _sectionTitle(context, '课前提醒'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('开启上课前本地提醒'),
                  subtitle: const Text('无需联网，自动提前通知教室和节次'),
                  value: data.reminderEnabled,
                  onChanged: onReminderToggled,
                ),
                if (data.reminderEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '提前提醒时长',
                          style: TextStyle(fontSize: 12.5),
                        ),
                        const SizedBox(height: 8),
                        RubberSegment<int>(
                          expand: true,
                          height: 36,
                          fontSize: 12.5,
                          radius: 10,
                          inset: 3,
                          items: const [
                            RubberSegmentItem(value: 10, label: '10分'),
                            RubberSegmentItem(value: 15, label: '15分'),
                            RubberSegmentItem(value: 20, label: '20分'),
                            RubberSegmentItem(value: 30, label: '30分'),
                          ],
                          value: data.reminderMinutesBefore,
                          onChanged: onReminderMinutesChanged,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(context, '校历与显示'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: const Text('当前学期'),
                  subtitle: Text(data.semesterName),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.event_note_outlined),
                  title: const Text('第 1 周周一日期'),
                  subtitle: Text('${data.semesterStartMonday}（共 ${data.totalWeeks} 周）'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickStartMonday(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.access_time_rounded),
                  title: const Text('查看作息时间表'),
                  subtitle: const Text('上午 08:00 起 · 晚课 21:10 止'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showBellScheduleSheet(context),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('周课表显示非本周课程'),
                  subtitle: const Text('在周网格中以淡灰色显示其他周次的课'),
                  value: data.showNonCurrentWeekInGrid,
                  onChanged: onShowNonCurrentWeekChanged,
                ),
                if (data.exemptCourseNames.isNotEmpty) ...[
                  const Divider(height: 1),
                  ...data.exemptCourseNames.map(
                    (courseName) => ListTile(
                      leading: const Icon(Icons.hearing_disabled_rounded),
                      title: Text('免听：$courseName'),
                      subtitle: const Text('已全周隐藏且不提醒，点右侧可恢复'),
                      trailing: TextButton(
                        onPressed: () => onUnexemptCourse(courseName),
                        child: const Text('恢复'),
                      ),
                    ),
                  ),
                ],
                if (hiddenCount > 0) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.restore_rounded),
                    title: Text('恢复单次隐藏的课程（$hiddenCount 条）'),
                    onTap: onRestoreHiddenCourses,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(context, '数据同步与远程规则'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sync_rounded),
                  title: const Text('重新同步教务课表'),
                  subtitle: Text('上次同步：$syncedLabel'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    onResync();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('检查校历与解析规则更新'),
                  subtitle: Text(
                    '当前规则版本：${config.configVersion} · 仅下发规则，不上传个人数据',
                  ),
                  onTap: onCheckRemoteConfig,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('重看首次引导'),
                  subtitle: const Text('预览 3 步磨砂引导页与课前提醒设置'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    onReplayOnboarding();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    '清空本机课表数据',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('清空本机课表？'),
                        content: const Text('将删除本机保存的所有同步课程与手动课程，之后可随时重新登录同步。'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('取消'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('确认清空'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      onClearData();
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
