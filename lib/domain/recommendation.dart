import '../core/constants.dart';
import 'goal_intent.dart';
import 'interest_model.dart';
import 'text_utils.dart';

/// 推荐引擎的纯输入视图（与 Drift 解耦，便于单测）。
class ProfileView {
  final String stage;
  final String goal;
  final String depthPref;
  final List<String> dislikes;
  final List<String> knownDomains;

  /// v0.5：画像补充信息（选填）——职位 / 现状 / 期望 / 项目经历，同样参与目标理解与语义锚点。
  final String role;
  final String situation;
  final String expectation;
  final String projects;

  const ProfileView({
    this.stage = '',
    this.goal = '',
    this.depthPref = DepthTag.analysis,
    this.dislikes = const [],
    this.knownDomains = const [],
    this.role = '',
    this.situation = '',
    this.expectation = '',
    this.projects = '',
  });

  bool get isEmpty =>
      stage.isEmpty &&
      goal.isEmpty &&
      knownDomains.isEmpty &&
      dislikes.isEmpty &&
      role.isEmpty &&
      situation.isEmpty &&
      expectation.isEmpty &&
      projects.isEmpty;

  /// 画像补充信息的拼接文本（去空）
  String get extraText => [role, situation, expectation, projects].map((e) => e.trim()).where((e) => e.isNotEmpty).join('；');

  /// 参与「目标 → 主题组」理解的全部文本：显式目标 + 职位 / 期望 / 现状 / 项目
  String get intentText => [goal, expectation, role, situation, projects].map((e) => e.trim()).where((e) => e.isNotEmpty).join(' ');

  /// 推荐理由里引用的画像标签：优先用户写的目标，其次期望 / 项目 / 职位 / 现状
  String get goalLabel {
    for (final s in [goal, expectation, projects, role, situation]) {
      if (s.trim().isNotEmpty) return s.trim();
    }
    return '';
  }

  /// 送进端侧语义模型做「目标锚点」的文本：目标 + 期望 + 项目（补充信息别太长，各取片段）
  String get semanticGoalText {
    final parts = <String>[];
    for (final s in [goal, expectation, projects, role]) {
      final t = s.trim();
      if (t.isNotEmpty) parts.add(t.length > 80 ? t.substring(0, 80) : t);
    }
    return parts.join('；');
  }
}

class DomainView {
  final int id;
  final String name;
  final int waterLevel;
  final DateTime createdAt;

  const DomainView({required this.id, required this.name, required this.waterLevel, required this.createdAt});
}

class ArticleView {
  final int id;
  final int subscriptionId;
  final String sourceTitle;
  final String title;
  final String? summary;
  final String? plainText;
  final Map<int, double> topics;
  final String? depthTag;
  final DateTime? publishedAt;
  final DateTime fetchedAt;
  final DateTime? readAt;
  final String status;
  final int skipCount;

  /// 来源健康权重（v0.6 S2）：正常 1.0，降级 0.5，长期无更新 0.25；只降分，不放宽 ZPD。
  final double sourceWeight;

  const ArticleView({
    required this.id,
    required this.subscriptionId,
    required this.sourceTitle,
    required this.title,
    this.summary,
    this.plainText,
    this.topics = const {},
    this.depthTag,
    this.publishedAt,
    required this.fetchedAt,
    this.readAt,
    this.status = ArticleStatus.fetched,
    this.skipCount = 0,
    this.sourceWeight = 1.0,
  });

  /// 是否用户主动贴链接带入（v0.6 S3）
  bool get isUserImport => subscriptionId == kUserImportSubscriptionId;

  /// 是否内置离线内容包（v0.6 S4）
  bool get isOfflinePack => subscriptionId == kOfflinePackSubscriptionId;
}

/// 端侧语义匹配命中（v0.3；v0.4 起也支持「用户目标」锚点）。
class SemanticHit {
  /// 0–1，越大越像
  final double score;

  /// 最相似的那篇已读 / 收藏 / 高亮文章的标题；或（[goalAnchor] = true 时）用户目标文本
  final String relatedTitle;

  /// true = 命中的是「目标语义锚点」（和你想搞懂的事情意思相近），false = 和读过的文章相近
  final bool goalAnchor;

  const SemanticHit({required this.score, required this.relatedTitle, this.goalAnchor = false});
}

