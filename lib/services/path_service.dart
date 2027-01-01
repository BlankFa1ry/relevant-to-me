import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/offline_cards.dart';
import '../domain/offline_pack_item.dart';
import '../domain/reading_evidence.dart';
import '../domain/recommendation.dart';
import 'book_service.dart';
import 'growth_service.dart';
import 'offline_pack_service.dart';
import 'review_service.dart';
import 'water_level_service.dart';

class PathCompletion {
  final PathStep step;
  final PathProgressRow progress;
  final WaterChange? waterChange;
  const PathCompletion({required this.step, required this.progress, this.waterChange});
}

class PathView {
  final LearningPath path;
  final List<PathStep> steps;
  const PathView({required this.path, required this.steps});

  int get totalDays => path.days <= 0 ? 7 : path.days;
  int get doneCount => steps.where((s) => s.done).length;
  int get totalCount => steps.length;

  /// 当前第几天：第一个还有未完成步骤的天；全部完成则为最后一天
  int get currentDay {
    final days = <int>{};
    for (final s in steps) {
      if (!s.done) days.add(s.dayIndex);
    }
    if (days.isEmpty) return totalDays;
    final first = days.reduce((a, b) => a < b ? a : b);
    return first.clamp(1, totalDays);
  }

  List<PathStep> stepsOfDay(int day) => steps.where((s) => s.dayIndex == day).toList();
  bool get completed => path.status == 'completed' || (steps.isNotEmpty && steps.every((s) => s.done));
}

/// v0.7.0 U1/U2/U4/U5/U6/U7：7 天主题路线真完成闭环。
///
/// - 严格 ZPD：只收复习区 / 够得着（water 或 water+1），far 永不进入；
/// - 文章不足时用难度不越级的本地书籍章节补位；
/// - 文章必须真实读完、自检必须答对、概念卡必须真实停留或自评，任何按钮都不能伪造证据；
/// - 完成一步写进度与真实水位证据，并记连续阅读/里程碑/复习队列。
class PathService {
  final AppDatabase db;
  final WaterLevelService water;
  final OfflinePackService offlinePack;
  final BookService books;
  final ReviewService reviews;
  final GrowthService growth;
  final Set<String> _inFlight = <String>{};

  /// 单飞防抖：同一步骤 / 同一文章 / 同一章节的并发完成请求只执行一次。
  Future<T?> _runOnce<T>(String key, Future<T?> Function() body) async {
    if (!_inFlight.add(key)) return null;
    try {
      return await body();
    } finally {
      _inFlight.remove(key);
    }
  }

  PathService({
    required this.db,
    required this.water,
    required this.offlinePack,
    required this.books,
    required this.reviews,
    required this.growth,
  });

