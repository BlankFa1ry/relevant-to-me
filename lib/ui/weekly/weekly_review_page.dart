import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/weekly_service.dart';
import '../share/share_cards.dart';
import '../widgets/common.dart';

/// 11 每周回顾
class WeeklyReviewPage extends ConsumerStatefulWidget {
  final bool embedded;
  const WeeklyReviewPage({super.key, this.embedded = false});

  @override
  ConsumerState<WeeklyReviewPage> createState() => _WeeklyReviewPageState();
}

class _WeeklyReviewPageState extends ConsumerState<WeeklyReviewPage> {
  bool _generating = false;

  /// v0.7.2 N3：观点卡（脱敏底线：不含订阅源 / 笔记原文 / 文章 URL / 个人身份）
  Future<void> _openShareSheet(WeeklyReviewData data) async {
    final gallery = ref.read(appServicesProvider).gallery;
    final card = OpinionCardData.fromWeekly(data);
    await showShareCardPreview(
      context,
      title: '观点卡 · 每周回顾',
      subtitle: '只包含观点、领域水位与统计数字；不含订阅源、笔记原文、文章链接或任何个人身份信息。',
      fileNamePrefix: 'relevant-to-me-weekly-${data.weekKeyValue}',
      gallery: gallery,
      shareSubject: '与我有关 · 每周观点卡',
      shareText: '与我有关 · 每周观点卡（${data.rangeStart.month}月${data.rangeStart.day}日–${data.rangeEnd.month}月${data.rangeEnd.day}日）',
      cardBuilder: (ratio) => OpinionShareCard(data: card, ratio: ratio),
    );
  }

  Future<void> _generateGrowth() async {
    if (_generating) return;
    setState(() => _generating = true);
    final svc = ref.read(appServicesProvider);
    final text = await svc.weekly.generateGrowth();
    if (!mounted) return;
    setState(() => _generating = false);
    ref.invalidate(weeklyProvider);
    if (text == null) {
      ref.invalidate(aiStatusProvider);
      showAppSnack(context, 'AI 暂时不可用，继续使用本地统计版成长时刻', error: true);
    } else {
      showAppSnack(context, '本周成长时刻已更新');
    }
  }

