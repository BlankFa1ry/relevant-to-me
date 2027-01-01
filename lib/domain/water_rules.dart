import '../core/constants.dart';
import '../core/utils.dart';

/// 水位日志的纯数据视图（与 Drift 解耦，便于单测）。
class WaterLogView {
  final int oldLevel;
  final int newLevel;
  final String triggerType;
  final DateTime createdAt;

  /// 证据引用（如 `article:12`）；v0.5.2 起用于「至少 2 篇不同文章太难」的判定。
  final List<String> refs;

  const WaterLogView({
    required this.oldLevel,
    required this.newLevel,
    required this.triggerType,
    required this.createdAt,
    this.refs = const [],
  });

  int get delta => newLevel - oldLevel;
}

/// v0.5.2（P2-28）：动态初始水位规则（纯函数，便于单测）。
/// 自动识别领域的起步水位 = 1（基础）
/// + 阶段：业务骨干（3–8 年）/ 团队·业务负责人 → +1（默认对行业解读有基础）
/// + 问卷「深度偏好」：解读 +1；长文 +2；快讯 +0
/// 上限 Lv.3：绝不直接给到 Lv.4/5，长文（需 Lv.4–5）仍受 ZPD 守门，只在水位+1以内放行。
/// 目标强相关不抬高初始水位，只影响同水位内的排序与理由。
int initialAutoDomainLevel({required String stage, required String depthPref}) {
  var level = RuleConstants.defaultLevelAutoDomain;
  final s = stage.trim();
  if (s.startsWith('业务骨干') || s.startsWith('团队')) level += 1;
  if (depthPref == DepthTag.analysis) {
    level += 1;
  } else if (depthPref == DepthTag.longform) {
    level += 2;
  }
  return level.clamp(RuleConstants.defaultLevelAutoDomain, RuleConstants.maxAutoDomainInitialLevel);
}

/// v0.5.2（P2-29）：负向证据是否触发自动下降（-1 级，退半档）。
/// 规则：
/// - 触发：① 同一领域近 30 天内连续 3 次 `skip_too_hard` 且覆盖至少 2 篇不同文章；
///   ② `highlight_not_read` 连续 2 次且近 14 天无「懂」类证据；
/// - 防抖：每次只降 1 级；7 天内最多降 1 次；降后 14 天冷静期；手动校准后 7 天冻结自动下降。
/// 返回 null 表示不降；否则返回降级原因（用于测试与日志）。
String? downgradeReason({
  required List<WaterLogView> history,
  required int currentLevel,
  required String triggerType,
  required DateTime now,
  List<String> currentRefs = const [],
  bool forced = false,
}) {
  if (currentLevel <= RuleConstants.minWaterLevel) return null;
  final minFreeze = now.subtract(const Duration(days: RuleConstants.downgradeManualFreezeDays));
  for (final h in history) {
    if (h.triggerType == TriggerType.manual && !h.createdAt.isBefore(minFreeze)) return null;
  }
  final cooldown = now.subtract(const Duration(days: RuleConstants.downgradeCooldownDays));
  for (final h in history) {
    if (h.newLevel < h.oldLevel && !h.createdAt.isBefore(cooldown)) return null;
  }
  if (forced) return '手动触发降级（delta=-1）';

  if (triggerType == TriggerType.skipTooHard) {
    final window = now.subtract(const Duration(days: RuleConstants.downgradeSkipWindowDays));
    var streak = 1;
    final refs = <String>{...currentRefs};
    for (var i = history.length - 1; i >= 0; i--) {
      final h = history[i];
      if (h.triggerType != TriggerType.skipTooHard) break;
      if (h.createdAt.isBefore(window)) break;
      streak++;
      refs.addAll(h.refs);
    }
    if (streak >= RuleConstants.downgradeSkipStreak && refs.length >= RuleConstants.downgradeSkipDistinctArticles) {
      return '近 30 天连续 $streak 次「太难」且覆盖 ${refs.length} 篇不同文章 → 自动下降 1 级';
    }
    return null;
  }
  if (triggerType == TriggerType.highlightNotRead) {
    var streak = 1;
    final window = now.subtract(const Duration(days: RuleConstants.downgradeNotReadNoStrongDays));
    for (var i = history.length - 1; i >= 0; i--) {
      final h = history[i];
      if (h.triggerType != TriggerType.highlightNotRead) break;
      if (h.createdAt.isBefore(window)) break;
      streak++;
    }
    if (streak < RuleConstants.downgradeNotReadStreak) return null;
    final strong = history.any((h) => TriggerType.strong.contains(h.triggerType) && !h.createdAt.isBefore(window));
    if (strong) return null;
    return '连续 $streak 次「没读过」且近 14 天无「懂」类证据 → 自动下降 1 级';
  }
  return null;
}