  Future<LearningPath?> activePath() async {
    final rows = await (db.select(db.learningPaths)
          ..where((t) => t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<PathStep>> stepsOf(int pathId) {
    return (db.select(db.pathSteps)
          ..where((t) => t.pathId.equals(pathId))
          ..orderBy([(t) => OrderingTerm.asc(t.dayIndex), (t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<PathView?> activePathView() async {
    final p = await activePath();
    if (p == null) return null;
    return PathView(path: p, steps: await stepsOf(p.id));
  }

  /// v0.8.0：按 pathId 读取任意状态（含 completed / archived）的路线视图。
  Future<PathView?> pathViewById(int pathId) async {
    final p = (await (db.select(db.learningPaths)..where((t) => t.id.equals(pathId))).getSingleOrNull());
    if (p == null) return null;
    return PathView(path: p, steps: await stepsOf(p.id));
  }

  Future<bool> isStepDone(int stepId) async {
    final row = await (db.select(db.pathSteps)..where((t) => t.id.equals(stepId))).getSingleOrNull();
    return row?.done == true;
  }

  /// v0.8.0：给已经完成的步骤补一个幂等的完成回执，避免详情页/路线页双写时把「已完成」误报成失败。
  Future<PathCompletion?> completionOfStep(int stepId) async {
    final row = await (db.select(db.pathSteps)..where((t) => t.id.equals(stepId))).getSingleOrNull();
    if (row == null || !row.done) return null;
    final prog = await progressOfStep(stepId);
    if (prog == null) return null;
    return PathCompletion(step: row, progress: prog, waterChange: null);
  }

  static ({String question, String explanation}) splitCheckContent(String content) {
    final idx = content.indexOf('解析：');
    if (idx > 0) {
      return (question: content.substring(0, idx).trim(), explanation: content.substring(idx + 3).trim());
    }
    return (question: content.trim(), explanation: '');
  }

  static ({List<String> options, String answer}) buildQuizOptions({
    required String answer,
    required List<OfflinePackItem> checks,
    required int seed,
  }) {
    final distractors = <String>[];
    for (final c in checks) {
      final t = (c.takeaway ?? '').trim();
      if (t.isNotEmpty && t != answer && !distractors.contains(t)) distractors.add(t);
      if (distractors.length >= 2) break;
    }
    if (distractors.length < 2) distractors.add('只要记住结论，不必理解过程');
    if (distractors.length < 2) distractors.add('这与题目讨论的内容无关');
    final opts = <String>[answer, distractors[0], distractors[1]];
    final shift = seed % 3;
    final rotated = [for (var i = 0; i < 3; i++) opts[(i + shift) % 3]];
    return (options: rotated, answer: answer);
  }

  /// 按用户目标 + 当前水位生成一条新的 7 天路线（旧的 active 路线标为 archived）
  Future<LearningPath> generatePath({DateTime? now, String? focusDomain}) async {
    final n = now ?? DateTime.now();
    try {
      await offlinePack.ensureSeeded(now: n);
    } catch (_) {}
    List<OfflinePackItem> items = const [];
    try {
      items = await offlinePack.loadItems();
    } catch (_) {}

    final domains = await db.select(db.domains).get();
    final domainById = {for (final d in domains) d.id: d};
    final profile = await (db.select(db.userProfiles)..where((t) => t.id.equals(1))).getSingleOrNull();
    final goal = (profile?.goal ?? '').trim();
    String? focus = focusDomain?.trim();
    if (focus != null && focus.isEmpty) focus = null;

    final arts = await db.select(db.articles).get();
    final candidates = <({Article a, Domain d, String zone, int required})>[];
    for (final a in arts) {
      if (const {ArticleStatus.skipped, ArticleStatus.cooldown, ArticleStatus.expired}.contains(a.status)) continue;
      final topics = decodeTopics(a.topics);
      if (topics.isEmpty) continue;
      final entries = topics.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
      Domain? d;
      double rel = 0;
      for (final e in entries) {
        final dd = domainById[e.key];
        if (dd == null) continue;
        if (focus != null && dd.name != focus) continue;
        d = dd;
        rel = e.value;
        break;
      }
      if (d == null) continue;
      final tag = a.depthTag ?? DepthTag.analysis;
      final req = requiredLevelFor(tag, rel);
      final zone = zoneFor(req, d.waterLevel);
      if (zone != WaterMark.review && zone != WaterMark.reach) continue;
      candidates.add((a: a, d: d, zone: zone, required: req));
    }
    candidates.sort((x, y) {
      final zx = x.zone == WaterMark.review ? 0 : 1;
      final zy = y.zone == WaterMark.review ? 0 : 1;
      if (zx != zy) return zx.compareTo(zy);
      final sx = x.d.name.compareTo(y.d.name);
      if (sx != 0) return sx;
      return x.a.id.compareTo(y.a.id);
    });

    // U2：本地书籍章节补位候选——必须难度在 domain.waterLevel+1 以内且未读完
    final bookRows = await db.select(db.books).get();
    final chapterRows = await db.select(db.bookChapters).get();
    final bookById = {for (final b in bookRows) b.id: b};
    final chapterCandidates = <({BookChapter c, Book b, Domain d, String zone})>[];
    for (final c in chapterRows) {
      if (c.readDone || c.body.trim().isEmpty) continue;
      final b = bookById[c.bookId];
      if (b == null || b.needsFile) continue;
      final d = domains.where((x) => x.name == c.domainName).firstOrNull;
      if (d == null) continue;
      if (focus != null && d.name != focus) continue;
      if (c.difficulty > d.waterLevel + 1) continue; // far 章节绝不补进路线
      final zone = c.difficulty <= d.waterLevel ? WaterMark.review : WaterMark.reach;
      chapterCandidates.add((c: c, b: b, d: d, zone: zone));
    }
    chapterCandidates.sort((x, y) {
      final z = (x.zone == WaterMark.review ? 0 : 1).compareTo(y.zone == WaterMark.review ? 0 : 1);
      if (z != 0) return z;
      final s = x.d.name.compareTo(y.d.name);
      if (s != 0) return s;
      return x.c.id.compareTo(y.c.id);
    });

    const days = 7;
    final perDayCap = candidates.length >= days * 3 ? 3 : 2;
    final concepts = items.where((e) => e.type == '概念卡').toList();
    final checks = items.where((e) => e.type == '自检题').toList();
    final chapterIter = chapterCandidates.iterator;

    final old = await activePath();
    final newPathId = await db.transaction(() async {
      if (old != null) {
        await (db.update(db.learningPaths)..where((t) => t.id.equals(old.id))).write(LearningPathsCompanion(
          status: const Value('archived'),
          updatedAt: Value(n),
        ));
      }
      final pid = await db.into(db.learningPaths).insert(LearningPathsCompanion.insert(
            goal: Value(goal),
            title: Value(goal.isEmpty ? '7 天主题路线' : '7 天路线 · $goal'),
            focusDomain: Value(focus),
            days: const Value(days),
            status: const Value('active'),
            createdAt: Value(n),
            updatedAt: Value(n),
          ));

      var used = 0;
      final total = candidates.length;
      for (var day = 1; day <= days; day++) {
        final remainingDays = days - day + 1;
        final remaining = total - used;
        var count = remaining <= 0 ? 0 : ((remaining + remainingDays - 1) ~/ remainingDays).clamp(0, perDayCap);
        if (count > remaining) count = remaining;
        var pos = 1;
        for (var i = 0; i < count; i++) {
          final c = candidates[used++];
          await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
                pathId: pid,
                dayIndex: day,
                position: pos++,
                kind: 'article',
                articleId: Value(c.a.id),
                offlineItemId: Value(c.a.externalId.startsWith('offline:') ? c.a.externalId.substring('offline:'.length) : null),
                title: c.a.title,
                domain: Value(c.d.name),
                waterZone: Value(c.zone),
                body: Value(c.a.summary ?? ''),
                createdAt: Value(n),
              ));
        }
        // 当天够得着的文章不足 2 篇：优先用当阶段、守 ZPD 的本地书籍章节补 1 章
        if (count < 2) {
          if (chapterIter.moveNext()) {
            final ch = chapterIter.current;
            await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
                  pathId: pid,
                  dayIndex: day,
                  position: pos++,
                  kind: 'chapter',
                  chapterRef: Value(ch.c.id),
                  title: '${ch.b.title} · ${ch.c.title}',
                  domain: Value(ch.d.name),
                  waterZone: Value(ch.zone),
                  body: Value(ch.c.body.length > 160 ? '${ch.c.body.substring(0, 160)}…' : ch.c.body),
                  createdAt: Value(n),
                ));
          }
        }
        if (concepts.isNotEmpty) {
          final c = concepts[(day - 1) % concepts.length];
          final exp = buildOfflinePackConcepts([c], domain: c.domain).firstOrNull?.explanation ?? c.takeaway ?? c.content;
          await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
                pathId: pid,
                dayIndex: day,
                position: pos++,
                kind: 'concept',
                offlineItemId: Value(c.id),
                title: c.title,
                domain: Value(c.domain),
                waterZone: const Value(WaterMark.review),
                body: Value(exp),
                createdAt: Value(n),
              ));
        }
        if (checks.isNotEmpty) {
          final q = checks[(day - 1) % checks.length];
          final split = splitCheckContent(q.content);
          final answer = (q.takeaway ?? split.explanation.split('\n').first).trim();
          final quiz = buildQuizOptions(answer: answer, checks: checks, seed: day - 1);
          await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
                pathId: pid,
                dayIndex: day,
                position: pos++,
                kind: 'check',
                offlineItemId: Value(q.id),
                title: q.title,
                domain: Value(q.domain),
                waterZone: const Value(WaterMark.review),
                body: Value(split.question),
                optionsJson: Value(jsonEncode(quiz.options)),
                answer: Value(quiz.answer),
                explanation: Value(split.explanation.isEmpty ? (q.takeaway ?? '') : split.explanation),
                createdAt: Value(n),
              ));
        }
      }
      return pid;
    });
    return (await (db.select(db.learningPaths)..where((t) => t.id.equals(newPathId))).getSingle());
  }

