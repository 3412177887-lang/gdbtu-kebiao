import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/native_bridge.dart';
import '../widgets/aurora_background.dart';

class CreatorScreen extends StatelessWidget {
  final String versionLabel;

  const CreatorScreen({
    super.key,
    required this.versionLabel,
  });

  static const String _siteUrl = 'https://arousx.fun';
  static const String _githubUrl = 'https://github.com/ArousX';

  Future<void> _openOrCopy(BuildContext context, String url, String label) async {
    final opened = await NativeBridge.openExternalUrl(url);
    if (!opened && context.mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已复制$label链接：$url')),
        );
      }
    }
  }

  Future<void> _copyOnly(BuildContext context, String url, String label) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已复制$label：$url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
        ),
        Positioned.fill(
          child: AuroraBackground(
            colorStops: const [
              Color(0xFF10B981),
              Color(0xFF3B82F6),
              Color(0xFFFFFFFF),
            ],
            amplitude: 0.9,
            blend: 0.55,
            heightFraction: 0.45,
            speed: 0.9,
            glow: 0.6,
            opacity: isDark ? 0.85 : 0.6,
            lightMode: !isDark,
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('关于制作者')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
            children: [
              // Creator Avatar & Signature Hero
              Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color?.withValues(
                        alpha: isDark ? 0.86 : 0.94,
                      ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.black.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF10B981),
                            Color(0xFF3B82F6),
                            Color(0xFF8B5CF6),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          width: 104,
                          height: 104,
                          color: const Color(0xFF0B0E17),
                          child: Image.asset(
                            'assets/images/creator_avatar.png',
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'ArousX',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '只是一个校内的普通学生',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFBFDBFE)
                              : scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '因为平时受够了查课表反复登录和加载转圈，顺手做了这款无广告、断网秒开的轻量课表。如果你觉得好用，欢迎分享给身边的同学。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.6,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  '个人主页与代码',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.language_rounded,
                          color: Color(0xFF38BDF8),
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        '个人官网',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(_siteUrl),
                      trailing: IconButton(
                        tooltip: '复制官网链接',
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () => _copyOnly(context, _siteUrl, '官网链接'),
                      ),
                      onTap: () => _openOrCopy(context, _siteUrl, '个人官网'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.code_rounded,
                          color: Color(0xFFA78BFA),
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        'GitHub 主页',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(_githubUrl),
                      trailing: IconButton(
                        tooltip: '复制 GitHub 链接',
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () =>
                            _copyOnly(context, _githubUrl, 'GitHub 链接'),
                      ),
                      onTap: () => _openOrCopy(context, _githubUrl, 'GitHub 主页'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.shield_outlined, size: 18),
                          SizedBox(width: 8),
                          Text(
                            '隐私与离线承诺',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'GClass 课刻不设账号体系、不植入广告、不上传你的教务账号、密码或个人课表。联网仅用于官方教务同步、解析规则热更新、版本更新检测与你主动提交的反馈。',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '当前版本：GClass 课刻 $versionLabel',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
