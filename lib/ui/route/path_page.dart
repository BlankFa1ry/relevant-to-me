import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/reading_evidence.dart';
import '../../providers.dart';
import '../../services/ai_task_service.dart';
import '../../services/path_service.dart';
import '../article/article_detail_page.dart';
import '../share/share_cards.dart';
import '../widgets/common.dart';
import '../widgets/delight.dart';
import 'book_reader_page.dart';
import 'growth_page.dart';
import 'review_page.dart';

/// v0.7.0 U1/U4/U5/U6/U7：7 天主题路线真完成闭环 + 陪读 + 复习入口 + 路线自由度。
class PathPage extends ConsumerStatefulWidget {
  const PathPage({super.key});

  @override
  ConsumerState<PathPage> createState() => _PathPageState();
}

class _PathPageState extends ConsumerState<PathPage> {
  bool _busy = false;
  bool _generating = false;
  final Set<int> _expandedConcepts = {};
  final Set<int> _conceptReady = {};
  final Set<int> _wrongSteps = {};
  final Map<int, DateTime> _conceptOpenedAt = {};
  final Map<int, String> _selectedOptions = {};
  final Map<int, TextEditingController> _outputControllers = {};
  final Map<int, TextEditingController> _freeAnswerControllers = {};
  final Map<int, Timer> _conceptTimers = {};
  final Map<int, Future<({Book? book, BookChapter? chapter})>> _chapterInfo = {};
  final Map<int, GlobalKey> _dayKeys = {};