/// 领域详情「下一步建议读」
class Assessment {
  final int? domainId;
  final String? domainName;
  final double relevance;
  final int requiredLevel;
  final String zone; // 够得着 / 复习 / 太远 / 略挑战 / 过滤
  final double score; // 0..100
  final String? matchedDislike;

  /// 端侧语义相似度加分（0–1）与其理由（v0.3）
  final double semanticScore;
  final String? semanticReason;

  /// 目标命中度（0–1）与命中的目标扩展词（v0.4）
  final double goalScore;
  final List<String> goalHits;

  /// 阶段命中度（0–1）与命中的阶段关键词（v0.4）
  final double stageScore;
  final List<String> stageHits;

  const Assessment({
    this.domainId,
    this.domainName,
    required this.relevance,
    required this.requiredLevel,
    required this.zone,
    required this.score,
    this.matchedDislike,
    this.semanticScore = 0,
    this.semanticReason,
    this.goalScore = 0,
    this.goalHits = const [],
    this.stageScore = 0,
    this.stageHits = const [],
  });

  bool get isFiltered => zone == zoneFiltered;
}

const String zoneFiltered = '过滤';

/// 命中负向标签检测：只检查用户勾选的「不想看」标签。
String? detectDislike(ArticleView a, List<String> dislikes) {
  if (dislikes.isEmpty) return null;
  final text = '${a.title} ${a.summary ?? ''} ${excerpt(a.plainText, 1200)}';
  for (final tag in dislikes) {
    final kws = kDislikeKeywords[tag];
    if (kws == null) continue;
    if (matchedKeywords(text, kws).isNotEmpty) return tag;
  }
  return null;
}

/// 文章所需水位：按深度定基数，再按相关度微调。
int requiredLevelFor(String? depthTag, double relevance) {
  var level = DepthTag.baseLevel(depthTag);
  if (relevance >= 0.7) {
    level += 1;
  } else if (relevance > 0 && relevance < 0.35) {
    level -= 1;
  }
  return level.clamp(1, RuleConstants.maxWaterLevel);
}

/// 最近发展区判定
String zoneFor(int requiredLevel, int waterLevel) {
  if (requiredLevel <= waterLevel) return WaterMark.review;
  if (requiredLevel == waterLevel + 1) return WaterMark.reach;
  return CooldownZone.far;
}

int _depthDistance(String pref, String? tag) {
  final a = DepthTag.all.indexOf(pref);
  final b = DepthTag.all.indexOf(tag ?? DepthTag.analysis);
  if (a < 0 || b < 0) return 2;
  return (a - b).abs();
}

