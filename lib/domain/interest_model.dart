import 'dart:math' as math;

import 'text_utils.dart';

/// 离线兴趣模型的输入事件（由本地数据库派生，纯数据、可单测）。
class InterestEvent {
  final String kind;
  final DateTime at;
  final Map<int, double> topics;
  final Set<String> tokens;

  const InterestEvent({required this.kind, required this.at, this.topics = const {}, this.tokens = const {}});
}

class InterestWeights {
  /// 打开 / 读完一篇
  static const read = 'read';

  /// 高亮或写了笔记（强正向）
  static const highlight = 'highlight';

  /// 收藏（正向）
  static const favorite = 'favorite';

  /// 不感兴趣 / 太难（弱负向）
  static const skip = 'skip';
}

/// 离线兴趣模型：只用本机行为（阅读、高亮、笔记、收藏、跳过）算出的领域偏好与关键词偏好。
/// 不联网、不调 AI，是「本地个性化引擎」的第二层：让排序随你的真实行为慢慢偏移。
class InterestModel {
  /// 领域 id → 偏好权重（正=更关注，负=在回避；范围约 -2.5 ~ 3.5）
  final Map<int, double> domainWeights;

  /// 关键词（来自高亮 / 笔记 / 收藏文章的标题与摘录）→ 偏好权重
  final Map<String, double> keywordWeights;

  /// 领域 id → 已读 / 标注过的篇数（用于理由文案）
  final Map<int, int> domainReadCounts;

  const InterestModel({
    this.domainWeights = const {},
    this.keywordWeights = const {},
    this.domainReadCounts = const {},
  });

  static const empty = InterestModel();

  bool get isEmpty => domainWeights.isEmpty && keywordWeights.isEmpty;

  /// 文章文本与「高亮 / 笔记里的关键词」的重合（按权重降序，最多 [max] 个）
  List<String> matchedKeywords({required String text, int max = 3}) {
    if (keywordWeights.isEmpty) return const [];
    final toks = tokenize(text);
    final hits = <String>[];
    for (final t in toks) {
      final w = keywordWeights[t];
      if (w != null && w > 0.2) hits.add(t);
    }
    hits.sort((a, b) => keywordWeights[b]!.compareTo(keywordWeights[a]!));
    return hits.take(max).toList();
  }
}

double _polarity(String kind) {
  switch (kind) {
    case InterestWeights.read:
      return 1.0;
    case InterestWeights.highlight:
      return 2.0;
    case InterestWeights.favorite:
      return 1.5;
    case InterestWeights.skip:
      return -0.8;
    default:
      return 0;
  }
}

/// 由事件流计算兴趣模型：越近的行为权重越高（半衰期 [halfLifeDays] 天）。
///
/// - 领域权重：事件强度 × 领域相关度 × 时间衰减累加；
/// - 关键词权重：只从「强正向」事件（高亮 / 笔记 / 收藏）的 tokens 里累计，避免泛泛浏览把词表冲淡；
/// - 领域阅读计数：高亮 / 笔记 / 阅读计入，用于「你在 X 已读过 N 篇」这类理由。
InterestModel buildInterestModel(Iterable<InterestEvent> events, {DateTime? now, int halfLifeDays = 21}) {
  final n = now ?? DateTime.now();
  final domain = <int, double>{};
  final keywords = <String, double>{};
  final counts = <int, int>{};

  for (final e in events) {
    final pol = _polarity(e.kind);
    if (pol == 0) continue;
    final ageDays = n.difference(e.at).inHours / 24.0;
    final safeAge = ageDays < 0 ? 0.0 : ageDays;
    final decay = math.pow(0.5, safeAge / halfLifeDays).toDouble();
    final w = pol * decay;

    int? mainDomain;
    double mainRel = 0;
    e.topics.forEach((id, rel) {
      if (rel < 0.3) return;
      domain[id] = (domain[id] ?? 0) + w * rel;
      if (rel > mainRel) {
        mainRel = rel;
        mainDomain = id;
      }
    });
    if (pol > 0 && mainDomain != null) {
      counts[mainDomain!] = (counts[mainDomain!] ?? 0) + 1;
    }
    if (pol > 0 && e.kind != InterestWeights.read) {
      for (final t in e.tokens) {
        keywords[t] = (keywords[t] ?? 0) + w;
      }
    }
  }

  final domOut = <int, double>{};
  domain.forEach((id, v) {
    if (v.abs() < 0.15) return;
    domOut[id] = double.parse(v.clamp(-2.5, 3.5).toStringAsFixed(2));
  });

  final sortedKw = keywords.entries.where((e) => e.value > 0.25).toList()..sort((a, b) => b.value.compareTo(a.value));
  final kwOut = <String, double>{};
  for (final e in sortedKw.take(60)) {
    kwOut[e.key] = double.parse(e.value.toStringAsFixed(2));
  }

  return InterestModel(domainWeights: domOut, keywordWeights: kwOut, domainReadCounts: counts);
}