import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../article/article_detail_page.dart';
import '../widgets/common.dart';

/// 搜索与筛选（v0.3）：标题 + 正文全文搜索，可按领域、来源筛选；结果可直接点进详情。
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

/// 命中高亮：把 [text] 中所有匹配 [q]（忽略大小写）的片段加浅黄底色。
/// 供列表标题、摘要与正文片段复用。
List<TextSpan> highlightSpans(String text, String q, {Color color = const Color(0xFFFFF0B3)}) {
  final needle = q.trim();
  if (needle.isEmpty) return [TextSpan(text: text)];
  final lower = text.toLowerCase();
  final target = needle.toLowerCase();
  final out = <TextSpan>[];
  var start = 0;
  while (true) {
    final i = lower.indexOf(target, start);
    if (i < 0) {
      if (start < text.length) out.add(TextSpan(text: text.substring(start)));
      break;
    }
    if (i > start) out.add(TextSpan(text: text.substring(start, i)));
    out.add(TextSpan(text: text.substring(i, i + needle.length), style: TextStyle(backgroundColor: color, fontWeight: FontWeight.w700)));
    start = i + needle.length;
    if (target.isEmpty) break;
  }
  return out.isEmpty ? [TextSpan(text: text)] : out;
}

/// 从正文里截取命中关键词附近的一小段（前后各约 28 字），返回带「…」的片段；没命中返回 null。
String? _snippet(Article a, String q) {
  final body = (a.plainTextCache ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (body.isEmpty) return null;
  final i = body.toLowerCase().indexOf(q);
  if (i < 0) return null;
  final start = (i - 28).clamp(0, body.length);
  final end = (i + q.length + 42).clamp(0, body.length);
  return '${start > 0 ? '…' : ''}${body.substring(start, end)}${end < body.length ? '…' : ''}';
}

/// v0.6.0 F8：搜索结果顶部固定说明（搜索范围是全库，不受今日流筛选 / 水位限制）。
const String searchScopeHint = '搜索范围为全部已抓取文章，不受今日流筛选与水位限制';

/// v0.6.0 F8：结果计数与截断说明（纯函数，便于单测）。
String searchResultLabel({
  required int total,
  required int shown,
  required bool hasFilter,
  int maxResults = 100,
}) {
  if (hasFilter) {
    if (total > maxResults) return '找到 $total 篇 · 仅显示前 $maxResults 条（可加领域 / 来源筛选缩小范围）';
    return '找到 $total 篇';
  }
  if (total > shown) return '共 $total 篇 · 显示最近收录的 $shown 篇 · 输入关键词可搜标题、正文、摘要';
  return '最近收录的 $shown 篇 · 输入关键词可搜标题、正文、摘要';
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _ctrl = TextEditingController();
  String _query = '';
  int? _domainId;
  int? _sourceId;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final articles = ref.watch(articlesProvider).value ?? const <Article>[];
    final subs = ref.watch(subscriptionsProvider).value ?? const <Subscription>[];
    final domains = ref.watch(domainsProvider).value ?? const <Domain>[];
    final subById = {for (final s in subs) s.id: s};
    final domainById = {for (final d in domains) d.id: d};

    final q = _query.trim().toLowerCase();
    final hasFilter = q.isNotEmpty || _domainId != null || _sourceId != null;

    final results = <Article>[];
    for (final a in articles) {
      if (_domainId != null && !decodeTopics(a.topics).containsKey(_domainId)) continue;
      if (_sourceId != null && a.subscriptionId != _sourceId) continue;
      if (q.isNotEmpty) {
        final hitTitle = a.title.toLowerCase().contains(q);
        final hitBody = (a.plainTextCache ?? '').toLowerCase().contains(q);
        final hitSummary = (a.summary ?? '').toLowerCase().contains(q);
        if (!hitTitle && !hitBody && !hitSummary) continue;
      }
      results.add(a);
    }
    results.sort((x, y) => (y.publishedAt ?? y.fetchedAt).compareTo(x.publishedAt ?? x.fetchedAt));
    // v0.5.1：上限从 80 提到 100，并在结果区标出是否截断；有筛选时按最新排序取前 100
    const maxResults = 100;
    final limited = hasFilter ? results.take(maxResults).toList() : results.take(20).toList();

    // 只展示文章里实际出现过的领域（避免一大堆空筛选项）
    final usedDomainIds = <int>{};
    for (final a in articles) {
      usedDomainIds.addAll(decodeTopics(a.topics).keys);
    }
    final domainOptions = domains.where((d) => usedDomainIds.contains(d.id)).toList();
    final usedSourceIds = articles.map((a) => a.subscriptionId).toSet();
    final sourceOptions = subs.where((s) => usedSourceIds.contains(s.id)).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: '搜索标题、正文、摘要…',
            border: InputBorder.none,
            isDense: true,
            prefixIcon: const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.search_rounded, size: 20, color: AppColors.inkFaint)),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _ctrl.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
          style: const TextStyle(fontSize: 16),
        ),
      ),
      body: Column(
        children: [
          // v0.6.0 F8：搜索范围说明常显
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 2),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 13, color: AppColors.inkFaint),
                SizedBox(width: 5),
                Expanded(child: Text(searchScopeHint, style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.4))),
              ],
            ),
          ),
          // 筛选条
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                _chip('全部领域', _domainId == null, () => setState(() => _domainId = null)),
                for (final d in domainOptions) ...[
                  const SizedBox(width: 8),
                  _chip(d.name, _domainId == d.id, () => setState(() => _domainId = _domainId == d.id ? null : d.id)),
                ],
                const SizedBox(width: 14),
                Container(width: 1, color: AppColors.line),
                const SizedBox(width: 14),
                _chip('全部来源', _sourceId == null, () => setState(() => _sourceId = null)),
                for (final s in sourceOptions) ...[
                  const SizedBox(width: 8),
                  _chip(s.title, _sourceId == s.id, () => setState(() => _sourceId = _sourceId == s.id ? null : s.id)),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: limited.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_rounded,
                    title: hasFilter ? '没有找到匹配的文章' : '还没有可搜索的文章',
                    message: hasFilter ? '换一个关键词，或清掉领域 / 来源筛选再试试。' : '先去刷新订阅，抓到文章后就能在这里搜索标题和正文。',
                    actionLabel: hasFilter
                        ? '清空筛选'
                        : null,
                    onAction: hasFilter
                        ? () {
                            _ctrl.clear();
                            setState(() {
                              _query = '';
                              _domainId = null;
                              _sourceId = null;
                            });
                          }
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    itemCount: limited.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
                          child: Text(
                            searchResultLabel(total: results.length, shown: limited.length, hasFilter: hasFilter, maxResults: maxResults),
                            style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint),
                          ),
                        );
                      }
                      final a = limited[i - 1];
                      final topics = decodeTopics(a.topics);
                      String? dName;
                      var best = 0.0;
                      topics.forEach((id, rel) {
                        if (rel > best && domainById.containsKey(id)) {
                          best = rel;
                          dName = domainById[id]?.name;
                        }
                      });
                      final isDeferred = a.status == ArticleStatus.deferred;
                      final isRead = a.readAt != null || a.status == ArticleStatus.read;
                      final snippet = q.isEmpty ? null : _snippet(a, q);
                      return SoftCard(
                        padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
                        onTap: () async {
                          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: a.id)));
                          if (mounted) setState(() {});
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            q.isEmpty
                                ? Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.45, color: AppColors.ink))
                                : Text.rich(
                                    TextSpan(style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.45, color: AppColors.ink), children: highlightSpans(a.title, q)),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            if (a.summary != null && a.summary!.trim().isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text.rich(
                                TextSpan(style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.55), children: highlightSpans(a.summary!, q)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (snippet != null) ...[
                              const SizedBox(height: 5),
                              Text.rich(
                                TextSpan(style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.55), children: highlightSpans(snippet, q)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (dName != null) ...[
                                  Pill(text: dName!, fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                                  const SizedBox(width: 6),
                                ],
                                if (isRead) ...[
                                  const Pill(text: '已读', fg: AppColors.inkSoft, bg: Color(0xFFEFEBE1), fontSize: 11),
                                  const SizedBox(width: 6),
                                ],
                                if (isDeferred) ...[
                                  const Pill(text: '稍后读', fg: AppColors.amber, bg: AppColors.amberSoft, fontSize: 11),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    '${subById[a.subscriptionId]?.title ?? displaySourceTitle(a.subscriptionId, const {})} · ${humanTime(a.publishedAt ?? a.fetchedAt)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
                                  ),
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
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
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
}