  static String _norm(String s) => s.trim().replaceAll(RegExp(r'\s+'), '').toLowerCase();

  Future<PathProgressRow?> progressOfStep(int stepId) {
    return (db.select(db.pathProgress)..where((t) => t.stepId.equals(stepId))).getSingleOrNull();
  }

  /// 完成路线步骤统一入口。
  ///
  /// - article：永远返回 null，必须由真实读完后的 [syncArticleCompletion] 回写；
  /// - chapter：永远返回 null，必须由真实读完后的 [syncChapterCompletion] 回写；
  /// - check：必须带正确选项；答对才完成并写正向证据，答错写负向证据与解析、留待次日复习；
  /// - concept：必须展开阅读 >=15 秒，或明确提交「我看懂了 / 还不懂」；「还不懂」写负向证据。
  Future<PathCompletion?> completeStep(
    int stepId, {
    DateTime? at,
    String? answer,
    String? conceptFeedback,
    Duration? dwell,
    String? oneLineOutput,
  }) {
    return _runOnce(
      'step:$stepId',
      () => _completeStepUnlocked(
        stepId,
        at: at,
        answer: answer,
        conceptFeedback: conceptFeedback,
        dwell: dwell,
        oneLineOutput: oneLineOutput,
      ),
    );
  }

  Future<PathCompletion?> _completeStepUnlocked(
    int stepId, {
    DateTime? at,
    String? answer,
    String? conceptFeedback,
    Duration? dwell,
    String? oneLineOutput,
  }) async {
    final step = await (db.select(db.pathSteps)..where((t) => t.id.equals(stepId))).getSingleOrNull();
    if (step == null || step.done) return null;
    final now = at ?? DateTime.now();
    if (step.kind == 'article' || step.kind == 'chapter') return null;

    if (step.kind == 'check') {
      final picked = (answer ?? '').trim();
      if (picked.isEmpty) return null;
      final correct = step.answer != null && _norm(picked) == _norm(step.answer!);
      final domain = await _domainFor(step.domain);
      if (!correct) {
        WaterChange? change;
        if (domain != null) {
          change = await water.recordEvidence(
            domainId: domain.id,
            triggerType: TriggerType.highlightNotRead,
            refs: ['path:${step.pathId}:step:${step.id}:check:wrong'],
            at: now,
            dedupe: true,
          );
        }
        await _upsertProgress(
          step: step,
          now: now,
          domain: domain,
          waterOld: change?.oldLevel,
          waterNew: change?.newLevel,
          answerText: picked,
          answerCorrect: false,
          feedback: '答错了；正确答案：${step.answer ?? ''}',
        );
        await growth.addArtifact(
          kind: 'check_card',
          title: '自检卡：${step.title}（答错）',
          content: {
            'question': step.body,
            'selected': picked,
            'correctAnswer': step.answer ?? '',
            'explanation': step.explanation ?? '',
            'correct': false,
          },
          domainName: step.domain,
          evidenceRefs: ['path:${step.pathId}:step:${step.id}'],
          at: now,
        );
        await reviews.enqueueWrongCheck(step, at: now);
        return null;
      }
      WaterChange? change;
      if (domain != null) {
        change = await water.recordEvidence(
          domainId: domain.id,
          triggerType: TriggerType.highlightUnderstood,
          refs: ['path:${step.pathId}:step:${step.id}:check:correct'],
          at: now,
          dedupe: true,
        );
      }
      await growth.addArtifact(
        kind: 'check_card',
        title: '自检卡：${step.title}（答对）',
        content: {
          'question': step.body,
          'selected': picked,
          'correctAnswer': step.answer ?? '',
          'explanation': step.explanation ?? '',
          'correct': true,
        },
        domainName: step.domain,
        evidenceRefs: ['path:${step.pathId}:step:${step.id}'],
        at: now,
      );
      final done = await _finalizeStep(
        step: step,
        now: now,
        domain: domain,
        change: change,
        answerText: picked,
        answerCorrect: true,
        feedback: '答对了',
        oneLineOutput: oneLineOutput,
      );
      await reviews.enqueueForStep(step, at: now);
      return done;
    }

    // concept
    final enough = ReadingEvidenceRule.conceptReadEnough(dwell: dwell ?? Duration.zero, feedback: conceptFeedback);
    if (!enough) return null;
    final negative = conceptFeedback == '还不懂';
    final domain = await _domainFor(step.domain);
    WaterChange? change;
    if (domain != null) {
      change = await water.recordEvidence(
        domainId: domain.id,
        triggerType: negative ? TriggerType.highlightNotRead : TriggerType.highlightUnderstood,
        refs: ['path:${step.pathId}:step:${step.id}:concept:${negative ? 'negative' : 'positive'}'],
        at: now,
        dedupe: true,
      );
    }
    await growth.addArtifact(
      kind: 'check_card',
      title: '概念卡：${step.title}（${negative ? '还不懂' : (conceptFeedback ?? '停留阅读')}）',
      content: {'title': step.title, 'feedback': conceptFeedback ?? '停留阅读 15 秒', 'negative': negative},
      domainName: step.domain,
      evidenceRefs: ['path:${step.pathId}:step:${step.id}'],
      at: now,
    );
    final done = await _finalizeStep(
      step: step,
      now: now,
      domain: domain,
      change: change,
      answerText: null,
      answerCorrect: !negative,
      feedback: conceptFeedback ?? '停留阅读达标',
      oneLineOutput: oneLineOutput,
    );
    if (negative) {
      final item = await reviews.enqueueForStep(step, at: now);
      await (db.update(db.reviewItems)..where((t) => t.id.equals(item.id))).write(ReviewItemsCompanion(
        dueAt: Value(now.add(const Duration(days: 1))),
        streak: const Value(0),
      ));
    } else {
      await reviews.enqueueForStep(step, at: now);
    }
    return done;
  }

