import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import 'growth_service.dart';
import 'water_level_service.dart';

/// v0.7.0 U5：轻量间隔重复队列。
/// 答对的自检题 / 概念卡 3 天后回测；答错次日重现并写负向水位证据；
/// 连续答对 2 次才算内化并退出队列。全部属于已有水位内复习，不放宽 ZPD。
class ReviewService {
  final AppDatabase db;
  final WaterLevelService water;
  final GrowthService growth;

  ReviewService({required this.db, required this.water, required this.growth});

  Future<ReviewItem?> _existing(int? stepId) async {
    if (stepId == null) return null;
    return (db.select(db.reviewItems)
          ..where((t) => t.sourceStepId.equals(stepId) & t.mastered.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<ReviewItem> enqueueForStep(PathStep step, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    final existing = await _existing(step.id);
    if (existing != null) {
      // 答错后再答对：从答对这一刻重新按 3 天后回测，而不是沿用错题的次日到期。
      await (db.update(db.reviewItems)..where((t) => t.id.equals(existing.id))).write(ReviewItemsCompanion(
        dueAt: Value(now.add(const Duration(days: 3))),
        streak: const Value(0),
        answer: Value(step.answer),
        optionsJson: Value(step.optionsJson),
        explanation: Value(step.explanation),
      ));
      return (await (db.select(db.reviewItems)..where((t) => t.id.equals(existing.id))).getSingle());
    }
    final id = await db.into(db.reviewItems).insert(ReviewItemsCompanion.insert(
          kind: Value(step.kind == 'concept' ? 'concept' : 'check'),
          sourceStepId: Value(step.id),
          pathId: Value(step.pathId),
          title: step.title,
          body: Value(step.body),
          answer: Value(step.answer),
          optionsJson: Value(step.optionsJson),
          explanation: Value(step.explanation),
          domainName: Value(step.domain),
          dueAt: Value(now.add(const Duration(days: 3))),
          streak: const Value(0),
          createdAt: Value(now),
        ));
    return (await (db.select(db.reviewItems)..where((t) => t.id.equals(id))).getSingle());
  }

  Future<ReviewItem> enqueueWrongCheck(PathStep step, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    final existing = await _existing(step.id);
    if (existing != null) {
      await (db.update(db.reviewItems)..where((t) => t.id.equals(existing.id))).write(ReviewItemsCompanion(
        dueAt: Value(now.add(const Duration(days: 1))),
        streak: const Value(0),
      ));
      return (await (db.select(db.reviewItems)..where((t) => t.id.equals(existing.id))).getSingle());
    }
    final id = await db.into(db.reviewItems).insert(ReviewItemsCompanion.insert(
          kind: const Value('check'),
          sourceStepId: Value(step.id),
          pathId: Value(step.pathId),
          title: step.title,
          body: Value(step.body),
          answer: Value(step.answer),
          optionsJson: Value(step.optionsJson),
          explanation: Value(step.explanation),
          domainName: Value(step.domain),
          dueAt: Value(now.add(const Duration(days: 1))),
          streak: const Value(0),
          createdAt: Value(now),
        ));
    return (await (db.select(db.reviewItems)..where((t) => t.id.equals(id))).getSingle());
  }

  Future<List<ReviewItem>> dueItems({DateTime? now}) {
    final n = now ?? DateTime.now();
    return (db.select(db.reviewItems)
          ..where((t) => t.mastered.equals(false) & t.dueAt.isSmallerOrEqualValue(n))
          ..orderBy([(t) => OrderingTerm.asc(t.dueAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<List<ReviewItem>> allPending() {
    return (db.select(db.reviewItems)
          ..where((t) => t.mastered.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.dueAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<int> dueCount({DateTime? now}) async => (await dueItems(now: now)).length;

  /// 回答一张复习卡。check 需传 answer；concept 传 feedback（我看懂了 / 还不懂）。
  /// 返回更新后的条目与水位变化。
  Future<({ReviewItem item, WaterChange? change, bool correct})> answer(
    int reviewId, {
    String? answer,
    String? feedback,
    DateTime? at,
  }) async {
    final now = at ?? DateTime.now();
    final item = (await (db.select(db.reviewItems)..where((t) => t.id.equals(reviewId))).getSingle());
    final isConcept = item.kind == 'concept';
    final correct = isConcept
        ? (feedback == '我看懂了')
        : (answer != null && item.answer != null && _norm(answer) == _norm(item.answer!));
    Domain? domain;
    if (item.domainName.trim().isNotEmpty) {
      domain = await (db.select(db.domains)..where((t) => t.name.equals(item.domainName))).getSingleOrNull();
    }
    WaterChange? change;
    var streak = item.streak;
    var mastered = false;
    DateTime dueAt;
    if (correct) {
      streak += 1;
      if (streak >= 2) {
        mastered = true;
        dueAt = now;
      } else {
        dueAt = now.add(const Duration(days: 3));
      }
      if (domain != null) {
        change = await water.recordEvidence(
          domainId: domain.id,
          triggerType: TriggerType.highlightUnderstood,
          refs: ['review:$reviewId:ok:$streak'],
          at: now,
          dedupe: true,
        );
      }
    } else {
      streak = 0;
      dueAt = now.add(const Duration(days: 1));
      if (domain != null) {
        change = await water.recordEvidence(
          domainId: domain.id,
          triggerType: TriggerType.highlightNotRead,
          refs: ['review:$reviewId:wrong:${dateKey(now)}'],
          at: now,
          dedupe: true,
        );
      }
    }
    await (db.update(db.reviewItems)..where((t) => t.id.equals(reviewId))).write(ReviewItemsCompanion(
      streak: Value(streak),
      mastered: Value(mastered),
      dueAt: Value(dueAt),
      lastAnsweredAt: Value(now),
    ));
    if (domain != null && isConcept) {
      await growth.addArtifact(
        kind: 'check_card',
        title: '概念回测：${item.title}（${correct ? '懂了' : '还不懂'}）',
        content: {'reviewId': reviewId, 'correct': correct, 'feedback': feedback ?? ''},
        domainName: domain.name,
        evidenceRefs: ['review:$reviewId'],
        at: now,
      );
    }
    if (correct) await growth.recordReadingDay(at: now);
    final updated = await (db.select(db.reviewItems)..where((t) => t.id.equals(reviewId))).getSingle();
    return (item: updated, change: change, correct: correct);
  }

  /// 答错的卡片允许重新加回当前 7 天路线（作为额外自检/概念步骤）。
  Future<int?> reenterPath(int reviewId, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    final item = (await (db.select(db.reviewItems)..where((t) => t.id.equals(reviewId))).getSingle());
    final path = await (db.select(db.learningPaths)
          ..where((t) => t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .getSingleOrNull();
    if (path == null) return null;
    final steps = await (db.select(db.pathSteps)..where((t) => t.pathId.equals(path.id))).get();
    final undoneDays = steps.where((s) => !s.done).map((s) => s.dayIndex).toList();
    final day = undoneDays.isEmpty ? 1 : (undoneDays.reduce((a, b) => a < b ? a : b));
    final pos = steps.where((s) => s.dayIndex == day).map((s) => s.position).fold<int>(0, (a, b) => a > b ? a : b) + 1;
    return db.into(db.pathSteps).insert(PathStepsCompanion.insert(
          pathId: path.id,
          dayIndex: day,
          position: pos,
          kind: item.kind == 'concept' ? 'concept' : 'check',
          title: item.title,
          domain: Value(item.domainName),
          waterZone: const Value(WaterMark.review),
          body: Value(item.body),
          answer: Value(item.answer),
          optionsJson: Value(item.optionsJson),
          explanation: Value(item.explanation),
          createdAt: Value(now),
        ));
  }

  static String _norm(String s) => s.trim().replaceAll(RegExp(r'\s+'), '').toLowerCase();
}