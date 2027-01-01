import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/url_import_service.dart';
import '../widgets/common.dart';

/// 统一「存一篇好文章」底部弹层（v0.6 S3；v0.7.1 M1 常驻入口只保留首页右上角，其余为场景化引导）。
/// v0.6.0 F7：可选 [initialText]（例如摘要源文章的原文链接）预填到输入框。
Future<void> showUrlImportSheet(BuildContext context, WidgetRef ref, {String? initialText}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.paper,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _UrlImportSheet(initialText: initialText),
  );
  ref.invalidate(todayInfoProvider);
  ref.invalidate(articlesProvider);
  ref.invalidate(domainsProvider);
}

class _UrlImportSheet extends ConsumerStatefulWidget {
  final String? initialText;
  const _UrlImportSheet({this.initialText});

  @override
  ConsumerState<_UrlImportSheet> createState() => _UrlImportSheetState();
}

class _UrlImportSheetState extends ConsumerState<_UrlImportSheet> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  bool _duplicateGuide = false;
  bool _copiedGuide = false;
  List<UrlImportResult> _results = const [];

  @override
  void initState() {
    super.initState();
    final prefill = widget.initialText?.trim() ?? '';
    if (prefill.isNotEmpty) _ctrl.text = prefill;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy) return;
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      showAppSnack(context, '请先粘贴文章链接（每行一个）', error: true);
      return;
    }
    setState(() {
      _busy = true;
      _duplicateGuide = false;
      _copiedGuide = false;
    });
    final svc = ref.read(appServicesProvider);
    final out = await svc.urlImport.importMany(text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _results = out;
      final allInvalid = out.every((r) => !r.ok && r.error != null && r.error!.contains('只支持 http(s)'));
      if (allInvalid) {
        _duplicateGuide = false;
        _copiedGuide = true;
      } else if (out.every((r) => !r.ok && r.canOpenInBrowser && (r.error?.contains('需要登录') ?? false))) {
        _duplicateGuide = true;
      }
    });
    if (out.any((r) => r.ok)) {
      final okCount = out.where((r) => r.ok).length;
      ref.invalidate(todayInfoProvider);
      ref.invalidate(articlesProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(notesProvider);
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
        content: Text('已存入「沉淀 → 收藏」$okCount 篇，收藏 / 搜索里都能找到'),
        action: SnackBarAction(label: '去沉淀', onPressed: _goSettlement),
      ));
    }
  }

  /// v0.7.1 M1：存好后直接定位到「沉淀 → 收藏」
  void _goSettlement() {
    final svc = ref.read(appServicesProvider);
    svc.rootTab.value = 3;
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _saveLinkOnly(UrlImportResult failed) async {
    final host = Uri.tryParse(failed.url)?.host ?? failed.url;
    final titleCtrl = TextEditingController(text: failed.title?.trim().isNotEmpty == true ? failed.title! : host);
    final noteCtrl = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('只存链接 + 一句话备注'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('不抓正文，先把链接和备注留在「沉淀 → 收藏」，之后想补正文再回来处理。', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
              const SizedBox(height: 10),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: '标题（默认用网址域名）', isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: noteCtrl, maxLines: 3, decoration: const InputDecoration(labelText: '一句话备注：为什么想留下它？', isDense: true)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('只存链接')),
        ],
      ),
    );
    final title = titleCtrl.text.trim();
    final note = noteCtrl.text.trim();
    titleCtrl.dispose();
    noteCtrl.dispose();
    if (go != true || !mounted) return;
    final r = await ref.read(appServicesProvider).urlImport.saveLinkOnly(failed.url, title: title, note: note);
    if (!mounted) return;
    if (!r.ok) {
      showAppSnack(context, r.error ?? '存入失败', error: true);
      return;
    }
    setState(() {
      _results = _results.map((e) => e.url == failed.url ? r : e).toList();
      _duplicateGuide = false;
    });
    ref.invalidate(todayInfoProvider);
    ref.invalidate(articlesProvider);
    ref.invalidate(domainsProvider);
    ref.invalidate(notesProvider);
    showAppSnack(context, '已只存链接到「沉淀 → 收藏」');
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Text('存一篇好文章', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
          const SizedBox(height: 4),
          const Text(
            '在别处读过的好文章存进来留着，不用再读一遍；会自动解析正文，作为存档留在本机（不写读完 / 水位证据）。\n存入后留在本机，可搜索、可高亮、可记笔记，进「沉淀 → 收藏」与备份。只解析你主动贴进来的 http(s) 页面，不自动抓取站点、不绕过登录 / 验证码。',
            style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.multiline,
            autocorrect: false,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: 'https://example.com/article-1\nhttps://example.com/article-2',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 13, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              const Expanded(
                child: Text('需要登录 / 拒绝访问（401/403）的页面会直接停止并提示，可改用「只存链接 + 备注」', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _busy ? null : _run,
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(_busy ? '存档中…' : '存入沉淀'),
              ),
            ],
          ),
          if (_duplicateGuide || _copiedGuide) ...[
            const SizedBox(height: 8),
            Text(
              _duplicateGuide ? '提示：该页面需要登录或拒绝访问。应用不会绕过登录 / 验证码，请直接点下方「用浏览器打开」，或复制正文后用备忘录保存。' : '提示：只接受 http(s) 网页链接，其他协议已拒绝。',
              style: const TextStyle(fontSize: 12, color: Color(0xFF8A5300), height: 1.45),
            ),
          ],
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.32),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _results.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = _results[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(r.ok ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 17, color: r.ok ? AppColors.brand : AppColors.danger),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                r.ok ? '已存入「沉淀 → 收藏」：${r.title ?? r.url}' : '未存入：${r.error ?? '解析失败'}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, fontWeight: r.ok ? FontWeight.w600 : FontWeight.w500, color: r.ok ? AppColors.ink : AppColors.danger, height: 1.45),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(r.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                        if (!r.ok && r.canOpenInBrowser)
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: () => _saveLinkOnly(r),
                                icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                                label: const Text('只存链接 + 一句话备注', style: TextStyle(fontSize: 12.5)),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  final u = UrlImportService.normalizeHttpUrl(r.url);
                                  if (u == null) return;
                                  await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
                                },
                                icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                                label: const Text('用浏览器打开', style: TextStyle(fontSize: 12.5)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          if (_results.any((r) => r.ok)) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('url-import-go-notes'),
                onPressed: _goSettlement,
                icon: const Icon(Icons.bookmark_added_rounded, size: 17),
                label: const Text('去沉淀查看'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}