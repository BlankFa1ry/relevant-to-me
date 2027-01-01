import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/feed_service.dart';
import '../widgets/common.dart';

/// v0.6 S5：自定义订阅桥接（可选，RSSHub 兼容）
///
/// 边界：不内置任何 RSSHub 默认实例、不随 App 自动请求第三方桥接；
/// 只有用户自己填写实例地址并主动点「保存」/「加入订阅」才会使用该地址。
class RsshubBridgePage extends ConsumerStatefulWidget {
  const RsshubBridgePage({super.key});

  @override
  ConsumerState<RsshubBridgePage> createState() => _RsshubBridgePageState();
}

class _RsshubBridgePageState extends ConsumerState<RsshubBridgePage> {
  final _baseCtrl = TextEditingController();
  final _routeCtrl = TextEditingController();
  String? _saved;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await ref.read(appServicesProvider).kv.get(StateKeys.rsshubBase);
    if (!mounted) return;
    setState(() {
      _saved = (v == null || v.trim().isEmpty) ? null : v.trim();
      if (_saved != null) _baseCtrl.text = _saved!;
    });
  }

  @override
  void dispose() {
    _baseCtrl.dispose();
    _routeCtrl.dispose();
    super.dispose();
  }

  /// 校验用户填写的实例地址：必须 http(s) 且 host 非空；去掉末尾斜杠
  static String? normalizeInstance(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final u = Uri.tryParse(s);
    if (u == null) return null;
    final scheme = u.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    if (u.host.isEmpty) return null;
    if (u.hasQuery || u.hasFragment) return null;
    return s.replaceAll(RegExp(r'/+$'), '');
  }

  String? _buildFeedUrl() {
    final base = normalizeInstance(_baseCtrl.text);
    if (base == null) return null;
    var route = _routeCtrl.text.trim();
    if (route.isEmpty) return null;
    if (!route.startsWith('/')) route = '/$route';
    return '$base$route';
  }

  Future<void> _save() async {
    final base = normalizeInstance(_baseCtrl.text);
    if (base == null) {
      showAppSnack(context, '请填写你自己拥有的 RSSHub 兼容实例地址（http/https，如 https://你的域名）', error: true);
      return;
    }
    await ref.read(appServicesProvider).kv.set(StateKeys.rsshubBase, base);
    if (!mounted) return;
    setState(() => _saved = base);
    showAppSnack(context, '已保存。仅在你点「加入订阅」时才会访问该实例；不会自动抓取');
  }

  Future<void> _clear() async {
    await ref.read(appServicesProvider).kv.set(StateKeys.rsshubBase, '');
    if (!mounted) return;
    setState(() {
      _saved = null;
      _baseCtrl.clear();
      _routeCtrl.clear();
    });
    showAppSnack(context, '已清除自定义桥接地址');
  }

  Future<void> _add() async {
    if (_busy) return;
    final url = _buildFeedUrl();
    if (url == null) {
      showAppSnack(context, '请填写实例地址和以 / 开头的路由路径（例如 /某路由），应用不内置任何默认实例或路由', error: true);
      return;
    }
    final u = Uri.tryParse(url);
    if (u == null || u.host.isEmpty || !(u.scheme == 'http' || u.scheme == 'https')) {
      showAppSnack(context, '生成的订阅地址不合法', error: true);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('加入订阅'),
        content: Text('将向你自己填写的实例请求一次这个地址：\n\n$url\n\n该实例由你自行提供与维护，应用不内置默认实例、不对此地址的可用性与内容负责。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确认加入')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final base = normalizeInstance(_baseCtrl.text)!;
      await ref.read(appServicesProvider).kv.set(StateKeys.rsshubBase, base);
      final sub = await ref.read(appServicesProvider).feeds.addSubscription(
            url,
            title: 'RSSHub 自定义桥接',
            group: '自定义桥接',
          );
      await ref.read(appServicesProvider).articles.processFetchedArticles();
      ref.invalidate(todayInfoProvider);
      if (!mounted) return;
      showAppSnack(context, '已加入订阅「${sub.title}」');
    } on FeedServiceException catch (e) {
      if (mounted) showAppSnack(context, '加入失败：${e.message}', error: true);
    } catch (e) {
      if (mounted) showAppSnack(context, '加入失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('自定义订阅桥接')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          NoticeBar.gray(
            '可选功能：如果你自建了 RSSHub 或兼容实例，可以填在这里。应用不内置任何默认实例，也不会自动访问它；只有你主动点「加入订阅」时才会向该地址发一次请求。',
            icon: Icons.hub_outlined,
          ),
          const SizedBox(height: 12),
          const Text('实例地址', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: _baseCtrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: 'https://你自建的实例地址',
              helperText: '只接受 http(s)；不支持带查询参数 / 锚点的地址',
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          const Text('路由路径（可选，加入订阅时必填）', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: _routeCtrl,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: '/某个路由（以 / 开头）',
              helperText: '完整订阅地址 = 实例地址 + 路由路径；第三方页面抓取由你自建的实例负责，应用不代为抓取',
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('保存地址'),
              ),
              const SizedBox(width: 8),
              if (_saved != null)
                TextButton.icon(
                  onPressed: _busy ? null : _clear,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('清除'),
                ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _busy ? null : _add,
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.add_link_rounded, size: 18),
                label: Text(_busy ? '正在请求…' : '加入订阅'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_saved != null)
            SoftCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 17, color: AppColors.brand),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('已保存的实例：$_saved', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.45)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            '说明\n\n• 本轮未新增任何第三方依赖或默认域名，RSSHub 仅作为用户自填的可选桥接；\n• 不内置 RSSHub 官方或公共实例，不使用任何公共镜像；\n• 不提供绕过登录 / 验证码 / 签名的抓取；\n• 如果只是想读某篇文章，可以直接用首页右上角「存一篇好文章」，把链接存进来本地解析，无需部署任何服务。',
            style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.6),
          ),
        ],
      ),
    );
  }
}