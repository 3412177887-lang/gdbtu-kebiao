import 'package:flutter/material.dart';
import '../widgets/aurora_background.dart';
import '../widgets/frosted_stepper.dart';
import '../widgets/rubber_segment.dart';

class OnboardingResult {
  final bool reminderEnabled;
  final int reminderMinutesBefore;
  final bool startSyncImmediately;

  const OnboardingResult({
    required this.reminderEnabled,
    required this.reminderMinutesBefore,
    required this.startSyncImmediately,
  });
}

/// First-launch welcome experience built around React Bits `<Stepper />`
/// floating cleanly over `<Aurora />`.
class OnboardingScreen extends StatefulWidget {
  final bool initialReminderEnabled;
  final int initialReminderMinutes;
  final ValueChanged<OnboardingResult> onFinished;

  const OnboardingScreen({
    super.key,
    this.initialReminderEnabled = true,
    this.initialReminderMinutes = 15,
    required this.onFinished,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late bool _reminderEnabled;
  late int _reminderMinutes;

  @override
  void initState() {
    super.initState();
    _reminderEnabled = widget.initialReminderEnabled;
    _reminderMinutes = widget.initialReminderMinutes;
  }

  void _complete({required bool syncNow}) {
    widget.onFinished(
      OnboardingResult(
        reminderEnabled: _reminderEnabled,
        reminderMinutesBefore: _reminderMinutes,
        startSyncImmediately: syncNow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
          ),
        ),
        Positioned.fill(
          child: AuroraBackground(
            colorStops: const [
              Color(0xFF10B981),
              Color(0xFF3B82F6),
              Color(0xFFFFFFFF),
            ],
            amplitude: 1.0,
            blend: 0.5,
            heightFraction: 0.5,
            speed: 1.0,
            glow: 0.65,
            opacity: isDark ? 0.9 : 0.68,
            lightMode: !isDark,
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '广工商课表',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '首次设置只需 10 秒，之后离线秒开',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FrostedStepper(
                      accentColor: const Color(0xFF3B82F6),
                      backButtonText: '上一步',
                      nextButtonText: '继续',
                      completeButtonText: '登录同步',
                      onFinalStepCompleted: () => _complete(syncNow: true),
                      steps: [
                        StepperStepData(
                          title: '欢迎',
                          child: _stepWelcome(context),
                        ),
                        StepperStepData(
                          title: '提醒',
                          child: _stepReminder(context),
                        ),
                        StepperStepData(
                          title: '同步',
                          child: _stepReady(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => _complete(syncNow: false),
                      child: Text(
                        '跳过引导，先直接进入首页',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepWelcome(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '一秒打开今日课程',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          '登录一次学校官方统一身份认证，整学期课表与校历 100% 存本机，不记录密码，断网照样秒开。',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        _bullet(
          context,
          Icons.bolt_rounded,
          '今日优先主页',
          '高亮下一节课倒计时，课后自动预告明天早课',
        ),
        _bullet(
          context,
          Icons.grid_view_rounded,
          '气泡周课表 & 重修免听',
          '同课名全周同色，重修撞课可一键整门免听',
        ),
        _bullet(
          context,
          Icons.shield_outlined,
          '仅连官方 · 离线安全',
          '账号密码只在学校官网验证，绝不上传第三方',
        ),
      ],
    );
  }

  Widget _stepReminder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '设置课前本地提醒',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          '开课前自动推送教室与节次，无需联网，随时可在设置里修改。',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            '开启课前提醒',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
          ),
          value: _reminderEnabled,
          onChanged: (v) => setState(() => _reminderEnabled = v),
        ),
        if (_reminderEnabled) ...[
          const SizedBox(height: 6),
          Text(
            '提前提醒时长',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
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
            value: _reminderMinutes,
            onChanged: (m) => setState(() => _reminderMinutes = m),
          ),
        ],
      ],
    );
  }

  Widget _stepReady(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '一切准备就绪',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          '点击右下角「登录同步」，登录一次学校统一身份认证即可自动导入你本学期的全部课程。',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.55,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _reminderEnabled
                      ? '已开启课前 $_reminderMinutes 分钟自动提醒'
                      : '课前提醒已关闭（后续可随时开启）',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bullet(
    BuildContext context,
    IconData icon,
    String title,
    String desc,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: const Color(0xFF60A5FA)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
