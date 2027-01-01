import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../domain/ai_text_guard.dart';
import '../../providers.dart';
import '../../services/ai_task_service.dart';
import '../../services/analytics_service.dart';
import '../../services/app_services.dart';
import '../../services/recommendation_service.dart';
import '../ai/ai_config_page.dart';
import '../article/article_detail_page.dart';
import '../article/url_import_sheet.dart';
import '../cooldown/cooldown_page.dart';
import '../later/later_page.dart';
import '../profile/profile_edit_page.dart';
import '../route/book_reader_page.dart';
import '../route/path_page.dart';
import '../route/review_page.dart';
import '../search/search_page.dart';
import '../subscription/subscription_page.dart';
import 'growth_review_page.dart';
import '../widgets/common.dart';
import '../widgets/delight.dart';

/// 04 今日流（核心页）
class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});

  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage> {
  bool _refreshing = false;
  String _refreshProgress = '';
  bool _loggedOpen = false;
  String? _briefing;
  bool _loadingBriefing = false;
  // v0.5：滑到底加载更多
  bool _loadingMore = false;
  bool _moreExhausted = false;
  int _pickCount = 0;
  bool _showBookHint = false;
  final ScrollController _listController = ScrollController();
  final GlobalKey _firstPickKey = GlobalKey();
  bool _guideDismissedLocally = false;
  // v0.8.1：今日安排默认收起；null 表示按「是否还有新手指引」自动决定，用户手动展开/收起后固定。
  bool? _agendaOverride;

  @override
  void dispose() {
    _listController.dispose();
    super.dispose();
  }

  /// 接近底部时自动加载下一批（每次 10 条，一天最多 40 条）
  Future<void> _loadMore() async {
    if (_loadingMore || _moreExhausted || _refreshing) return;
    if (_pickCount == 0) return;
    setState(() => _loadingMore = true);
    final svc = ref.read(appServicesProvider);
    try {
      final r = await svc.recommend.loadMoreTodayPicks();
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        if (r.added == 0 || r.exhausted) _moreExhausted = true;
      });
      if (r.added > 0) {
        ref.invalidate(todayInfoProvider);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingMore = false;
          _moreExhausted = true;
        });
      }
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n.metrics.extentAfter < 480) _loadMore();
    return false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_loggedOpen) return;
      _loggedOpen = true;
      final svc = ref.read(appServicesProvider);
      await svc.analytics.log(AnalyticsEvents.todayOpen);
      // 首次进入时再触发一次 AI 理由增强（若此前行为数据刚满 20 篇）
      final today = dateKey(DateTime.now());
      svc.recommend.enhanceReasonsWithAi(today);
      // v0.3：读取今天已生成的 AI 简报（若有）
      final cached = await svc.ai.cachedDailyBriefing(today);
      if (mounted && cached != null && cached.trim().isNotEmpty) {
        setState(() => _briefing = cached);
      }
      // v0.7.1 M5：没有任何已导入书籍时，只轻提示一次去书架导入，不重复打扰
      final seenHint = await svc.kv.get(StateKeys.booksImportHintSeen);
      if (seenHint == null) {
        try {
          final books = await svc.books.listBooks();
          if (books.isEmpty) {
            await svc.kv.setBool(StateKeys.booksImportHintSeen, true);
            if (mounted) setState(() => _showBookHint = true);
          }
        } catch (_) {}
      }
    });
  }

  Future<void> _generateBriefing(List<PickView> picks) async {
    if (_loadingBriefing || picks.isEmpty) return;
    setState(() => _loadingBriefing = true);
    final svc = ref.read(appServicesProvider);
    final date = dateKey(DateTime.now());
    // v0.7.1 M2：无论是否加载更多，简报固定只基于今日精选前 10 条
    final items = picks
        .take(10)
        .map((p) => DailyBriefItem(
              title: p.article.title,
              reason: safeReasonForDisplay(p.pick.reasonText, waterMark: p.pick.waterMark),
              source: p.subscription?.title ?? displaySourceTitle(p.article.subscriptionId, const {}),
            ))
        .toList();
    final text = await svc.ai.generateDailyBriefing(date: date, items: items);
    if (!mounted) return;
    setState(() {
      _loadingBriefing = false;
      if (text != null) _briefing = text;
    });
    if (text == null) {
      ref.invalidate(aiStatusProvider);
      if (mounted) showAppSnack(context, '简报暂时生成失败（不影响阅读）', error: true);
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _refreshProgress = '正在刷新订阅…';
    });
    final svc = ref.read(appServicesProvider);
    try {
      final outcome = await svc.refreshAndProcess(onProgress: (done, total, title) {
        if (mounted) setState(() => _refreshProgress = '正在刷新 $done / $total：$title');
      });
      if (!mounted) return;
      setState(() => _moreExhausted = false);
      showAppSnack(context, outcome.summary, error: outcome.hasErrors);
      ref.invalidate(todayInfoProvider);
      ref.invalidate(aiStatusProvider);
      ref.invalidate(weeklyProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(semanticStatusProvider);
    } catch (e) {
      if (mounted) showAppSnack(context, '刷新失败：$e', error: true);
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _refreshProgress = '';
        });
      }
    }
  }

  Future<void> _openPick(PickView pv) async {
    final svc = ref.read(appServicesProvider);
    await svc.analytics.log(AnalyticsEvents.cardOpen, payload: {'articleId': pv.article.id, 'waterMark': pv.pick.waterMark});
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ArticleDetailPage(articleId: pv.article.id, waterMark: pv.pick.waterMark),
    ));
    if (mounted) ref.invalidate(weeklyProvider);
  }

  
  void _whyMe(PickView pv) {
    final svc = ref.read(appServicesProvider);
    svc.analytics.log(AnalyticsEvents.whyMeTap, payload: {'articleId': pv.article.id});
    final status = ref.read(aiStatusProvider).value;
    final aiActive = status?.aiActive ?? false;
    final reasonText = safeReasonForDisplay(pv.pick.reasonText, waterMark: pv.pick.waterMark);
    final zoneExplained = whyZoneExplained(pv.pick.waterMark);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('为什么是这篇？'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(reasonText, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.5)),
            const SizedBox(height: 12),
            Text(zoneExplained, style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.6)),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Text(
              aiActive
                  ? '理由依据你本机的画像、阅读与标注行为生成（可能由你配置的 AI 润色）。'
                  : '理由由本地规则依据你的画像与阅读记录生成。',
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.5),
            ),
            if (aiActive) ...[const SizedBox(height: 6), const AiBadge()],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('知道了'))],
      ),
    );
  }

  Future<void> _skipSheet(PickView pv, {bool deferOnly = false}) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SkipReasonSheet(articleTitle: pv.article.title, deferOnly: deferOnly),
    );
    if (reason == null || !mounted) return;
    final svc = ref.read(appServicesProvider);
    await svc.articles.skipArticle(pv.article.id, reason);
    if (!mounted) return;
    if (reason == SkipReason.later) {
      showAppSnack(context, '已放进「稍后再读」，可在右上角「···」→「稍后再读」里找回');
      ref.invalidate(deferredProvider);
    } else if (reason == SkipReason.badSource && pv.article.subscriptionId > 0 && await svc.articles.isSourceDownweighted(pv.article.subscriptionId)) {
      if (!mounted) return;
      showAppSnack(context, '已跳过（信源差），已放入冷却池；该来源连续 2 次被标记，已自动降权');
    } else {
      showAppSnack(context, '已跳过（$reason），已放入冷却池');
    }
    ref.invalidate(weeklyProvider);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = dateKey(now);
    final infoAsync = ref.watch(todayInfoProvider);
    final statusAsync = ref.watch(aiStatusProvider);
    final picksAsync = ref.watch(dailyPicksProvider(date));
    final status = statusAsync.value;
    final boot = ref.watch(bootProgressProvider).value ?? const BootState();
    final progressMap = ref.watch(readProgressProvider).value ?? const <int, double>{};

    // v0.3：首启「边抓边出片」——一有第一批精选或全部抓完，立刻刷新相关页面数据
    ref.listen<AsyncValue<BootState>>(bootProgressProvider, (prev, next) {
      final p = prev?.value;
      final n = next.value;
      if (n == null || p == null || n.version == p.version) return;
      if (n.hasPicks != p.hasPicks || (p.running && !n.running)) {
        ref.invalidate(dailyPicksProvider(date));
        ref.invalidate(todayInfoProvider);
        ref.invalidate(deferredProvider);
        ref.invalidate(aiStatusProvider);
        ref.invalidate(domainsProvider);
        ref.invalidate(weeklyProvider);
        ref.invalidate(semanticStatusProvider);
      }
    });
    // v0.3：自动更新 / 回前台刷新完成后，页面数据跟着更新
    ref.listen<AsyncValue<int>>(dataVersionProvider, (prev, next) {
      final p = prev?.value;
      final n = next.value;
      if (n == null || p == null || n == p) return;
      _moreExhausted = false;
      ref.invalidate(dailyPicksProvider(date));
      ref.invalidate(todayInfoProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(weeklyProvider);
      ref.invalidate(aiStatusProvider);
      ref.invalidate(semanticStatusProvider);
    });

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('今日流'),
            Text(
              '${now.month}月${now.day}日 · 周${'一二三四五六日'[now.weekday - 1]}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.inkFaint),
            ),
          ],
        ),
        actions: [
          // v0.6.2 H2：首页右上角从光秃秃链接图标改为「存文章」图标+文字，产品口径是存档而非重读
          TextButton.icon(
            onPressed: () => showUrlImportSheet(context, ref),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brand,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
            label: const Text('存文章', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          // v0.8.1：搜索单独留在顶栏，成长回顾 / 冷却池 / 稍后再读 / 刷新收进「···」，
          // 首页首屏不再被一整排工具入口占掉。
          IconButton(
            key: const ValueKey('today-search'),
            tooltip: '搜索',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchPage())),
            icon: const Icon(Icons.search_rounded, size: 22, color: AppColors.inkSoft),
            visualDensity: VisualDensity.compact,
          ),
          PopupMenuButton<String>(
            key: const ValueKey('today-more-menu'),
            tooltip: '更多',
            icon: const Icon(Icons.more_horiz_rounded, size: 22, color: AppColors.inkSoft),
            padding: EdgeInsets.zero,
            onSelected: (v) {
              switch (v) {
                case 'refresh':
                  if (!_refreshing) _refresh();
                case 'growth':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GrowthReviewPage()));
                case 'cooldown':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CooldownPage()));
                case 'later':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LaterPage()));
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'growth',
                child: Row(children: [Icon(Icons.insights_rounded, size: 18), SizedBox(width: 10), Text('成长回顾')]),
              ),
              const PopupMenuItem(
                value: 'cooldown',
                child: Row(children: [Icon(Icons.ac_unit_rounded, size: 18), SizedBox(width: 10), Text('冷却池')]),
              ),
              const PopupMenuItem(
                value: 'later',
                child: Row(children: [Icon(Icons.bookmark_added_outlined, size: 18), SizedBox(width: 10), Text('稍后再读')]),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'refresh',
                child: Row(children: [Icon(Icons.refresh_rounded, size: 18), SizedBox(width: 10), Text('刷新今日流')]),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: infoAsync.when(
        loading: () => _TodayLoading(boot: boot),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: '今日流加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(todayInfoProvider),
        ),
        data: (info) {
          final allPicks = picksAsync.value ?? const <PickView>[];
          final picks = allPicks.where((p) => p.pick.status != PickStatus.skipped).toList();
          _pickCount = picks.length;
          // 首启还在后台抓取、一篇都还没出来 → 显示带进度的加载页（不回退到“没有内容”的空态）
          if (boot.running && picks.isEmpty) {
            return _TodayLoading(boot: boot);
          }
          return NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.brand,
              child: picks.isEmpty ? _buildEmpty(info, status) : _buildPicks(info, picks, status, progressMap),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 常规：今日精选列表
  // ---------------------------------------------------------------------------

  Widget _buildPicks(TodayInfo info, List<PickView> picks, AiRuntimeStatus? status, Map<int, double> progressMap) {
    final readCount = picks.where((p) => p.pick.status == PickStatus.read).length;
    // v0.8.0：把今天第一篇未读精选做成编辑主视觉，其余作为「接着读」列表；
    // 若今天全部读完，则用一张庆祝卡替代 Hero，首屏不再只是卡片列表。
    final unread = picks.where((p) => p.pick.status != PickStatus.read).toList();
    final hero = unread.isNotEmpty ? unread.first : null;
    final restAll = picks.where((p) => hero == null || p.article.id != hero.article.id).toList();
    final firstBatch = restAll.take(hero == null ? 3 : 2).toList();
    final rest = restAll.skip(firstBatch.length).toList();
    final shownCount = (hero == null ? 0 : 1) + firstBatch.length;
    return ListView(
      controller: _listController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 6, 16, MediaQuery.paddingOf(context).bottom + 28),
      children: [
        if (_refreshing) _refreshStrip(),
        if (_refreshProgress.isNotEmpty && _refreshing) _progressStrip(),
        const DailyOracleCard(),
        KeyedSubtree(
          key: _firstPickKey,
          child: hero != null
              ? _HeroPickCard(
                  pv: hero,
                  progress: progressMap[hero.article.id] ?? 0,
                  onTap: () => _openPick(hero),
                  onWhy: () => _whyMe(hero),
                  onDefer: () => _skipSheet(hero, deferOnly: true),
                  onSkip: () => _skipSheet(hero),
                )
              : _AllReadHero(count: picks.length),
        ),
        const SizedBox(height: 10),
        // v0.8.1：路线 / 复习 / 简报 / 上手卡收进一条可展开的「今日安排」，
        // 首屏只留 签 + 今日首读 + 一条安排，下面直接接「继续读」。
        _todayAgenda(info, status, picks),
        const SizedBox(height: 8),
        if (restAll.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Row(
              children: [
                Text(hero == null ? '今天读过的 · 回头看看' : '继续读 · 还有 ${restAll.length} 篇', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(width: 8),
                const Spacer(),
                Text('已读 $readCount / ${picks.length}', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
              ],
            ),
          ),
        for (var i = 0; i < firstBatch.length; i++) ...[
          _PickCard(
            pv: firstBatch[i],
            index: (hero == null ? 0 : 1) + i + 1,
            progress: progressMap[firstBatch[i].article.id] ?? 0,
            onTap: () => _openPick(firstBatch[i]),
            onWhy: () => _whyMe(firstBatch[i]),
            onDefer: () => _skipSheet(firstBatch[i], deferOnly: true),
            onSkip: () => _skipSheet(firstBatch[i]),
          ),
          const SizedBox(height: 12),
        ],
        for (var i = 0; i < rest.length; i++) ...[
          _PickCard(
            pv: rest[i],
            index: shownCount + i + 1,
            progress: progressMap[rest[i].article.id] ?? 0,
            onTap: () => _openPick(rest[i]),
            onWhy: () => _whyMe(rest[i]),
            onDefer: () => _skipSheet(rest[i], deferOnly: true),
            onSkip: () => _skipSheet(rest[i]),
          ),
          const SizedBox(height: 12),
        ],
        if (readCount == picks.length && picks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: NoticeBar.brand('今天的 ${picks.length} 条都看过了。想读点别的，可以继续上滑加载更多，或刷新订阅看看新内容。', icon: Icons.check_circle_outline_rounded),
          ),
        _loadMoreFooter(picks.length),
      ],
    );
  }

  Future<void> _dismissHomeGuide() async {
    if (!_guideDismissedLocally && mounted) {
      setState(() => _guideDismissedLocally = true);
    }
    final svc = ref.read(appServicesProvider);
    await svc.kv.set(StateKeys.onboardingHomeGuideDone, '1');
    if (mounted) ref.invalidate(appStateProvider);
  }

  /// 上手卡第②步：收起卡片后滚动到第一条今日精选；没有精选时给出轻提示。
  Future<void> _scrollToFirstPick() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final ctx = _firstPickKey.currentContext;
    if (ctx != null) {
      await Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    } else {
      showAppSnack(context, '今天的精选还没准备好，下拉刷新或稍后再试');
    }
  }

  Future<void> _openPathPage() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PathPage()));
    if (mounted) {
      ref.invalidate(pathProvider);
      ref.invalidate(learningRefreshProvider);
      ref.invalidate(growthArtifactsProvider);
      ref.invalidate(dueReviewsProvider);
      ref.invalidate(waterLogsProvider);
    }
  }

  Future<void> _openReviewPage() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReviewPage()));
    if (mounted) {
      ref.invalidate(dueReviewsProvider);
      ref.invalidate(growthArtifactsProvider);
      ref.invalidate(pathProvider);
    }
  }

  /// v0.7.0 U7：今日流首屏只放路线进度卡 + 顶部入口 + 今日精选前 3 条
  /// 常驻路线入口：无路线时显示「生成我的 7 天路线」，有路线时显示进度与「继续路线」。
  Widget _pathProgressCard() {
    final pathAsync = ref.watch(pathProvider);
    if (!pathAsync.hasValue && pathAsync.isLoading) return const SizedBox.shrink();
    final view = pathAsync.value;
    if (view == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SoftCard(
          key: const ValueKey('today-path-entry-detail'),
          onTap: _openPathPage,
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
          child: Row(
            children: [
              const Icon(Icons.route_rounded, size: 22, color: AppColors.brand),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('生成我的 7 天路线', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    SizedBox(height: 3),
                    Text('按你的水位，把目标拆成 7 天，每天读一点', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
            ],
          ),
        ),
      );
    }
    final pct = view.totalCount == 0 ? 0.0 : view.doneCount / view.totalCount;
    final advice = ref.watch(pathCompanionProvider).value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        key: const ValueKey('today-path-progress-detail'),
        onTap: _openPathPage,
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Row(
          children: [
            const Icon(Icons.route_rounded, size: 22, color: AppColors.brand),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('我的路线 · 第 ${view.currentDay} 天 / 共 ${view.totalDays} 天', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(value: pct, minHeight: 5, backgroundColor: AppColors.line, color: AppColors.brand),
                  ),
                  const SizedBox(height: 3),
                  Text('已完成 ${view.doneCount} / ${view.totalCount} 步 · 继续路线', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                  if (advice != null) ...[
                    const SizedBox(height: 5),
                    Text('${advice.label}：${advice.text}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft, height: 1.45)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }

  Widget _reviewEntryCard() {
    final due = ref.watch(dueReviewsProvider).value?.length ?? 0;
    final hasDue = due > 0;
    final accent = hasDue ? AppColors.reviewBlue : AppColors.brand;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        key: const ValueKey('today-review-entry-detail'),
        onTap: _openReviewPage,
        padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: hasDue ? AppColors.reviewSoft : AppColors.brandSoft, borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.replay_rounded, size: 17, color: accent),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text('今日复习 $due 张', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink))),
            Text(hasDue ? '连对 2 次就毕业' : '今天清空啦', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }

  /// v0.6.2 H3：首页首次打开的 3 步上手卡片（关闭或点任一行动后持久化不再出现）
  Widget _homeGuideCard() {
    final state = ref.watch(appStateProvider).value ?? const <String, String>{};
    if (_guideDismissedLocally || state[StateKeys.onboardingHomeGuideDone] == '1') return const SizedBox.shrink();
    // U7：已有路线进度卡时不再让 3 步上手卡片长期占首屏
    if (ref.watch(pathProvider).value != null) return const SizedBox.shrink();
    Widget row(String text, String cta, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.ink, height: 1.5, fontWeight: FontWeight.w500))),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: AppColors.brand,
                side: BorderSide(color: AppColors.brand.withValues(alpha: 0.5)),
              ),
              child: Text(cta, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F7F1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD3E3D8), width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.waving_hand_outlined, size: 17, color: AppColors.brand),
                const SizedBox(width: 6),
                const Expanded(child: Text('3 步上手', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink))),
                IconButton(
                  key: const ValueKey('home-guide-close'),
                  tooltip: '关闭上手引导',
                  onPressed: _dismissHomeGuide,
                  icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.inkFaint),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            row('① 存一篇你最近读到的好文章（留住它，不用重读）', '去存一篇', () async {
              await _dismissHomeGuide();
              if (mounted) await showUrlImportSheet(context, ref);
            }),
            row('② 今天先读这 3 条', '去看今日精选', () async {
              await _dismissHomeGuide();
              if (mounted) await _scrollToFirstPick();
            }),
            row('③ 建一条 7 天路线', '去建路线', () async {
              await _dismissHomeGuide();
              if (mounted) await _openPathPage();
            }),
          ],
        ),
      ),
    );
  }

  /// v0.8.1：把路线 / 复习 / 简报 / 上手卡收进一条紧凑的「今日安排」。
  /// 默认收起；仍有 3 步上手卡时自动展开。收起时路线（无路线时是「生成我的 7 天路线」）
  /// 和到期复习仍是一行内可点的直达入口，保证路线入口常驻。
  Widget _todayAgenda(TodayInfo info, AiRuntimeStatus? status, List<PickView> picks) {
    final pathAsync = ref.watch(pathProvider);
    final view = pathAsync.hasValue ? pathAsync.value : null;
    final due = ref.watch(dueReviewsProvider).value?.length ?? 0;
    final state = ref.watch(appStateProvider).value ?? const <String, String>{};
    final guideVisible = !_guideDismissedLocally && state[StateKeys.onboardingHomeGuideDone] != '1' && view == null;
    final expanded = _agendaOverride ?? guideVisible;
    final showBriefing = status?.aiActive == true;
    final routeLabel = view == null ? '生成我的 7 天路线' : '路线 ${view.doneCount}/${view.totalCount}';

    return Container(
      key: const ValueKey('today-agenda-bar'),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.75), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: const ValueKey('today-agenda-toggle'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _agendaOverride = !expanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                      child: Row(
                        children: [
                          const Icon(Icons.event_note_rounded, size: 16, color: AppColors.brand),
                          const SizedBox(width: 5),
                          const Expanded(
                            child: Text('今日安排', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          ),
                          if (due == 0 && guideVisible) ...[
                            const SizedBox(width: 4),
                            const Text('新手指引', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.accent)),
                          ] else if (due == 0 && showBriefing) ...[
                            const SizedBox(width: 4),
                            const Text('简报', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.brand)),
                          ],
                          const SizedBox(width: 2),
                          Icon(expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18, color: AppColors.inkFaint),
                        ],
                      ),
                    ),
                  ),
                ),
                InkWell(
                  key: ValueKey(view == null ? 'today-path-entry' : 'today-path-progress'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: _openPathPage,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                    child: Row(
                      children: [
                        const Icon(Icons.route_rounded, size: 15, color: AppColors.brand),
                        const SizedBox(width: 4),
                        Text(routeLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.brand)),
                        const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.brand),
                      ],
                    ),
                  ),
                ),
                if (due > 0)
                  InkWell(
                    key: const ValueKey('today-review-entry'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: _openReviewPage,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 9, 6, 9),
                      child: Row(
                        children: [
                          const Icon(Icons.replay_rounded, size: 14, color: AppColors.reviewBlue),
                          const SizedBox(width: 3),
                          Text('复习 $due 张', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.reviewBlue)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _pathProgressCard(),
                  _reviewEntryCard(),
                  if (_showBookHint) ...[
                    NoticeBar.gray(
                      '想系统补这个领域？去书架导入一本 TXT/MD/EPUB',
                      actionLabel: '去书架',
                      onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookshelfPage())),
                    ),
                    const SizedBox(height: 10),
                  ],
                  _homeGuideCard(),
                  if (info.skippedOnboarding && info.behaviorCount < info.behaviorThreshold) ...[
                    NoticeBar.brand(
                      '你跳过了问卷：当前用默认画像 + 离线规则为你挑选（不需要 AI、断网也能算）。读几篇、点几个高亮，推荐会越来越准。',
                      icon: Icons.tune_rounded,
                      actionLabel: '补填画像',
                      onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileEditPage())),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ..._statusBanners(status),
                  // v0.3：AI 今日简报（仅配置了 AI 时出现，本地规则模式不打扰）
                  if (showBriefing && picks.isNotEmpty) ...[
                    _briefingCard(picks),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// v0.5：列表底部——加载中 / 上滑加载更多 / 已到底 三种状态
  Widget _loadMoreFooter(int count) {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(0, 6, 0, 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 8),
            Text('正在按你的画像再挑一批…', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
          ],
        ),
      );
    }
    if (_moreExhausted) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 18),
        child: Column(
          children: [
            const Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.inkFaint),
            const SizedBox(height: 4),
            Text('今天的精选到底了 · 共 $count 条', style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint)),
            const SizedBox(height: 2),
            const Text('下拉可刷新订阅，或明天再来看看', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppColors.inkFaint),
          const SizedBox(width: 4),
          Text('继续上滑，自动加载更多（已 $count 条）', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
        ],
      ),
    );
  }

  Widget _briefingCard(List<PickView> picks) {
    final text = _briefing;
    final basisCount = picks.length > 10 ? 10 : picks.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFEFF6F2), Color(0xFFE6F1EC)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCFE2DA), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 17, color: AppColors.brand),
              const SizedBox(width: 6),
              const Text('AI 今日简报', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.brand)),
              const Spacer(),
              const AiBadge(),
            ],
          ),
          const SizedBox(height: 6),
          if (text != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(text, style: const TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.65)),
            )
          else
            Text('让 AI 基于今日精选（最多前 10 条，当前 $basisCount 条）把今天这批串起来：共同主题是什么、先读哪两篇、为什么。', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55)),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Flexible(
                child: Text('基于今日精选', key: ValueKey('briefing-basis'), style: TextStyle(fontSize: 11, color: AppColors.inkFaint)),
              ),
              TextButton.icon(
                onPressed: _loadingBriefing ? null : () => _generateBriefing(picks),
                style: TextButton.styleFrom(foregroundColor: AppColors.brand, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 34), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                icon: _loadingBriefing
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(text == null ? Icons.bolt_rounded : Icons.refresh_rounded, size: 17),
                label: Text(_loadingBriefing ? '正在写简报…' : (text == null ? '生成今日简报' : '重新生成'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _statusBanners(AiRuntimeStatus? s) {
    if (s == null) return const [];
    if (s.pureRss) {
      return [
        NoticeBar.gray('纯 RSS 模式：AI 功能已关闭，今日理由来自你的画像与阅读记录。', actionLabel: '去设置', onAction: () => _pushAiConfig()),
        const SizedBox(height: 10),
      ];
    }
    if (s.breakerOpen) {
      return [
        NoticeBar.warn('AI 服务暂时不可用（${s.breakerCauseLabel}），已自动熔断，今日为普通模式。', actionLabel: '查看', onAction: () => _pushAiConfig()),
        const SizedBox(height: 10),
      ];
    }
    if (!s.aiActive) {
      return [
        NoticeBar.gray('今日为普通模式：未配置 AI，理由由本地画像与阅读记录生成。', actionLabel: '配置 AI', onAction: () => _pushAiConfig()),
        const SizedBox(height: 10),
      ];
    }
    return const [];
  }

  void _pushAiConfig() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiConfigPage())).then((_) {
      if (mounted) ref.invalidate(aiStatusProvider);
    });
  }

  Widget _refreshStrip() {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: LinearProgressIndicator(minHeight: 2.5, backgroundColor: AppColors.line),
    );
  }

  Widget _progressStrip() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(_refreshProgress, style: const TextStyle(fontSize: 12, color: AppColors.brand)),
    );
  }

  // ---------------------------------------------------------------------------
  // 空态：无新内容 → 笔记再浮现
  // ---------------------------------------------------------------------------

  Widget _buildEmpty(TodayInfo info, AiRuntimeStatus? status) {
    final subs = ref.watch(subscriptionsProvider).value ?? const <Subscription>[];
    if (subs.isEmpty) {
      return ListView(
        controller: _listController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 6, 16, MediaQuery.paddingOf(context).bottom + 28),
        children: [
          if (_refreshing) _refreshStrip(),
          const DailyOracleCard(),
          _todayAgenda(info, status, const []),
          EmptyState(
            icon: Icons.rss_feed_rounded,
            title: '还没有订阅任何信源',
            message: '添加几个你愿意读的 RSS / Atom，我们才能为你挑出今天该读的 10 条。',
            actionLabel: '去添加订阅',
            onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SubscriptionPage())),
          ),
        ],
      );
    }
    final resurfaceAsync = ref.watch(resurfaceProvider);
    final notes = resurfaceAsync.value ?? const <NoteResurface>[];
    return ListView(
      controller: _listController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 6, 16, MediaQuery.paddingOf(context).bottom + 28),
      children: [
        if (_refreshing) _refreshStrip(),
        const DailyOracleCard(),
        _todayAgenda(info, status, const []),
        NoticeBar.gray('今天的够得着读完了，明天再来或去冷却池看看', actionLabel: '刷新', onAction: _refresh),
        const SizedBox(height: 18),
        const SectionTitle('笔记再浮现', subtitle: '翻出你之前高亮过的句子，看看现在是否读出了新意思'),
        const SizedBox(height: 10),
        if (notes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('还没有高亮。读文章时划选句子点「高亮」，它会在这样的空档里再浮现。', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.inkFaint, height: 1.6))),
          )
        else
          for (final n in notes) ...[
            SoftCard(
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: n.note.articleId)));
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.format_quote_rounded, color: AppColors.brand, size: 22),
                  const SizedBox(height: 4),
                  Text(n.note.quoteText, style: const TextStyle(fontSize: 15, height: 1.7, color: AppColors.ink, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  Text('— 《${n.articleTitle}》${n.note.selfRating == null ? '' : ' · 当时自评：${n.note.selfRating}'}', style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint)),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _TodayLoading extends StatelessWidget {
  final BootState boot;
  const _TodayLoading({this.boot = const BootState()});

  @override
  Widget build(BuildContext context) {
    final hasProgress = boot.running && boot.total > 0;
    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(strokeWidth: 2.4),
                const SizedBox(height: 14),
                Text(hasProgress ? '正在为你准备第一批精选…' : '正在整理今天的精选…', style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                const SizedBox(height: 8),
                if (hasProgress) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(value: boot.total == 0 ? null : boot.done / boot.total, minHeight: 5, backgroundColor: AppColors.line, color: AppColors.brand),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    boot.title.isEmpty ? '已完成 ${boot.done} / ${boot.total} 个信源' : '${boot.title}（${boot.done}/${boot.total}）',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.brand, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  const Text('抓到第一批就会先给你看，不用等慢的信源', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                ] else
                  Text('首次启动会自动内置 ${kBuiltinFeeds.length} 个精选信源并抓取，请稍候', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// v0.8.0：今日首读 Hero——把「今天最值得读的一篇」做成有主视觉的编辑卡片。
class _HeroPickCard extends StatelessWidget {
  final PickView pv;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback onWhy;
  final VoidCallback onDefer;
  final VoidCallback onSkip;

  const _HeroPickCard({
    required this.pv,
    this.progress = 0,
    required this.onTap,
    required this.onWhy,
    required this.onDefer,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final a = pv.article;
    final pct = (progress * 100).round();
    final reasonText = safeReasonForDisplay(pv.pick.reasonText, waterMark: pv.pick.waterMark);
    final fillNote = pickFillReason(a);
    final mins = readingMinutes(a.plainTextCache);
    return Container(
      key: const ValueKey('today-hero-pick'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFF8EC), Color(0xFFF3F7EF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE6D7C1), width: 0.9),
        boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.055), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -30,
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.075), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            right: 14,
            top: 2,
            child: Text(
              '01',
              style: TextStyle(fontSize: 46, fontWeight: FontWeight.w900, height: 1, letterSpacing: -2, color: AppColors.brand.withValues(alpha: 0.085)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(9)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_stories_rounded, size: 13, color: Colors.white),
                          SizedBox(width: 4),
                          Text('今日首读', style: TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 7),
                    WaterMarkChip(pv.pick.waterMark),
                    const Spacer(),
                    if (pct > 2) Pill(text: '已读 $pct%', fg: AppColors.reviewBlue, bg: AppColors.reviewSoft, fontSize: 11),
                  ],
                ),
                const SizedBox(height: 9),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    a.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20.5, fontWeight: FontWeight.w800, height: 1.3, letterSpacing: 0.1),
                  ),
                ),
                if (fillNote != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    fillNote,
                    key: ValueKey('pick-fill-note-${a.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF6B5320), height: 1.35, fontWeight: FontWeight.w500),
                  ),
                ],
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(9, 6, 3, 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE7E3D7), width: 0.7)),
                  child: Row(
                    children: [
                      Container(width: 3, height: 23, decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(2))),
                      const SizedBox(width: 7),
                      Expanded(child: Text(reasonText, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF234E44), height: 1.38))),
                      InkWell(
                        key: ValueKey('hero-why-${a.id}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: onWhy,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('为什么', style: TextStyle(fontSize: 11.2, color: AppColors.brand, fontWeight: FontWeight.w600)),
                              Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.brand),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '${pv.subscription?.title ?? displaySourceTitle(a.subscriptionId, const {})} · 约 $mins 分钟',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('hero-start-read'),
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                        ),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: const Text('开始读这篇', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      key: ValueKey('pick-defer-${a.id}'),
                      tooltip: '稍后',
                      onPressed: onDefer,
                      icon: const Icon(Icons.schedule_rounded, size: 19, color: AppColors.inkSoft),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.78),
                        minimumSize: const Size(40, 40),
                        side: const BorderSide(color: Color(0xFFE4DFD3), width: 0.8),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('pick-skip-${a.id}'),
                      tooltip: '不感兴趣',
                      onPressed: onSkip,
                      icon: const Icon(Icons.visibility_off_outlined, size: 19, color: AppColors.inkSoft),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.78),
                        minimumSize: const Size(40, 40),
                        side: const BorderSide(color: Color(0xFFE4DFD3), width: 0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// v0.8.0：今天全部读完时的庆祝 Hero，给「读完一天」一个情绪落点。
class _AllReadHero extends StatelessWidget {
  final int count;
  const _AllReadHero({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('today-all-read-hero'),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2E6B5E), Color(0xFF4C8F80)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: 0.25))),
            child: const Icon(Icons.celebration_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('今天这 $count 篇，都被你拿下了', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white, height: 1.3)),
                const SizedBox(height: 4),
                const Text('脑子吃饱了。去散个步，或者明天再来看看新的。', style: TextStyle(fontSize: 12.2, color: Colors.white70, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickCard extends StatelessWidget {
  final PickView pv;
  final double progress;
  final int? index;
  final VoidCallback onTap;
  final VoidCallback onWhy;
  final VoidCallback onDefer;
  final VoidCallback onSkip;

  const _PickCard({required this.pv, this.progress = 0, this.index, required this.onTap, required this.onWhy, required this.onDefer, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final a = pv.article;
    final isRead = pv.pick.status == PickStatus.read;
    final pct = (progress * 100).round();
    final reasonText = safeReasonForDisplay(pv.pick.reasonText, waterMark: pv.pick.waterMark);
    final fillNote = pickFillReason(a);
    return Opacity(
      opacity: isRead ? 0.68 : 1,
      child: SoftCard(
        onTap: onTap,
        onLongPress: onSkip,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (index != null) ...[
                  Text(
                    index!.toString().padLeft(2, '0'),
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.brand.withValues(alpha: 0.7), letterSpacing: 0.6),
                  ),
                  const SizedBox(width: 7),
                ],
                WaterMarkChip(pv.pick.waterMark),
                const SizedBox(width: 6),
                DepthPill(a.depthTag),
                const Spacer(),
                if (isRead) const Pill(text: '已读', fg: AppColors.inkSoft, bg: Color(0xFFEFEBE1), icon: Icons.check_rounded),
                if (!isRead && pct > 2) Pill(text: '已读 $pct%', fg: AppColors.reviewBlue, bg: AppColors.reviewSoft, fontSize: 11),
                if (a.subscriptionId == kUserImportSubscriptionId) ...[
                  const SizedBox(width: 6),
                  const Pill(text: kUserImportSourceTitle, fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                ],
                if (a.subscriptionId == kOfflinePackSubscriptionId) ...[
                  const SizedBox(width: 6),
                  const Pill(text: kOfflinePackSourceTitle, fg: Color(0xFF5C4A1E), bg: Color(0xFFF5EAD0), fontSize: 11),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (fillNote != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 6),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFFBF4E4), borderRadius: BorderRadius.circular(9)),
                  child: Text(
                    fillNote,
                    key: ValueKey('pick-fill-note-${pv.article.id}'),
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B5320), height: 1.45, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(a.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700, height: 1.42)),
            ),
            if (a.summary != null && a.summary!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AiBadge(text: 'AI 摘要'),
                    const SizedBox(height: 4),
                    Text(a.summary!, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.6)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
              decoration: BoxDecoration(color: const Color(0xFFEFF4F1), borderRadius: BorderRadius.circular(12)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.auto_awesome, size: 15, color: AppColors.brand),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(reasonText, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF234E44), height: 1.45)),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onWhy,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('为什么是我', style: TextStyle(fontSize: 11.5, color: AppColors.brand, fontWeight: FontWeight.w600)),
                          Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.brand),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // v0.4：来源 / 时间独占一行，操作按钮另起一整行、各占一半 —— 不会再被挤到屏幕外或截断
            Text(
              '${pv.subscription?.title ?? displaySourceTitle(a.subscriptionId, const {})} · ${humanTime(a.publishedAt ?? a.fetchedAt)} · 约 ${readingMinutes(a.plainTextCache)} 分钟',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _CardAction(
                    key: ValueKey('pick-defer-${a.id}'),
                    icon: Icons.schedule_rounded,
                    label: '稍后',
                    tooltip: '放进「稍后再读」，不扣分',
                    onTap: onDefer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CardAction(
                    key: ValueKey('pick-skip-${a.id}'),
                    icon: Icons.visibility_off_outlined,
                    label: '不感兴趣',
                    tooltip: '选一个原因，帮我们校准推荐',
                    onTap: onSkip,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 今日流卡片底部的大号操作按钮（v0.4）：两个并排、整行可见、点击区域 ≥ 40 高
/// v0.7.1 M3：「为什么是这篇」难度区解释，只用用户听得懂的人话，不出现内部术语。
String whyZoneExplained(String waterMark) {
  switch (waterMark) {
    case WaterMark.reach:
      return '「够得着」：这篇难度跟你现在的水平刚好差一格，稍微垫垫脚就能读懂。';
    case WaterMark.review:
      return '「复习」：这篇难度跟你现在的水平差不多，适合巩固一下。';
    default:
      return '这篇难度跟你现在的水平差不多，适合今天读。';
  }
}

/// v0.7.1 M5：今日流卡片补位来源标注（纯函数便于测试）。
String? pickFillReason(Article a) {
  if (a.subscriptionId == kOfflinePackSubscriptionId || a.externalId.startsWith('offline:')) {
    return '内置离线内容补位：今天够得着的文章不足 10 条，按当前水位补上（不放宽难度）';
  }
  if (a.externalId.startsWith('book:')) {
    return '书籍章节补位：今天够得着的文章不足 10 条，用你导入的阶段书章节补上（不放宽难度）';
  }
  return null;
}

String? pickFillReasonFor(Article a) => pickFillReason(a);

// v0.7.1 M4：不感兴趣 / 稍后再读弹层。isScrollControlled + 最大 85% 高度 + 可滚动，
// 保证小屏（360×640）也能完整看到四项原因和底部说明，不被裁切。
class SkipReasonSheet extends StatelessWidget {
  final String articleTitle;
  final bool deferOnly;
  const SkipReasonSheet({super.key, required this.articleTitle, this.deferOnly = false});

  @override
  Widget build(BuildContext ctx) {
    final maxH = MediaQuery.of(ctx).size.height * 0.85;
    return SafeArea(
      top: false,
      bottom: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SingleChildScrollView(
          key: const ValueKey('skip-sheet-scroll'),
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(deferOnly ? '稍后再读' : '不感兴趣', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 19)),
              const SizedBox(height: 4),
              Text('「$articleTitle」', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
              const SizedBox(height: 10),
              if (deferOnly) ...[
                const Text(
                  '把它放进「稍后再读」清单：不再占今天的 10 条，也不会被当作“不感兴趣”扣分；有空时点右上角「···」→「稍后再读」继续读。',
                  style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.55),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('skip-defer-confirm'),
                    onPressed: () => Navigator.pop(ctx, SkipReason.later),
                    icon: const Icon(Icons.schedule_rounded, size: 19),
                    label: const Text('放进稍后再读'),
                  ),
                ),
              ],
              if (!deferOnly) ...[
                const Text('选一个原因，帮我们校准推荐。每项都会进入冷却池（不删除），冷却期内不再推送：', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint)),
                const SizedBox(height: 6),
                for (final r in SkipReason.all)
                  ListTile(
                    key: ValueKey('skip-reason-$r'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(skipReasonIcon(r), size: 20, color: AppColors.inkSoft),
                    title: Text(r, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    subtitle: Text('${skipReasonHint(r)}\n${SkipReason.consequence(r)}', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.45)),
                    onTap: () => Navigator.pop(ctx, r),
                  ),
                const SizedBox(height: 4),
                NoticeBar.gray(SkipReason.noBackfillHint),
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 13, color: AppColors.inkFaint),
                    SizedBox(width: 5),
                    Expanded(
                      child: Text('想先留着以后读？关掉这里，点卡片上的「稍后」即可', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

IconData skipReasonIcon(String r) {
  switch (r) {
    case SkipReason.tooHard:
      return Icons.terrain_rounded;
    case SkipReason.irrelevant:
      return Icons.link_off_rounded;
    case SkipReason.duplicate:
      return Icons.content_copy_rounded;
    default:
      return Icons.thumb_down_alt_outlined;
  }
}

String skipReasonHint(String r) {
  switch (r) {
    case SkipReason.tooHard:
      return '超出我现在的水位，先不硬推';
    case SkipReason.irrelevant:
      return '跟我没关系';
    case SkipReason.duplicate:
      return '已经看过类似的内容';
    default:
      return '这个来源不太靠谱';
  }
}

class _CardAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  const _CardAction({super.key, required this.icon, required this.label, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFFF4F1EA),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: AppColors.inkSoft),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

