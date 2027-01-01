import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../domain/water_rules.dart';
import '../../providers.dart';
import '../../services/water_level_service.dart';
import '../article/article_detail_page.dart';
import '../widgets/common.dart';

class _TimelineEvent {
  final DateTime time;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  const _TimelineEvent({required this.time, required this.icon, required this.color, required this.title, required this.subtitle});
}

/// 领域详情：水位 + 手动校准 + 证据时间线 + 下一步建议读
class DomainDetailPage extends ConsumerWidget {
  final int domainId;
  const DomainDetailPage({super.key, required this.domainId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final domains = ref.watch(domainsProvider).value ?? const <Domain>[];
    final domain = domains.where((d) => d.id == domainId).firstOrNull;
    if (domain == null) {
      return Scaffold(appBar: AppBar(title: const Text('领域详情')), body: const Center(child: Text('这个领域已不存在')));
    }
    final allLogs = ref.watch(waterLogsProvider).value ?? const <WaterLevelLog>[];
    final logs = allLogs.where((l) => l.domainId == domainId).toList();
    final views = logs.map(WaterLevelService.toView).toList();
    final streak = currentStrongStreak(views);
    final leveledWeek = leveledUpThisWeek(views, DateTime.now());
    final now = DateTime.now();
    final evidence14 = views.where((l) => !l.createdAt.isBefore(now.subtract(const Duration(days: 14)))).length;

    final events = _buildTimeline(ref, domain, logs);
    final suggestionsAsync = ref.watch(domainSuggestionsProvider(domainId));

    return Scaffold(
      appBar: AppBar(
        title: Text(domain.name),
        actions: [
          PopupMenuButton<String>(
            tooltip: '更多',
            onSelected: (v) async {
              if (v != 'delete') return;
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text('删除领域「${domain.name}」？'),
                  content: const Text('会同时删除这个领域的水位记录、以及文章上的该领域标签；已读文章和笔记不会丢。删除后本地自动识别不会再把它建回来，需要时可以手动再添加。'),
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
              if (ok != true || !context.mounted) return;
              final svc = ref.read(appServicesProvider);
              await svc.water.deleteDomain(domainId);
              ref.invalidate(domainsProvider);
              ref.invalidate(waterLogsProvider);
              ref.invalidate(articlesProvider);
              if (context.mounted) {
                Navigator.of(context).pop();
                showAppSnack(context, '已删除领域「${domain.name}」');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text('删除领域', style: TextStyle(color: AppColors.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          // 水位卡
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line, width: 0.8)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(domain.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
                    const SizedBox(width: 8),
                    Pill(text: domain.source, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppColors.water(domain.waterLevel).withValues(alpha: 0.14), shape: BoxShape.circle),
                      child: Text('${domain.waterLevel}', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.water(domain.waterLevel))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Lv.${domain.waterLevel} · ${kLevelNames[domain.waterLevel.clamp(0, 5)]}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          WaterDots(level: domain.waterLevel, size: 12, spacing: 6),
                          const SizedBox(height: 6),
                          Text('近 14 天证据 $evidence14 条 · 最近更新 ${humanTime(domain.levelUpdatedAt)}', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFF3F6F4), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '连续「懂」类证据 $streak / ${RuleConstants.strongEvidenceNeeded}${leveledWeek ? ' · 本周已升级过（每领域每周最多 +1）' : ''}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
                      ),
                      const SizedBox(height: 4),
                      const Text('规则：读完原文或高亮时确认「懂」计为「懂」类证据，连续 3 条水位 +1（上限 5）；「模糊」「没读过」「太难」会打断连续计数。水位也会自动回落：近 30 天连续 3 次「太难」且覆盖至少 2 篇不同文章，或连续 2 次「没读过」且近 14 天无「懂」，自动下降 1 级（降后 14 天冷静期；手动校准后 7 天内不自动降）。', style: TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.55)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('手动校准', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
                    const Spacer(),
                    IconButton.outlined(
                      onPressed: domain.waterLevel <= RuleConstants.minWaterLevel
                          ? null
                          : () async {
                              final ok = await ref.read(appServicesProvider).water.manualCalibrate(domainId, domain.waterLevel - 1);
                              if (ok && context.mounted) showAppSnack(context, '已手动校准为 Lv.${domain.waterLevel - 1}（已记入日志）');
                            },
                      icon: const Icon(Icons.remove_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('Lv.${domain.waterLevel}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    IconButton.outlined(
                      onPressed: domain.waterLevel >= RuleConstants.maxWaterLevel
                          ? null
                          : () async {
                              final ok = await ref.read(appServicesProvider).water.manualCalibrate(domainId, domain.waterLevel + 1);
                              if (ok && context.mounted) showAppSnack(context, '已手动校准为 Lv.${domain.waterLevel + 1}（已记入日志）');
                            },
                      icon: const Icon(Icons.add_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // 下一步建议读
          const SectionTitle('下一步建议读', subtitle: '同领域里、还在你够得着范围内的最多 3 篇'),
          const SizedBox(height: 10),
          suggestionsAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2.2))),
            error: (e, _) => Text('加载失败：$e', style: Theme.of(context).textTheme.bodySmall),
            data: (list) {
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Text('暂时没有合适的下一步文章。订阅更新后，这里会出现同领域、够得着的新文章。', style: TextStyle(fontSize: 13, color: AppColors.inkFaint, height: 1.6)),
                );
              }
              return Column(
                children: list.map((s) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SoftCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: s.article.id, waterMark: s.waterMark)));
                        ref.invalidate(domainSuggestionsProvider(domainId));
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              WaterMarkChip(s.waterMark),
                              const SizedBox(width: 6),
                              DepthPill(s.article.depthTag),
                              const Spacer(),
                              Text('需要 Lv.${s.requiredLevel} · 你 Lv.${s.currentLevel}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(s.article.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.45)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 20),
          SectionTitle('证据时间线', subtitle: '这个领域里的每一次阅读、高亮与水位变化（共 ${events.length} 条）'),
          const SizedBox(height: 10),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              child: Text('还没有记录。读一篇这个领域的文章，或标一条高亮试试。', style: TextStyle(fontSize: 13, color: AppColors.inkFaint)),
            )
          else
            for (final e in events) _TimelineTile(event: e),
        ],
      ),
    );
  }

  List<_TimelineEvent> _buildTimeline(WidgetRef ref, Domain domain, List<WaterLevelLog> logs) {
    final events = <_TimelineEvent>[];
    final domainIdLocal = domain.id;
    for (final l in logs) {
      final up = l.newLevel > l.oldLevel;
      final down = l.newLevel < l.oldLevel;
      final String title;
      IconData icon;
      Color color;
      if (l.triggerType == TriggerType.manual) {
        title = '手动校准：Lv.${l.oldLevel} → Lv.${l.newLevel}';
        icon = Icons.tune_rounded;
        color = AppColors.inkSoft;
      } else if (up) {
        title = '${TriggerType.label(l.triggerType)} · 水位升级 Lv.${l.oldLevel} → Lv.${l.newLevel}';
        icon = Icons.arrow_upward_rounded;
        color = AppColors.brand;
      } else if (down) {
        title = '${TriggerType.label(l.triggerType)} · 水位自动下降 Lv.${l.oldLevel} → Lv.${l.newLevel}';
        icon = Icons.arrow_downward_rounded;
        color = AppColors.danger;
      } else {
        title = TriggerType.label(l.triggerType);
        icon = _iconForTrigger(l.triggerType);
        color = TriggerType.strong.contains(l.triggerType) ? AppColors.brand : (l.triggerType == TriggerType.skipTooHard ? AppColors.danger : AppColors.reviewBlue);
      }
      events.add(_TimelineEvent(
        time: l.createdAt,
        icon: icon,
        color: color,
        title: title,
        subtitle: l.triggerType == TriggerType.manual
            ? '你手动调整了水位'
            : (up
                ? '连续「懂」类证据达到 ${RuleConstants.strongEvidenceNeeded} 条，按规则升级'
                : (down ? '连续负向证据达到阈值，按规则自动回退 1 级（14 天冷静期）' : '水位保持 Lv.${l.newLevel}')),
      ));
    }
    final notes = ref.watch(notesProvider).value ?? const <NoteView>[];
    for (final n in notes) {
      final a = n.article;
      if (a == null) continue;
      if (!decodeTopics(a.topics).containsKey(domainIdLocal)) continue;
      final quote = n.note.quoteText.replaceAll('\n', ' ').trim();
      final noteText = n.note.noteText.trim();
      String title;
      if (quote.isNotEmpty) {
        final clip = quote.length > 30 ? '${quote.substring(0, 30)}…' : quote;
        title = '高亮「$clip」';
      } else {
        title = '笔记「${noteText.length > 30 ? '${noteText.substring(0, 30)}…' : noteText}」';
      }
      events.add(_TimelineEvent(
        time: n.note.createdAt,
        icon: quote.isNotEmpty ? Icons.highlight_alt_rounded : Icons.edit_note_rounded,
        color: AppColors.amber,
        title: title,
        subtitle: '《${a.title.length > 22 ? '${a.title.substring(0, 22)}…' : a.title}》${n.note.selfRating == null ? '' : ' · 自评：${n.note.selfRating}'}',
      ));
    }
    final arts = ref.watch(articlesProvider).value ?? const <Article>[];
    for (final a in arts) {
      if (a.favoritedAt == null) continue;
      if (!decodeTopics(a.topics).containsKey(domainIdLocal)) continue;
      events.add(_TimelineEvent(
        time: a.favoritedAt!,
        icon: Icons.bookmark_rounded,
        color: AppColors.reviewBlue,
        title: '收藏《${a.title.length > 24 ? '${a.title.substring(0, 24)}…' : a.title}》',
        subtitle: '来自 ${a.status == ArticleStatus.read ? '已读文章' : '文章'}',
      ));
    }
    events.sort((x, y) => y.time.compareTo(x.time));
    return events.take(40).toList();
  }

  static IconData _iconForTrigger(String t) {
    switch (t) {
      case TriggerType.readSuccess:
        return Icons.menu_book_rounded;
      case TriggerType.highlightUnderstood:
        return Icons.check_circle_outline_rounded;
      case TriggerType.highlightBlurry:
        return Icons.help_outline_rounded;
      case TriggerType.highlightNotRead:
        return Icons.fiber_new_outlined;
      case TriggerType.skipTooHard:
        return Icons.terrain_rounded;
      default:
        return Icons.circle_outlined;
    }
  }
}

class _TimelineTile extends StatelessWidget {
  final _TimelineEvent event;
  const _TimelineTile({required this.event});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: event.color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(event.icon, size: 16, color: event.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.45)),
                const SizedBox(height: 2),
                Text('${fullTime(event.time)} · ${event.subtitle}', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}