/// 在已有历史（按时间升序）基础上追加一条 [triggerType] 证据后，应得到的新水位。
///
/// 规则（§6.4）：
/// - 「懂」类证据（read_success / highlight_confirmed_understood）连续 3 条 → +1，上限 5；
/// - 其它证据或手动校准会打断连续计数；
/// - 每个领域每个自然周（周一起算）最多 +1（防抖）；
/// - 达到 3 条但当周已升级时不降级、不清零，下一次「懂」类证据到来时（跨周后）再升级。
int evaluateWaterAfterEvidence({
  required List<WaterLogView> history,
  required int currentLevel,
  required String triggerType,
  required DateTime now,
  List<String> currentRefs = const [],
  bool forceDowngrade = false,
}) {
  // v0.5.2（P2-29）：负向证据 / 手动触发自动下降
  if (forceDowngrade || triggerType == TriggerType.skipTooHard || triggerType == TriggerType.highlightNotRead) {
    final why = downgradeReason(
      history: history,
      currentLevel: currentLevel,
      triggerType: triggerType,
      now: now,
      currentRefs: currentRefs,
      forced: forceDowngrade,
    );
    if (why != null) return (currentLevel - 1).clamp(RuleConstants.minWaterLevel, RuleConstants.maxWaterLevel);
    return currentLevel;
  }
  if (currentLevel >= RuleConstants.maxWaterLevel) return currentLevel;
  if (!TriggerType.strong.contains(triggerType)) return currentLevel;

  // 当前「连续段」= 最近一次等级变化之后的日志
  var lastChangeIdx = -1;
  for (var i = history.length - 1; i >= 0; i--) {
    if (history[i].newLevel != history[i].oldLevel) {
      lastChangeIdx = i;
      break;
    }
  }
  var streak = 0;
  for (var i = lastChangeIdx + 1; i < history.length; i++) {
    final h = history[i];
    if (h.newLevel != h.oldLevel) {
      streak = 0;
    } else if (TriggerType.strong.contains(h.triggerType)) {
      streak++;
    } else {
      streak = 0;
    }
  }
  streak++; // 本次证据

  if (streak < RuleConstants.strongEvidenceNeeded) return currentLevel;

  final ws = weekStart(now);
  final we = ws.add(const Duration(days: 7));
  final leveledThisWeek = history.any(
    (h) =>
        h.newLevel > h.oldLevel &&
        h.triggerType != TriggerType.manual &&
        !h.createdAt.isBefore(ws) &&
        h.createdAt.isBefore(we),
  );
  if (leveledThisWeek) return currentLevel;
  return (currentLevel + 1).clamp(0, RuleConstants.maxWaterLevel);
}

/// 当前连续「懂」类证据条数（用于领域详情展示进度）。
int currentStrongStreak(List<WaterLogView> history) {
  var lastChangeIdx = -1;
  for (var i = history.length - 1; i >= 0; i--) {
    if (history[i].newLevel != history[i].oldLevel) {
      lastChangeIdx = i;
      break;
    }
  }
  var streak = 0;
  for (var i = lastChangeIdx + 1; i < history.length; i++) {
    final h = history[i];
    if (h.newLevel != h.oldLevel) {
      streak = 0;
    } else if (TriggerType.strong.contains(h.triggerType)) {
      streak++;
    } else {
      streak = 0;
    }
  }
  return streak;
}

/// 该领域本周是否已经升级过
bool leveledUpThisWeek(List<WaterLogView> history, DateTime now) {
  final ws = weekStart(now);
  final we = ws.add(const Duration(days: 7));
  return history.any(
    (h) =>
        h.newLevel > h.oldLevel &&
        h.triggerType != TriggerType.manual &&
        !h.createdAt.isBefore(ws) &&
        h.createdAt.isBefore(we),
  );
}

/// 按天回溯水位序列：返回从 (now 往前 days-1 天) 到今天，每天结束时的水位。
List<int> waterLevelSeries({
  required int currentLevel,
  required List<WaterLogView> logs,
  required DateTime now,
  int days = 7,
}) {
  final today = dayStart(now);
  final out = <int>[];
  for (var i = days - 1; i >= 0; i--) {
    final dayEnd = today.subtract(Duration(days: i)).add(const Duration(days: 1)); // 次日 00:00
    var level = currentLevel;
    for (final log in logs) {
      if (!log.createdAt.isBefore(dayEnd)) {
        level -= log.delta;
      }
    }
    out.add(level.clamp(RuleConstants.minWaterLevel, RuleConstants.maxWaterLevel));
  }
  return out;
}

/// 近 [days] 天内某领域是否留下过证据
int evidenceCountSince(List<WaterLogView> logs, DateTime since) {
  return logs.where((l) => !l.createdAt.isBefore(since)).length;
}