  Future<Domain?> _domainFor(String name) async {
    if (name.trim().isEmpty) return null;
    return (db.select(db.domains)..where((t) => t.name.equals(name))).getSingleOrNull();
  }

  Future<void> _upsertProgress({
    required PathStep step,
    required DateTime now,
    Domain? domain,
    int? waterOld,
    int? waterNew,
    String? answerText,
    bool? answerCorrect,
    String? feedback,
  }) async {
    final existing = await progressOfStep(step.id);
    final patch = PathProgressCompanion(
      domainId: Value(domain?.id),
      articleId: Value(step.articleId),
      waterOld: Value(waterOld ?? domain?.waterLevel ?? 0),
      waterNew: Value(waterNew ?? domain?.waterLevel ?? 0),
      completedAt: Value(now),
      answerText: Value(answerText),
      answerCorrect: Value(answerCorrect),
      feedback: Value(feedback),
    );
    if (existing != null) {
      await (db.update(db.pathProgress)..where((t) => t.id.equals(existing.id))).write(patch);
    } else {
      await db.into(db.pathProgress).insert(PathProgressCompanion.insert(
            pathId: step.pathId,
            stepId: step.id,
            dayIndex: step.dayIndex,
            kind: step.kind,
            domainId: Value(domain?.id),
            articleId: Value(step.articleId),
            waterOld: Value(waterOld ?? domain?.waterLevel ?? 0),
            waterNew: Value(waterNew ?? domain?.waterLevel ?? 0),
            completedAt: Value(now),
            answerText: Value(answerText),
            answerCorrect: Value(answerCorrect),
            feedback: Value(feedback),
          ));
    }
  }

