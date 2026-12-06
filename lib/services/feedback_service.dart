import 'dart:convert';
import 'package:http/http.dart' as http;
import 'native_bridge.dart';

class FeedbackSubmitResult {
  final bool ok;
  final String message;

  const FeedbackSubmitResult({required this.ok, required this.message});
}

class FeedbackService {
  static const String _endpoint = 'https://arousx.fun/kebiao/api/feedback';

  static Future<FeedbackSubmitResult> submit({
    required String category,
    required String message,
    required String contact,
    required String configVersion,
  }) async {
    final trimmed = message.trim();
    if (trimmed.length < 3) {
      return const FeedbackSubmitResult(
        ok: false,
        message: '请至少输入 3 个字的反馈内容',
      );
    }

    final info = await NativeBridge.getAppInfo();
    final payload = {
      'category': category,
      'message': trimmed,
      'contact': contact.trim(),
      'appVersion': '${info.versionName} (${info.versionCode})',
      'configVersion': configVersion,
      'device': info.sdkInt > 0
          ? '${info.deviceModel} (Android SDK ${info.sdkInt})'
          : info.deviceModel,
    };

    try {
      final resp = await http
          .post(
            Uri.parse(_endpoint),
            headers: const {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      final body = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      if (resp.statusCode == 200 && body['ok'] == true) {
        return const FeedbackSubmitResult(
          ok: true,
          message: '已收到你的反馈，非常感谢！',
        );
      }
      return FeedbackSubmitResult(
        ok: false,
        message: (body['error'] as String?) ?? '提交失败（HTTP ${resp.statusCode}）',
      );
    } catch (_) {
      return const FeedbackSubmitResult(
        ok: false,
        message: '网络异常，请检查网络后再试',
      );
    }
  }
}
