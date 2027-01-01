import '../core/constants.dart';
import '../data/database.dart';
import 'key_value.dart';

/// v0.6.0 F10：AI 用量汇总（纯本地，读取 ai_tasks 表，不联网、不上报）。
class AiUsageSummary {
  final int totalCalls;
  final int succeededCalls;
  final int failedCalls;

  /// 按 ai_tasks.type 分组的调用次数
  final Map<String, int> byType;
  final int tokensIn;
  final int tokensOut;

  /// 近 7 天每天的调用次数（从 6 天前到今天，共 7 个桶）
  final List<int> dailyCalls;
  final List<DateTime> days;

  /// v0.6.1 G1：LLM 内容哈希缓存统计（本机 kv）与今日已消耗 token
  final int cacheHits;
  final int cacheMisses;
  final int cacheSavedTokens;
  final int todayTokens;

  /// v0.6.2 H6：本月（按本地自然月）调用与输入 / 输出 token，用于「本月估算花费」
  final int monthCalls;
  final int monthTokensIn;
  final int monthTokensOut;

  const AiUsageSummary({
    required this.totalCalls,
    required this.succeededCalls,
    required this.failedCalls,
    required this.byType,
    required this.tokensIn,
    required this.tokensOut,
    required this.dailyCalls,
    required this.days,
    this.cacheHits = 0,
    this.cacheMisses = 0,
    this.cacheSavedTokens = 0,
    this.todayTokens = 0,
    this.monthCalls = 0,
    this.monthTokensIn = 0,
    this.monthTokensOut = 0,
  });

  int get totalTokens => tokensIn + tokensOut;

  int get maxDailyCalls => dailyCalls.isEmpty ? 0 : dailyCalls.reduce((a, b) => a > b ? a : b);

  int get cacheLookups => cacheHits + cacheMisses;

  /// 命中率（0–1）；还没有查询记录时为 null（UI 显示「—」）
  double? get cacheHitRate => cacheLookups == 0 ? null : cacheHits / cacheLookups;
}

/// 汇总 ai_tasks：总调用次数、按 type 分组次数、累计输入 / 输出 token、近 7 天趋势。
AiUsageSummary summarizeAiUsage(List<AiTask> tasks, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final days = List<DateTime>.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
  final daily = List<int>.filled(7, 0);
  final byType = <String, int>{};
  var ok = 0;
  var failed = 0;
  var tIn = 0;
  var tOut = 0;
  var todayTokens = 0;
  var monthCalls = 0;
  var monthIn = 0;
  var monthOut = 0;
  for (final t in tasks) {
    byType[t.type] = (byType[t.type] ?? 0) + 1;
    tIn += t.tokensIn;
    tOut += t.tokensOut;
    if (t.state == 'succeeded') ok++;
    if (t.state == 'failed') failed++;
    final d = DateTime(t.createdAt.year, t.createdAt.month, t.createdAt.day);
    if (d == today) todayTokens += t.tokensIn + t.tokensOut;
    if (t.createdAt.year == n.year && t.createdAt.month == n.month) {
      monthCalls++;
      monthIn += t.tokensIn;
      monthOut += t.tokensOut;
    }
    final idx = d.difference(days.first).inDays;
    if (idx >= 0 && idx < 7) daily[idx]++;
  }
  final sortedTypes = byType.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return AiUsageSummary(
    totalCalls: tasks.length,
    succeededCalls: ok,
    failedCalls: failed,
    byType: {for (final e in sortedTypes) e.key: e.value},
    tokensIn: tIn,
    tokensOut: tOut,
    dailyCalls: daily,
    days: days,
    todayTokens: todayTokens,
    monthCalls: monthCalls,
    monthTokensIn: monthIn,
    monthTokensOut: monthOut,
  );
}

/// v0.6.2 H6：缓存命中累计估算省下的金额（按「输入 token 单价」折算，保守口径；
/// 未填输入单价时返回 null，不显示金额）。
double? estimateAiCacheSavings({
  required int cacheSavedTokens,
  double? priceInPerMillion,
}) {
  if (priceInPerMillion == null || priceInPerMillion < 0 || cacheSavedTokens <= 0) return null;
  return cacheSavedTokens / 1000000 * priceInPerMillion;
}

