import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class LocalAppInfo {
  final String versionName;
  final int versionCode;
  final String cacheDir;
  final String deviceModel;
  final int sdkInt;
  final bool ignoringBattery;

  const LocalAppInfo({
    required this.versionName,
    required this.versionCode,
    required this.cacheDir,
    required this.deviceModel,
    required this.sdkInt,
    required this.ignoringBattery,
  });

  static const fallback = LocalAppInfo(
    versionName: '1.0.1',
    versionCode: 2,
    cacheDir: '',
    deviceModel: 'Web / Desktop',
    sdkInt: 0,
    ignoringBattery: true,
  );
}

enum ApkInstallStatus {
  started,
  needsPermission,
  unsupported,
  failed,
}

enum PinWidgetStatus {
  requested,
  unsupported,
  failed,
}

class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.arousx.gdbtu_kebiao/native');

  static Future<LocalAppInfo> getAppInfo() async {
    if (kIsWeb) return LocalAppInfo.fallback;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getAppInfo');
      if (raw == null) return LocalAppInfo.fallback;
      return LocalAppInfo(
        versionName: (raw['versionName'] as String?) ?? '1.0.0',
        versionCode: (raw['versionCode'] as num?)?.toInt() ?? 1,
        cacheDir: (raw['cacheDir'] as String?) ?? '',
        deviceModel: (raw['deviceModel'] as String?) ?? 'Android',
        sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
        ignoringBattery: (raw['ignoringBattery'] as bool?) ?? false,
      );
    } catch (_) {
      return LocalAppInfo.fallback;
    }
  }

  static Future<ApkInstallStatus> installApk(String filePath) async {
    if (kIsWeb) return ApkInstallStatus.unsupported;
    try {
      final res = await _channel.invokeMethod<String>(
        'installApk',
        {'filePath': filePath},
      );
      if (res == 'STARTED') return ApkInstallStatus.started;
      if (res == 'NEEDS_PERMISSION') return ApkInstallStatus.needsPermission;
      return ApkInstallStatus.failed;
    } catch (_) {
      return ApkInstallStatus.failed;
    }
  }

  static Future<bool> openBatterySettings() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('openBatterySettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openExactAlarmSettings() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('openExactAlarmSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openExternalUrl(String url) async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'openExternalUrl',
            {'url': url},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openNotificationChannelSettings(String channelId) async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'openNotificationChannelSettings',
            {'channelId': channelId},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openAppSettings() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Requests Android launcher to pin a desktop widget directly ('next' or 'today').
  static Future<PinWidgetStatus> pinWidget(String kind) async {
    if (kIsWeb) return PinWidgetStatus.unsupported;
    try {
      final res = await _channel.invokeMethod<String>(
        'pinWidget',
        {'kind': kind},
      );
      if (res == 'REQUESTED') return PinWidgetStatus.requested;
      if (res == 'UNSUPPORTED') return PinWidgetStatus.unsupported;
      return PinWidgetStatus.failed;
    } catch (_) {
      return PinWidgetStatus.failed;
    }
  }
}