  @override
  Widget build(BuildContext context) {
    final weeklyAsync = ref.watch(weeklyProvider);
    final aiActive = ref.watch(aiStatusProvider).value?.aiActive ?? false;

    final growthAction = TextButton.icon(
      onPressed: _generating ? null : _generateGrowth,
      icon: _generating
          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.auto_awesome, size: 16),
      label: Text(_generating ? '生成中' : 'AI 成长时刻'),
    );
    final body = weeklyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        error: (e, _) => Center(child: Text('加载失败：$e')),
        data: (data) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text('${_md(data.rangeStart)} – ${_md(data.rangeEnd)}', style: const TextStyle(fontSize: 13, color: AppColors.inkFaint, fontWeight: FontWeight.w600, letterSpacing: 0.4)),
                ),
                TextButton.icon(
                  onPressed: () => _openShareSheet(data),
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text('生成观点卡', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text('这一周，你的水位走到哪了', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 23)),
            const SizedBox(height: 14),
            _growthCard(data, aiActive),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.fact_check_outlined, size: 17, color: AppColors.brand),
                      const SizedBox(width: 6),
                      const Text('成长证据册 · 本周摘要', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      const Spacer(),
                      Text('${data.growthArtifactCount} 条', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  if (data.recentGrowthTitles.isEmpty)
                    const Text('本周还没有新增自检卡 / 输出卡 / 里程碑。完整时间轴在「成长证据册」页签。', style: TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.5))
                  else
                    for (final t in data.recentGrowthTitles.take(3))
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text('· $t', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.5)),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.78,
              children: [
                _MetricCard(
                  label: '今日精选 → 本周',
                  value: '${data.picksTotal}',
                  sub: '已读（点开即算）${data.picksRead} · 跳过 ${data.picksSkipped}',
                  icon: Icons.inbox_rounded,
                ),
                _MetricCard(
                  label: '相关理由命中率',
                  value: data.hitRate == null ? '—' : '${(data.hitRate! * 100).round()}%',
                  sub: '已读（点开也算）的精选 / 全部精选',
                  icon: Icons.track_changes_rounded,
                ),
                _MetricCard(
                  label: '留下的证据',
                  value: '${data.evidenceCount}',
                  sub: '读完 · 高亮 · 校准 次数（读完 = 滚到底或停留 45 秒以上且读到一半）',
                  icon: Icons.bolt_rounded,
                ),
                _MetricCard(
                  label: '读过文章',
                  value: '${data.readCount}',
                  sub: '笔记 ${data.noteCount} 条',
                  icon: Icons.menu_book_rounded,
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionTitle('各领域水位变化', subtitle: '近 7 天每天结束时的水位：柱子越高 = 这个领域会得越多'),
            const SizedBox(height: 8),
            // v0.5：用大白话解释「水位」「证据」和柱子怎么读
            SoftCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded, size: 16, color: AppColors.brand),
                      const SizedBox(width: 6),
                      const Text('这几个词是什么意思？', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _legendRow('水位', '每个领域从 Lv.0 到 Lv.5 共 6 档（0 没接触 → 5 很懂）。由你在该领域的真实行为一点点累加，也会因反复「太难 / 没读过」自动回落，不是系统打分。'),
                  _legendRow('证据', '你留下的每一次「算数」行为：真正读完（文章、路线文章与书架章节统一按滚到底 ≥97%，或有效停留 45 秒以上且读到一半）、路线自检答对 / 概念卡「我看懂了」（答错 / 还不懂记负向证据）、高亮并自评（懂/模糊/没读过）、跳过选「太难」、手动校准水位。仅仅点开详情、点开章节、点「阅读原文」都只算打开过，不算读完，也不产生读完证据。连续 3 条「懂」类证据且本周未升级 → 水位 +1；下降：近 30 天连续 3 次「太难」且至少 2 篇不同文章（或连续 2 次「没读过」且近 14 天无「懂」）→ 自动下降 1 级，降后 14 天冷静期，手动校准后 7 天内不再自动降。'),
                  _legendRow('柱子', '每根柱子代表当天结束时该领域停在 Lv.几。柱子降低 = 该领域按规则自动下降了（例如反复标「太难」）；例：连续几天都是 2，说明这一周你在这个领域一直是 Lv.2，没有升降；有的是 1、有的是 2、有的是 3，是因为不同领域起步不同（问卷选过「有基础」的从 2 起步；系统自动识别的按你的阶段与深度偏好从 Lv.1–3 起步）。'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (data.activeSeries.isEmpty)
              const SoftCard(
                child: Text(
                  '这一周还没有留下水位痕迹。去「今日」读一篇，或在文章里标一条高亮并自评——下一次回顾就能看到你的水位变化。',
                  style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.65),
                ),
              )
            else
              for (final s in data.activeSeries) ...[
                _SeriesCard(series: s, days: data.days),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 8),
            Center(
              child: Column(
                children: [
                  const Text('回顾只保存在本机；周末会提示你看一眼。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                  const SizedBox(height: 4),
                  Text(
                    '分享卡：观点卡 / 路线成果卡 / 洞察卡 · 本地离线生成 · 可保存到相册或分享 · 零遥测\n与我有关 V$kAppVersion · https://freeidea.cc · 虽不失本心',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.inkFaint, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
    if (widget.embedded) {
      return Column(
        children: [
          if (aiActive) Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(right: 8), child: growthAction)),
          Expanded(child: body),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('每周回顾'),
        actions: [
          if (aiActive) Padding(padding: const EdgeInsets.only(right: 8), child: growthAction),
        ],
      ),
      body: body,
    );
  }

  Widget _growthCard(WeeklyReviewData data, bool aiActive) {
    final isAi = data.growthText != null && data.growthText!.trim().isNotEmpty;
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
              const Icon(Icons.emoji_objects_outlined, size: 18, color: Colors.white),
              const SizedBox(width: 6),
              const Text('本周成长时刻', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
              const Spacer(),
              if (isAi)
                const Text('AI 生成，仅供参考', style: TextStyle(color: Colors.white60, fontSize: 11))
              else
                const Text('本地统计', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          Text(isAi ? data.growthText! : data.fallbackGrowthText, style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w600, height: 1.7)),
          if (isAi && data.fallbackGrowthText.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('本地统计：${data.fallbackGrowthText}', style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.5)),
          ],
          if (!isAi && aiActive) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _generating ? null : _generateGrowth,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.auto_awesome, size: 15),
              label: Text(_generating ? '正在回看这一周…' : '让 AI 写一句成长时刻'),
            ),
          ],
        ],
      ),
    );
  }

  static String _md(DateTime d) => '${d.month}月${d.day}日';

  Widget _legendRow(String term, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 1),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: AppColors.brandSoft, borderRadius: BorderRadius.circular(6)),
            child: Text(term, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.brand)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55))),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final IconData icon;
  const _MetricCard({required this.label, required this.value, required this.sub, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line, width: 0.8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.brand),
              const SizedBox(width: 5),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w600))),
            ],
          ),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.1)),
          const Spacer(),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.inkFaint)),
        ],
      ),
    );
  }
}

class _SeriesCard extends StatelessWidget {
  final WeeklyDomainSeries series;
  final List<DateTime> days;
  const _SeriesCard({required this.series, required this.days});

  @override
  Widget build(BuildContext context) {
    final d = series.domain;
    final levels = series.levels;
    final start = levels.isEmpty ? d.waterLevel : levels.first;
    final end = levels.isEmpty ? d.waterLevel : levels.last;
    const dayNames = ['一', '二', '三', '四', '五', '六', '日'];
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(d.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              if (series.leveledUp > 0) Pill(text: '本周升了 ${series.leveledUp} 级', fg: AppColors.amber, bg: AppColors.amberSoft, fontSize: 11),
              const SizedBox(width: 6),
              WaterDots(level: d.waterLevel, size: 9, spacing: 3.5),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '周初 Lv.$start → 周末 Lv.$end · 本周留下 ${series.weekLogs.length} 条证据${series.weekLogs.isEmpty ? '（这周没升降）' : ''}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 62,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < levels.length && i < 7; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${levels[i]}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: levels[i] > 0 ? AppColors.water(levels[i]) : AppColors.inkFaint)),
                        const SizedBox(height: 3),
                        Container(
                          width: 16,
                          height: 4 + levels[i] * 5.5,
                          decoration: BoxDecoration(
                            color: levels[i] > 0 ? AppColors.water(levels[i]) : AppColors.line,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          i < days.length ? dayNames[days[i].weekday - 1] : '·',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
                        ),
                      ],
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
