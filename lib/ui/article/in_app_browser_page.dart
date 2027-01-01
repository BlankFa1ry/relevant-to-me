import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme.dart';
import '../../domain/web_guard.dart';
import '../widgets/common.dart';

/// 应用内网页阅读器（v0.5 引入；v0.5.2 按 P0-3 方案 B 收紧隐私口径）：
/// - 默认 **禁用 JavaScript**；个别站点必须脚本时，由用户点右上角菜单「启用脚本」并二次确认；
/// - 只允许 http / https 主文档导航，mailto: / tel: / intent: / file: 等一律拦下；
/// - 常见文件下载链接拦下并提示（应用内不下载文件）；
/// - 进入前、跨站跳转、退出时清空 WebView Cookie，不保留任何 Cookie；
/// - 顶部进度条；左上返回 = 网页后退；右上角刷新 / 在浏览器打开兜底；网页内链接仍在应用内浏览。
class InAppBrowserPage extends StatefulWidget {
  final String url;
  final String? title;
  const InAppBrowserPage({super.key, required this.url, this.title});

  @override
  State<InAppBrowserPage> createState() => _InAppBrowserPageState();
}

class _InAppBrowserPageState extends State<InAppBrowserPage> {
  late final WebViewController _controller;
  final WebViewCookieManager _cookieManager = WebViewCookieManager();
  bool _loading = true;
  double _progress = 0;
  String? _error;
  String _pageTitle = '';
  String _currentUrl = '';
  bool _canGoBack = false;
  bool _jsEnabled = false;
  bool _probeDone = false;

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.url;
    _pageTitle = widget.title ?? _hostOf(widget.url);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setBackgroundColor(AppColors.paper)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _onNavigationRequest,
        onProgress: (p) {
          if (!mounted) return;
          setState(() => _progress = p / 100.0);
        },
        onPageStarted: (u) {
          if (!mounted) return;
          final next = u.trim();
          if (next.isNotEmpty && _currentUrl.isNotEmpty && !isSameSite(next, _currentUrl)) {
            // 跨站跳转：清空先前站点留下的 Cookie，不让后续页面带着走
            _clearCookiesQuietly();
          }
          setState(() {
            _loading = true;
            _error = null;
            // v0.5.1：记下网页内实际跳转后的 URL，右上角「在浏览器打开」打开当前这一页，而不是最初那篇。
            if (next.isNotEmpty) _currentUrl = next;
          });
        },
        onUrlChange: (change) {
          final u = change.url;
          if (u != null && u.trim().isNotEmpty) _currentUrl = u;
        },
        onPageFinished: (u) async {
          if (!mounted) return;
          final canBack = await _controller.canGoBack();
          final title = await _controller.getTitle();
          if (!mounted) return;
          setState(() {
            _loading = false;
            _canGoBack = canBack;
            _probeDone = true;
            if (title != null && title.trim().isNotEmpty) _pageTitle = title.trim();
          });
        },
        onWebResourceError: (e) {
          // 只处理主文档失败；子资源（图片等）失败静默忽略
          if (!mounted || !e.isForMainFrame.orTrue) return;
          setState(() {
            _loading = false;
            _error = e.description.isEmpty ? '网页加载失败' : e.description;
          });
        },
      ));
    _boot();
  }

  Future<void> _boot() async {
    await _clearCookiesQuietly();
    if (!mounted) return;
    await _controller.loadRequest(Uri.parse(widget.url));
  }

  Future<void> _clearCookiesQuietly() async {
    try {
      await _cookieManager.clearCookies();
    } catch (_) {}
    try {
      await _controller.clearCache();
    } catch (_) {}
  }

  Future<NavigationDecision> _onNavigationRequest(NavigationRequest request) async {
    final reason = inAppNavigationBlockReason(request.url);
    if (reason == null) return NavigationDecision.navigate;
    if (mounted) showAppSnack(context, reason, error: true);
    return NavigationDecision.prevent;
  }

  static String _hostOf(String url) {
    try {
      final u = Uri.parse(url);
      return u.host.isEmpty ? '原文' : u.host;
    } catch (_) {
      return '原文';
    }
  }

  Future<void> _toggleJs() async {
    if (!_jsEnabled) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('为本页启用脚本？'),
          content: const Text(
            '默认关闭脚本以保护隐私。启用后，原文网站的脚本可以运行，并可能设置 Cookie 或向该网站及其第三方资源发起请求（可能拿到你的 IP、UA）。\n\n应用仍会在跨站跳转与退出时清空 Cookie；读完可随时在你右上角菜单里停用。',
            style: TextStyle(height: 1.55),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('保持关闭')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('启用脚本')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      await _clearCookiesQuietly();
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      if (!mounted) return;
      setState(() => _jsEnabled = true);
      _reload();
    } else {
      await _controller.setJavaScriptMode(JavaScriptMode.disabled);
      await _clearCookiesQuietly();
      if (!mounted) return;
      setState(() => _jsEnabled = false);
      _reload();
    }
  }

  void _reload() {
    setState(() {
      _error = null;
      _loading = true;
    });
    _controller.reload();
  }

  Future<void> _openExternal() async {
    final target = _currentUrl.trim().isEmpty ? widget.url : _currentUrl.trim();
    Uri? uri;
    try {
      uri = Uri.parse(target);
    } catch (_) {}
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      if (mounted) showAppSnack(context, '当前页面地址无效，无法用浏览器打开', error: true);
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showAppSnack(context, '没有找到可打开网页的浏览器', error: true);
  }

  Future<void> _handleBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    // 退出页面即清空 Cookie 与缓存，不把本次浏览痕迹留给之后的页面
    _cleanupOnDispose();
    super.dispose();
  }

  Future<void> _cleanupOnDispose() async {
    try {
      await _cookieManager.clearCookies();
    } catch (_) {}
    try {
      await _controller.clearCache();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: '返回',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handleBack,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_canGoBack ? '原文 · 可后退' : '原文', style: const TextStyle(fontSize: 16)),
              Text(
                _pageTitle.isEmpty ? _hostOf(widget.url) : _pageTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.inkFaint),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: '刷新',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _reload,
            ),
            PopupMenuButton<String>(
              tooltip: '更多',
              onSelected: (v) {
                if (v == 'external') _openExternal();
                if (v == 'js') _toggleJs();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'external',
                  child: Row(
                    children: [
                      Icon(Icons.open_in_new_rounded, size: 19),
                      SizedBox(width: 8),
                      Text('在浏览器打开'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'js',
                  child: Row(
                    children: [
                      Icon(_jsEnabled ? Icons.code_off_rounded : Icons.code_rounded, size: 19),
                      const SizedBox(width: 8),
                      Text(_jsEnabled ? '停用脚本' : '启用脚本（需确认）'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 2),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: _loading
                ? LinearProgressIndicator(value: _progress > 0 && _progress < 1 ? _progress : null, minHeight: 2, backgroundColor: AppColors.line, color: AppColors.brand)
                : const SizedBox(height: 2),
          ),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_error != null && !_loading)
              Container(
                color: AppColors.paper,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.inkFaint),
                    const SizedBox(height: 12),
                    const Text('这个网页在应用内没能打开', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text('$_error\n可能是网络问题，或该网站不允许被内嵌打开。', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55)),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('重新加载'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _openExternal,
                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                          label: const Text('用浏览器打开'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('返回文章'),
                    ),
                  ],
                ),
              ),
            if (_probeDone && _error == null && !_jsEnabled)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: AppColors.paper.withValues(alpha: 0.92),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: const Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 13, color: AppColors.inkFaint),
                      SizedBox(width: 5),
                      Expanded(
                        child: Text('隐私保护：脚本已关闭 · Cookie 不保留 · 不自动下载文件', style: TextStyle(fontSize: 11, color: AppColors.inkFaint)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

extension _BoolFallback on bool? {
  bool get orTrue => this ?? true;
}

