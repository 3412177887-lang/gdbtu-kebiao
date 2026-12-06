import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../../models/app_config.dart';
import '../../models/course.dart';

class SyncPayload {
  final List<CourseItem> courses;
  final List<UnslottedCourse> unslottedCourses;
  final String? semesterName;
  final String? semesterStartMonday;
  final int? totalWeeks;

  const SyncPayload({
    required this.courses,
    required this.unslottedCourses,
    this.semesterName,
    this.semesterStartMonday,
    this.totalWeeks,
  });
}

class WebViewSyncScreen extends StatefulWidget {
  final AppRemoteConfig config;
  final String parserScript;
  final bool isRefreshMode;

  const WebViewSyncScreen({
    super.key,
    required this.config,
    required this.parserScript,
    this.isRefreshMode = false,
  });

  @override
  State<WebViewSyncScreen> createState() => _WebViewSyncScreenState();
}

class _WebViewSyncScreenState extends State<WebViewSyncScreen> {
  InAppWebViewController? _controller;
  Timer? _probeTimer;

  String _statusText = '正在打开统一身份认证页面...';
  bool _isAutoNavigating = false;
  bool _finished = false;
  bool _showLoginHint = false;
  double _loadProgress = 0;

  String? _detectedSemesterName;
  String? _detectedStartMonday;
  int? _detectedTotalWeeks;

  String? _lastRedirectedTarget;
  DateTime? _lastRedirectAt;
  int _waitingHomepageTicks = 0;

  String get _initialUrl => widget.isRefreshMode
      ? (widget.config.urls.pcCasLoginUrl.isNotEmpty
          ? widget.config.urls.pcCasLoginUrl
          : widget.config.urls.entryUrl)
      : widget.config.urls.entryUrl;

  @override
  void initState() {
    super.initState();
    _statusText = widget.isRefreshMode
        ? '正在尝试复用登录态自动刷新课表...'
        : '正在打开统一身份认证页面...';
  }

  @override
  void dispose() {
    _probeTimer?.cancel();
    super.dispose();
  }

  bool _isAllowedHost(WebUri? uri) {
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return widget.config.urls.allowedScriptHosts
        .any((allowed) => host == allowed.toLowerCase());
  }

  void _startPolling() {
    _probeTimer?.cancel();
    _probeTimer = Timer.periodic(
      const Duration(milliseconds: 950),
      (_) => _probePage(),
    );
  }

  Future<void> _navigateOnce(String url, String statusMessage) async {
    final now = DateTime.now();
    if (_lastRedirectedTarget == url &&
        _lastRedirectAt != null &&
        now.difference(_lastRedirectAt!).inSeconds < 5) {
      return;
    }
    _lastRedirectedTarget = url;
    _lastRedirectAt = now;
    if (mounted) {
      setState(() {
        _isAutoNavigating = true;
        _showLoginHint = false;
        _statusText = statusMessage;
      });
    }
    await _controller?.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
  }

  Future<void> _probePage({bool manualTrigger = false}) async {
    if (_finished || _controller == null) return;
    final currentUri = await _controller!.getUrl();
    if (!_isAllowedHost(currentUri)) return;

    try {
      // Inject parser.js only if not yet defined in this page context
      final hasParser = await _controller!.evaluateJavascript(
        source: 'Boolean(window.__GDBTU_PARSER__)',
      );
      if (hasParser != true) {
        await _controller!.evaluateJavascript(source: widget.parserScript);
      }

      final configJson = jsonEncode(widget.config.toJson());
      final rawResult = await _controller!.evaluateJavascript(
        source:
            'JSON.stringify(window.__GDBTU_PARSER__.probeWebViewState($configJson))',
      );
      if (rawResult == null || rawResult is! String) return;

      final state = jsonDecode(rawResult) as Map<String, dynamic>;
      final stage = state['stage'] as String? ?? 'LOADING';

      if (!mounted || _finished) return;

      switch (stage) {
        case 'LOGIN_REQUIRED':
          setState(() {
            _isAutoNavigating = false;
            _showLoginHint = true;
            _statusText = widget.isRefreshMode
                ? '登录状态已过期，请在下方重新登录统一身份认证'
                : '请在下方登录统一身份认证（登录成功后自动同步）';
          });
          break;

        case 'NAVIGATE':
          final target = state['url'] as String?;
          if (target != null && target.isNotEmpty) {
            await _navigateOnce(target, '登录成功，正在自动免密进入教务电脑端...');
          }
          break;

        case 'CALENDAR_READY_NAVIGATE':
          final cal = state['calendar'] as Map<String, dynamic>?;
          if (cal != null) {
            _detectedStartMonday = cal['startMonday'] as String?;
            _detectedTotalWeeks = (cal['totalWeeks'] as num?)?.toInt();
            _detectedSemesterName = cal['semesterName'] as String?;
          }
          final target = state['url'] as String?;
          if (target != null && target.isNotEmpty) {
            final wk = cal?['currentWeek'];
            await _navigateOnce(
              target,
              wk != null
                  ? '已识别当前第$wk周，正在拉取整学期课表...'
                  : '正在直达个人课表页面...',
            );
          }
          break;

        case 'WAITING_HOMEPAGE':
          _waitingHomepageTicks++;
          setState(() {
            _isAutoNavigating = true;
            _statusText = '正在读取校历与当前教学周...';
          });
          if (_waitingHomepageTicks >= 5) {
            final fallbackUrl = state['fallbackUrl'] as String?;
            if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
              await _navigateOnce(fallbackUrl, '正在进入个人课表页面...');
            }
          }
          break;

        case 'WAITING_REPORT':
          setState(() {
            _isAutoNavigating = true;
            _statusText = '课表已打开，正在解析全学期课程...';
          });
          break;

        case 'DONE':
          final rawCourses = (state['courses'] as List<dynamic>?) ?? const [];
          final rawUnslotted =
              (state['unslottedCourses'] as List<dynamic>?) ?? const [];
          final courses = rawCourses
              .map((e) => CourseItem.fromParserJson(e as Map<String, dynamic>))
              .toList();
          final unslotted = rawUnslotted
              .map((e) => UnslottedCourse.fromJson(e as Map<String, dynamic>))
              .toList();

          if (courses.isEmpty && unslotted.isEmpty) {
            if (manualTrigger && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('当前页面未检测到课程数据，请确认已打开个人课表页')),
              );
            }
            return;
          }

