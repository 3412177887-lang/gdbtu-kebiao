import 'package:flutter/material.dart';
import '../../models/app_config.dart';
import '../../models/timetable_state.dart';
import '../../services/native_bridge.dart';
import '../../services/notification_service.dart';
import '../../services/update_service.dart';
import '../widgets/feedback_sheet.dart';
import '../widgets/rubber_segment.dart';
import '../widgets/update_dialog.dart';
import 'creator_screen.dart';

class SettingsScreen extends StatefulWidget {
  final TimetableData data;
  final AppRemoteConfig config;
  final ValueChanged<bool> onReminderToggled;
  final ValueChanged<int> onReminderMinutesChanged;
  final Future<bool> Function() onSendTestReminder;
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
    required this.onSendTestReminder,
    required this.onShowNonCurrentWeekChanged,
    required this.onStartMondayChanged,
    required this.onUnexemptCourse,
    required this.onRestoreHiddenCourses,
    required this.onCheckRemoteConfig,
    required this.onResync,
    required this.onReplayOnboarding,
    required this.onClearData,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  LocalAppInfo _appInfo = LocalAppInfo.fallback;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    final info = await NativeBridge.getAppInfo();
    if (mounted) {
      setState(() => _appInfo = info);
    }
  }

  Future<void> _checkAppUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    final res = await UpdateService.checkForUpdate();
    if (!mounted) return;
    setState(() {
      _checkingUpdate = false;
      _appInfo = res.localInfo;
    });

    if (res.hasUpdate && res.remote != null) {
      await showUpdateDialog(
        context,
        release: res.remote!,
        localInfo: res.localInfo,
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.error ?? '当前已是最新版本 v${res.localInfo.versionName}',
        ),
      ),
    );
  }

  void _showPinWidgetSheet(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '一键添加桌面小组件',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '选择一款样式直接添加到手机桌面，不进 App 也能随时看教室和下节倒计时：',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.view_agenda_outlined),
                        title: const Text('今日课表（推荐 · 宽卡）'),
                        subtitle: const Text('展示今日最多 3 节剩余课程，课后自动切明日预告'),
                        trailing: const Icon(Icons.add_circle_outline_rounded),
                        onTap: () => _pinWidgetFromSheet(ctx, 'today', '今日课表'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.crop_square_rounded),
                        title: const Text('下一节课（小巧 · 方卡）'),
                        subtitle: const Text('紧凑展示下一节课程名、教室与上课时间'),
                        trailing: const Icon(Icons.add_circle_outline_rounded),
                        onTap: () => _pinWidgetFromSheet(ctx, 'next', '下一节课'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '提示：小米/红米/OPPO/vivo/华为等国产桌面可能默认拦截一键添加；如点击后未弹窗，点下方打开权限开启「桌面快捷方式」，或回到桌面双指捏合 → 添加小组件 → 搜索「GClass 课刻」手动拖放。',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      NativeBridge.openAppSettings();
                    },
                    icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                    label: const Text('打开应用权限设置（开启桌面快捷方式）'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pinWidgetFromSheet(
    BuildContext sheetCtx,
    String kind,
    String label,
  ) async {
    final status = await NativeBridge.pinWidget(kind);
    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
    if (!mounted) return;
    final msg = switch (status) {
      PinWidgetStatus.requested =>
        '已发起添加「$label」：若未弹出确认窗或桌面没出现，请开启「桌面快捷方式」权限或回桌面双指捏合手动添加',
      PinWidgetStatus.unsupported =>
        '当前桌面不支持一键唤起，请回到桌面双指捏合 → 小组件 → 找到「GClass 课刻」手动拖放',
      PinWidgetStatus.failed => '唤起失败，请回到桌面手动添加「GClass 课刻」小组件',
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: '去开权限',
          onPressed: () => NativeBridge.openAppSettings(),
        ),
      ),
    );
  }

  void _showReminderKeepAliveSheet(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '后台防拦截与提醒测试',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '课前提醒托管给系统闹钟，不需要 App 一直挂在后台；但小米、华为、OPPO、vivo 等系统建议开启以下三项，防止杀后台后不弹横幅或漏弹：',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.notifications_active_rounded),
                        title: const Text('开启顶部横幅弹窗与震动'),
                        subtitle: const Text('直达提醒渠道设置，勾选「横幅/悬浮通知」与「震动」'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => NativeBridge.openNotificationChannelSettings(
                          NotificationService.channelId,
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.battery_saver_rounded),
                        title: const Text('允许后台无限制运行'),
                        subtitle: Text(
                          _appInfo.ignoringBattery
                              ? '已加入系统电池优化白名单'
                              : '点此将 GClass 课刻加入电池优化白名单',
                        ),
                        trailing: Icon(
                          _appInfo.ignoringBattery
                              ? Icons.check_circle_rounded
                              : Icons.chevron_right_rounded,
                          color: _appInfo.ignoringBattery
                              ? const Color(0xFF22C55E)
                              : null,
                        ),
                        onTap: () async {
                          await NativeBridge.openBatterySettings();
                          await _loadAppInfo();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.alarm_on_rounded),
                        title: const Text('开启精准定时闹钟'),
                        subtitle: const Text('避免系统省电把课前提醒延迟 5–15 分钟'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => NativeBridge.openExactAlarmSettings(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final ok = await widget.onSendTestReminder();
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? '已预约 5 秒后弹出测试提醒，你可以立刻切回桌面或锁屏测试'
                                  : '当前环境暂不支持本地通知（请在手机端测试）',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('发送 5 秒后测试提醒'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickStartMonday(BuildContext context) async {
    final initial = widget.data.startMondayDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2032, 12, 31),
      helpText: '选择本学期第 1 周的周一日期',
    );
    if (picked == null) return;
    final monday = picked.subtract(Duration(days: picked.weekday - 1));
    final formatted =
        '${monday.year.toString().padLeft(4, '0')}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
    widget.onStartMondayChanged(formatted);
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
              ...widget.config.bellSchedule.map(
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
    final data = widget.data;
    final config = widget.config;
    final hiddenCount = data.courses.where((c) => c.isHidden).length;
    final syncedTime = data.lastSyncedAt;
    final syncedLabel = syncedTime == null
        ? '尚未同步'
        : '${syncedTime.month}月${syncedTime.day}日 '
            '${syncedTime.hour.toString().padLeft(2, '0')}:${syncedTime.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('课表设置')),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _sectionTitle(context, '课前提醒'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('开启上课前本地提醒'),
                  subtitle: const Text('无需联网，托管给系统闹钟准点通知教室和节次'),
                  value: data.reminderEnabled,
                  onChanged: widget.onReminderToggled,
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
                          onChanged: widget.onReminderMinutesChanged,
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('后台防拦截与提醒测试'),
                  subtitle: const Text('配置电池白名单、精准闹钟并测试锁屏弹通知'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showReminderKeepAliveSheet(context),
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
                ListTile(
                  leading: const Icon(Icons.widgets_outlined),
                  title: const Text('一键添加桌面小组件'),
                  subtitle: const Text('直接把「今日课表」或「下一节课」放到手机桌面'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showPinWidgetSheet(context),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('周课表显示非本周课程'),
                  subtitle: const Text('在周网格中以淡灰色显示其他周次的课'),
                  value: data.showNonCurrentWeekInGrid,
                  onChanged: widget.onShowNonCurrentWeekChanged,
                ),
                if (data.exemptCourseNames.isNotEmpty) ...[
                  const Divider(height: 1),
                  ...data.exemptCourseNames.map(
                    (courseName) => ListTile(
                      leading: const Icon(Icons.hearing_disabled_rounded),
                      title: Text('免听：$courseName'),
                      subtitle: const Text('已全周隐藏且不提醒，点右侧可恢复'),
                      trailing: TextButton(
                        onPressed: () => widget.onUnexemptCourse(courseName),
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
                    onTap: widget.onRestoreHiddenCourses,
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
                    widget.onResync();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('检查校历与解析规则更新'),
                  subtitle: Text(
                    '当前规则版本：${config.configVersion} · 仅下发规则，不上传个人数据',
                  ),
                  onTap: widget.onCheckRemoteConfig,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('重看首次引导'),
                  subtitle: const Text('预览 3 步磨砂引导页与课前提醒设置'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onReplayOnboarding();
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
                      widget.onClearData();
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(context, '软件更新、反馈与关于'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text('检查软件更新'),
                  subtitle: Text(
                    '当前版本 v${_appInfo.versionName} (${_appInfo.versionCode}) · 支持应用内直装新版',
                  ),
                  trailing: _checkingUpdate
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _checkAppUpdate,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.feedback_outlined),
                  title: const Text('意见反馈与 Bug 上报'),
                  subtitle: const Text('遇到闪退、适配问题或好点子？直接传给作者'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showFeedbackSheet(
                    context,
                    configVersion: config.configVersion,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 34,
                      height: 34,
                      color: const Color(0xFF0B0E17),
                      child: Image.asset(
                        'assets/images/creator_avatar.png',
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.none,
                      ),
                    ),
                  ),
                  title: const Text('关于制作者 · ArousX'),
                  subtitle: const Text('只是一个校内的普通学生 · 主页与 GitHub'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CreatorScreen(
                          versionLabel:
                              'v${_appInfo.versionName} (${_appInfo.versionCode})',
                        ),
                      ),
                    );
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
