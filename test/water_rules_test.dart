import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/domain/water_rules.dart';

WaterLogView _log(String trigger, DateTime at, {int oldLevel = 0, int newLevel = 0}) =>
    WaterLogView(oldLevel: oldLevel, newLevel: newLevel, triggerType: trigger, createdAt: at);

void main() {
  // 2026-12-21 是周一
  final monday = DateTime(2026, 12, 21, 9);
  final tue = DateTime(2026, 12, 22, 10);
  final wed = DateTime(2026, 12, 23, 10);
  final thu = DateTime(2026, 12, 24, 10);
  final fri = DateTime(2026, 12, 25, 10);
  final nextMonday = DateTime(2026, 12, 28, 10);

  group('evaluateWaterAfterEvidence 水位升级规则', () {
    test('连续 3 条「懂」类证据 → 水位 +1', () {
      final history = [
        _log(TriggerType.readSuccess, monday),
        _log(TriggerType.highlightUnderstood, tue),
      ];
      final next = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 0,
        triggerType: TriggerType.readSuccess,
        now: wed,
      );
      expect(next, 1);
    });

    test('连续不足 3 条不升级', () {
      final history = [_log(TriggerType.readSuccess, monday)];
      final next = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 0,
        triggerType: TriggerType.highlightUnderstood,
        now: tue,
      );
      expect(next, 0);
    });

    test('非「懂」类证据不触发升级，并会打断连续计数', () {
      final history = [
        _log(TriggerType.readSuccess, monday),
        _log(TriggerType.highlightBlurry, tue),
      ];
      expect(currentStrongStreak(history), 0);
      final next = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 0,
        triggerType: TriggerType.readSuccess,
        now: wed,
      );
      expect(next, 0);
      expect(currentStrongStreak([...history, _log(TriggerType.readSuccess, wed)]), 1);
    });

    test('「太难」不会降低水位', () {
      final history = [
        _log(TriggerType.readSuccess, monday),
        _log(TriggerType.highlightUnderstood, tue),
      ];
      final next = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 3,
        triggerType: TriggerType.skipTooHard,
        now: wed,
      );
      expect(next, 3);
    });

    test('同一自然周最多 +1；跨周后下一条「懂」类证据再升级', () {
      // 本周一已经完成一次升级（Lv.1 → Lv.2）
      final history = [
        _log(TriggerType.readSuccess, monday, newLevel: 1),
        _log(TriggerType.readSuccess, monday.add(const Duration(hours: 1))),
        _log(TriggerType.highlightUnderstood, monday.add(const Duration(hours: 2)), oldLevel: 1, newLevel: 2),
        _log(TriggerType.readSuccess, wed, oldLevel: 2, newLevel: 2),
        _log(TriggerType.readSuccess, thu, oldLevel: 2, newLevel: 2),
      ];
      // 本周五：连续段已有 2 条 + 本次 = 3，但当周已升级 → 保持
      final sameWeek = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 2,
        triggerType: TriggerType.highlightUnderstood,
        now: fri,
      );
      expect(sameWeek, 2);
      expect(leveledUpThisWeek(history, fri), isTrue);
      // 下周一：跨周了，连续段仍累计着 → 升级
      final nextWeek = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 2,
        triggerType: TriggerType.readSuccess,
        now: nextMonday,
      );
      expect(nextWeek, 3);
      expect(leveledUpThisWeek(history, nextMonday), isFalse);
    });

    test('手动校准打断连续段，但不占用本周升级次数', () {
      final history = [
        _log(TriggerType.readSuccess, monday),
        _log(TriggerType.readSuccess, monday.add(const Duration(hours: 1))),
        _log(TriggerType.manual, tue, oldLevel: 1, newLevel: 2),
        _log(TriggerType.readSuccess, wed, oldLevel: 2, newLevel: 2),
        _log(TriggerType.highlightUnderstood, thu, oldLevel: 2, newLevel: 2),
      ];
      // 手动校准之后的连续段：wed、thu 两条，本次是第 3 条
      expect(currentStrongStreak(history), 2);
      final next = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: 2,
        triggerType: TriggerType.readSuccess,
        now: fri,
      );
      expect(next, 3);
    });

    test('水位上限为 5', () {
      final history = [
        _log(TriggerType.readSuccess, monday),
        _log(TriggerType.readSuccess, tue),
      ];
      final next = evaluateWaterAfterEvidence(
        history: history,
        currentLevel: RuleConstants.maxWaterLevel,
        triggerType: TriggerType.readSuccess,
        now: wed,
      );
      expect(next, RuleConstants.maxWaterLevel);
    });
  });

  group('waterLevelSeries 按天回溯水位序列', () {
    test('升级发生前的天数回到旧水位', () {
      final now = DateTime(2026, 12, 25, 12);
      final logs = [
        // 两天前从 Lv.1 升到 Lv.2
        _log(TriggerType.readSuccess, DateTime(2026, 12, 23, 15), oldLevel: 1, newLevel: 2),
      ];
      final series = waterLevelSeries(currentLevel: 2, logs: logs, now: now, days: 7);
      expect(series.length, 7);
      // 12-19、12-20、12-21、12-22 这四天结束时都是 Lv.1
      expect(series.sublist(0, 4), [1, 1, 1, 1]);
      // 12-23 升级，之后都是 Lv.2
      expect(series.sublist(4), [2, 2, 2]);
      expect(series.last, 2);
    });

    test('无日志时每天都是当前水位', () {
      final series = waterLevelSeries(currentLevel: 3, logs: const [], now: DateTime(2026, 12, 25), days: 7);
      expect(series, everyElement(3));
    });
  });

  test('evidenceCountSince 只统计 since 之后的证据', () {
    final logs = [
      _log(TriggerType.readSuccess, monday),
      _log(TriggerType.readSuccess, wed),
    ];
    expect(evidenceCountSince(logs, tue), 1);
    expect(evidenceCountSince(logs, monday), 2);
  });
}