/// 对单篇文章做 ZPD 评估与打分（0–100）。
/// [interest] 为离线行为兴趣模型（v0.2）：来自本机阅读 / 高亮 / 笔记 / 收藏 / 跳过，不需要联网或 AI。
/// [semanticScore] / [semanticReason] 为端侧语义引擎（v0.3）：本地小模型算出的与你已读内容的相似度。
Assessment assessArticle(
  ArticleView a,
  ProfileView p,
  List<DomainView> domains, {
  DateTime? now,
  InterestModel? interest,
  double? semanticScore,
  String? semanticReason,
}) {
  final disliked = detectDislike(a, p.dislikes);
  if (disliked != null) {
    return Assessment(
      relevance: 0,
      requiredLevel: 1,
      zone: zoneFiltered,
      score: 0,
      matchedDislike: disliked,
    );
  }

  final n = now ?? DateTime.now();
  final domainById = {for (final d in domains) d.id: d};

  // 1. 选择主领域：相关度最高者；相关度相同时优先更接近用户水位的
  int? primaryId;
  double maxRel = 0;
  for (final e in a.topics.entries) {
    if (!domainById.containsKey(e.key)) continue;
    if (e.value > maxRel) {
      maxRel = e.value;
      primaryId = e.key;
    }
  }
  final domain = primaryId == null ? null : domainById[primaryId];

  final relevance = maxRel;
  final required = requiredLevelFor(a.depthTag, relevance);

  // v0.4：目标理解 —— 口语目标 → 主题组扩展词 → 在标题 / 摘要 / 正文里找命中
  // v0.5：画像补充信息（职位 / 现状 / 期望 / 项目）也一起参与，没写目标也能按画像挑
  final goalIntent = GoalIntent.of(p.intentText);
  final goalMatch = goalIntent.match(
    title: a.title,
    body: '${a.summary ?? ''} ${excerpt(a.plainText, 700)}',
  );
  final stageMatch = GoalIntent.matchStage(
    p.stage,
    title: a.title,
    body: '${a.summary ?? ''} ${excerpt(a.plainText, 500)}',
  );

  // v0.5.2（P2-28）：严格 ZPD 守门——只按「所需水位 vs 当前水位」分区。
  // 撤回 v0.4 的「目标命中越过冷却」与 v0.5 的「冷却激活即变略挑战」：
  // 目标强相关只影响同水位内的排序与理由，不得越级放行「太远」的文章；
  // 冷却池文章只有等对应领域水位涨到够得着（cooldown_service.processActivations）才会回到候选池，
  // 回到候选池后同样按实际水位重新判定复习 / 够得着。
  final zone = domain == null ? WaterMark.reach : zoneFor(required, domain.waterLevel);

  // 2. 打分
  double score = 0;
  if (domain == null) {
    score += 24;
  } else {
    switch (zone) {
      case WaterMark.reach:
        score += 46;
        break;
      case WaterMark.review:
        score += 32;
        break;
      case WaterMark.challenge:
        score += 22;
        break;
      default:
        score += 6;
    }
    score += relevance * 18;
    if (p.knownDomains.contains(domain.name)) score += 6;
  }
  // 目标（v0.4）：画像里最强的信号，最多 +34 分；阶段（如「在校学生」）最多 +10 分
  // v0.5.2：只影响同水位内的排序与理由，不改变分区（不越级）。
  score += goalMatch.score * 34;
  score += stageMatch.score * 10;

  // 离线行为兴趣（v0.2）：领域偏好 + 关键词重合
  if (interest != null && !interest.isEmpty) {
    if (domain != null) {
      final dw = (interest.domainWeights[domain.id] ?? 0).clamp(-1.8, 2.5).toDouble();
      score += dw * 5; // -9 ~ +12.5
    }
    final hits = interest.matchedKeywords(text: '${a.title} ${a.summary ?? ''} ${excerpt(a.plainText, 400)}', max: 4);
    if (hits.isNotEmpty) {
      var w = 0.0;
      for (final h in hits) {
        w += interest.keywordWeights[h] ?? 0;
      }
      score += w.clamp(0, 6.0) * 1.6; // 最多约 +9.6
    }
  }

  // 端侧语义小模型（v0.3）：和你最近读过 / 收藏 / 高亮的内容语义相近，最多 +8 分
  final sem = (semanticScore ?? 0).clamp(0.0, 1.0).toDouble();
  if (sem > 0) score += sem * 8;

  final dd = _depthDistance(p.depthPref, a.depthTag);
  if (dd == 0) {
    score += 8;
  } else if (dd == 1) {
    score += 3;
  } else {
    score -= 4;
  }

  final ts = a.publishedAt ?? a.fetchedAt;
  final ageHours = n.difference(ts).inHours;
  if (ageHours <= 24) {
    score += 8;
  } else if (ageHours <= 72) {
    score += 4;
  } else if (ageHours <= 24 * 7) {
    score += 1;
  }

  // v0.6 S2：源健康降权（连续失败 / 长期无更新不占推荐前排；只减分，不改变分区）
  if (a.sourceWeight < 1.0) {
    score += (a.sourceWeight - 1.0) * 16; // 降级 -8，长期无更新 -12
  }

  // v0.6 S3：用户主动贴链接带入的文章——同水位内优先于外部源；只加分，不放宽 ZPD 守门
  if (a.isUserImport) {
    score += 6;
  }

  if (a.skipCount > 0) score -= (a.skipCount * 6).clamp(0, 12);

  score = score.clamp(0, 100).toDouble();

  return Assessment(
    domainId: domain?.id,
    domainName: domain?.name,
    relevance: relevance,
    requiredLevel: required,
    zone: zone,
    score: score,
    semanticScore: sem,
    semanticReason: sem > 0 ? semanticReason : null,
    goalScore: goalMatch.score,
    goalHits: goalMatch.hits,
    stageScore: stageMatch.score,
    stageHits: stageMatch.hits,
  );
}

/// 今日流计划
class PlannedPick {
  final int articleId;
  final int position;
  final String waterMark;
  final String reasonText;
  final double score;
  final int? domainId;