  Future<PathCompletion?> _finalizeStep({
    required PathStep step,
    required DateTime now,
    Domain? domain,
    WaterChange? change,
    String? answerText,
    bool? answerCorrect,
    String? feedback,
    String? oneLineOutput,
    bool evidenceAlreadyWritten = false,
    int? waterOldOverride,
    int? waterNewOverride,
  }) async {
    // 二次状态校验：防止并发连点重复写证据/重复写进度
    final fresh = await (db.select(db.pathSteps)..where((t) => t.id.equals(step.id))).getSingleOrNull();
    if (fresh == null || fresh.done) return null;
    await db.transaction(() async {
      await (db.update(db.pathSteps)..where((t) => t.id.equals(step.id))).write(PathStepsCompanion(
        done: const Value(true),
        doneAt: Value(now),
        evidenceWritten: Value(evidenceAlreadyWritten || change != null),
      ));
      await _upsertProgress(
        step: step,
        now: now,
        domain: domain,
        waterOld: waterOldOverride ?? change?.oldLevel,
        waterNew: waterNewOverride ?? change?.newLevel,
        answerText: answerText,
        answerCorrect: answerCorrect,
        feedback: feedback,
      );
      final all = await stepsOf(step.pathId);
      final completedNow = all.every((s) => s.done || s.id == step.id);
      final path = await (db.select(db.learningPaths)..where((t) => t.id.equals(step.pathId))).getSingleOrNull();
      if (completedNow) {
        await (db.update(db.learningPaths)..where((t) => t.id.equals(step.pathId))).write(LearningPathsCompanion(
          status: const Value('completed'),
          updatedAt: Value(now),
        ));
      } else {
        await (db.update(db.learningPaths)..where((t) => t.id.equals(step.pathId))).write(LearningPathsCompanion(updatedAt: Value(now)));
      }
      if (step.kind == 'article' && step.articleId != null) {
        await _maybeInsertOutputCard(step: step, now: now, oneLineOutput: oneLineOutput);
      } else {
        await _maybeInsertOutputCard(step: step, now: now, oneLineOutput: oneLineOutput);
      }
      if (completedNow && path != null && path.status != 'completed') {
        final doneSteps = all.where((s) => s.done || s.id == step.id).toList();
        await growth.addArtifact(
          kind: 'output_card',
          title: '路线成果卡：${path.title}',
          content: {
            'pathId': path.id,
            'goal': path.goal,
            'days': path.days,
            'doneSteps': doneSteps.length,
            'steps': doneSteps.map((s) => {'kind': s.kind, 'title': s.title}).toList(),
          },
          evidenceRefs: ['path:${path.id}:completed'],
          at: now,
        );
        // v0.7.2 N3：自动生成可分享的路线成果卡（仅含脱敏摘句，不含目标原文 / 标题 / URL）
        final quotes = await _routeShareQuotes(path.id);
        await growth.addArtifact(
          kind: 'route_card',
          title: '路线成果卡 · 第 ${path.days} 天 / 共 ${path.days} 天',
          content: {
            'pathId': path.id,
            'dayNumber': path.days,
            'totalDays': path.days,
            'quotes': quotes,
          },
          domainName: step.domain,
          evidenceRefs: ['path:${path.id}:completed:route_card'],
          at: now,
        );
      }
    });
    await growth.recordReadingDay(at: now);
    await growth.checkMilestones(now: now);
    final updated = await (db.select(db.pathSteps)..where((t) => t.id.equals(step.id))).getSingle();
    final prog = await progressOfStep(step.id);
    return PathCompletion(step: updated, progress: prog!, waterChange: change);
  }

