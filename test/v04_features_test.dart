import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/goal_intent.dart';
import 'package:relevant_to_me/domain/recommendation.dart';
import 'package:relevant_to_me/domain/water_rules.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/services/semantic_tokenizer.dart';

/// v0.4 新能力测试：
/// 1) 目标理解（口语目标 → 主题组 + 扩展词 + 阶段词）；
/// 2) 目标命中可越过「太远」冷却、进入打分与理由；
/// 3) 本地语义引擎的「目标语义锚点」（冷启动、没有阅读记录也能用）；
/// 4) 自动识别领域 Lv.1 起步 + 老数据迁移（Lv.2 → Lv.1）；
/// 5) 画像保存后重排今日精选（动过就不动）；
/// 6) 多来源时单来源上限（避免一家刷屏）。
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final now = DateTime(2026, 12, 26, 9, 0);
  DomainView dv(int id, String name, int level) => DomainView(id: id, name: name, waterLevel: level, createdAt: DateTime(2026, 12, 1));

  ArticleView av(int id, String title, {int sub = 1, Map<int, double> topics = const {}, String? depth = DepthTag.news, String? plainText}) => ArticleView(
        id: id,
        subscriptionId: sub,
        sourceTitle: '源$sub',
        title: title,
        plainText: plainText,
        topics: topics,
        depthTag: depth,
        fetchedAt: now,
        status: ArticleStatus.scored,
      );

  // ---------------------------------------------------------------------------
  // 1) 目标理解
  // ---------------------------------------------------------------------------
  group('v0.4 目标理解（口语目标 → 主题组 + 扩展词）', () {
    test('「怎么才能挣到好多好多钱」→ 命中「赚钱与副业」，扩展出副业 / 变现 / 理财 / 创业等词', () {
      final gi = GoalIntent.of('怎么才能挣到好多好多钱');
      expect(gi.groups, contains('赚钱与副业'));
      expect(gi.keywords, containsAll(['副业', '变现', '收入', '创业']));
      expect(gi.expansionText, startsWith('怎么才能挣到好多好多钱。'));
      expect(describeGoalIntent(gi), contains('赚钱与副业'));
    });

    test('标题 / 正文命中计分：赚钱类标题 ≥ 阈值，无关标题远低于阈值', () {
      final gi = GoalIntent.of('怎么才能挣到好多好多钱');
      final hit = gi.match(title: '大学生兼职赚钱的 5 条路：从副业月入过千开始');
      expect(hit.score, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
      expect(hit.hits, isNotEmpty);
      final body = gi.match(title: '一个普通人的一年', body: '他靠下班后的副业一点点攒下了钱，还学会了记账');
      expect(body.score, greaterThan(0));
      expect(body.score, lessThan(hit.score));
      final miss = gi.match(title: '周末城市漫步指南', body: '沿着河边走走，喝杯咖啡');
      expect(miss.score, lessThan(0.1));
      expect(miss.hits, isEmpty);
    });

    test('短词（如 AI）权重打折：仅标题出现「AI」不足以越阈；「AI 大模型」可越阈', () {
      final gi = GoalIntent.of('搞懂 AI 治理');
      expect(gi.match(title: 'AI 监管新规解读').score, lessThan(RuleConstants.goalOverrideThreshold));
      expect(gi.match(title: 'AI 大模型治理新进展').score, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
    });

    test('阶段词：「在校学生」识别实习 / 校招 / 大学；「业务骨干」不认这些词', () {
      final s1 = GoalIntent.matchStage('在校学生', title: '大学生实习与秋招求职指南');
      expect(s1.score, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
      expect(s1.hits, contains('实习'));
      final s2 = GoalIntent.matchStage('业务骨干（3–8 年）', title: '大学生实习与秋招求职指南');
      expect(s2.score, 0);
      // 「初入职场（0–3 年）」这类带括注的写法也能命中
      final s3 = GoalIntent.matchStage('初入职场（0–3 年）', title: '职场新人如何高效汇报');
      expect(s3.score, greaterThan(0));
    });
  });

  // ---------------------------------------------------------------------------
  // 2) 打分：目标 & 阶段
  // ---------------------------------------------------------------------------
  group('v0.4/v0.5.2 画像打分：目标命中只加分不越级（恢复 ZPD 守门）、阶段加分', () {
    final domains = [dv(1, '人工智能', 1)];
    // 长文 + 高相关 → 需要 Lv.5；领域 Lv.1 → 太远
    final longAi = av(1, 'AI 大模型治理新进展', topics: {1: 0.9}, depth: DepthTag.longform);

    test('没有目标时：Lv.1 的领域读长文判「太远」', () {
      final as = assessArticle(longAi, const ProfileView(stage: '业务骨干', goal: ''), domains);
      expect(as.zone, CooldownZone.far);
    });

    test('v0.5.2 目标「搞懂 AI 治理」命中：记录命中词并显著加分，但仍判「太远」，不得越级放行', () {
      final as = assessArticle(longAi, const ProfileView(stage: '业务骨干', goal: '搞懂 AI 治理'), domains);
      expect(as.goalScore, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
      expect(as.goalHits, isNotEmpty);
      expect(as.zone, CooldownZone.far, reason: '目标强相关只影响同水位内排序，不越过水位守门');
      final noGoal = assessArticle(longAi, const ProfileView(stage: '业务骨干', goal: ''), domains);
      expect(as.score, greaterThan(noGoal.score), reason: '目标命中应显著加分');
    });

    test('目标相关的文章比无关文章分数高', () {
      final p = const ProfileView(stage: '在校学生', goal: '怎么才能挣到好多好多钱');
      final money = assessArticle(av(2, '大学生副业赚钱实操：下班后如何月入三千', topics: {1: 0.5}), p, domains, now: now);
      final random = assessArticle(av(3, '周末城市漫步指南', topics: {1: 0.5}), p, domains, now: now);
      expect(money.goalScore, greaterThan(RuleConstants.goalOverrideThreshold));
      expect(random.goalScore, lessThan(0.1));
      expect(money.score, greaterThan(random.score + 10));
    });

    test('阶段「在校学生」给实习 / 校招类文章加分，换「业务骨干」则不加', () {
      final a = av(4, '大学生实习与秋招求职指南', topics: {1: 0.5});
      final s = assessArticle(a, const ProfileView(stage: '在校学生', goal: ''), domains, now: now);
      final b = assessArticle(a, const ProfileView(stage: '业务骨干', goal: ''), domains, now: now);
      expect(s.stageScore, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
      expect(s.stageHits, isNotEmpty);
      expect(b.stageScore, 0);
      expect(s.score, greaterThan(b.score));
    });

    test('今日流理由：目标命中（同水位内）→ 「和你想搞懂的…相关：讲到 …」；长文越级仍被拦下', () {
      final plan = buildDailyPlan(
        articles: [av(5, '大学生副业赚钱实操：下班后如何月入三千', topics: {1: 0.5}, depth: DepthTag.analysis)],
        profile: const ProfileView(stage: '在校学生', goal: '怎么才能挣到好多好多钱'),
        domains: [dv(1, '人工智能', 2)],
        activatedArticleIds: const {},
        now: now,
      );
      expect(plan.picks, hasLength(1));
      final reason = plan.picks.single.reasonText;
      expect(reason, contains('和你想搞懂的'));
      expect(reason.length, lessThanOrEqualTo(40));
      // 解读 + 相关度 0.5 → 所需 Lv.2 ≤ 领域 Lv.2 → 复习（同水位内放行）
      expect(plan.picks.single.waterMark, WaterMark.review);
      // 同标题的长文（所需 Lv.4）即使目标命中也不放行
      final longPlan = buildDailyPlan(
        articles: [av(6, '大学生副业赚钱实操：下班后如何月入三千', topics: {1: 0.5}, depth: DepthTag.longform)],
        profile: const ProfileView(stage: '在校学生', goal: '怎么才能挣到好多好多钱'),
        domains: [dv(1, '人工智能', 2)],
        activatedArticleIds: const {},
        now: now,
      );
      expect(longPlan.picks, isEmpty);
      expect(longPlan.cooldownSuggestions.single.zone, CooldownZone.far);
    });

    test('目标为空 / 没命中任何主题组时：不硬套词表，也不乱给理由', () {
      final gi = GoalIntent.of('想让自己变得更从容一点');
      expect(gi.groups, isEmpty);
      expect(gi.expansionText, '想让自己变得更从容一点');
      final plan = buildDailyPlan(
        articles: [av(6, '周末城市漫步指南', topics: {1: 0.5}, depth: DepthTag.analysis)],
        profile: const ProfileView(stage: '', goal: '想让自己变得更从容一点'),
        domains: [dv(1, '人工智能', 2)],
        activatedArticleIds: const {},
        now: now,
      );
      expect(plan.picks.single.reasonText, isNot(contains('和你想搞懂的')));
    });
  });

  // ---------------------------------------------------------------------------
  // 3) 多来源时的单来源上限
  // ---------------------------------------------------------------------------
  group('v0.4 信源多了以后：单来源上限避免刷屏', () {
    List<DomainView> sixDomains() => [for (var i = 1; i <= 6; i++) dv(i, '领域$i', 2)];

    List<ArticleView> manyArticles(int sources) {
      final out = <ArticleView>[];
      var id = 1;
      for (var s = 1; s <= sources; s++) {
        final count = s == 1 ? 12 : 1; // 来源 1 狂发 12 篇，其余来源各 1 篇
        for (var k = 0; k < count; k++) {
          final dom = (id % 6) + 1;
          out.add(av(id, '文章$id', sub: s, topics: {dom: 0.6}, depth: DepthTag.analysis));
          id++;
        }
      }
      return out;
    }

    test('9 个候选来源 → 同一来源最多 2 条进今日流', () {
      final plan = buildDailyPlan(
        articles: manyArticles(9),
        profile: const ProfileView(stage: '业务骨干'),
        domains: sixDomains(),
        activatedArticleIds: const {},
        now: now,
      );
      expect(plan.picks.length, RuleConstants.dailyPickLimit);
      final plan_all = manyArticles(9);
      final subOf = {for (final a in plan_all) a.id: a.subscriptionId};
      final fromFirst = plan.picks.where((p) => subOf[p.articleId] == 1).length;
      expect(fromFirst, RuleConstants.maxPicksPerSource);
      final distinctSources = plan.picks.map((p) => subOf[p.articleId]).toSet();
      expect(distinctSources.length, greaterThanOrEqualTo(5), reason: '多条来源混排，不能一家独大');
    });

    test('只有 3 个来源时不卡上限（上限放宽到 3），保证能凑满', () {
      final plan = buildDailyPlan(
        articles: manyArticles(3),
        profile: const ProfileView(stage: '业务骨干'),
        domains: sixDomains(),
        activatedArticleIds: const {},
        now: now,
      );
      final plan_all = manyArticles(3);
      final subOf = {for (final a in plan_all) a.id: a.subscriptionId};
      final fromFirst = plan.picks.where((p) => subOf[p.articleId] == 1).length;
      expect(fromFirst, 5);
      // 2–3 个来源时单个来源上限放宽到 5 条：12 篇的来源 1 取 5 条 + 来源 2 / 3 各 1 条 = 7 条
      expect(plan.picks.length, 7, reason: '来源太少时放宽上限，既混排又尽量凑满');
    });
  });

  // ---------------------------------------------------------------------------
  // 4) 真实 SQLite：语义目标锚点 / 自动领域 Lv.1 / 迁移 / 重排
  // ---------------------------------------------------------------------------
  group('v0.4 服务层（内存 SQLite）', () {
    late AppDatabase db;
    late AppServices svc;
    late int subId;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
      subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(url: 'https://example.com/feed', title: const Value('示例源')));
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> addArticle(String key, {required String title, String? plainText, String topics = '{}', String depth = DepthTag.analysis, String status = ArticleStatus.scored}) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'ext-$key',
            title: title,
            url: 'https://example.com/posts/$key',
            plainTextCache: Value(plainText ?? '这是一段普通的正文内容，用来测试。'),
            topics: Value(topics),
            depthTag: Value(depth),
            status: Value(status),
          ));
    }

    test('语义目标锚点：还没读过任何文章，目标「搞懂 AI 治理」也能让 AI 文章语义命中（goalAnchor=true）', () async {
      svc.semanticEngine.debugInject(
        WordPieceTokenizer.fromVocabText('[PAD]\n[UNK]\n[CLS]\n[SEP]'),
        available: true,
        embed: (text, _) async {
          if (text.contains('AI')) return Float32List.fromList([1, 0, 0, 0]);
          if (text.contains('咖啡')) return Float32List.fromList([0, 1, 0, 0]);
          return Float32List.fromList([0, 0, 1, 0]);
        },
      );
      final aiId = await addArticle('ai', title: 'AI 大模型落地的一年', plainText: '聊聊 AI 与治理');
      final coffeeId = await addArticle('c', title: '手冲咖啡入门', plainText: '水温与研磨度');
      expect(await svc.embeddings.ensureEmbeddings(limit: 10), 2);
      final all = await db.select(db.articles).get();

      // 不带目标（老接口）：没有阅读锚点 → 不给分
      expect((await svc.embeddings.buildSemanticMatches(candidates: all)).isEmpty, isTrue);

      // 带目标：目标向量 = [1,0,0,0]（与 AI 向量同向），相似度 1.0 ≥ 0.47 → 命中
      final hits = await svc.embeddings.buildSemanticMatches(candidates: all, goal: '搞懂 AI 治理');
      expect(hits.containsKey(aiId), isTrue);
      expect(hits[aiId]!.goalAnchor, isTrue);
      expect(hits[aiId]!.relatedTitle, '搞懂 AI 治理');
      expect(hits[aiId]!.score, closeTo(1.0, 1e-6));
      expect(hits.containsKey(coffeeId), isFalse, reason: '与目标正交（无关）不应命中');

      // 进入推荐理由时写成「和你想搞懂的…意思相近」
      final plan = buildDailyPlan(
        articles: [
          av(aiId, 'AI 大模型落地的一年', topics: {1: 0.5}, depth: DepthTag.analysis),
        ],
        profile: const ProfileView(stage: '在校学生', goal: '搞懂 AI 治理'),
        domains: [dv(1, '人工智能', 2)],
        activatedArticleIds: const {},
        now: now,
        semanticMatches: hits,
      );
      expect(plan.picks.single.reasonText, '和你想搞懂的「搞懂 AI 治理」意思相近');
    });

    test('v0.5.2 动态初始水位：没有问卷（默认解读偏好）时，自动识别领域从 Lv.2 起步（1 + 1）', () async {
      for (var i = 1; i <= 4; i++) {
        await addArticle('m$i', title: '大模型与智能体的最新进展 $i', status: ArticleStatus.fetched);
      }
      await svc.articles.processFetchedArticles();
      final domains = await svc.water.listDomains();
      final ai = domains.where((d) => d.name == '人工智能').firstOrNull;
      expect(ai, isNotNull);
      expect(ai!.source, '本地识别');
      // 不再写死 Lv.1：1（基础）+ 1（默认深度偏好=解读）= 2；上限 Lv.3
      expect(ai.waterLevel, initialAutoDomainLevel(stage: '', depthPref: DepthTag.analysis));
      expect(ai.waterLevel, 2);
    });

    test('v0.4 迁移：自动识别领域 Lv.2 且无水位证据 → 降回 Lv.1；有证据 / 问卷领域不动', () async {
      final d1 = await db.into(db.domains).insert(DomainsCompanion.insert(name: '无证据自动域', source: const Value('本地识别'), waterLevel: const Value(2), createdAt: Value(now), levelUpdatedAt: Value(now)));
      final d2 = await db.into(db.domains).insert(DomainsCompanion.insert(name: '有证据自动域', source: const Value('本地识别'), waterLevel: const Value(2), createdAt: Value(now), levelUpdatedAt: Value(now)));
      final d3 = await db.into(db.domains).insert(DomainsCompanion.insert(name: '问卷领域', source: const Value('问卷'), waterLevel: const Value(2), createdAt: Value(now), levelUpdatedAt: Value(now)));
      await db.into(db.waterLevelLogs).insert(WaterLevelLogsCompanion.insert(domainId: d2, oldLevel: 1, newLevel: 2, triggerType: 'evidence', createdAt: Value(now)));

      final changed = await svc.water.normalizeAutoDomainLevels();
      expect(changed, 1);
      expect((await svc.water.domainById(d1))!.waterLevel, 1);
      expect((await svc.water.domainById(d2))!.waterLevel, 2);
      expect((await svc.water.domainById(d3))!.waterLevel, 2);
    });

    test('画像保存后重排今日精选：没动过 → 重新挑；已经读过一条 → 保留不动', () async {
      await svc.profile.saveProfile(stage: '在校学生', goal: '怎么才能挣到好多好多钱', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      final m1 = await addArticle('m1', title: '大学生副业赚钱实操：下班后如何月入三千', topics: '{"1": 0.5}', depth: DepthTag.news);
      final m2 = await addArticle('m2', title: '周末城市漫步指南', topics: '{"1": 0.5}', depth: DepthTag.news);
      final m3 = await addArticle('m3', title: '副业变现：普通人如何靠写作赚到第一笔稿费', topics: '{"1": 0.5}', depth: DepthTag.analysis);

      final first = await svc.recommend.regenerateTodayPicksForProfile(force: true);
      expect(first.regenerated, isTrue);
      expect(first.count, 3);
      final before = await db.select(db.dailyPicks).get();
      expect(before.map((p) => p.articleId).toSet(), {m1, m2, m3});
      // 目标相关的两条（m1 副业赚钱 / m3 副业变现）理由里要写明「和你想搞懂的…相关」
      final byId = {for (final p in before) p.articleId: p};
      expect(byId[m1]!.reasonText, contains('和你想搞懂的'));
      expect(byId[m3]!.reasonText, contains('和你想搞懂的'));
      expect(byId[m2]!.reasonText, isNot(contains('和你想搞懂的')));

      // 用户还没动过 → 改画像后重排会真的重新挑一次
      final second = await svc.recommend.regenerateTodayPicksForProfile(force: true);
      expect(second.regenerated, isTrue);
      expect(second.count, 3);

      // 用户读过其中一条 → 之后不再重排
      await (db.update(db.articles)..where((t) => t.id.equals(m2))).write(ArticlesCompanion(readAt: Value(DateTime.now())));
      final third = await svc.recommend.regenerateTodayPicksForProfile(force: true);
      expect(third.regenerated, isFalse);
      expect(third.count, 3);
      final after = await db.select(db.dailyPicks).get();
      expect(after.map((p) => p.articleId).toSet(), {m1, m2, m3});
    });

    test('内置信源（v0.6 S1 重排后 11 个：中新网 2 + 中文深度 8 + 英文 1）覆盖多品类、URL 不重复；写入幂等且已存在的源不重复入库', () async {
      final builtin = kBuiltinFeeds;
      expect(builtin.length, 11);
      expect(builtin.map((f) => f.url).toSet().length, builtin.length);
      expect(builtin.map((f) => f.category).toSet().length, greaterThanOrEqualTo(6));
      // 首启= 中文优先 + 深度优先
      final cats = builtin.map((f) => f.category).toSet();
      expect(cats, containsAll(['综合新闻', '财经', '商业科技', '人工智能', '技术', '效率与数字生活', '科学科普']));
      // 可选推荐源保留其余全部（含原首启降级的旧频道 / 英文源）
      expect(kFeedPresets.length, 78);
      expect(kFeedPresets.where((f) => !f.builtin).length, 67);
      expect(kFeedPresets.where((f) => !f.builtin).map((f) => f.title), containsAll(['中新网国际', 'NPR News', 'IT之家', 'Aeon']));
      expect(kFeedPresets.map((f) => f.url).toSet().length, kFeedPresets.length);

      final first = await svc.feeds.seedDefaultSubscriptions();
      expect(first, kBuiltinFeeds.length);
      expect(await svc.feeds.seedDefaultSubscriptions(), 0, reason: '已写入过的源不重复入库');
      // setUp 里已有 1 个示例源 + 全部内置信源
      expect((await svc.feeds.listSubscriptions()).length, kBuiltinFeeds.length + 1);
    });

    test('v0.4 迁移会作废旧规则生成、且用户没动过的今日精选，并把文章状态复位', () async {
      final a = await addArticle('old', title: '旧规则挑出来的文章', topics: '{"1": 0.5}', status: ArticleStatus.delivered);
      await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
            date: dateKey(DateTime.now()),
            articleId: a,
            position: 1,
            reasonText: '旧理由',
            waterMark: WaterMark.reach,
            status: const Value(PickStatus.pending),
            createdAt: Value(DateTime.now()),
          ));
      await svc.migrateToV4IfNeeded();
      expect(await db.select(db.dailyPicks).get(), isEmpty);
      expect((await svc.articles.getArticle(a))!.status, ArticleStatus.scored);
      expect(await svc.kv.getBool(StateKeys.migrationV4), isTrue);
      // 第二次调用是空操作
      await svc.migrateToV4IfNeeded();
    });
  });
}