  const PlannedPick({
    required this.articleId,
    required this.position,
    required this.waterMark,
    required this.reasonText,
    required this.score,
    this.domainId,
  });
}

/// 打分后建议转入冷却池的文章
class CooldownSuggestion {
  final int articleId;
  final String zone;
  final String reason;
  final int? domainId;
  final int levelAtEntry;

  const CooldownSuggestion({
    required this.articleId,
    required this.zone,
    required this.reason,
    this.domainId,
    this.levelAtEntry = 0,
  });
}

class DailyPlan {
  final List<PlannedPick> picks;
  final List<CooldownSuggestion> cooldownSuggestions;
  final Map<int, Assessment> assessments;

  const DailyPlan({required this.picks, required this.cooldownSuggestions, required this.assessments});
}

/// 生成每日精选（≤10 条，v0.5.2 恢复 ZPD 守门）：
/// - 只在水位内（复习）与水位 +1（够得着）里选；够得着优先（最多 6 条），其次复习补满；
/// - 同一领域最多 3 条；同领域内按分数降序；目标 / 阶段命中只影响同水位内排序；
/// - 太远（≥ 当前水位 +2）/ 命中负向标签的文章转入冷却池建议，不进入今日流；
///   冷却池文章只有等水位涨到够得着（`cooldown_service.processActivations`）才会回到候选池。
DailyPlan buildDailyPlan({
  required List<ArticleView> articles,
  required ProfileView profile,
  required List<DomainView> domains,
  required Set<int> activatedArticleIds,
  DateTime? now,
  int limit = RuleConstants.dailyPickLimit,
  InterestModel? interest,
  List<String> noteQuotes = const [],
  Map<int, String> readDomainNames = const {},
  Map<int, SemanticHit> semanticMatches = const {},
  // v0.5：滑到底加载更多用——排除已入列的，放宽单领域 / 单来源上限（不放宽水位门槛）
  Set<int> excludeArticleIds = const {},
  int? perDomainCapOverride,
  int? perSourceCapOverride,
}) {
  final n = now ?? DateTime.now();
  final assessments = <int, Assessment>{};
  final cooldown = <CooldownSuggestion>[];
  final eligible = <ArticleView>[];

  for (final a in articles) {
    if (excludeArticleIds.contains(a.id)) continue;
    if (a.readAt != null) continue;
    if (const {
      ArticleStatus.read,
      ArticleStatus.skipped,
      ArticleStatus.cooldown,
      ArticleStatus.expired,
      ArticleStatus.selectedToday,
      ArticleStatus.delivered,
      ArticleStatus.deferred,
    }.contains(a.status)) {
      continue;
    }
    final activated = activatedArticleIds.contains(a.id);
    if (a.status == ArticleStatus.activated) {
      // 已激活：水位已涨到够得着，回到候选池按实际水位重新评估（不额外开后门）
    } else if (!activated && !const {ArticleStatus.scored, ArticleStatus.fetched}.contains(a.status)) {
      continue;
    }
    final hit = semanticMatches[a.id];
    final assessment = assessArticle(
      a,
      profile,
      domains,
      now: n,
      interest: interest,
      semanticScore: hit?.score,
      semanticReason: hit == null
          ? null
          : (hit.goalAnchor
              ? '和你想搞懂的「${hit.relatedTitle}」意思相近'
              : '和你最近读过的《${hit.relatedTitle}》意思相近'),
    );
    assessments[a.id] = assessment;
    if (assessment.isFiltered) {
      cooldown.add(CooldownSuggestion(
        articleId: a.id,
        zone: CooldownZone.duplicate,
        reason: '命中负向标签：${assessment.matchedDislike}',
      ));
      continue;
    }
    if (assessment.zone == CooldownZone.far) {
      final d = domains.where((x) => x.id == assessment.domainId).firstOrNull;
      cooldown.add(CooldownSuggestion(
        articleId: a.id,
        zone: CooldownZone.far,
        reason: '超出当前水位：需要 Lv.${assessment.requiredLevel}，你在「${assessment.domainName}」Lv.${d?.waterLevel ?? 0}',
        domainId: assessment.domainId,
        levelAtEntry: d?.waterLevel ?? 0,
      ));
      continue;
    }
    eligible.add(a);
  }

  final reach = eligible.where((a) => assessments[a.id]!.zone == WaterMark.reach).toList()
    ..sort((x, y) => assessments[y.id]!.score.compareTo(assessments[x.id]!.score));
  final review = eligible.where((a) => assessments[a.id]!.zone == WaterMark.review).toList()
    ..sort((x, y) => assessments[y.id]!.score.compareTo(assessments[x.id]!.score));

  final picked = <ArticleView>[];
  final perDomain = <int?, int>{};
  final perSource = <int, int>{};
  // v0.4：来源多起来后（内置 26 个源），每个来源每天最多 2 条，避免同一家刷屏、内容重复；
  // 候选来源较少时逐级放宽（4–7 个源 → 3 条；2–3 个源 → 5 条；只有 1 个源不设上限），既尽量混排又不至于凑不满。
  final sourceCount = eligible.map((a) => a.subscriptionId).toSet().length;
  final perSourceCap = perSourceCapOverride ??
      (sourceCount >= 8
          ? RuleConstants.maxPicksPerSource
          : (sourceCount >= 4 ? 3 : (sourceCount >= 2 ? 5 : limit)));
  final domainCap = perDomainCapOverride ?? RuleConstants.maxPicksPerDomain;
  bool canTake(ArticleView a) {
    final d = assessments[a.id]!.domainId;
    if ((perDomain[d] ?? 0) >= domainCap) return false;
    return (perSource[a.subscriptionId] ?? 0) < perSourceCap;
  }

  void take(ArticleView a) {
    final d = assessments[a.id]!.domainId;
    perDomain[d] = (perDomain[d] ?? 0) + 1;
    perSource[a.subscriptionId] = (perSource[a.subscriptionId] ?? 0) + 1;
    picked.add(a);
  }

  // 多样化轮转：把列表按领域交错排列，避免同源刷屏
  List<ArticleView> interleave(List<ArticleView> list) {
    final buckets = <int?, List<ArticleView>>{};
    for (final a in list) {
      buckets.putIfAbsent(assessments[a.id]!.domainId, () => []).add(a);
    }
    final keys = buckets.keys.toList();
    final out = <ArticleView>[];
    var added = true;
    var idx = 0;
    while (added) {
      added = false;
      for (final k in keys) {
        final b = buckets[k]!;
        if (idx < b.length) {
          out.add(b[idx]);
          added = true;
        }
      }
      idx++;
    }
    return out;
  }

  final reachQueue = interleave(reach);
  final reviewQueue = interleave(review);

  // 1) 够得着，最多 6 条（「加载更多」页也按同样的配比，但放宽上限）
  final reachQuota = (limit * 0.6).floor().clamp(1, limit);
  for (final a in reachQueue) {
    if (picked.length >= reachQuota) break;
    if (canTake(a)) take(a);
  }
  // 2) 复习（至少给足空间），再轮流用够得着 / 复习补满；不再有「略挑战 / 扩展阅读」补位
  for (final a in reviewQueue) {
    if (picked.length >= limit) break;
    if (canTake(a)) take(a);
  }
  for (final a in [...reachQueue, ...reviewQueue]) {
    if (picked.length >= limit) break;
    if (picked.contains(a)) continue;
    if (canTake(a)) take(a);
  }

  // 排序：够得着 → 复习 → 略挑战；同标记内按分数
  int markOrder(String m) => m == WaterMark.reach ? 0 : (m == WaterMark.review ? 1 : 2);
  picked.sort((x, y) {
    final ax = assessments[x.id]!, ay = assessments[y.id]!;
    final c = markOrder(ax.zone).compareTo(markOrder(ay.zone));
    if (c != 0) return c;
    return ay.score.compareTo(ax.score);
  });

  final picks = <PlannedPick>[];
  for (var i = 0; i < picked.length; i++) {
    final a = picked[i];
    final as = assessments[a.id]!;
    picks.add(PlannedPick(
      articleId: a.id,
      position: i + 1,
      waterMark: as.zone,
      reasonText: heuristicReason(a, as, profile, noteQuotes: noteQuotes, readDomainNames: readDomainNames, interest: interest),
      score: as.score,
      domainId: as.domainId,
    ));
  }

  return DailyPlan(picks: picks, cooldownSuggestions: cooldown, assessments: assessments);
}

