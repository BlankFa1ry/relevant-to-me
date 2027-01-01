import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../article/article_detail_page.dart';
import '../widgets/common.dart';

/// 06 沉淀（笔记 / 高亮 / 收藏；v0.7.1 M1 统一命名为「沉淀」）
class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  int _tab = 0;
  final PageController _pageCtrl = PageController();
  bool _animating = false;

  // v0.6.2 H1：改回 PageView + 严格单一状态源。
  // 点击胶囊只调用 animateToPage，绝不直接写 _tab；选中态与指示条只由 onPageChanged 驱动；
  // 动画期间防抖禁止重复点击，快速连点不会回跳；支持手指左右滑动切换。
  Future<void> _goTab(int i) async {
    if (_animating || !_pageCtrl.hasClients) return;
    if (i == _tab) return;
    _animating = true;
    try {
      await _pageCtrl.animateToPage(i, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
    } finally {
      _animating = false;
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(notesProvider);
    final articles = ref.watch(articlesProvider).value ?? const <Article>[];
    final domains = ref.watch(domainsProvider).value ?? const <Domain>[];
    final domainNames = {for (final d in domains) d.id: d.name};

    final allNotes = notesAsync.value ?? const <NoteView>[];
    final highlights = allNotes.where((n) => n.note.quoteText.trim().isNotEmpty).toList();
    final favorites = articles.where((a) => a.favoritedAt != null).toList()
      ..sort((a, b) => b.favoritedAt!.compareTo(a.favoritedAt!));

    final counts = [allNotes.length, highlights.length, favorites.length];

    return Scaffold(
      appBar: AppBar(
        title: const Text('沉淀'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFEDE8DB), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  _Seg(tabKey: 0, label: '笔记 ${counts[0]}', selected: _tab == 0, onTap: () => _goTab(0)),
                  _Seg(tabKey: 1, label: '高亮 ${counts[1]}', selected: _tab == 1, onTap: () => _goTab(1)),
                  _Seg(tabKey: 2, label: '收藏 ${counts[2]}', selected: _tab == 2, onTap: () => _goTab(2)),
                ],
              ),
            ),
          ),
          Expanded(
            child: notesAsync.isLoading && allNotes.isEmpty
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
                : PageView(
                    controller: _pageCtrl,
                    onPageChanged: (i) {
                      if (i != _tab && mounted) setState(() => _tab = i);
                    },
                    children: [
                      _buildNotes(allNotes, kind: 0),
                      _buildNotes(highlights, kind: 1),
                      _buildFavorites(favorites, domainNames),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotes(List<NoteView> list, {int kind = 0}) {
    if (list.isEmpty) {
      return EmptyState(
        icon: kind == 1 ? Icons.highlight_alt_rounded : Icons.edit_note_rounded,
        title: kind == 1 ? '还没有高亮' : '还没有笔记',
        message: '读文章时划选一段话点「高亮」，或点底部「笔记」写下你的想法。它们会出现在这里，也会影响之后的推荐理由。想存外面读到的好文章，请点首页右上角「存文章」。',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final n = list[index];
        final note = n.note;
        final quote = note.quoteText.trim();
        final text = note.noteText.trim();
        final rating = note.selfRating;
        final ratingColor = rating == SelfRating.understood
            ? AppColors.brand
            : (rating == SelfRating.blurry ? AppColors.reviewBlue : (rating == SelfRating.notRead ? AppColors.amber : AppColors.inkSoft));
        return SoftCard(
          padding: const EdgeInsets.fromLTRB(15, 13, 8, 13),
          onTap: n.article == null
              ? null
              : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: n.article!.id))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (quote.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 3,
                      height: 34,
                      margin: const EdgeInsets.only(top: 2, right: 8),
                      decoration: BoxDecoration(color: AppColors.amber, borderRadius: BorderRadius.circular(2)),
                    ),
                    Expanded(child: Text(quote, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.5, color: AppColors.ink))),
                    if (rating != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Pill(text: rating, fg: ratingColor, bg: ratingColor.withValues(alpha: 0.11), fontSize: 11),
                      ),
                    IconButton(
                      tooltip: '删除',
                      onPressed: () => _confirmDelete(n),
                      icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.inkFaint),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              if (text.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: quote.isNotEmpty ? 8 : 0, right: 8),
                  child: Text(text, style: const TextStyle(fontSize: 14, height: 1.65, color: AppColors.ink)),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.article_outlined, size: 14, color: AppColors.inkFaint),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      n.article?.title ?? '原文已删除',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w500),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(humanTime(note.createdAt), style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFavorites(List<Article> list, Map<int, String> domainNames) {
    if (list.isEmpty) {
      return const EmptyState(
        icon: Icons.bookmark_border_rounded,
        title: '还没有收藏',
        message: '在文章详情页底部点「收藏」，就会收在这里。收藏不影响水位，只方便你回头再看。',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final a = list[index];
        final topics = decodeTopics(a.topics).keys.toList();
        final dName = topics.map((id) => domainNames[id]).whereType<String>().firstOrNull;
        return SoftCard(
          padding: const EdgeInsets.fromLTRB(15, 13, 10, 12),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: a.id))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.45, color: AppColors.ink)),
              if (a.summary != null && a.summary!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(a.summary!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.55)),
              ],
              const SizedBox(height: 9),
              Row(
                children: [
                  DepthPill(a.depthTag),
                  if (dName != null) ...[
                    const SizedBox(width: 6),
                    Pill(text: dName, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
                  ],
                  const SizedBox(width: 6),
                  if (a.status == ArticleStatus.read) const Pill(text: '已读', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                  const Spacer(),
                  Text('收藏于 ${humanTime(a.favoritedAt!)}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
                  IconButton(
                    tooltip: '取消收藏',
                    onPressed: () async {
                      await ref.read(appServicesProvider).articles.toggleFavorite(a.id);
                      if (context.mounted) showAppSnack(context, '已取消收藏');
                    },
                    icon: const Icon(Icons.bookmark_rounded, size: 20, color: AppColors.brand),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(NoteView n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这条记录？'),
        content: const Text('删除后无法恢复；如果它曾是高亮证据，已产生的阅读记录与水位不会回退。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(appServicesProvider).articles.deleteNote(n.note.id);
    ref.invalidate(weeklyProvider);
    ref.invalidate(domainSuggestionsProvider);
    if (mounted) showAppSnack(context, '已删除');
  }
}

class _Seg extends StatelessWidget {
  final int tabKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Seg({required this.tabKey, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          key: ValueKey(selected ? 'notes-seg-selected-$tabKey' : 'notes-seg-idle-$tabKey'),
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected ? [const BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))] : null,
          ),
          child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.ink : AppColors.inkSoft)),
        ),
      ),
    );
  }
}