          _finished = true;
          _probeTimer?.cancel();
          final semName =
              (state['semesterName'] as String?) ?? _detectedSemesterName;

          if (mounted) {
            Navigator.of(context).pop(
              SyncPayload(
                courses: courses,
                unslottedCourses: unslotted,
                semesterName: semName,
                semesterStartMonday: _detectedStartMonday,
                totalWeeks: _detectedTotalWeeks,
              ),
            );
          }
          break;

        default:
          if (manualTrigger && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('请先完成登录并等待跳转到课表页面')),
            );
          }
      }
    } catch (_) {
      // Page might be mid-navigation; next poll tick will retry safely
    }
  }

  Future<void> _clearCookiesAndRestart() async {
    await CookieManager.instance().deleteAllCookies();
    _lastRedirectedTarget = null;
    _waitingHomepageTicks = 0;
    setState(() {
      _showLoginHint = true;
      _statusText = '已清除登录态，请重新登录统一身份认证';
    });
    await _controller?.loadUrl(
      urlRequest: URLRequest(url: WebUri(widget.config.urls.entryUrl)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isRefreshMode ? '刷新教务课表' : '导入教务课表'),
        actions: [
          IconButton(
            tooltip: '手动提取当前页',
            icon: const Icon(Icons.download_done_rounded),
            onPressed: () => _probePage(manualTrigger: true),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'reload') {
                _controller?.reload();
              } else if (value == 'clear') {
                _clearCookiesAndRestart();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reload', child: Text('刷新网页')),
              PopupMenuItem(value: 'clear', child: Text('切换账号（清除登录态）')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: _showLoginHint
                ? scheme.primaryContainer
                : scheme.surfaceContainerHighest,
            child: Row(
              children: [
                if (_isAutoNavigating)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.primary,
                    ),
                  )
                else
                  Icon(
                    _showLoginHint
                        ? Icons.verified_user_outlined
                        : Icons.sync_rounded,
                    size: 18,
                    color: _showLoginHint
                        ? scheme.onPrimaryContainer
                        : scheme.primary,
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _statusText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _showLoginHint
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_loadProgress > 0 && _loadProgress < 1)
            LinearProgressIndicator(value: _loadProgress, minHeight: 2),
          Expanded(
            child: Stack(
              children: [
                InAppWebView(
                  initialUrlRequest: URLRequest(url: WebUri(_initialUrl)),
                  initialSettings: InAppWebViewSettings(
                    javaScriptEnabled: true,
                    domStorageEnabled: true,
                    thirdPartyCookiesEnabled: true,
                    sharedCookiesEnabled: true,
                    supportMultipleWindows: true,
                    javaScriptCanOpenWindowsAutomatically: true,
                    useWideViewPort: true,
                    loadWithOverviewMode: true,
                  ),
                  onWebViewCreated: (controller) {
                    _controller = controller;
                    _startPolling();
                  },
                  onProgressChanged: (_, progress) {
                    if (mounted) {
                      setState(() => _loadProgress = progress / 100.0);
                    }
                  },
                  onLoadStop: (_, __) => _probePage(),
                  onCreateWindow: (controller, action) async {
                    final target = action.request.url;
                    if (target != null) {
                      await controller.loadUrl(
                        urlRequest: URLRequest(url: target),
                      );
                    }
                    return false;
                  },
                ),
                if (_isAutoNavigating)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 20,
                    child: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(14),
                      color: scheme.inverseSurface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onInverseSurface,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '自动同步中，请稍候 1~2 秒...',
                                style: TextStyle(
                                  color: scheme.onInverseSurface,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
