import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../domain/feed_health.dart';
import '../../providers.dart';
import '../../services/feed_service.dart';
import '../widgets/common.dart';

/// 10b 订阅管理
class SubscriptionPage extends ConsumerStatefulWidget {
  const SubscriptionPage({super.key});

  @override
  ConsumerState<SubscriptionPage> createState() => _SubscriptionPageState();
}

/// v0.5.1：分组名归一（空分组归到「未分组」）
String groupOf(Subscription s) {
  final g = s.groupName.trim();
  return g.isEmpty ? '未分组' : g;
}

class _SubscriptionPageState extends ConsumerState<SubscriptionPage> {
  bool _refreshing = false;
  String _progress = '';
  final Set<int> _busyIds = {};

  // v0.5.1：按分组筛选 + 分组标题视图
  String? _group;
  bool _grouped = true;

  Future<void> _refreshAll() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _progress = '准备刷新…';
    });
    final svc = ref.read(appServicesProvider);
    try {
      final out = await svc.feeds.refreshAll(onProgress: (done, total, title) {
        if (mounted) setState(() => _progress = '（$done/$total）$title');
      });
      if (!mounted) return;
      showAppSnack(context, out.summary, error: out.hasErrors);
      if (out.newArticles > 0) {
        await svc.articles.processFetchedArticles();
        ref.invalidate(todayInfoProvider);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, '刷新失败：$e', error: true);
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _progress = '';
        });
      }
    }
  }

  Future<void> _refreshOne(Subscription s) async {
    if (_busyIds.contains(s.id)) return;
    setState(() => _busyIds.add(s.id));
    final svc = ref.read(appServicesProvider);
    final out = await svc.feeds.refreshOne(s.id);
    if (!mounted) return;
    setState(() => _busyIds.remove(s.id));
    showAppSnack(context, out.hasErrors ? '「${s.title}」刷新失败：${out.errors.first.message}' : '「${s.title}」新增 ${out.newArticles} 篇', error: out.hasErrors);
    if (out.newArticles > 0) {
      await svc.articles.processFetchedArticles();
      ref.invalidate(todayInfoProvider);
    }
  }

  Future<void> _openAddSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _AddSubscriptionSheet(
        onAdded: () {
          ref.invalidate(todayInfoProvider);
        },
      ),
    );
  }

  Future<void> _edit(Subscription s) async {
    final titleCtrl = TextEditingController(text: s.title);
    final groupCtrl = TextEditingController(text: s.groupName);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑订阅'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: '显示名称')),
            const SizedBox(height: 10),
            TextField(controller: groupCtrl, decoration: const InputDecoration(labelText: '分组', hintText: '未分组')),
            const SizedBox(height: 10),
            SelectableText(s.url, style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    final title = titleCtrl.text.trim();
    final group = groupCtrl.text.trim();
    titleCtrl.dispose();
    groupCtrl.dispose();
    if (ok != true || !mounted) return;
    await ref.read(appServicesProvider).feeds.updateMeta(s.id, title: title.isEmpty ? s.title : title, group: group);
    if (mounted) showAppSnack(context, '已保存');
  }

  /// v0.6 S2：健康源一键替换——关闭当前源，并换用同品类的另一个未订阅推荐源（用户确认后才发起请求）
  Future<void> _replace(Subscription s, FeedHealth h) async {
    final svc = ref.read(appServicesProvider);
    final subs = ref.read(subscriptionsProvider).value ?? await svc.feeds.listSubscriptions();
    final taken = subs.map((e) => e.url).toSet();
    FeedPreset? cand;
    for (final p in kFeedPresets) {
      if (p.category != s.groupName) continue;
      if (taken.contains(FeedService.normalizeUrl(p.url))) continue;
      if (FeedService.normalizeUrl(p.url) == s.url) continue;
      cand = p;
      break;
    }
    if (cand == null) {
      for (final p in kFeedPresets) {
        final u = FeedService.normalizeUrl(p.url);
        if (taken.contains(u) || u == s.url) continue;
        cand = p;
        break;
      }
    }
    if (cand == null || !mounted) {
      showAppSnack(context, '没有可替换的推荐源了，请到「添加订阅」手动选择或直接关闭该源', error: true);
      return;
    }
    final c = cand;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('一键替换'),
        content: Text('把「${s.title}」关闭，并换用推荐源「${c.title}」（${c.category}）？\n\n${c.url}\n\n只有你确认后才会请求新源；原源只是关闭，不会删除历史文章。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确认替换')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busyIds.add(s.id));
    try {
      final sub = await svc.feeds.addSubscription(c.url, title: c.title, group: c.category);
      await svc.feeds.setEnabled(s.id, false);
      if (sub.id > 0) svc.articles.processFetchedArticles();
      ref.invalidate(todayInfoProvider);
      if (!mounted) return;
      showAppSnack(context, '已换用「${sub.title}」，原源「${s.title}」已关闭');
    } on FeedServiceException catch (e) {
      if (mounted) showAppSnack(context, '替换失败：${e.message}', error: true);
    } catch (e) {
      if (mounted) showAppSnack(context, '替换失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busyIds.remove(s.id));
    }
  }

  Future<void> _delete(Subscription s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('删除「${s.title}」？'),
        content: const Text('会同时删除这个订阅下的文章、笔记、精选记录与冷却项，且无法恢复。如果只是暂时不想看，关掉开关即可。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(appServicesProvider).feeds.hardDeleteSubscription(s.id);
    ref.invalidate(todayInfoProvider);
    if (mounted) showAppSnack(context, '已删除「${s.title}」');
  }

  Widget _groupChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? Colors.white : AppColors.inkSoft)),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.brand,
      backgroundColor: const Color(0xFFEFEBE1),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onSelected: (_) => onTap(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subsAsync = ref.watch(subscriptionsProvider);
    final subs = subsAsync.value ?? const <Subscription>[];
    final articles = ref.watch(articlesProvider).value ?? const <Article>[];
    // v0.6 S2：源健康看板（最近成功时间 / 连续失败 / 近 30 天文章数 / 三态）
    final kv = ref.watch(appStateProvider).value ?? const <String, String>{};
    final now = DateTime.now();
    final count30 = <int, int>{};
    for (final a in articles) {
      if (!a.fetchedAt.isBefore(now.subtract(const Duration(days: 30)))) {
        count30[a.subscriptionId] = (count30[a.subscriptionId] ?? 0) + 1;
      }
    }
    FeedHealth healthOf(Subscription s) {
      final raw = kv[StateKeys.feedLastSuccess(s.id)];
      final bad = int.tryParse(kv[StateKeys.sourceBadCount(s.id)] ?? '') ?? 0;
      final down = kv[StateKeys.sourceDownweighted(s.id)] == '1';
      final summary = kv[StateKeys.feedSummaryOnly(s.id)] == '1';
      return computeFeedHealth(
        subscriptionId: s.id,
        lastFetchAt: s.lastFetchAt,
        lastSuccessAt: raw == null ? null : DateTime.tryParse(raw),
        errorCount: s.errorCount,
        articles30d: count30[s.id] ?? 0,
        lastError: s.lastError,
        now: now,
        sourceBadCount: bad,
        feedbackDownweighted: down,
        summaryOnly: summary,
      );
    }

    final enabledCount = subs.where((s) => s.enabled).length;
    // 分组列表（按首次出现顺序）
    final groups = <String>[];
    for (final s in subs) {
      final g = groupOf(s);
      if (!groups.contains(g)) groups.add(g);
    }
    if (_group != null && !groups.contains(_group)) _group = null;
    final filtered = subs.where((s) => _group == null || groupOf(s) == _group).toList();
    final rows = <Object>[];
    if (_grouped) {
      String? last;
      for (final s in filtered) {
        final g = groupOf(s);
        if (g != last) {
          rows.add('§$g');
          last = g;
        }
        rows.add(s);
      }
    } else {
      rows.addAll(filtered);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('订阅管理'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _refreshing ? null : _refreshAll,
              icon: _refreshing
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync_rounded, size: 18),
              label: Text(_refreshing ? '刷新中' : '全部刷新'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_refreshing) LinearProgressIndicator(color: AppColors.brand, backgroundColor: AppColors.brandSoft, minHeight: 2),
          if (_refreshing && _progress.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Row(children: [Expanded(child: Text(_progress, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)))]),
            ),
          // 添加栏
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text('$enabledCount / ${subs.length} 个订阅启用中', style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                ),
                FilledButton.icon(
                  onPressed: _openAddSheet,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 14)),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('添加订阅'),
                ),
              ],
            ),
          ),
          // v0.5.1：分组筛选条（按组筛选 + 分组标题视图切换）
          if (subs.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _groupChip('全部 ${subs.length}', _group == null, () => setState(() => _group = null)),
                  for (final g in groups) ...[
                    const SizedBox(width: 8),
                    _groupChip('$g ${subs.where((s) => groupOf(s) == g).length}', _group == g, () => setState(() => _group = _group == g ? null : g)),
                  ],
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _grouped = !_grouped),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                    child: Text(_grouped ? '不显示分组标题' : '按分组显示', style: const TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ),
          Expanded(
            child: subsAsync.isLoading && subs.isEmpty
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
                : subs.isEmpty
                    ? ListView(
                        children: [
                          EmptyState(
                            icon: Icons.rss_feed_rounded,
                            title: '还没有订阅源',
                            message: '添加你信任的博客、媒体 RSS / Atom / JSON Feed 地址，或从常用推荐里挑几个开始。',
                            actionLabel: '添加订阅',
                            onAction: _openAddSheet,
                          ),
                        ],
                      )
                    : RefreshIndicator(
                        onRefresh: _refreshAll,
                        color: AppColors.brand,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final row = rows[i];
                            if (row is String) {
                              final name = row.substring(1);
                              final n = subs.where((s) => groupOf(s) == name).length;
                              return Padding(
                                padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.folder_outlined, size: 15, color: AppColors.inkSoft),
                                    const SizedBox(width: 5),
                                    Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                                    const SizedBox(width: 6),
                                    Text('$n 个', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                                  ],
                                ),
                              );
                            }
                            final s = row as Subscription;
                            final busy = _busyIds.contains(s.id);
                            final h = healthOf(s);
                            return SoftCard(
                              padding: const EdgeInsets.fromLTRB(15, 12, 8, 10),
                              color: s.enabled ? null : const Color(0xFFF0EDE5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(s.title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: s.enabled ? AppColors.ink : AppColors.inkFaint), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ),
                                      Switch.adaptive(
                                        value: s.enabled,
                                        activeTrackColor: AppColors.brand,
                                        onChanged: (v) async {
                                          await ref.read(appServicesProvider).feeds.setEnabled(s.id, v);
                                          if (v) await _refreshOne(s);
                                        },
                                      ),
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.inkFaint),
                                        onSelected: (v) {
                                          if (v == 'edit') _edit(s);
                                          if (v == 'delete') _delete(s);
                                          if (v == 'refresh') _refreshOne(s);
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'refresh', child: Text('立即刷新')),
                                          PopupMenuItem(value: 'edit', child: Text('编辑名称 / 分组')),
                                          PopupMenuItem(value: 'delete', child: Text('删除订阅')),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                                        const SizedBox(height: 5),
                                        Row(
                                          children: [
                                            Pill(text: s.groupName, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
                                            const SizedBox(width: 6),
                                            // v0.6 S2 + v0.6.0 F4/F7：健康三态徽标（含「已降权」「摘要源」）
                                            Pill(
                                              text: h.boardLabel,
                                              fg: _healthFg(h),
                                              bg: _healthBg(h),
                                              fontSize: 11,
                                            ),
                                            const SizedBox(width: 6),
                                            Text('近30天 ${h.articles30d} 篇', style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                h.lastSuccessAt != null
                                                    ? '最近成功 ${humanTime(h.lastSuccessAt!)}'
                                                    : (s.lastFetchAt == null ? '尚未抓取' : '暂无成功记录'),
                                                style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (busy)
                                              const Padding(padding: EdgeInsets.all(4), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)))
                                            else
                                              InkWell(
                                                onTap: () => _refreshOne(s),
                                                borderRadius: BorderRadius.circular(8),
                                                child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.refresh_rounded, size: 18, color: AppColors.brand)),
                                              ),
                                          ],
                                        ),
                                        if (h.needsAttention) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                                            decoration: BoxDecoration(
                                              color: _healthBg(h),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  h.userHint,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    height: 1.45,
                                                    color: _healthAlertText(h),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Wrap(
                                                  spacing: 4,
                                                  children: [
                                                    TextButton.icon(
                                                      onPressed: busy ? null : () => _replace(s, h),
                                                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 6)),
                                                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                                                      label: const Text('一键替换', style: TextStyle(fontSize: 12.5)),
                                                    ),
                                                    TextButton.icon(
                                                      onPressed: busy
                                                          ? null
                                                          : () async {
                                                              await ref.read(appServicesProvider).feeds.setEnabled(s.id, false);
                                                              if (mounted) showAppSnack(context, '已关闭「${s.title}」的自动抓取');
                                                            },
                                                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 6)),
                                                      icon: const Icon(Icons.power_settings_new_rounded, size: 15),
                                                      label: const Text('关闭该源', style: TextStyle(fontSize: 12.5)),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (s.lastError != null && s.lastError!.trim().isNotEmpty && s.lastError != h.lastError)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 4),
                                              child: Text('上次错误：${s.lastError}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.danger, height: 1.45)),
                                            ),
                                        ],
                                        // v0.6.0 F7：摘要源只是源本身不给正文，不算抓取失败，单独说明
                                        if (h.summaryOnly) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE8F0F8),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              h.summaryHint,
                                              style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF2F5D8A), fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Color _healthFg(FeedHealth h) {
    if (h.state == FeedHealthState.degraded) return const Color(0xFFB26A00);
    if (h.state == FeedHealthState.stale) return AppColors.danger;
    if (h.feedbackDownweighted) return const Color(0xFFB26A00);
    if (h.summaryOnly) return const Color(0xFF2F5D8A);
    return AppColors.brand;
  }

  Color _healthBg(FeedHealth h) {
    if (h.state == FeedHealthState.degraded) return const Color(0xFFFCEFD9);
    if (h.state == FeedHealthState.stale) return const Color(0xFFFBE5E1);
    if (h.feedbackDownweighted) return const Color(0xFFFCEFD9);
    if (h.summaryOnly) return const Color(0xFFE8F0F8);
    return AppColors.brandSoft;
  }

  Color _healthAlertText(FeedHealth h) {
    if (h.state == FeedHealthState.degraded) return const Color(0xFF8A5300);
    if (h.state == FeedHealthState.stale) return const Color(0xFF9B2C20);
    if (h.feedbackDownweighted) return const Color(0xFF8A5300);
    return AppColors.inkSoft;
  }
}

