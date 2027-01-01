import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/water_rules.dart';
import '../../providers.dart';
import '../../services/book_service.dart';
import '../../services/water_level_service.dart';
import '../domains/domain_detail_page.dart';
import '../route/book_reader_page.dart';
import '../weekly/weekly_review_page.dart';
import '../widgets/common.dart';

class DomainStat {
  final Domain domain;
  final List<WaterLogView> logs;
  final int evidence14;
  final int evidenceWeek;
  final bool leveledWeek;
  final int streak;
  final int hardStreak;
  final String status;

  const DomainStat({
    required this.domain,
    required this.logs,
    required this.evidence14,
    required this.evidenceWeek,
    required this.leveledWeek,
    required this.streak,
    this.hardStreak = 0,
    required this.status,
  });
}

DomainStat computeDomainStat(Domain d, List<WaterLevelLog> allLogs, DateTime now) {
  final views = allLogs.where((l) => l.domainId == d.id).map(WaterLevelService.toView).toList();
  final since14 = now.subtract(const Duration(days: 14));
  final weekStartAt = now.subtract(const Duration(days: 6));
  final evidence14 = views.where((l) => !l.createdAt.isBefore(since14)).length;
  final evidenceWeek = views.where((l) => !l.createdAt.isBefore(weekStartAt)).length;
  final leveledWeek = leveledUpThisWeek(views, now);
  final streak = currentStrongStreak(views);
  // v0.7.1 M5：最近连续标记「太难」至少 2 次（且都在近 14 天）→ 连续太难，给书架锚点
  final sorted = [...views]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  var hardStreak = 0;
  for (var i = sorted.length - 1; i >= 0; i--) {
    final l = sorted[i];
    if (l.createdAt.isBefore(since14)) break;
    if (l.triggerType == TriggerType.skipTooHard) {
      hardStreak++;
    } else {
      break;
    }
  }
  final isNew = now.difference(d.createdAt).inDays < 14 && evidence14 < 3 && d.source != '问卷';
  String status;
  if (hardStreak >= 2 && streak == 0) {
    status = '连续太难';
  } else if (leveledWeek || streak > 0) {
    status = '成长中';
  } else if (evidence14 > 0) {
    status = '成长中';
  } else if (isNew) {
    status = '新开拓';
  } else {
    status = '停滞';
  }
  return DomainStat(
    domain: d,
    logs: views,
    evidence14: evidence14,
    evidenceWeek: evidenceWeek,
    leveledWeek: leveledWeek,
    streak: streak,
    hardStreak: hardStreak,
    status: status,
  );
}

/// v0.7.1 M5：知识地图书架锚点的人话理由。
String domainAnchorReason(String status) {
  switch (status) {
    case '停滞':
      return '你在这个领域停了两周，读一章比再刷十条资讯更有用';
    case '新开拓':
      return '刚开这个领域，先读一章系统入门，比零散刷资讯更容易接上';
    case '连续太难':
      return '最近连续标了几次「太难」，先读一章水位内的书，比硬啃文章更稳';
    default:
      return '读一章适合当前水位的书，比再刷十条资讯更有用';
  }
}

/// 05 知识地图
class MapPage extends ConsumerWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final domainsAsync = ref.watch(domainsProvider);
    final logs = ref.watch(waterLogsProvider).value ?? const <WaterLevelLog>[];
    final books = ref.watch(booksProvider).value ?? const <Book>[];
    final chapters = ref.watch(bookChaptersProvider).value ?? const <BookChapter>[];
    final now = DateTime.now();
    final domains = domainsAsync.value ?? const <Domain>[];
    final stats = domains.map((d) => computeDomainStat(d, logs, now)).toList()
      ..sort((a, b) {
        final c = b.domain.waterLevel.compareTo(a.domain.waterLevel);
        if (c != 0) return c;
        return b.evidence14.compareTo(a.evidence14);
      });
    final weekLogs = logs.where((l) => !l.createdAt.isBefore(now.subtract(const Duration(days: 6)))).length;
    final weekUps = stats.where((s) => s.leveledWeek).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('知识地图'),
        actions: [
          IconButton(
            tooltip: '添加领域',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddDialog(context, ref),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(domainsProvider);
        },
        color: AppColors.brand,
        child: domainsAsync.isLoading && domains.isEmpty
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  _headerCard(context, domains.length, weekLogs, weekUps),
                  const SizedBox(height: 18),
                  SectionTitle('领域水位', subtitle: '水位由你的阅读、高亮自评与「太难」反馈逐步推断（0–5 级）', trailing: Text('${domains.length} 个领域', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint))),
                  const SizedBox(height: 10),
                  if (domains.isEmpty)
                    EmptyState(
                      icon: Icons.explore_outlined,
                      title: '还没有形成知识领域',
                      message: '领域会在你刷新订阅后自动「长出来」：本地关键词会把反复出现的主题建成领域（不用 AI、离线也能算）；完成问卷里「已有基础的领域」则会直接以 Lv.2 起步。',
                      actionLabel: '从订阅里识别领域',
                      onAction: () async {
                        final svc = ref.read(appServicesProvider);
                        await svc.articles.processFetchedArticles();
                        ref.invalidate(domainsProvider);
                        ref.invalidate(articlesProvider);
                      },
                    )
                  else
                    for (final s in stats) ...[
                      _DomainCard(stat: s, books: books, chapters: chapters),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加领域'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '自己定一个想持续关注的领域，会以 Lv.1「刚起步」开始；之后读到、标注相关的文章，水位会自动往上涨。',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.55),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 12,
              onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
              decoration: const InputDecoration(hintText: '例如：大模型应用、摄影、理财', counterText: ''),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('添加')),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      final d = await ref.read(appServicesProvider).water.addCustomDomain(name);
      ref.invalidate(domainsProvider);
      ref.invalidate(articlesProvider);
      ref.invalidate(domainSuggestionsProvider(d.id));
      if (context.mounted) showAppSnack(context, '已添加领域「${d.name}」，从 Lv.1 开始');
    } on DomainNameException catch (e) {
      if (context.mounted) showAppSnack(context, e.message, error: true);
    } catch (e) {
      if (context.mounted) showAppSnack(context, '添加失败：$e', error: true);
    }
  }

  Widget _headerCard(BuildContext context, int domainCount, int weekLogs, int weekUps) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2E6B5E), Color(0xFF3F8574)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_rounded, color: Colors.white70, size: 20),
              const SizedBox(width: 6),
              const Text('你的知识水位', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WeeklyReviewPage())),
                style: TextButton.styleFrom(foregroundColor: Colors.white, backgroundColor: Colors.white.withValues(alpha: 0.14)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Text('本周回顾', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)), Icon(Icons.chevron_right_rounded, size: 17)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _HeaderMetric(label: '领域', value: '$domainCount'),
              _HeaderMetric(label: '近 7 天证据', value: '$weekLogs'),
              _HeaderMetric(label: '本周水位上移', value: '$weekUps'),
            ],
          ),
          const SizedBox(height: 12),
          const Text('今日流只推「水位内（复习）」和「水位 +1（够得着）」；水位 +2 以上先进冷却池，等你长上来再按规则回到流里。\n带「自动识别」的领域是系统按你订阅的话题分布建出来的，会按你的阶段与深度偏好从 Lv.1–3 起步（不代表真实水平、也不给到 Lv.4/5），点开可手动校准。', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.55)),
        ],
      ),
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  final String label;
  final String value;
  const _HeaderMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

