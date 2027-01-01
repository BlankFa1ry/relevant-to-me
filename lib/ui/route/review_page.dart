import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../widgets/common.dart';
import '../widgets/delight.dart';

/// v0.7.0 U5：轻量间隔重复复习页。
/// 3 天后回测；答错次日重现并写负向证据；连续答对 2 次才内化退出队列。
/// v0.8.0：本地维护队列状态，答题后不再重建 FutureBuilder 全屏转圈；
/// 答错的卡片留在「刚答错」区展示答案/解析与「加回路线」入口，直到用户处理。
class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  bool _busy = false;
  List<ReviewItem>? _items;
  String? _loadError;
  final Set<int> _wrongIds = {};
  final Set<int> _reenteredIds = {};
  final Map<int, String> _lastResult = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final all = await ref.read(appServicesProvider).reviews.allPending();
      if (!mounted) return;
      setState(() {
        _items = all;
        _loadError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = '$e');
    }
  }

  Future<void> _answer(ReviewItem item, {String? answer, String? feedback}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final svc = ref.read(appServicesProvider);
      final r = await svc.reviews.answer(item.id, answer: answer, feedback: feedback);
      if (!mounted) return;
      final msg = r.correct
          ? (r.item.mastered ? '连续答对 2 次，已内化并退出复习队列' : '答对了，连续 1 次；3 天后回测')
          : (item.kind == 'concept' ? '记下来了：还不懂。已写负向证据，明天再出现' : '答错了，已写负向证据；明天再出现，并给出解析');
      if (r.correct) {
        _wrongIds.remove(item.id);
      } else {
        _wrongIds.add(item.id);
      }
      _lastResult[item.id] = msg;
      ref.invalidate(appStateProvider);
      ref.invalidate(dueReviewsProvider);
      ref.invalidate(growthArtifactsProvider);
      ref.invalidate(waterLogsProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(pathProvider);
      final list = List<ReviewItem>.from(_items ?? const <ReviewItem>[]);
      final idx = list.indexWhere((e) => e.id == item.id);
      if (r.item.mastered) {
        if (idx >= 0) list.removeAt(idx);
      } else if (idx >= 0) {
        list[idx] = r.item;
      } else {
        list.add(r.item);
      }
      setState(() => _items = list);
      if (r.item.mastered) {
        await showCelebrationDialog(
          context,
          seal: '内化',
          title: '这张卡，变成你的了',
          message: '连续答对 2 次，它已经从复习队列毕业了。',
          accent: AppColors.brand,
        );
      } else {
        showAppSnack(context, msg);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, '记录失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reenter(ReviewItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final id = await ref.read(appServicesProvider).reviews.reenterPath(item.id);
      if (!mounted) return;
      if (id == null) {
        showAppSnack(context, '当前没有进行中的 7 天路线；建一条路线后可把这张卡加回去', error: true);
      } else {
        ref.invalidate(pathProvider);
        ref.invalidate(learningRefreshProvider);
        setState(() => _reenteredIds.add(item.id));
        showAppSnack(context, '已把这张卡加回当前路线，按真实作答完成它');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('今日复习')),
      body: _loadError != null
          ? Center(child: Text('复习队列加载失败：$_loadError'))
          : all == null
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
              : _body(all),
    );
  }

  Widget _body(List<ReviewItem> all) {
    final now = DateTime.now();
    final due = all.where((e) => !e.dueAt.isAfter(now)).toList();
    final wrongToday = all.where((e) => _wrongIds.contains(e.id) && e.dueAt.isAfter(now)).toList();
    final upcoming = all.where((e) => e.dueAt.isAfter(now) && !_wrongIds.contains(e.id)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('答对 3 天后回测，答错明天再来；连对 2 次就毕业。只复习你水位内的内容。', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
        ),
        const SizedBox(height: 2),
        SectionTitle('今日复习 ${due.length} 张', subtitle: upcoming.isEmpty ? '到期的卡片会出现在这里' : '另有 ${upcoming.length} 张将在之后到期'),
        const SizedBox(height: 8),
        if (due.isEmpty)
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.spa_outlined, color: AppColors.brand, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    wrongToday.isEmpty ? '今天没有到期复习卡。完成路线里的自检题 / 概念卡后，3 天后会回来找你。' : '今天的到期卡都答完了。下面先看看刚答错的题，明天再战。',
                    style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6),
                  ),
                ),
              ],
            ),
          )
        else
          for (final item in due) ...[_reviewCard(item), const SizedBox(height: 10)],
        if (wrongToday.isNotEmpty) ...[
          const SizedBox(height: 8),
          SectionTitle('刚答错 · 明天再练 ${wrongToday.length} 张', subtitle: '答案和解析就在下面，看懂了可以加回当前路线再练一次'),
          const SizedBox(height: 8),
          for (final item in wrongToday) ...[_wrongCard(item), const SizedBox(height: 10)],
        ],
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: 8),
          const SectionTitle('之后到期'),
          const SizedBox(height: 6),
          for (final item in upcoming.take(6))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(item.kind == 'concept' ? Icons.lightbulb_outline_rounded : Icons.checklist_rounded, size: 19, color: AppColors.inkFaint),
              title: Text(item.title, style: const TextStyle(fontSize: 13)),
              subtitle: Text('${item.dueAt.month}月${item.dueAt.day}日回测 · 已连续答对 ${item.streak} 次', style: const TextStyle(fontSize: 11.5)),
            ),
        ],
      ],
    );
  }

  List<String> _optionsOf(ReviewItem item) {
    if (item.kind == 'concept' || item.optionsJson == null) return const [];
    try {
      return (jsonDecode(item.optionsJson!) as List).map((e) => e.toString()).toList();
    } catch (_) {
      return const [];
    }
  }

  Widget _reviewCard(ReviewItem item) {
    final isConcept = item.kind == 'concept';
    final options = _optionsOf(item);
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill(text: isConcept ? '概念卡回测' : '自检题回测', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
              if (item.domainName.isNotEmpty) ...[const SizedBox(width: 6), Pill(text: item.domainName, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11)],
              const Spacer(),
              Text('连续答对 ${item.streak}/2', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.45)),
          const SizedBox(height: 6),
          Text(item.body, maxLines: isConcept ? 8 : 6, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6)),
          const SizedBox(height: 10),
          if (isConcept)
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _answer(item, feedback: '还不懂'), child: const Text('还不懂'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: _busy ? null : () => _answer(item, feedback: '我看懂了'), child: const Text('我看懂了'))),
              ],
            )
          else if (options.isNotEmpty)
            Column(
              children: [
                for (final o in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _answer(item, answer: o),
                        style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
                        child: Text(o, style: const TextStyle(fontSize: 13, height: 1.4)),
                      ),
                    ),
                  ),
              ],
            )
          else
            TextButton(onPressed: _busy ? null : () => _answer(item, answer: ''), child: const Text('这题没有选项，按已读内容自评')),
          if (_lastResult[item.id] != null) ...[
            const SizedBox(height: 6),
            Text(_lastResult[item.id]!, style: const TextStyle(fontSize: 12, color: AppColors.brand, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }

  /// v0.8.0：答错后的卡片单独留下，展示正确答案、解析与「加回当前路线」。
  Widget _wrongCard(ReviewItem item) {
    final explanation = (item.explanation ?? '').trim();
    final answer = (item.answer ?? '').trim();
    final isConcept = item.kind == 'concept';
    final reentered = _reenteredIds.contains(item.id);
    return SoftCard(
      key: ValueKey('review-wrong-card-${item.id}'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.close_rounded, size: 15, color: AppColors.danger),
              ),
              const SizedBox(width: 7),
              Expanded(child: Text(item.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.4))),
            ],
          ),
          if (!isConcept && answer.isNotEmpty) ...[
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(color: const Color(0xFFF3F7F1), borderRadius: BorderRadius.circular(10)),
              child: Text('正确答案：$answer', style: const TextStyle(fontSize: 12.8, color: AppColors.ink, height: 1.5, fontWeight: FontWeight.w600)),
            ),
          ],
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text('解析：$explanation', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.58)),
          ],
          const SizedBox(height: 8),
          Text(_lastResult[item.id] ?? '已经记下来了，明天会再出现。', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5)),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: reentered
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Text('已加回当前路线', style: TextStyle(fontSize: 12, color: AppColors.brand, fontWeight: FontWeight.w700)),
                  )
                : TextButton.icon(
                    key: ValueKey('review-reenter-${item.id}'),
                    onPressed: _busy ? null : () => _reenter(item),
                    icon: const Icon(Icons.add_road_rounded, size: 16),
                    label: const Text('加回当前路线再练一次'),
                  ),
          ),
        ],
      ),
    );
  }
}
