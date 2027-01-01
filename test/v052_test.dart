import 'dart:math' as math;

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/web_guard.dart';
import 'package:relevant_to_me/domain/water_rules.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';

/// v0.5.2 测试：
/// 1) P0-3 应用内浏览器导航守门（纯函数）
/// 2) P2-28 动态初始水位 + 恢复 ZPD 守门 + 冷却池激活后水位够得着才出现
/// 3) P2-29 水位双向校准 5 例（连续 3 次太难降半格 / 14 天冷静期不重复降 / 至少 2 篇不同文章 /
///    手动校准冻结 7 天 / 「没读过」连续 2 次且近 14 天无「懂」；旧只升不降断言已在上方文件更新）
/// 4) P2-31 ensureLocalDomains 增量缓存 + resurfaceNotes 去 ORDER BY RANDOM()
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('P0-3 WebView 导航守门（web_guard）', () {
    test('只允许 http / https；mailto / tel / intent / javascript / file / data 一律拦下', () {
      expect(inAppNavigationBlockReason('https://example.com/a'), isNull);
      expect(inAppNavigationBlockReason('http://example.com/a'), isNull);
      for (final bad in [
        'mailto:a@b.com',
        'tel:10086',
        'intent://scan/#Intent;scheme=zxing;end',
        'javascript:alert(1)',
        'file:///etc/hosts',
        'data:text/html,<h1>x</h1>',
        'blob:https://example.com/1',
        '',
        '   ',
      ]) {
        expect(inAppNavigationBlockReason(bad), isNotNull, reason: '应拦下 $bad');
      }
      expect(inAppNavigationBlockReason('not a url'), isNotNull);
    });

    test('常见下载链接拦下并提示（应用内不下载文件）', () {
      expect(inAppNavigationBlockReason('https://example.com/app.apk'), contains('不下载文件'));
      expect(inAppNavigationBlockReason('https://example.com/report.pdf?x=1'), contains('不下载文件'));
      expect(inAppNavigationBlockReason('https://example.com/a/b.zip#top'), contains('不下载文件'));
      expect(inAppNavigationBlockReason('https://example.com/article.html'), isNull);
      expect(isLikelyDownloadUrl('https://example.com/news/daily'), isFalse);
    });

    test('同站判断忽略 www. 前缀（用于跨站跳转清 Cookie）', () {
      expect(isSameSite('https://www.example.com/a', 'https://example.com/b'), isTrue);
      expect(isSameSite('https://example.com/a', 'https://evil.example.net/b'), isFalse);
      expect(isSameSite('', 'https://example.com'), isFalse);
    });
  });

  group('P2-28 动态初始水位规则', () {
    test('阶段 + 深度偏好 → 自动领域起步 Lv.1–3，上限 3（绝不直接给 Lv.4/5）', () {
      // 在校学生：快讯 1 / 解读 2 / 长文 3
      expect(initialAutoDomainLevel(stage: '在校学生', depthPref: DepthTag.news), 1);
      expect(initialAutoDomainLevel(stage: '在校学生', depthPref: DepthTag.analysis), 2);
      expect(initialAutoDomainLevel(stage: '在校学生', depthPref: DepthTag.longform), 3);
      // 业务骨干 / 团队负责人：+1
      expect(initialAutoDomainLevel(stage: '业务骨干（3–8 年）', depthPref: DepthTag.news), 2);
      expect(initialAutoDomainLevel(stage: '业务骨干（3–8 年）', depthPref: DepthTag.analysis), 3);
      // 团队 + 长文：1 + 1 + 2 = 4 → 上限 3，长文（需 4–5）仍受 ZPD 守门
      expect(initialAutoDomainLevel(stage: '团队/业务负责人', depthPref: DepthTag.longform), 3);
      expect(initialAutoDomainLevel(stage: '', depthPref: DepthTag.analysis), 2);
    });
  });

  group('P2-29 水位双向校准', () {
    WaterLogView log(int oldL, int newL, String type, DateTime at, [List<String> refs = const []]) =>
        WaterLogView(oldLevel: oldL, newLevel: newL, triggerType: type, createdAt: at, refs: refs);
    final t0 = DateTime(2026, 12, 1, 10);

    test('连续 3 次「太难」且至少 2 篇不同文章 → 降半格（-1 级）', () {
      final h1 = [log(2, 2, TriggerType.skipTooHard, t0, const ['article:1'])];
      // 第 2 次仍是同一篇：不降
      expect(
        evaluateWaterAfterEvidence(history: h1, currentLevel: 2, triggerType: TriggerType.skipTooHard, now: t0.add(const Duration(days: 1)), currentRefs: const ['article:1']),
        2,
      );
      // 第 3 次换了第 2 篇：连续 3 次 + 2 篇不同 → 2 → 1
      final h2 = [
        ...h1,
        log(2, 2, TriggerType.skipTooHard, t0.add(const Duration(days: 1)), const ['article:1']),
      ];
      expect(
        evaluateWaterAfterEvidence(history: h2, currentLevel: 2, triggerType: TriggerType.skipTooHard, now: t0.add(const Duration(days: 2)), currentRefs: const ['article:2']),
        1,
      );
    });

    test('只有 1 篇文章反复标「太难」不计降级（需 ≥2 篇不同文章）', () {
      final h = [
        log(2, 2, TriggerType.skipTooHard, t0, const ['article:1']),
        log(2, 2, TriggerType.skipTooHard, t0.add(const Duration(days: 1)), const ['article:1']),
        log(2, 2, TriggerType.skipTooHard, t0.add(const Duration(days: 2)), const ['article:1']),
      ];
      expect(
        evaluateWaterAfterEvidence(history: h, currentLevel: 2, triggerType: TriggerType.skipTooHard, now: t0.add(const Duration(days: 3)), currentRefs: const ['article:1']),
        2,
      );
    });

    test('降后 14 天冷静期：期间再连续「太难」也不再降；满 14 天可再降 1 级', () {
      final downAt = t0.subtract(const Duration(days: 3));
      // 3 天前降过一次（2→1），今天又满足 3 次太难 + 2 篇不同
      final h = [
        log(2, 1, TriggerType.skipTooHard, downAt, const ['article:1']),
        log(1, 1, TriggerType.skipTooHard, t0.subtract(const Duration(days: 2)), const ['article:2']),
        log(1, 1, TriggerType.skipTooHard, t0.subtract(const Duration(days: 1)), const ['article:3']),
      ];
      expect(
        evaluateWaterAfterEvidence(history: h, currentLevel: 1, triggerType: TriggerType.skipTooHard, now: t0, currentRefs: const ['article:4']),
        1,
        reason: '降后 14 天冷静期内不重复降',
      );
      // 冷静期满（15 天后）可再降
      expect(
        evaluateWaterAfterEvidence(history: h, currentLevel: 1, triggerType: TriggerType.skipTooHard, now: t0.add(const Duration(days: 15)), currentRefs: const ['article:5']),
        0,
      );
    });

    test('手动校准后 7 天内冻结自动下降；超过 7 天恢复', () {
      final manualAt = t0.subtract(const Duration(days: 2));
      final h = [
        log(2, 4, TriggerType.manual, manualAt),
        log(4, 4, TriggerType.skipTooHard, t0.subtract(const Duration(days: 1)), const ['article:1']),
        log(4, 4, TriggerType.skipTooHard, t0, const ['article:2']),
        log(4, 4, TriggerType.skipTooHard, t0, const ['article:3']),
      ];
      // 3 天内：冻结
      expect(
        evaluateWaterAfterEvidence(history: h, currentLevel: 4, triggerType: TriggerType.skipTooHard, now: t0.add(const Duration(hours: 2)), currentRefs: const ['article:4']),
        4,
      );
      // 8 天后：解冻且满足条件 → 4 → 3
      expect(
        evaluateWaterAfterEvidence(history: h, currentLevel: 4, triggerType: TriggerType.skipTooHard, now: t0.add(const Duration(days: 6)), currentRefs: const ['article:5']),
        3,
      );
    });

    test('「没读过」连续 2 次且近 14 天无「懂」→ 降半格；有「懂」则不降；delta=-1 走下降通道也受冷静期约束', () async {
      final h = [
        log(3, 3, TriggerType.highlightNotRead, t0, const ['note:1']),
      ];
      expect(
        evaluateWaterAfterEvidence(history: h, currentLevel: 3, triggerType: TriggerType.highlightNotRead, now: t0.add(const Duration(days: 1)), currentRefs: const ['note:2']),
        2,
      );
      // 近 14 天有「懂」：不降
      final withStrong = [
        log(3, 3, TriggerType.highlightUnderstood, t0.subtract(const Duration(days: 2)), const ['note:9']),
        ...h,
      ];
      expect(
        evaluateWaterAfterEvidence(history: withStrong, currentLevel: 3, triggerType: TriggerType.highlightNotRead, now: t0.add(const Duration(days: 1)), currentRefs: const ['note:2']),
        3,
      );

      // 真实 SQLite：recordEvidence(delta: -1) 降 1 级；7 天内再强制降也被 14 天冷静期拦下
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
      await svc.profile.saveProfile(stage: '', goal: '', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      final d = (await svc.water.listDomains()).single;
      expect(d.waterLevel, 2);
      final c1 = await svc.water.recordEvidence(domainId: d.id, triggerType: 'manual_force', delta: -1, at: t0);
      expect(c1!.newLevel, 1);
      expect(c1.leveledUp, isFalse);
      final c2 = await svc.water.recordEvidence(domainId: d.id, triggerType: 'manual_force', delta: -1, at: t0.add(const Duration(days: 3)));
      expect(c2!.newLevel, 1, reason: '降后 14 天冷静期内不得再次下降');
      await db.close();
    });
  });

  group('P2-28 / P2-31 集成：动态初始水位、增量识别、笔记再浮现', () {
    late AppDatabase db;
    late AppServices svc;
    late int subId;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
      subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://example.com/feed',
            title: const Value('示例源'),
          ));
    });
    tearDown(() async => db.close());

    Future<int> addArticle(String key, {String topics = '{}', String status = ArticleStatus.fetched, String? title, String body = '正文内容。'}) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'ext-$key',
            title: title ?? '文章 $key',
            url: 'https://example.com/posts/$key',
            plainTextCache: Value(body),
            topics: Value(topics),
            depthTag: const Value(DepthTag.analysis),
            status: Value(status),
          ));
    }

    test('不同阶段 + 深度偏好下，自动识别领域按动态规则起步（在校学生+快讯→Lv.1；业务骨干+解读→Lv.3）', () async {
      await svc.profile.saveProfile(stage: '在校学生', goal: '想搞懂怎么挣钱', dislikes: const [], depthPref: DepthTag.news, knownDomains: const []);
      for (var i = 1; i <= 4; i++) {
        await addArticle('n$i', title: '大模型与智能体的最新进展 $i');
      }
      await svc.articles.processFetchedArticles();
      var ai = (await svc.water.listDomains()).where((d) => d.name == '人工智能').firstOrNull;
      expect(ai, isNotNull);
      expect(ai!.source, '本地识别');
      expect(ai.waterLevel, 1);

      // 换新库：业务骨干 + 解读 → 1 + 1（阶段）+ 1（解读）= 3
      final db2 = AppDatabase.withExecutor(NativeDatabase.memory());
      final svc2 = AppServices(db: db2, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
      final s2 = await db2.into(db2.subscriptions).insert(SubscriptionsCompanion.insert(url: 'https://example.com/f2', title: const Value('源2')));
      await svc2.profile.saveProfile(stage: '业务骨干（3–8 年）', goal: '', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const []);
      for (var i = 1; i <= 4; i++) {
        await db2.into(db2.articles).insert(ArticlesCompanion.insert(
              subscriptionId: s2,
              externalId: 'b$i',
              title: '大模型与智能体的最新进展 $i',
              url: 'https://example.com/b/$i',
              plainTextCache: const Value('正文内容。'),
              topics: const Value('{}'),
              depthTag: const Value(DepthTag.analysis),
              status: const Value(ArticleStatus.fetched),
            ));
      }
      await svc2.articles.processFetchedArticles();
      final ai2 = (await svc2.water.listDomains()).where((d) => d.name == '人工智能').firstOrNull;
      expect(ai2, isNotNull);
      expect(ai2!.waterLevel, 3);
      await db2.close();
    });

    test('ensureLocalDomains 增量扫描：写入缓存（lastId/pool/counts），第二轮只扫新增文章且不清掉已有领域标签', () async {
      for (var i = 1; i <= 4; i++) {
        await addArticle('inc$i', title: '大模型与智能体的最新进展 $i');
      }
      await svc.articles.processFetchedArticles();
      final cacheRaw = await svc.kv.get(StateKeys.autoDomainHitsCache);
      expect(cacheRaw, isNotNull);
      expect(cacheRaw!, contains('lastId'));
      expect(cacheRaw, contains('pool'));

      // 新增一篇带手工标签的文章：增量扫描不覆盖它已有领域标签（合并而非重算覆盖）
      final keepId = await addArticle('keep', title: '无关标题', topics: '{"99": 0.88}');
      expect(await svc.articles.ensureLocalDomains(), 0);
      final kept = await svc.articles.getArticle(keepId);
      expect(decodeTopics(kept!.topics)[99], 0.88);
      final cache2 = await svc.kv.get(StateKeys.autoDomainHitsCache);
      expect(cache2, isNot(cacheRaw), reason: '新文章处理后 lastId 应前移');
    });

    test('resurfaceNotes：不再 ORDER BY RANDOM()，按最近 50 条加权随机并递增浮现次数', () async {
      final a = await addArticle('rn', status: ArticleStatus.read, title: '一篇有笔记的文章');
      for (var i = 1; i <= 6; i++) {
        await db.into(db.userNotes).insert(UserNotesCompanion.insert(
              articleId: a,
              quoteText: Value('值得回看的一句 $i'),
              noteText: Value(''),
              createdAt: Value(DateTime(2026, 12, 20).add(Duration(minutes: i))),
            ));
      }
      final first = await svc.recommend.resurfaceNotes(limit: 2, random: math.Random(7));
      expect(first.length, 2);
      expect(first.every((n) => n.note.quoteText.isNotEmpty), isTrue);
      final all = await db.select(db.userNotes).get();
      expect(all.where((n) => n.surfacedCount > 0).length, 2);
      // 连续调用不抛异常、每次都只返回高亮引用非空的笔记
      final second = await svc.recommend.resurfaceNotes(limit: 3, random: math.Random(8));
      expect(second.length, 3);
    });
  });
}