class _DomainCard extends StatelessWidget {
  final DomainStat stat;
  final List<Book> books;
  final List<BookChapter> chapters;
  const _DomainCard({required this.stat, this.books = const [], this.chapters = const []});

  @override
  Widget build(BuildContext context) {
    final d = stat.domain;
    final statusColor = stat.status == '成长中'
        ? AppColors.brand
        : (stat.status == '连续太难' ? AppColors.danger : (stat.status == '新开拓' ? AppColors.amber : AppColors.inkFaint));
    final statusBg = stat.status == '成长中'
        ? AppColors.brandSoft
        : (stat.status == '连续太难' ? const Color(0xFFFBF3F1) : (stat.status == '新开拓' ? AppColors.amberSoft : const Color(0xFFEFEBE1)));
    final showBookAnchor = stat.status == '停滞' || stat.status == '新开拓' || stat.status == '连续太难';
    final bookStats = BookService.domainChapterStats(chapters, books, d.name, d.waterLevel);
    // v0.4：系统按订阅内容「本地识别」自动长出来的领域，从 Lv.1 起步，并明确标为未校准
    final isAuto = d.source == '本地识别';
    return SoftCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DomainDetailPage(domainId: d.id))),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(d.name, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (isAuto) ...[
                const Pill(text: '自动识别', fg: AppColors.inkSoft, bg: Color(0xFFEFEBE1), fontSize: 11),
                const SizedBox(width: 6),
              ],
              Pill(text: stat.status, fg: statusColor, bg: statusBg),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              WaterDots(level: d.waterLevel, size: 11, spacing: 6),
              const SizedBox(width: 8),
              Text('Lv.${d.waterLevel} · ${kLevelNames[d.waterLevel.clamp(0, 5)]}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
              const Spacer(),
              Text('近 14 天证据 ${stat.evidence14} 条', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
            ],
          ),
          if (stat.streak > 0) ...[
            const SizedBox(height: 8),
            Text('连续「懂」类证据 ${stat.streak}/${RuleConstants.strongEvidenceNeeded}${stat.streak >= RuleConstants.strongEvidenceNeeded ? ' · 本周已升级，跨周后再结算' : ''}', style: const TextStyle(fontSize: 12, color: AppColors.brand, fontWeight: FontWeight.w500)),
          ],
          if (isAuto) ...[
            const SizedBox(height: 6),
            const Text('系统识别的话题领域 · 按阶段与深度偏好 Lv.1–3 起步、未校准，不代表你的真实水平；点开可手动调整', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.45)),
          ],
          if (showBookAnchor) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 8),
              decoration: BoxDecoration(color: const Color(0xFFF7F4EC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE6E0D2), width: 0.8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    domainAnchorReason(stat.status),
                    key: ValueKey('map-book-reason-${d.id}'),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '本领域已导入 ${bookStats.bookCount} 本 / 可读章节 ${bookStats.readableCount} 章',
                    key: ValueKey('map-book-stats-${d.id}'),
                    style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: ValueKey('map-book-anchor-${d.id}'),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => BookshelfPage(initialDomain: d.name, initialWaterLevel: d.waterLevel),
                      )),
                      icon: const Icon(Icons.auto_stories_rounded, size: 17),
                      label: const Text('这个领域建议读一章书'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}