class _AddSubscriptionSheet extends ConsumerStatefulWidget {
  final VoidCallback onAdded;
  const _AddSubscriptionSheet({required this.onAdded});

  @override
  ConsumerState<_AddSubscriptionSheet> createState() => _AddSubscriptionSheetState();
}

class _AddSubscriptionSheetState extends ConsumerState<_AddSubscriptionSheet> {
  final _urlCtrl = TextEditingController();
  bool _adding = false;
  String? _selectedPresetUrl;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final raw = _urlCtrl.text.trim();
    if (_adding) return;
    if (raw.isEmpty) {
      showAppSnack(context, '请先输入或选择一个订阅地址', error: true);
      return;
    }
    setState(() => _adding = true);
    final svc = ref.read(appServicesProvider);
    try {
      final sub = await svc.feeds.addSubscription(raw);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onAdded();
      // 启动后台处理（领域标注/摘要/AI 标注），不阻塞
      svc.articles.processFetchedArticles();
      showAppSnack(context, '已订阅「${sub.title}」，抓到的新文章正在整理');
    } on FeedServiceException catch (e) {
      if (!mounted) return;
      setState(() => _adding = false);
      showAppSnack(context, e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _adding = false);
      showAppSnack(context, '添加失败：$e', error: true);
    }
  }

  Future<void> _quickAdd(FeedPreset p) async {
    if (_adding) return;
    setState(() {
      _adding = true;
      _selectedPresetUrl = p.url;
    });
    final svc = ref.read(appServicesProvider);
    try {
      final sub = await svc.feeds.addSubscription(p.url, title: p.title, group: p.category);
      if (!mounted) return;
      widget.onAdded();
      svc.articles.processFetchedArticles();
      showAppSnack(context, '已订阅「${sub.title}」');
      setState(() {
        _adding = false;
        _selectedPresetUrl = null;
      });
    } on FeedServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _selectedPresetUrl = null;
      });
      showAppSnack(context, '「${p.title}」${e.message}', error: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _selectedPresetUrl = null;
      });
      showAppSnack(context, '「${p.title}」添加失败：$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subs = ref.watch(subscriptionsProvider).value ?? const <Subscription>[];
    final subscribedUrls = subs.map((s) => s.url).toSet();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Text('添加订阅', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
          const SizedBox(height: 4),
          const Text('粘贴 RSS / Atom / JSON Feed 地址，支持任意网站；也可以从下方常用推荐里快速添加。', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _add(),
                  decoration: const InputDecoration(hintText: 'https://example.com/feed', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _adding && _selectedPresetUrl == null ? null : _add,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                child: _adding && _selectedPresetUrl == null
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_adding ? '添加中' : '添加并抓取'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Text('常用推荐', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              SizedBox(width: 6),
              Expanded(child: Text('（覆盖新闻 / 财经 / 科技 / 科普 / 文化 / 健康 / 教育等，滑动查看）', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint))),
            ],
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.36),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: kFeedPresets.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final p = kFeedPresets[i];
                final done = subscribedUrls.contains(p.url);
                final loadingThis = _adding && _selectedPresetUrl == p.url;
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                  title: Text(p.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text('${p.category} · ${p.note}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                  trailing: done
                      ? const Text('已订阅', style: TextStyle(fontSize: 12, color: AppColors.inkFaint))
                      : loadingThis
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : OutlinedButton(
                              onPressed: _adding ? null : () => _quickAdd(p),
                              style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 10)),
                              child: const Text('订阅'),
                            ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}