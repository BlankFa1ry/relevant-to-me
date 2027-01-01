import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../services/analytics_service.dart';
import '../widgets/common.dart';

final localAnalyticsProvider = FutureProvider.autoDispose<AnalyticsSummary>((ref) async {
  ref.watch(appStateProvider);
  return ref.read(appServicesProvider).analytics.summary(now: DateTime.now(), recentLimit: 60);
});

/// 本地统计（v0.5.1）：展示本机 analytics_local 埋点汇总；全部在本机计算，不上传。
class AnalyticsPage extends ConsumerWidget {
  final bool embedded;
  const AnalyticsPage({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(localAnalyticsProvider);
    final body = async.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: '统计加载失败',
          message: '$e',
          actionLabel: '重试',
          onAction: () => ref.invalidate(localAnalyticsProvider),
        ),
        data: (s) {
          final sortedEvents = s.byEvent.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () async => ref.invalidate(localAnalyticsProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
              children: [
                NoticeBar.brand(
                  '这些统计只记录在这台手机的本地数据库里，不联网、不上传；清空数据时会一并删除。',
                  icon: Icons.lock_outline_rounded,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _StatCard(label: '累计事件', value: '${s.total}', unit: '次')),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard(label: '今天', value: '${s.today}', unit: '次')),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard(label: '本周（周一起）', value: '${s.week}', unit: '次')),
                  ],
                ),
                const SizedBox(height: 18),
                const SectionTitle('事件分布', subtitle: '按次数从多到少'),
                const SizedBox(height: 8),
                if (sortedEvents.isEmpty)
                  const SoftCard(
                    child: Text('还没有事件记录。进入今日流、点开文章、高亮或收藏后，这里会出现统计。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6)),
                  )
                else
                  SoftCard(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Column(
                      children: [
                        for (final e in sortedEvents)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(AnalyticsSummary.labelOf(e.key), style: const TextStyle(fontSize: 13.5, color: AppColors.ink, fontWeight: FontWeight.w600)),
                                ),
                                Text('${e.value} 次', style: const TextStyle(fontSize: 13, color: AppColors.brand, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                SectionTitle('最近事件', subtitle: s.recent.isEmpty ? '暂无' : '最近 ${s.recent.length} 条（最多显示 60 条）'),
                const SizedBox(height: 8),
                if (s.recent.isEmpty)
                  const SizedBox.shrink()
                else
                  SoftCard(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    child: Column(
                      children: [
                        for (final r in s.recent)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(padding: const EdgeInsets.only(top: 5, right: 8), child: Icon(Icons.circle, size: 5, color: AppColors.brand.withValues(alpha: 0.7))),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(AnalyticsSummary.labelOf(r.event), style: const TextStyle(fontSize: 13, color: AppColors.ink, fontWeight: FontWeight.w600)),
                                      if (r.payload != null && r.payload!.trim().isNotEmpty && r.payload != '{}')
                                        Text(r.payload!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.inkFaint, height: 1.4)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(humanTime(r.createdAt.toLocal()), style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
    );
    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('本地统计')),
      body: body,
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  const _StatCard({required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.brand, height: 1.15)),
          const SizedBox(height: 2),
          Text(unit, style: const TextStyle(fontSize: 11, color: AppColors.inkFaint)),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w600, height: 1.3)),
        ],
      ),
    );
  }
}