  /// v0.7.2 N3：收集同一条路线里自检卡 / 输出卡的摘句（去 URL、截断、去重，最多 3 条）。
  Future<List<String>> _routeShareQuotes(int pathId) async {
    final arts = await (db.select(db.growthArtifacts)
          ..where((t) => t.kind.equals('output_card') | t.kind.equals('check_card'))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
    final out = <String>[];
    final marker = 'path:$pathId:';
    for (final a in arts) {
      if (!a.evidenceRefs.contains(marker)) continue;
      String? candidate;
      try {
        final m = jsonDecode(a.contentJson);
        if (m is Map) {
          if (a.kind == 'output_card' && m['output'] is String) candidate = m['output'] as String;
          if (a.kind == 'check_card') {
            if (m['correctAnswer'] is String && (m['correctAnswer'] as String).trim().isNotEmpty) {
              candidate = m['correctAnswer'] as String;
            } else if (m['title'] is String) {
              candidate = m['title'] as String;
            }
          }
        }
      } catch (_) {}
      var t = (candidate ?? '').replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (t.isEmpty) continue;
      if (t.length > 60) t = '${t.substring(0, 59)}…';
      if (out.contains(t)) continue;
      out.add(t);
      if (out.length >= 3) break;
    }
    return out;
  }

  Future<void> _maybeInsertOutputCard({required PathStep step, required DateTime now, String? oneLineOutput}) async {
    final text = (oneLineOutput ?? '').trim();
    if (text.isEmpty) return;
    await growth.addArtifact(
      kind: 'output_card',
      title: '一句话输出：${step.title}',
      content: {'pathId': step.pathId, 'stepId': step.id, 'kind': step.kind, 'output': text},
      domainName: step.domain,
      evidenceRefs: ['path:${step.pathId}:step:${step.id}:output'],
      at: now,
    );
  }

  /// 文章详情页真实读完（滚到底 >=97% 或有效停留 >=45 秒且读到一半）后自动回写路线步骤。
  Future<PathCompletion?> syncArticleCompletion(int articleId, {DateTime? at}) {
    return _runOnce('article:$articleId', () => _syncArticleCompletionUnlocked(articleId, at: at));
  }

  Future<PathCompletion?> _syncArticleCompletionUnlocked(int articleId, {DateTime? at}) async {
    if (!await _articleReallyRead(articleId)) return null;
    final steps = await (db.select(db.pathSteps)
          ..where((t) => t.kind.equals('article') & t.articleId.equals(articleId) & t.done.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.pathId), (t) => OrderingTerm.asc(t.dayIndex), (t) => OrderingTerm.asc(t.position)])
          ..limit(1))
        .get();
    if (steps.isEmpty) return null;
    final step = steps.first;
    final now = at ?? DateTime.now();
    final domain = await _domainFor(step.domain);
    final logs = domain == null ? const <WaterLevelLog>[] : await water.logsOfDomain(domain.id);
    WaterLevelLog? evidence;
    for (final l in logs.reversed) {
      if (l.triggerType == TriggerType.readSuccess && l.evidenceRefs.contains('article:$articleId')) {
        evidence = l;
        break;
      }
    }
    return _finalizeStep(
      step: step,
      now: now,
      domain: domain,
      change: null,
      feedback: '真实读完自动回写',
      evidenceAlreadyWritten: evidence != null,
      waterOldOverride: evidence?.oldLevel ?? domain?.waterLevel ?? 0,
      waterNewOverride: evidence?.newLevel ?? domain?.waterLevel ?? 0,
    );
  }

  Future<bool> _articleReallyRead(int articleId) async {
    final marker = await growth.kv.get(StateKeys.readDone(articleId));
    if (marker != null) return true;
    final logs = await db.select(db.waterLevelLogs).get();
    return logs.any((l) => l.triggerType == TriggerType.readSuccess && l.evidenceRefs.contains('article:$articleId'));
  }

  /// 书架章节真实读完（同一套 97% / 45 秒规则）后自动回写路线里的 chapter 步骤。
  Future<PathCompletion?> syncChapterCompletion(int chapterId, {DateTime? at}) {
    return _runOnce('chapter:$chapterId', () => _syncChapterCompletionUnlocked(chapterId, at: at));
  }

  Future<PathCompletion?> _syncChapterCompletionUnlocked(int chapterId, {DateTime? at}) async {
    if (!await books.hasFinishedChapter(chapterId)) return null;
    final steps = await (db.select(db.pathSteps)
          ..where((t) => t.kind.equals('chapter') & t.chapterRef.equals(chapterId) & t.done.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.pathId), (t) => OrderingTerm.asc(t.dayIndex), (t) => OrderingTerm.asc(t.position)])
          ..limit(1))
        .get();
    if (steps.isEmpty) return null;
    final step = steps.first;
    final now = at ?? DateTime.now();
    final domain = await _domainFor(step.domain);
    final logs = domain == null ? const <WaterLevelLog>[] : await water.logsOfDomain(domain.id);
    WaterLevelLog? evidence;
    for (final l in logs.reversed) {
      if (l.triggerType == TriggerType.readSuccess && l.evidenceRefs.contains('book_chapter:$chapterId')) {
        evidence = l;
        break;
      }
    }
    return _finalizeStep(
      step: step,
      now: now,
      domain: domain,
      change: null,
      feedback: '章节真实读完自动回写',
      evidenceAlreadyWritten: evidence != null,
      waterOldOverride: evidence?.oldLevel ?? domain?.waterLevel ?? 0,
      waterNewOverride: evidence?.newLevel ?? domain?.waterLevel ?? 0,
    );
  }

  /// U3：给任意已完成步骤补写 / 追加一句「一句话输出」（选填，不强制）。
  Future<bool> saveOneLineOutput(int stepId, String text, {DateTime? at}) async {
    final t = text.trim();
    if (t.isEmpty) return false;
    final step = (await (db.select(db.pathSteps)..where((x) => x.id.equals(stepId))).getSingleOrNull());
    if (step == null) return false;
    final now = at ?? DateTime.now();
    await growth.addArtifact(
      kind: 'output_card',
      title: '一句话输出：${step.title}',
      content: {'pathId': step.pathId, 'stepId': step.id, 'kind': step.kind, 'output': t},
      domainName: step.domain,
      evidenceRefs: ['path:${step.pathId}:step:${step.id}:output'],
      at: now,
    );
    return true;
  }

  /// U7：「今天先跳过」只记一个本机标记，不扣分、不写证据、不改水位/冷却池。
  Future<void> skipToday({DateTime? now}) async {
    final view = await activePathView();
    if (view == null) return;
    await growth.kv.set(StateKeys.pathSkip(view.path.id, view.currentDay), '1');
  }

  Future<bool> isDaySkipped(int pathId, int day) async {
    return await growth.kv.get(StateKeys.pathSkip(pathId, day)) == '1';
  }

  /// U6：明日预告（完成当天路线步骤后展示；只读当前步骤，不写证据）。
  String nextDayPreview(PathView view) {
    if (view.completed) return '这条 7 天路线已完成，去成长证据册看看你留下的成果卡吧。';
    final nextDay = view.currentDay.clamp(1, view.totalDays);
    final daySteps = view.stepsOfDay(nextDay);
    final articles = daySteps.where((s) => s.kind == 'article').length;
    final chapters = daySteps.where((s) => s.kind == 'chapter').length;
    final checks = daySteps.where((s) => s.kind == 'check').length;
    final parts = <String>[];
    if (articles > 0) parts.add('$articles 篇文章');
    if (chapters > 0) parts.add('$chapters 章书');
    if (checks > 0) parts.add('$checks 道自检');
    final detail = parts.isEmpty ? '轻松复习一下' : parts.join(' + ');
    return '明天 · 第 $nextDay 天：$detail';
  }
}