  @override
  void dispose() {
    for (final t in _conceptTimers.values) {
      t.cancel();
    }
    for (final c in _outputControllers.values) {
      c.dispose();
    }
    for (final c in _freeAnswerControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _outputCtrl(int id) => _outputControllers.putIfAbsent(id, () => TextEditingController());
  TextEditingController _freeCtrl(int id) => _freeAnswerControllers.putIfAbsent(id, () => TextEditingController());

  void _invalidateAll() {
    ref.invalidate(pathProvider);
    ref.invalidate(waterLogsProvider);
    ref.invalidate(domainsProvider);
    ref.invalidate(weeklyProvider);
    ref.invalidate(growthArtifactsProvider);
    ref.invalidate(dueReviewsProvider);
    ref.invalidate(learningRefreshProvider);
  }

  Future<void> _generate({String? focusDomain}) async {
    if (_generating) return;
    setState(() => _generating = true);
    try {
      await ref.read(appServicesProvider).paths.generatePath(focusDomain: focusDomain);
      _invalidateAll();
      if (mounted) showAppSnack(context, focusDomain == null ? '已按你的目标与当前水位生成 7 天路线（只选够得着与复习内容）' : '已换成「$focusDomain」目标路线（仍严格守水位门槛）');
    } catch (e) {
      if (mounted) showAppSnack(context, '生成路线失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _pickNewGoal() async {
    final domains = await ref.read(appServicesProvider).water.listDomains();
    if (!mounted) return;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('换一条目标路线'),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, ''), child: const Text('按我的画像目标重新生成')),
          for (final d in domains.take(8))
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, d.name), child: Text('以「${d.name}」为重点（当前 Lv.${d.waterLevel}）')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    await _generate(focusDomain: picked.isEmpty ? null : picked);
  }

  Future<void> _skipToday() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(appServicesProvider).paths.skipToday();
      _invalidateAll();
      if (mounted) showAppSnack(context, '今天先跳过：不扣分、不写证据、不改水位和冷却池；想回来时从今天重新开始');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _afterCompleted(PathStep step, PathCompletion? r) async {
    if (r == null) return;
    final svc = ref.read(appServicesProvider);
    // v0.8.0：按 pathId 读取（此时最后一步可能已把路线标为 completed，activePathView 会返回 null）
    final view = await svc.paths.pathViewById(step.pathId);
    _invalidateAll();
    if (!mounted) return;
    final pathDone = view?.completed ?? false;
    final daySteps = view?.steps.where((s) => s.dayIndex == step.dayIndex).toList() ?? const <PathStep>[];
    final dayDone = daySteps.isNotEmpty && daySteps.every((s) => s.done);
    final leveled = r.waterChange?.leveledUp == true;
    String seal;
    String title;
    String message;
    Color accent;
    String? secondary;
    if (pathDone) {
      seal = '通关';
      title = '这条 7 天路线，走完了';
      accent = AppColors.accent;
      message = '${view!.doneCount} / ${view.totalCount} 步全部完成。路线成果卡已经放进成长证据册，随时可以回来看看这 7 天留下的东西。';
      secondary = '去看成果卡';
    } else if (leveled) {
      seal = 'Lv.${r.waterChange!.newLevel}';
      title = '水位涨了一格';
      accent = AppColors.accent;
      message = '${r.waterChange!.domainName} 升到了 Lv.${r.waterChange!.newLevel}。这是你一篇一篇读出来的。';
      secondary = null;
    } else if (r.progress.answerCorrect == false) {
      seal = '再练';
      title = '没关系，明天再见';
      accent = AppColors.reviewBlue;
      message = '已经记下「还不懂」，并放进明天的复习队列。不懂不是失败，是下一步的入口。';
      secondary = null;
    } else if (r.progress.answerCorrect == true) {
      seal = '懂 +1';
      title = '答对了，漂亮';
      accent = AppColors.brand;
      message = '这一步完成，真实「懂」证据已记下。';
      secondary = null;
    } else {
      seal = '+1 步';
      title = '这一步，点亮了';
      accent = AppColors.brand;
      message = '第 ${step.dayIndex} 天 · 已完成 ${view?.doneCount ?? '?'} / ${view?.totalCount ?? '?'} 步';
      secondary = null;
    }
    if (!pathDone && view != null) {
      if (dayDone) {
        message = '$message\n今天的任务清空了。${svc.paths.nextDayPreview(view)}';
      } else {
        message = '$message\n按自己的节奏来，今天走一格就很好。';
      }
    }
    final goGrowth = await showCelebrationDialog(
      context,
      seal: seal,
      title: title,
      message: message,
      accent: accent,
      secondaryLabel: secondary,
    );
    if (goGrowth && mounted) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GrowthPage()));
    }
  }

  Future<void> _openArticle(PathStep step) async {
    if (_busy || step.articleId == null) return;
    final svc = ref.read(appServicesProvider);
    if (await svc.articles.hasFinishedReading(step.articleId!)) {
      await _syncArticle(step);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ArticleDetailPage(articleId: step.articleId!, waterMark: step.waterZone),
    ));
    if (!mounted) return;
    final done = await svc.articles.hasFinishedReading(step.articleId!);
    if (done) {
      await _syncArticle(step);
    } else {
      showAppSnack(context, '读完这篇才算完成：请滑到底（≥97%）或有效停留 45 秒且读到一半', error: true);
      _invalidateAll();
    }
  }

  Future<void> _syncArticle(PathStep step) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final svc = ref.read(appServicesProvider);
      var r = await svc.paths.syncArticleCompletion(step.articleId!);
      // v0.8.0：详情页里已经自动同步过时，sync 返回 null；再查一次步骤状态，若已完成则当作幂等成功，不再误报「没读完」。
      r ??= await svc.paths.isStepDone(step.id) ? await svc.paths.completionOfStep(step.id) : null;
      if (r == null) {
        if (mounted) showAppSnack(context, '读完这篇才算完成（滚到底或有效停留 45 秒）', error: true);
        _invalidateAll();
      } else {
        await _saveOutputSilently(step);
        await _afterCompleted(step, r);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openChapter(PathStep step) async {
    if (_busy || step.chapterRef == null) return;
    final svc = ref.read(appServicesProvider);
    final chapter = await svc.books.chapterById(step.chapterRef!);
    if (!mounted) return;
    if (chapter == null || chapter.body.trim().isEmpty) {
      showAppSnack(context, '章节正文不在本机备份里，请先到「书架」重新选择本地文件补回正文', error: true);
      return;
    }
    if (await svc.books.hasFinishedChapter(chapter.id)) {
      await _syncChapter(step);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => BookReaderPage(bookId: chapter.bookId, initialChapterId: chapter.id),
    ));
    if (!mounted) return;
    if (await svc.books.hasFinishedChapter(chapter.id)) {
      await _syncChapter(step);
    } else {
      showAppSnack(context, '读完这一章才算完成：与文章一样，滑到底 ≥97% 或有效停留 45 秒且读到一半', error: true);
      _invalidateAll();
    }
  }

  Future<void> _syncChapter(PathStep step) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final svc = ref.read(appServicesProvider);
      var r = await svc.paths.syncChapterCompletion(step.chapterRef!);
      r ??= await svc.paths.isStepDone(step.id) ? await svc.paths.completionOfStep(step.id) : null;
      if (r == null) {
        if (mounted) showAppSnack(context, '读完这一章才算完成', error: true);
        _invalidateAll();
      } else {
        await _saveOutputSilently(step);
        await _afterCompleted(step, r);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveOutputSilently(PathStep step) async {
    final text = _outputCtrl(step.id).text.trim();
    if (text.isEmpty) return;
    try {
      await ref.read(appServicesProvider).paths.saveOneLineOutput(step.id, text);
    } catch (_) {}
  }

  Future<void> _submitCheck(PathStep step, String answer) async {
    if (_busy) return;
    if (answer.trim().isEmpty) {
      showAppSnack(context, '先选一个答案或写一句自己的回答', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final svc = ref.read(appServicesProvider);
      final r = await svc.paths.completeStep(
        step.id,
        answer: answer,
        oneLineOutput: _outputCtrl(step.id).text,
      );
      if (r != null) {
        _wrongSteps.remove(step.id);
        await _afterCompleted(step, r);
      } else {
        final prog = await svc.paths.progressOfStep(step.id);
        if (!mounted) return;
        if (prog?.answerCorrect == false) {
          _wrongSteps.add(step.id);
          _invalidateAll();
          setState(() {});
          showAppSnack(
            context,
            '答错了；正确答案：${step.answer ?? '见解析'}\n解析：${step.explanation ?? '这道题会进入明天的复习队列，并已写一条负向证据'}',
            error: true,
          );
        } else {
          showAppSnack(context, '这一步已经完成，或答案没有记录成功', error: true);
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeConcept(PathStep step, {String? feedback}) async {
    if (_busy) return;
    final svc = ref.read(appServicesProvider);
    final opened = _conceptOpenedAt[step.id];
    final dwell = opened == null ? Duration.zero : DateTime.now().difference(opened);
    if (feedback == null && !ReadingEvidenceRule.conceptReadEnough(dwell: dwell, feedback: null)) {
      showAppSnack(context, '先展开阅读满 15 秒，或点「我看懂了 / 还不懂」按真实感觉选', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await svc.paths.completeStep(
        step.id,
        conceptFeedback: feedback,
        dwell: dwell,
        oneLineOutput: _outputCtrl(step.id).text,
      );
      if (r == null) {
        if (mounted) showAppSnack(context, '这一步已经完成，或阅读停留还没达标', error: true);
        return;
      }
      await _afterCompleted(step, r);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveOutput(PathStep step) async {
    final text = _outputCtrl(step.id).text.trim();
    if (text.isEmpty) {
      showAppSnack(context, '先写一句自己的输出，再保存', error: true);
      return;
    }
    final ok = await ref.read(appServicesProvider).paths.saveOneLineOutput(step.id, text);
    if (!mounted) return;
    if (ok) {
      ref.invalidate(growthArtifactsProvider);
      showAppSnack(context, '已保存到成长证据册（一句话输出）');
    }
  }

  /// v0.7.2 N3：路线里的一句话输出生成洞察卡（摘句 + 回答摘要 + 标题；不含 URL / 订阅源 / 全文）。
  Future<void> _openOutputInsight(PathStep step) async {
    final text = _outputCtrl(step.id).text.trim();
    if (text.isEmpty) {
      showAppSnack(context, '先写一句自己的输出，再生成洞察卡', error: true);
      return;
    }
    final svc = ref.read(appServicesProvider);
    var title = step.title;
    String note = '';
    if (step.articleId != null) {
      final a = await svc.articles.getArticle(step.articleId!);
      if (a != null) title = a.title;
    }
    final prog = await svc.paths.progressOfStep(step.id);
    if (prog?.feedback != null && prog!.feedback!.trim().isNotEmpty) note = prog.feedback!;
    if (!mounted) return;
    final data = InsightCardData(quote: text, note: note, articleTitle: title, label: '路线一句话输出');
    await showShareCardPreview(
      context,
      title: '洞察卡',
      subtitle: '只包含你的一句话输出、本题反馈与标题；不含正文全文、文章链接、订阅源或任何个人身份信息。',
      fileNamePrefix: 'relevant-to-me-output-${step.id}',
      gallery: svc.gallery,
      shareSubject: '与我有关 · 洞察卡',
      shareText: '与我有关 · 洞察卡',
      cardBuilder: (ratio) => InsightShareCard(data: data, ratio: ratio),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(pathProvider);
    ref.watch(learningRefreshProvider);
    final adviceAsync = ref.watch(pathCompanionProvider);
    final dueCount = ref.watch(dueReviewsProvider).value?.length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('我的路线')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        error: (e, _) => Center(child: Text('路线加载失败：$e')),
        data: (view) {
          if (view == null) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                _reviewEntry(dueCount),
                const SizedBox(height: 10),
                _companionCard(adviceAsync),
                const SizedBox(height: 10),
                SoftCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.route_rounded, size: 30, color: AppColors.brand),
                      const SizedBox(height: 10),
                      const Text('7 天主题路线', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      const SizedBox(height: 8),
                      const Text(
                        '按你的目标和当前水位，把接下来 7 天排成一条小路：每天读几篇、想一点、记一句。\n\n不赶进度，读完才作数；没有 AI Key 也能完整走完。',
                        style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _generating ? null : () => _generate(),
                          icon: _generating
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: Text(_generating ? '正在生成…' : '生成我的 7 天路线'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          final byDay = <int, List<PathStep>>{};
          for (final s in view.steps) {
            byDay.putIfAbsent(s.dayIndex, () => []).add(s);
          }
          final pct = view.totalCount == 0 ? 0.0 : view.doneCount / view.totalCount;
          final svc = ref.read(appServicesProvider);
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.paddingOf(context).bottom + 30),
            children: [
              _reviewEntry(dueCount),
              const SizedBox(height: 10),
              _companionCard(adviceAsync),
              const SizedBox(height: 10),
              SoftCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('我的路线 · 第 ${view.currentDay} 天 / 共 ${view.totalDays} 天',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
                        ),
                        if (view.completed) const Pill(text: '已完成', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('已完成 ${view.doneCount} / ${view.totalCount} 步 · 每天走一小格，不赶路',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
                    const SizedBox(height: 12),
                    _dayTrail(view),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: pct, minHeight: 7, backgroundColor: AppColors.line, color: AppColors.brand),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<String>(
                      future: svc.growth.streakInfo().then((e) => e.label),
                      builder: (_, snap) => Text(snap.data ?? '本机记录连续阅读天数，不排行不推送', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<bool>(
                      future: svc.paths.isDaySkipped(view.path.id, view.currentDay),
                      builder: (_, snap) => snap.data == true
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NoticeBar.gray('今天已选择先跳过：不扣分、不写证据、不改水位与冷却池。想回来时从今天重新开始。'),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey('path-change-goal'),
                            onPressed: _generating ? null : _pickNewGoal,
                            icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                            label: const Text('换一条目标路线'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey('path-skip-today'),
                            onPressed: _busy ? null : _skipToday,
                            icon: const Icon(Icons.skip_next_rounded, size: 17),
                            label: const Text('今天先跳过'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (var day = 1; day <= view.totalDays; day++) ...[
                Row(
                  key: _dayKeys.putIfAbsent(day, GlobalKey.new),
                  children: [
                    Text('第 $day 天', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(width: 8),
                    if (day == view.currentDay && !view.completed) const Pill(text: '当前', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                    if (view.stepsOfDay(day).isNotEmpty && view.stepsOfDay(day).every((s) => s.done))
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(Icons.check_circle_rounded, size: 16, color: AppColors.brand),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final s in (byDay[day] ?? const <PathStep>[])) ...[
                  _stepCard(s),
                  const SizedBox(height: 8),
                ],
                if ((byDay[day] ?? const <PathStep>[]).isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('这一天没有水位内文章；可导入本地书籍章节或用离线概念卡 / 自检题继续，绝不放宽水位。', style: TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5)),
                        const SizedBox(height: 4),
                        OutlinedButton.icon(
                          key: ValueKey('path-empty-day-shelf-$day'),
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => BookshelfPage(initialDomain: view.path.focusDomain),
                          )),
                          icon: const Icon(Icons.auto_stories_outlined, size: 16),
                          label: const Text('去书架导入 / 选一章阶段书'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _scrollToDay(int day) async {
    final ctx = _dayKeys[day]?.currentContext;
    if (ctx != null) {
      await Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic, alignment: 0.08);
    }
  }

  /// v0.8.0：7 天路线小径——把 7 天做成可点的脚印节点，不再只是一条进度条。
  Widget _dayTrail(PathView view) {
    final total = view.totalDays;
    return Row(
      key: const ValueKey('path-day-trail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var day = 1; day <= total; day++) ...[
          if (day > 1)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Container(
                  height: 2.2,
                  decoration: BoxDecoration(
                    color: day <= view.currentDay ? AppColors.brand : AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          _dayNode(view, day),
        ],
      ],
    );
  }

  Widget _dayNode(PathView view, int day) {
    final steps = view.stepsOfDay(day);
    final allDone = steps.isNotEmpty && steps.every((s) => s.done);
    final isCurrent = day == view.currentDay && !view.completed;
    final active = allDone || day < view.currentDay || view.completed;
    final fill = allDone || view.completed ? AppColors.brand : (isCurrent ? AppColors.accent : AppColors.card);
    final border = active ? fill : AppColors.line;
    final fg = active && (allDone || view.completed || isCurrent) ? Colors.white : AppColors.inkFaint;
    return GestureDetector(
      key: ValueKey('path-day-node-$day'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _scrollToDay(day),
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: Border.all(color: border, width: isCurrent ? 2 : 1.2),
              boxShadow: isCurrent ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.28), blurRadius: 8, spreadRadius: 1)] : null,
            ),
            child: allDone || view.completed
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : Text('$day', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: fg, height: 1)),
          ),
          const SizedBox(height: 4),
          Text(
            allDone ? '完成' : (isCurrent ? '今天' : 'D$day'),
            style: TextStyle(fontSize: 9.5, fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w500, color: isCurrent ? AppColors.accent : AppColors.inkFaint),
          ),
        ],
      ),
    );
  }

  Widget _reviewEntry(int dueCount) {
    return SoftCard(
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReviewPage()));
        if (mounted) _invalidateAll();
      },
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      child: Row(
        children: [
          const Icon(Icons.replay_rounded, size: 20, color: AppColors.brand),
          const SizedBox(width: 8),
          Expanded(
            child: Text('今日复习 $dueCount 张', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ),
          Text(dueCount > 0 ? '去回测' : '查看队列', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
          const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkFaint),
        ],
      ),
    );
  }

  Widget _companionCard(AsyncValue<CompanionAdvice> async) {
    return async.when(
      loading: () => const SoftCard(
        padding: EdgeInsets.all(12),
        child: Row(children: [SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 8), Text('正在整理陪读建议…', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft))]),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (advice) => SoftCard(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 17, color: AppColors.brand),
                const SizedBox(width: 6),
                Pill(text: advice.label, fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 10.5),
              ],
            ),
            const SizedBox(height: 6),
            Text(advice.text, style: const TextStyle(fontSize: 13, color: AppColors.ink, height: 1.65, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _stepCard(PathStep s) {
    final icon = switch (s.kind) {
      'article' => Icons.article_outlined,
      'chapter' => Icons.auto_stories_outlined,
      'concept' => Icons.lightbulb_outline_rounded,
      _ => Icons.checklist_rounded,
    };
    final kindLabel = switch (s.kind) {
      'article' => '文章',
      'chapter' => '书籍章节',
      'concept' => '概念卡',
      _ => '自检题',
    };
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: s.done ? AppColors.brand : AppColors.inkSoft),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: s.done ? AppColors.inkSoft : AppColors.ink, height: 1.45)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Pill(text: kindLabel, fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                        if (s.waterZone.isNotEmpty) Pill(text: s.waterZone, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
                        if (s.domain.isNotEmpty) Pill(text: s.domain, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (s.done)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 18, color: AppColors.brand),
                      SizedBox(width: 3),
                      Text('已完成', style: TextStyle(fontSize: 12, color: AppColors.brand, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (s.kind == 'article')
            _articleBody(s)
          else if (s.kind == 'chapter')
            _chapterBody(s)
          else if (s.kind == 'concept')
            _conceptBody(s)
          else
            _checkBody(s),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _outputCtrl(s.id),
                  decoration: const InputDecoration(
                    hintText: '一句话输出（选填，不写也能完成）',
                    isDense: true,
                    border: InputBorder.none,
                  ),
                  style: const TextStyle(fontSize: 12.5),
                  maxLines: 2,
                  minLines: 1,
                ),
              ),
              if (s.done)
                TextButton(
                  onPressed: () => _saveOutput(s),
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: const Text('保存输出', style: TextStyle(fontSize: 11.5)),
                ),
              TextButton.icon(
                key: ValueKey('path-insight-card-${s.id}'),
                onPressed: _busy ? null : () => _openOutputInsight(s),
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
                icon: const Icon(Icons.style_rounded, size: 14),
                label: const Text('洞察卡', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _articleBody(PathStep s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (s.body.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(s.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55)),
          ),
        if (!s.done)
          OutlinedButton.icon(
            key: ValueKey('path-open-article-${s.id}'),
            onPressed: _busy ? null : () => _openArticle(s),
            icon: const Icon(Icons.menu_book_rounded, size: 17),
            label: const Text('去读这篇文章（读完自动完成）'),
          ),
      ],
    );
  }

  Widget _chapterBody(PathStep s) {
    final refId = s.chapterRef;
    if (refId == null) return const SizedBox.shrink();
    final svc = ref.read(appServicesProvider);
    final infoFuture = _chapterInfo.putIfAbsent(refId, () async {
      final c = await svc.books.chapterById(refId);
      final b = c == null ? null : await svc.books.getBook(c.bookId);
      return (book: b, chapter: c);
    });
    return FutureBuilder<({Book? book, BookChapter? chapter})>(
      future: infoFuture,
      builder: (context, snap) {
        final b = snap.data?.book;
        final c = snap.data?.chapter;
        final headline = b != null && c != null
            ? '本篇阶段书：《${b.title}》第 ${c.idx} 章 · 难度 Lv.${c.difficulty}'
            : '本篇阶段书：当天文章不足时用书籍章节补位';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.body.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(s.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55)),
              ),
            Container(
              key: ValueKey('path-stage-book-${s.id}'),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 8),
              decoration: BoxDecoration(color: const Color(0xFFF3F7F1), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFD3E3D8), width: 0.8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(headline, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.45)),
                  const SizedBox(height: 3),
                  const Text('当天够得着的文章不足时，用这一章补位；读完一样按真实阅读口径记进度和水位证据，不放宽难度。', style: TextStyle(fontSize: 11.5, color: AppColors.inkSoft, height: 1.45)),
                  if (!s.done) ...[
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      key: ValueKey('path-open-chapter-${s.id}'),
                      onPressed: _busy ? null : () => _openChapter(s),
                      icon: const Icon(Icons.auto_stories_rounded, size: 17),
                      label: const Text('去读这一章（读完自动完成）'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _conceptBody(PathStep s) {
    final expanded = _expandedConcepts.contains(s.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!expanded)
          OutlinedButton.icon(
            onPressed: () {
              setState(() => _expandedConcepts.add(s.id));
              _conceptOpenedAt[s.id] = DateTime.now();
              _conceptTimers[s.id]?.cancel();
              _conceptTimers[s.id] = Timer(const Duration(seconds: ReadingEvidenceRule.conceptDwellSeconds), () {
                if (mounted) setState(() => _conceptReady.add(s.id));
              });
            },
            icon: const Icon(Icons.expand_more_rounded, size: 17),
            label: const Text('展开阅读概念卡'),
          )
        else ...[
          Text(s.body, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65)),
          if (!s.done) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  key: ValueKey('path-concept-dwell-${s.id}'),
                  onPressed: (_busy || !_conceptReady.contains(s.id)) ? null : () => _completeConcept(s),
                  child: Text(_conceptReady.contains(s.id) ? '读完了（停留达标）' : '阅读停留满 15 秒后可完成'),
                ),
                FilledButton(
                  key: ValueKey('path-concept-understood-${s.id}'),
                  onPressed: _busy ? null : () => _completeConcept(s, feedback: '我看懂了'),
                  child: const Text('我看懂了'),
                ),
                OutlinedButton(
                  key: ValueKey('path-concept-confused-${s.id}'),
                  onPressed: _busy ? null : () => _completeConcept(s, feedback: '还不懂'),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  child: const Text('还不懂'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text('「我看懂了」写正向证据；「还不懂」写负向证据并进明天的复习队列。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.4)),
          ],
        ],
      ],
    );
  }

  Widget _checkBody(PathStep s) {
    if (s.done) {
      return const Text('已答对并完成；3 天后会进入今日复习再回测一次。', style: TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.5));
    }
    List<String> options = const [];
    if (s.optionsJson != null && s.optionsJson!.trim().isNotEmpty) {
      try {
        options = (jsonDecode(s.optionsJson!) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.body, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65)),
        const SizedBox(height: 8),
        if (options.isNotEmpty) ...[
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: ValueKey('path-check-option-${s.id}-${options.indexOf(o)}'),
                  onPressed: _busy ? null : () => setState(() => _selectedOptions[s.id] = o),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: _selectedOptions[s.id] == o ? AppColors.brand : AppColors.ink,
                    side: BorderSide(color: _selectedOptions[s.id] == o ? AppColors.brand : AppColors.line, width: _selectedOptions[s.id] == o ? 1.4 : 0.8),
                    minimumSize: const Size(0, 40),
                  ),
                  child: Text(o, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                ),
              ),
            ),
          FilledButton(
            key: ValueKey('path-check-submit-${s.id}'),
            onPressed: _busy || _selectedOptions[s.id] == null ? null : () => _submitCheck(s, _selectedOptions[s.id]!),
            child: const Text('提交答案'),
          ),
        ] else ...[
          TextField(
            controller: _freeCtrl(s.id),
            decoration: const InputDecoration(hintText: '用一句话写下你的答案', isDense: true),
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 6),
          FilledButton(
            key: ValueKey('path-check-submit-${s.id}'),
            onPressed: _busy ? null : () => _submitCheck(s, _freeCtrl(s.id).text),
            child: const Text('提交答案'),
          ),
        ],
        if (_wrongSteps.contains(s.id)) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFBF3F1), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF0D5CF))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('答错了，已写负向证据并进入明天的复习队列。', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.danger)),
                const SizedBox(height: 4),
                Text('正确答案：${s.answer ?? ''}', style: const TextStyle(fontSize: 12.5, color: AppColors.ink, height: 1.5)),
                if ((s.explanation ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('解析：${s.explanation}', style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.55)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}