/// 无 AI 时的可解释理由：必须引用用户真实行为（已知领域 / 目标 / 笔记 / 阅读记录 / 离线兴趣），否则回退来源说明。
String heuristicReason(
  ArticleView a,
  Assessment as,
  ProfileView p, {
  List<String> noteQuotes = const [],
  Map<int, String> readDomainNames = const {},
  InterestModel? interest,
}) {
  // v0.6 S3：用户主动贴进来的文章，理由先说清来源，再引用画像
  if (a.isUserImport) {
    return _cap('你贴进来的文章（$kUserImportSourceTitle）：${as.domainName ?? a.sourceTitle} 相关，按水位加入精选');
  }
  // v0.6 S4：内置离线内容包补位，卡片上明确标注「内置内容」
  if (a.isOfflinePack) {
    return _cap('$kOfflinePackSourceTitle：外部内容不足时按当前水位补位（${as.domainName ?? '通识'}）');
  }
  // 1) 与用户笔记/高亮有重合
  if (noteQuotes.isNotEmpty) {
    final textTokens = tokenize('${a.title} ${a.summary ?? ''}');
    for (final q in noteQuotes) {
      final qTokens = tokenize(q);
      if (qTokens.isEmpty) continue;
      final overlap = qTokens.where(textTokens.contains).toList();
      if (overlap.isNotEmpty) {
        return _cap('你标注过「${_clip(q, 12)}」，这篇有呼应');
      }
    }
  }
  // 2) 端侧语义小模型：和读过的文章 / 你的目标意思相近（v0.3 起，纯离线）
  if (as.semanticReason != null && as.semanticReason!.isNotEmpty) {
    return _cap(as.semanticReason!);
  }
  // 3) 目标 / 画像补充信息（v0.4 起；v0.5 画像补充信息同样生效）：和你想搞懂的事情直接相关（口语目标 → 主题扩展词命中）
  if (as.goalScore >= RuleConstants.goalOverrideThreshold && p.goalLabel.isNotEmpty && as.goalHits.isNotEmpty) {
    final hits = as.goalHits.take(2).join('、');
    if (p.goal.trim().isNotEmpty) {
      return _cap('和你想搞懂的「${_clip(p.goal, 10)}」相关：讲到 $hits');
    }
    return _cap('结合你的画像「${_clip(p.goalLabel, 10)}」：讲到 $hits');
  }
  // 4) 阶段（v0.4）：例如「在校学生」适合看实习 / 校招 / 学习方法
  if (as.stageScore >= RuleConstants.goalOverrideThreshold && p.stage.trim().isNotEmpty && as.stageHits.isNotEmpty) {
    return _cap('适合「${_clip(p.stage, 8)}」现在读：讲到 ${as.stageHits.take(2).join('、')}');
  }
  // 5) 问卷中「已有基础」的领域
  if (as.domainName != null && p.knownDomains.contains(as.domainName)) {
    return _cap('你选了「${as.domainName}」作为有基础的领域');
  }
  // 6) 离线行为兴趣：与高亮 / 笔记 / 收藏里的关键词重合（v0.2，纯本地）
  if (interest != null && interest.keywordWeights.isNotEmpty) {
    final hits = interest.matchedKeywords(text: '${a.title} ${a.summary ?? ''} ${excerpt(a.plainText, 400)}', max: 1);
    if (hits.isNotEmpty) {
      final kw = hits.first;
      final shown = kw.length > 8 ? '${kw.substring(0, 8)}…' : kw;
      return _cap('你最近标注过「$shown」相关内容');
    }
  }
  // 5) 该领域有阅读 / 标注记录
  if (as.domainName != null) {
    final cnt = interest?.domainReadCounts[as.domainId] ?? 0;
    if (cnt >= 1) {
      return _cap('你在「${as.domainName}」已读过 $cnt 篇，这是下一步');
    }
    if (readDomainNames.containsKey(as.domainId)) {
      return _cap('你在「${as.domainName}」读过《${_clip(readDomainNames[as.domainId]!, 10)}》');
    }
  }
  // 6) 领域水位
  if (as.domainName != null) {
    return _cap('「${as.domainName}」正在你的${as.zone == WaterMark.review ? '复习区' : '发展区'}');
  }
  return _cap('来自你的订阅「${a.sourceTitle}」');
}

String _clip(String s, int max) {
  final clean = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= max) return clean;
  return '${clean.substring(0, max)}…';
}

String _cap(String s) {
  const max = 40;
  if (s.length <= max) return s;
  return '${s.substring(0, max - 1)}…';
}