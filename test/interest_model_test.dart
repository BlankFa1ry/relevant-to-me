import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/domain/interest_model.dart';
import 'package:relevant_to_me/domain/text_utils.dart';

/// v0.2 离线个性化引擎：行为兴趣模型的纯单测（不联网、不调 AI、不碰数据库）。
void main() {
  final now = DateTime(2026, 12, 26, 12);

  group('buildInterestModel 领域权重', () {
    test('极性：高亮(+2) > 收藏(+1.5) > 阅读(+1)，跳过(-0.8)为负；相关度 < 0.3 的领域不计', () {
      final model = buildInterestModel([
        InterestEvent(kind: InterestWeights.highlight, at: now, topics: const {1: 0.8, 2: 0.2}, tokens: tokenize('智能体')),
        InterestEvent(kind: InterestWeights.favorite, at: now.subtract(const Duration(days: 3)), topics: const {1: 1.0}, tokens: tokenize('芯片')),
        InterestEvent(kind: InterestWeights.read, at: now.subtract(const Duration(days: 21)), topics: const {3: 0.5}),
        InterestEvent(kind: InterestWeights.skip, at: now, topics: const {1: 0.5}),
      ], now: now);

      // 领域 1 = 2*0.8 + 1.5*1.0*0.5^(3/21) - 0.8*0.5
      expect(model.domainWeights[1], closeTo(2.56, 0.03));
      // 相关度 0.2 < 0.3 的领域 2 不出现
      expect(model.domainWeights.containsKey(2), isFalse);
      // 21 天前的一次阅读：1 * 0.5(时间) * 0.5(相关度) = 0.25
      expect(model.domainWeights[3], closeTo(0.25, 0.01));
    });

    test('时间衰减：半衰期 21 天，21 天前的事件权重正好减半', () {
      final model = buildInterestModel([
        InterestEvent(kind: InterestWeights.highlight, at: now.subtract(const Duration(days: 21)), topics: const {1: 1.0}),
        InterestEvent(kind: InterestWeights.highlight, at: now.subtract(const Duration(days: 42)), topics: const {2: 1.0}),
      ], now: now);
      expect(model.domainWeights[1], closeTo(1.0, 0.01));
      expect(model.domainWeights[2], closeTo(0.5, 0.01));
    });

    test('权重被夹在 -2.5 ~ 3.5 之间，极小权重被丢弃', () {
      final model = buildInterestModel([
        for (var i = 0; i < 6; i++) InterestEvent(kind: InterestWeights.highlight, at: now, topics: const {1: 1.0}),
        for (var i = 0; i < 12; i++) InterestEvent(kind: InterestWeights.skip, at: now, topics: const {2: 1.0}),
        // 很弱的一次跳过：-0.8 * 0.5(时间) * 0.35(相关度) = -0.14，绝对值 < 0.15 → 丢弃
        InterestEvent(kind: InterestWeights.skip, at: now.subtract(const Duration(days: 21)), topics: const {3: 0.35}),
      ], now: now);
      expect(model.domainWeights[1], 3.5);
      expect(model.domainWeights[2], -2.5);
      expect(model.domainWeights.containsKey(3), isFalse);
    });
  });

  group('buildInterestModel 关键词与阅读计数', () {
    test('关键词只来自强正向事件（高亮 / 收藏），阅读不带词；低权重与过旧词被过滤', () {
      final model = buildInterestModel([
        InterestEvent(kind: InterestWeights.highlight, at: now, topics: const {1: 0.8}, tokens: tokenize('智能体')),
        InterestEvent(kind: InterestWeights.read, at: now, topics: const {1: 0.8}, tokens: tokenize('随便看看')),
        // 100 天前的高亮：2 * 0.5^(100/21) ≈ 0.074 → 低于 0.25 被过滤
        InterestEvent(kind: InterestWeights.highlight, at: now.subtract(const Duration(days: 100)), topics: const {1: 0.8}, tokens: tokenize('遗忘词')),
      ], now: now);

      expect(model.keywordWeights['智能'], closeTo(2.0, 0.01));
      expect(model.keywordWeights['能体'], closeTo(2.0, 0.01));
      expect(model.keywordWeights.containsKey('随便'), isFalse);
      expect(model.keywordWeights.containsKey('遗忘'), isFalse);
      expect(model.keywordWeights.keys.every((k) => model.keywordWeights[k]! > 0.25), isTrue);
    });

    test('matchedKeywords 按权重降序返回命中词，且最多 max 个', () {
      final model = InterestModel(keywordWeights: const {'智能': 2.0, '能体': 1.2, '芯片': 0.9, '很弱的词': 0.15});
      final hits = model.matchedKeywords(text: '智能体的芯片与很弱的词', max: 2);
      expect(hits, ['智能', '能体']);
      expect(model.matchedKeywords(text: '完全没有关系的句子'), isEmpty);
    });

    test('领域阅读计数只统计正向事件的主领域（相关度最高的那个）', () {
      final model = buildInterestModel([
        InterestEvent(kind: InterestWeights.read, at: now, topics: const {1: 0.4, 2: 0.9}),
        InterestEvent(kind: InterestWeights.highlight, at: now, topics: const {2: 0.8}, tokens: tokenize('智能体')),
        InterestEvent(kind: InterestWeights.skip, at: now, topics: const {1: 0.9}),
      ], now: now);
      expect(model.domainReadCounts[2], 2);
      expect(model.domainReadCounts.containsKey(1), isFalse);
    });

    test('没有事件时模型为空', () {
      final model = buildInterestModel(const [], now: now);
      expect(model.isEmpty, isTrue);
      expect(model.domainWeights, isEmpty);
      expect(model.keywordWeights, isEmpty);
    });
  });
}