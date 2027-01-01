import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/domain/interest_model.dart';
import 'package:relevant_to_me/domain/recommendation.dart';
import 'package:relevant_to_me/domain/text_utils.dart';

ArticleView _article({
  required int id,
  String title = '一篇关于 AI 治理的深度解读',
  String? summary,
  Map<int, double> topics = const {},
  String? depthTag = DepthTag.analysis,
  DateTime? publishedAt,
  String status = ArticleStatus.scored,
  int subscriptionId = 1,
}) {
  return ArticleView(
    id: id,
    subscriptionId: subscriptionId,
    sourceTitle: '测试源',
    title: title,
    summary: summary,
    plainText: '正文内容。',
    topics: topics,
    depthTag: depthTag,
    publishedAt: publishedAt ?? DateTime(2026, 12, 20),
    fetchedAt: DateTime(2026, 12, 24),
    status: status,
  );
}

void main() {
  final aiDomain = DomainView(id: 1, name: '人工智能', waterLevel: 2, createdAt: DateTime(2026, 9, 1));
  final bizDomain = DomainView(id: 2, name: '商业财经', waterLevel: 1, createdAt: DateTime(2026, 9, 1));
  final profile = ProfileView(
    stage: '业务骨干（3–8 年）',
    goal: '搞懂 AI 治理',
    depthPref: DepthTag.analysis,
    dislikes: const ['娱乐八卦'],
    knownDomains: const ['人工智能'],
  );

  group('requiredLevelFor 所需水位', () {
    test('深度基数：快讯 1 / 解读 2 / 长文 4', () {
      expect(requiredLevelFor(DepthTag.news, 0.5), 1);
      expect(requiredLevelFor(DepthTag.analysis, 0.5), 2);
      expect(requiredLevelFor(DepthTag.longform, 0.5), 4);
    });

    test('高相关度（≥0.7）+1，低相关度（0.1–0.35）-1，且不低于 1', () {
      expect(requiredLevelFor(DepthTag.analysis, 0.8), 3);
      expect(requiredLevelFor(DepthTag.analysis, 0.2), 1);
      expect(requiredLevelFor(DepthTag.news, 0.2), 1);
      expect(requiredLevelFor(DepthTag.longform, 0.75), 5);
    });
  });

  group('zoneFor 最近发展区', () {
    test('所需 ≤ 水位 → 复习', () => expect(zoneFor(2, 2), WaterMark.review));
    test('所需 = 水位 + 1 → 够得着', () => expect(zoneFor(3, 2), WaterMark.reach));
    test('所需 ≥ 水位 + 2 → 太远', () => expect(zoneFor(4, 2), CooldownZone.far));
  });

  group('assessArticle', () {
    test('解读 + 高相关：所需 Lv.3，在 Lv.2 领域里属于「够得着」', () {
      final a = _article(id: 1, topics: {1: 0.8});
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(as.isFiltered, isFalse);
      expect(as.domainId, 1);
      expect(as.domainName, '人工智能');
      expect(as.requiredLevel, 3);
      expect(as.zone, WaterMark.reach);
      expect(as.score, inInclusiveRange(0, 100));
    });

    test('快讯 + 相关度 0.5：所需 Lv.1，低于水位 → 复习', () {
      final a = _article(id: 2, topics: {1: 0.5}, depthTag: DepthTag.news);
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(as.requiredLevel, 1);
      expect(as.zone, WaterMark.review);
    });

    test('长文 + 高相关：所需 Lv.5，比水位高 3 级 → 太远', () {
      final a = _article(id: 3, topics: {1: 0.9}, depthTag: DepthTag.longform);
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(as.requiredLevel, 5);
      expect(as.zone, CooldownZone.far);
    });

    test('v0.5.2 恢复 ZPD 守门：冷却池激活的文章水位不够仍判「太远」，水位涨到够得着才按实际水位归区', () {
      final a = _article(id: 3, topics: {1: 0.9}, depthTag: DepthTag.longform, status: ArticleStatus.activated);
      // 领域仍是 Lv.2：长文 + 高相关需要 Lv.5 → 仍太远，不因为「冷却激活」就变成略挑战
      final stillFar = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(stillFar.zone, CooldownZone.far);
      // 水位涨到 Lv.4 后：所需 5 = 水位 +1 → 够得着（按实际水位归区）
      final risen = DomainView(id: 1, name: '人工智能', waterLevel: 4, createdAt: DateTime(2026, 9, 1));
      final nowReach = assessArticle(a, profile, [risen, bizDomain], now: DateTime(2026, 12, 25));
      expect(nowReach.zone, WaterMark.reach);
    });

    test('v0.5.2：目标强相关只加分，不得越级放行太远文章', () {
      final a = _article(id: 31, title: '大学生副业赚钱实操手册', topics: {1: 0.5}, depthTag: DepthTag.longform);
      final p = ProfileView(stage: '在校学生', goal: '想搞懂怎么挣到好多钱', depthPref: DepthTag.longform, knownDomains: const ['人工智能']);
      final as = assessArticle(a, p, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(as.requiredLevel, 4);
      expect(as.zone, CooldownZone.far); // Lv.2 领域 + 长文 → 太远，目标命中也不放行
      final plan = buildDailyPlan(articles: [a], profile: p, domains: [aiDomain, bizDomain], activatedArticleIds: const {}, now: DateTime(2026, 12, 25));
      expect(plan.picks, isEmpty);
      expect(plan.cooldownSuggestions.single.zone, CooldownZone.far);
    });

    test('命中负向标签 → 过滤（字段名不叫「禁止」）', () {
      final a = _article(id: 4, title: '娱乐圈八卦速递：某综艺录制现场', topics: {1: 0.8});
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(as.isFiltered, isTrue);
      expect(as.zone, zoneFiltered);
      expect(as.matchedDislike, '娱乐八卦');
      expect(as.score, 0);
    });

    test('未归入任何已知领域：默认按「够得着」处理并可被打分', () {
      final a = _article(id: 5, topics: {99: 0.8});
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      expect(as.domainId, isNull);
      expect(as.zone, WaterMark.reach);
      expect(as.score, greaterThan(0));
    });
  });

  group('buildDailyPlan 每日精选配额', () {
    final now = DateTime(2026, 12, 25, 8);

    test('太远 / 负向标签文章不进今日流，转为冷却建议', () {
      final far = _article(id: 1, topics: {1: 0.9}, depthTag: DepthTag.longform);
      final dislike = _article(id: 2, title: '娱乐圈八卦速递', topics: {1: 0.8});
      final ok = _article(id: 3, topics: {1: 0.6});
      final plan = buildDailyPlan(articles: [far, dislike, ok], profile: profile, domains: [aiDomain, bizDomain], activatedArticleIds: const {}, now: now);
      expect(plan.picks.map((p) => p.articleId), [3]);
      expect(plan.cooldownSuggestions.map((c) => c.articleId).toSet(), {1, 2});
      final farSug = plan.cooldownSuggestions.firstWhere((c) => c.articleId == 1);
      expect(farSug.zone, CooldownZone.far);
      expect(farSug.levelAtEntry, 2);
      expect(farSug.reason, contains('需要 Lv.5'));
    });

    test('同一领域最多 3 条；总数不超过 10；够得着不超过 6', () {
      final arts = <ArticleView>[];
      // 领域 1（Lv.2）：够得着 = 解读 + 高相关（0.8 → 所需 3）
      for (var i = 1; i <= 8; i++) {
        arts.add(_article(id: i, topics: {1: 0.8}, depthTag: DepthTag.analysis));
      }
      // 领域 2（Lv.1）：够得着 = 解读 + 相关度 0.5（所需 2）
      for (var i = 9; i <= 18; i++) {
        arts.add(_article(id: i, topics: {2: 0.5}, depthTag: DepthTag.analysis));
      }
      // 领域 1 的复习：快讯 + 相关度 0.5（所需 1 ≤ 2）
      for (var i = 19; i <= 24; i++) {
        arts.add(_article(id: i, topics: {1: 0.5}, depthTag: DepthTag.news));
      }
      final plan = buildDailyPlan(articles: arts, profile: profile, domains: [aiDomain, bizDomain], activatedArticleIds: const {}, now: now);
      expect(plan.picks.length, lessThanOrEqualTo(RuleConstants.dailyPickLimit));
      expect(plan.picks.length, greaterThan(0));
      final perDomain = <int?, int>{};
      for (final p in plan.picks) {
        final d = plan.assessments[p.articleId]!.domainId;
        perDomain[d] = (perDomain[d] ?? 0) + 1;
      }
      expect(perDomain.values.every((n) => n <= RuleConstants.maxPicksPerDomain), isTrue);
      final reachCount = plan.picks.where((p) => p.waterMark == WaterMark.reach).length;
      expect(reachCount, lessThanOrEqualTo(6));
      // 排序：够得着在复习之前
      final marks = plan.picks.map((p) => p.waterMark).toList();
      expect(marks.indexOf(WaterMark.review) == -1 || marks.indexOf(WaterMark.reach) < marks.indexOf(WaterMark.review), isTrue);
    });

    test('v0.5.2 恢复守门后：冷却池文章（含已激活）不到水位不进今日精选，水位涨到够得着后才出现', () {
      final normal = [
        _article(id: 1, topics: {1: 0.6}, depthTag: DepthTag.news), // 复习
        _article(id: 2, topics: {1: 0.6}, depthTag: DepthTag.news),
        _article(id: 3, topics: {1: 0.6}, depthTag: DepthTag.news),
      ];
      final farA = _article(id: 10, topics: {1: 0.9}, depthTag: DepthTag.longform); // 所需 5，太远
      final farB = _article(id: 11, topics: {1: 0.9}, depthTag: DepthTag.longform, status: ArticleStatus.activated);
      final farC = _article(id: 12, topics: {2: 0.9}, depthTag: DepthTag.longform, status: ArticleStatus.activated);
      final plan = buildDailyPlan(
        articles: [...normal, farA, farB, farC],
        profile: profile,
        domains: [aiDomain, bizDomain],
        activatedArticleIds: {10, 11, 12},
        now: now,
      );
      // 不论是否激活，水位不够都不出现
      expect(plan.picks.where((p) => p.waterMark == WaterMark.challenge), isEmpty);
      expect(plan.picks.map((p) => p.articleId).toSet(), {1, 2, 3});
      // 水位涨到 Lv.4 后，原本太远的 farB（所需 5 = 4 + 1）才作为「够得着」出现
      final risenAi = DomainView(id: 1, name: '人工智能', waterLevel: 4, createdAt: DateTime(2026, 9, 1));
      final after = buildDailyPlan(
        articles: [farB],
        profile: profile,
        domains: [risenAi, bizDomain],
        activatedArticleIds: {11},
        now: now,
      );
      expect(after.picks.single.articleId, 11);
      expect(after.picks.single.waterMark, WaterMark.reach);
      expect(after.assessments[11]!.zone, isNot(CooldownZone.far));
    });
  });

  group('heuristicReason 可解释理由', () {
    test('优先引用用户笔记，且不超过 40 字', () {
      final a = _article(id: 1, title: 'AI 治理与公共信任', summary: '讨论算法透明度');
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      final reason = heuristicReason(a, as, profile, noteQuotes: ['算法透明度决定公共信任']);
      expect(reason, contains('你标注过'));
      expect(reason.length, lessThanOrEqualTo(40));
    });

    test('没有笔记时引用「已有基础」的领域', () {
      final a = _article(id: 1, topics: {1: 0.8});
      final as = assessArticle(a, profile, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      final reason = heuristicReason(a, as, profile);
      expect(reason, contains('人工智能'));
      expect(reason.length, lessThanOrEqualTo(40));
    });

    test('既无领域也无目标时回退来源说明', () {
      final a = _article(id: 1, topics: {99: 0.8}, title: '量子计算新进展');
      final empty = ProfileView(stage: '', goal: '', depthPref: DepthTag.analysis);
      final as = assessArticle(a, empty, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      final reason = heuristicReason(a, as, empty);
      expect(reason, contains('测试源'));
      expect(reason.length, lessThanOrEqualTo(40));
    });
  });

  group('v0.2 离线兴趣模型接入（interest）', () {
    test('高亮关键词命中：同分文章被加分，理由引用标注词', () {
      final a = _article(id: 1, title: '智能体如何改变工作流', summary: '从大模型到智能体');
      final empty = ProfileView(stage: '', goal: '', depthPref: DepthTag.analysis);
      final base = assessArticle(a, empty, [aiDomain, bizDomain], now: DateTime(2026, 12, 25));
      final interest = InterestModel(
        domainWeights: const {1: 2.0},
        keywordWeights: {for (final t in tokenize('智能体改变工作流')) t: 2.0},
        domainReadCounts: const {1: 3},
      );
      final boosted = assessArticle(a, empty, [aiDomain, bizDomain], now: DateTime(2026, 12, 25), interest: interest);
      expect(boosted.score, greaterThan(base.score));
      final reason = heuristicReason(a, boosted, empty, interest: interest);
      expect(reason, contains('你最近标注过'));
      expect(reason.length, lessThanOrEqualTo(40));
    });

    test('领域兴趣：读过 N 篇后理由变成「已读过 N 篇，这是下一步」', () {
      final a = _article(id: 2, title: '新能源电动车产业观察', topics: {2: 0.5});
      final empty = ProfileView(stage: '', goal: '', depthPref: DepthTag.analysis);
      final interest = InterestModel(domainWeights: const {2: 1.6}, domainReadCounts: const {2: 4});
      final as = assessArticle(a, empty, [aiDomain, bizDomain], now: DateTime(2026, 12, 25), interest: interest);
      final reason = heuristicReason(a, as, empty, interest: interest);
      expect(reason, contains('商业财经'));
      expect(reason, contains('4 篇'));
      expect(reason.length, lessThanOrEqualTo(40));
    });

    test('buildDailyPlan 透传 interest：偏好领域的高分文章排在同水位文章前面', () {
      final now = DateTime(2026, 12, 25, 8);
      final aiA = _article(id: 1, topics: {1: 0.8}, title: '人工智能深度解读');
      final bizA = _article(id: 2, topics: {2: 0.5}, title: '商业财经深度解读');
      final interest = InterestModel(domainWeights: const {2: 2.5}, domainReadCounts: const {2: 5});
      final plan = buildDailyPlan(
        articles: [aiA, bizA],
        profile: ProfileView(stage: '', goal: '', depthPref: DepthTag.analysis),
        domains: [aiDomain, bizDomain],
        activatedArticleIds: const {},
        now: now,
        interest: interest,
      );
      expect(plan.picks.map((p) => p.articleId).toList(), [2, 1]);
      expect(plan.picks.first.reasonText, contains('商业财经'));
      expect(plan.assessments[2]!.score, greaterThan(plan.assessments[1]!.score));
    });
  });
}