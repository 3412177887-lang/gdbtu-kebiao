import 'package:flutter/material.dart';
import '../../services/feedback_service.dart';
import 'rubber_segment.dart';

Future<void> showFeedbackSheet(
  BuildContext context, {
  required String configVersion,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FeedbackSheet(configVersion: configVersion),
  );
}

class _FeedbackSheet extends StatefulWidget {
  final String configVersion;

  const _FeedbackSheet({required this.configVersion});

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final _msgController = TextEditingController();
  final _contactController = TextEditingController();
  String _category = 'Bug 反馈';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _msgController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await FeedbackService.submit(
      category: _category,
      message: _msgController.text,
      contact: _contactController.text,
      configVersion: widget.configVersion,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (result.ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '意见反馈与 Bug 上报',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '反馈会直接发给作者本人；绝不附带你的课表、学号或密码。',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            RubberSegment<String>(
              expand: true,
              height: 38,
              fontSize: 13,
              radius: 11,
              inset: 3,
              items: const [
                RubberSegmentItem(value: 'Bug 反馈', label: 'Bug 反馈'),
                RubberSegmentItem(value: '功能建议', label: '功能建议'),
                RubberSegmentItem(value: '教务适配', label: '教务适配'),
              ],
              value: _category,
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _msgController,
              maxLines: 5,
              maxLength: 1000,
              decoration: InputDecoration(
                hintText: '详细说说你遇到的问题、闪退现象或想要的新功能...',
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contactController,
              maxLength: 80,
              decoration: InputDecoration(
                hintText: '联系方式（选填，如 QQ / 微信 / 邮箱，方便回复你）',
                counterText: '',
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(fontSize: 12.5, color: scheme.error),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(_submitting ? '正在发送...' : '提交反馈'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