/// 按用户自填的「每百万 token 单价」估算花费：任一侧单价为空/非法时按 0 处理；
/// 两个单价都为空（或都为负）时不估算，返回 null（UI 不显示金额）。
double? estimateAiCost({
  required int tokensIn,
  required int tokensOut,
  double? priceInPerMillion,
  double? priceOutPerMillion,
}) {
  final hasIn = priceInPerMillion != null && priceInPerMillion >= 0;
  final hasOut = priceOutPerMillion != null && priceOutPerMillion >= 0;
  if (!hasIn && !hasOut) return null;
  final costIn = hasIn ? tokensIn / 1000000 * priceInPerMillion : 0.0;
  final costOut = hasOut ? tokensOut / 1000000 * priceOutPerMillion : 0.0;
  return costIn + costOut;
}

/// 解析用户输入的单价（空串/非法/负数 → null）。
double? parsePricePerMillion(String? raw) {
  final s = (raw ?? '').trim();
  if (s.isEmpty) return null;
  final v = double.tryParse(s);
  if (v == null || v.isNaN || v.isInfinite || v < 0) return null;
  // 最多保留 6 位小数，避免输入框出现浮点误差尾巴
  return double.parse(v.toStringAsFixed(6));
}

/// v0.6.0 F10：AI 用量与本地费用估算服务。
/// 只读取本机 ai_tasks 与用户自填单价；不收集数据、不联网查询价格。
class AiUsageService {
  final AppDatabase db;
  final KeyValueStore kv;

  static const String priceInKey = 'ai.price_in_per_million';
  static const String priceOutKey = 'ai.price_out_per_million';

  AiUsageService({required this.db, required this.kv});

  Future<AiUsageSummary> summary({DateTime? now}) async {
    final tasks = await db.select(db.aiTasks).get();
    final base = summarizeAiUsage(tasks, now: now);
    final hits = int.tryParse((await kv.get(StateKeys.aiCacheHits)) ?? '') ?? 0;
    final misses = int.tryParse((await kv.get(StateKeys.aiCacheMisses)) ?? '') ?? 0;
    final saved = int.tryParse((await kv.get(StateKeys.aiCacheSavedTokens)) ?? '') ?? 0;
    return AiUsageSummary(
      totalCalls: base.totalCalls,
      succeededCalls: base.succeededCalls,
      failedCalls: base.failedCalls,
      byType: base.byType,
      tokensIn: base.tokensIn,
      tokensOut: base.tokensOut,
      dailyCalls: base.dailyCalls,
      days: base.days,
      cacheHits: hits,
      cacheMisses: misses,
      cacheSavedTokens: saved,
      todayTokens: base.todayTokens,
      monthCalls: base.monthCalls,
      monthTokensIn: base.monthTokensIn,
      monthTokensOut: base.monthTokensOut,
    );
  }

  /// 每日 token 上限（可选，单位 token；<=0 表示不限）
  Future<int> dailyTokenLimit() async => int.tryParse((await kv.get(StateKeys.aiDailyTokenLimit)) ?? '') ?? 0;

  Future<void> setDailyTokenLimit(String raw) async {
    final s = raw.trim();
    final v = int.tryParse(s);
    if (s.isEmpty || v == null || v <= 0) {
      await kv.remove(StateKeys.aiDailyTokenLimit);
    } else {
      await kv.set(StateKeys.aiDailyTokenLimit, '$v');
    }
  }

  Future<double?> priceIn() async => parsePricePerMillion(await kv.get(priceInKey));
  Future<double?> priceOut() async => parsePricePerMillion(await kv.get(priceOutKey));

  Future<void> setPriceIn(String raw) async {
    final v = parsePricePerMillion(raw);
    if (v == null) {
      await kv.remove(priceInKey);
    } else {
      await kv.set(priceInKey, v.toString());
    }
  }

  Future<void> setPriceOut(String raw) async {
    final v = parsePricePerMillion(raw);
    if (v == null) {
      await kv.remove(priceOutKey);
    } else {
      await kv.set(priceOutKey, v.toString());
    }
  }
}
