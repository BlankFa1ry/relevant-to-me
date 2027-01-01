import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../services/article_service.dart';
import '../article/article_detail_page.dart';
import '../widgets/common.dart';

/// 稍后再读（v0.3）：今日流里点「稍后」的文章都收在这里，按加入时间倒序，带阅读进度。
class LaterPage extends ConsumerWidget {
  const LaterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(deferredProvider);
    final items = async.value ?? const <DeferredArticle>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('稍后再读'),
        actions: [
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: Text('${items.length} 篇', style: const TextStyle(fontSize: 13, color: AppColors.inkFaint))),
            ),
        ],
      ),
      body: async.isLoading && items.isEmpty
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
          : items.isEmpty
              ? const EmptyState(
                  icon: Icons.schedule_rounded,
                  title: '「稍后再读」是空的',
                  message: '在今日流里点某篇文章的「稍后」，它就会收在这里，不再占今天的 10 条；有空时再回来慢慢读。',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  itemCount: items.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return const Padding(
                        padding: EdgeInsets.fromLTRB(4, 2, 4, 4),
                        child: Text('点「移回」后，它会重新参与之后的今日精选挑选。', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint)),
                      );
                    }
                    final d = items[i - 1];
                    final a = d.article;
                    final pct = (d.progress * 100).round();
                    return SoftCard(
                      padding: const EdgeInsets.fromLTRB(15, 13, 12, 10),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: a.id)));
                        ref.invalidate(deferredProvider);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              DepthPill(a.depthTag),
                              if (pct > 2) ...[
                                const SizedBox(width: 6),
                                Pill(text: '已读 $pct%', fg: AppColors.reviewBlue, bg: AppColors.reviewSoft, fontSize: 11),
                              ],
                              const Spacer(),
                              Text('加入于 ${humanTime(d.deferredAt)}', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.45, color: AppColors.ink)),
                          if (pct > 2) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(value: d.progress, minHeight: 4, backgroundColor: AppColors.line, color: AppColors.brand),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${d.sourceTitle} · ${humanTime(a.publishedAt ?? a.fetchedAt)} · 约 ${readingMinutes(a.plainTextCache)} 分钟',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 34), tapTargetSize: MaterialTapTargetSize.shrinkWrap, foregroundColor: AppColors.inkSoft),
                                onPressed: () async {
                                  final svc = ref.read(appServicesProvider);
                                  await svc.articles.cancelDefer(a.id);
                                  ref.invalidate(deferredProvider);
                                  if (context.mounted) showAppSnack(context, '已移回，之后会重新参与挑选');
                                },
                                child: const Text('移回', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 34), tapTargetSize: MaterialTapTargetSize.shrinkWrap, foregroundColor: AppColors.brand),
                                onPressed: () async {
                                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: a.id)));
                                  ref.invalidate(deferredProvider);
                                },
                                child: const Text('继续读', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}