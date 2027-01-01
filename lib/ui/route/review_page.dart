import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../widgets/common.dart';

/// v0.7.0 U5：轻量间隔重复复习页。
/// 3 天后回测；答错次日重现并写负向证据；连续答对 2 次才内化退出队列。
class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  bool _busy = false;
  int _tick = 0;
  final Map<int, String> _selected = {};
  final Map<int, String> _lastResult = {};
  final Set<int> _wrongIds = {};

  Future<void> _answer(ReviewItem item, {String? answer, String? feedback}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final svc = ref.read(appServicesProvider);
      final r = await svc.reviews.answer(item.id, answer: answer, feedback: feedback);
      if (!mounted) return;
      if (!r.correct) _wrongIds.add(item.id);
      _lastResult[item.id] = r.correct
          ? (r.item.mastered ? '连续答对 2 次，已内化并退出复习队列' : '答对了，连续 1 次；3 天后回测')
          : (item.kind == 'concept' ? '记下来了：还不懂。已写负向证据，明天再出现' : '答错了，已写负向证据；明天再出现，并给出解析');
      ref.invalidate(appStateProvider);
      ref.invalidate(dueReviewsProvider);
      ref.invalidate(growthArtifactsProvider);
      ref.invalidate(waterLogsProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(pathProvider);
      setState(() => _tick++);
      showAppSnack(context, _lastResult[item.id]!);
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
        showAppSnack(context, '已把这张卡加回当前路线，按真实作答完成它');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appStateProvider);
    final svc = ref.watch(appServicesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('今日复习')),
      body: FutureBuilder<List<ReviewItem>>(
        future: svc.reviews.allPending(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2.4));
          }
          if (snap.hasError) return Center(child: Text('复习队列加载失败：${snap.error}'));
          final all = snap.data ?? const <ReviewItem>[];
          final now = DateTime.now();
          final due = all.where((e) => !e.dueAt.isAfter(now)).toList();
          final upcoming = all.where((e) => e.dueAt.isAfter(now)).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
            children: [
              NoticeBar.brand(
                '复习只涉及你曾经答对 / 读过的水位内内容：答对后 3 天回测，答错次日重现；连续答对 2 次才算内化退出。全部本机记录。',
                icon: Icons.replay_rounded,
              ),
              const SizedBox(height: 12),
              SectionTitle('今日复习 ${due.length} 张', subtitle: upcoming.isEmpty ? '到期的卡片会出现在这里' : '另有 ${upcoming.length} 张将在之后到期'),
              const SizedBox(height: 8),
              if (due.isEmpty)
                const SoftCard(
                  padding: EdgeInsets.all(16),
                  child: Text('今天没有到期复习卡。完成路线里的自检题 / 概念卡后，3 天后会回来找你。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6)),
                )
              else
                for (final item in due) ...[_reviewCard(item), const SizedBox(height: 10)],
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
        },
      ),
    );
  }

  Widget _reviewCard(ReviewItem item) {
    final isConcept = item.kind == 'concept';
    List<String> options = const [];
    if (!isConcept && item.optionsJson != null) {
      try {
        options = (jsonDecode(item.optionsJson!) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }
    final answeredWrong = _wrongIds.contains(item.id);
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
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          foregroundColor: _selected[item.id] == o ? AppColors.brand : AppColors.ink,
                          side: BorderSide(color: _selected[item.id] == o ? AppColors.brand : AppColors.line),
                        ),
                        child: Text(o, style: const TextStyle(fontSize: 13, height: 1.4)),
                      ),
                    ),
                  ),
              ],
            )
          else
            TextButton(onPressed: _busy ? null : () => _answer(item, answer: ''), child: const Text('这题没有选项，按已读内容自评')),
          if (answeredWrong && item.explanation != null && item.explanation!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('解析：${item.explanation}', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55)),
          ],
          if (_lastResult[item.id] != null) ...[
            const SizedBox(height: 6),
            Text(_lastResult[item.id]!, style: const TextStyle(fontSize: 12, color: AppColors.brand, fontWeight: FontWeight.w600)),
          ],
          if (answeredWrong)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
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