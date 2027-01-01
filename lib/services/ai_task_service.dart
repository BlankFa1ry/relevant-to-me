import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/ai_text_guard.dart';
import '../domain/text_utils.dart';
import 'ai_client.dart';
import 'analytics_service.dart';
import 'key_value.dart';
import 'keystore.dart';

/// v0.6.1 G1：规范化 LLM 输入（统一换行、空白、首尾裁剪），保证同内容不同摘录形式命中同一缓存。
String normalizeLlmInput(String input) {
  final lines = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  return lines.map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim()).join('\n').trim();
}

/// v0.6.1 G1：cacheKey = sha256(providerId + model + taskType + 规范化输入)
String buildLlmCacheKey({
  required int providerId,
  required String model,
  required String taskType,
  required String normalizedInput,
}) {
  final payload = '$providerId|${model.trim()}|$taskType|${normalizeLlmInput(normalizedInput)}';
  return sha256.convert(utf8.encode(payload)).toString();
}

/// 本地 token 估算（仅用于未返回 usage 时的「省下 token」兜底，不精确计费）。
int estimateTokenCount(String text) {
  final n = text.trim().runes.length;
  if (n == 0) return 0;
  return (n + 1) ~/ 2;
}

/// 按词面重合度为文章挑选 3~5 条最相关证据（标题 + 摘要 vs 证据文本，tie 保持原始顺序）。
List<String> selectTopEvidenceForReason({
  required String title,
  required String summary,
  required List<String> evidence,
  int max = RuleConstants.aiReasonEvidenceTopK,
}) {
  if (evidence.isEmpty) return const [];
  final q = tokenize('$title $summary');
  final ranked = <({int idx, int score, String line})>[];
  for (var i = 0; i < evidence.length; i++) {
    final et = tokenize(evidence[i]);
    final score = et.where(q.contains).length;
    ranked.add((idx: i, score: score, line: evidence[i]));
  }
  ranked.sort((a, b) => b.score != a.score ? b.score.compareTo(a.score) : a.idx.compareTo(b.idx));
  return ranked.take(max.clamp(1, 5)).map((e) => e.line).toList();
}

/// 从模型输出中稳健地抽取 JSON 数组（容忍 ```json 围栏与前后废话）。
List<dynamic>? extractJsonArray(String raw) {
  var s = raw.trim();
  s = s.replaceAll(RegExp(r'^```[a-zA-Z]*\s*'), '').replaceAll(RegExp(r'\s*```\s*$'), '');
  final start = s.indexOf('[');
  final end = s.lastIndexOf(']');
  if (start < 0 || end <= start) return null;
  try {
    final d = jsonDecode(s.substring(start, end + 1));
    if (d is List) return d;
  } catch (_) {}
  return null;
}

/// 推荐理由批量请求的单项输入（v0.6.1 G1 ④）
class ReasonBatchItem {
  final int pickId;
  final Article article;
  final String waterMark;

  /// 调用方已按词面重合理好序的证据（最多 5 条）
  final List<String> evidence;
  const ReasonBatchItem({required this.pickId, required this.article, required this.waterMark, required this.evidence});
}

class _ExecOutcome {
  final String? content;
  final int tokensIn;
  final int tokensOut;
  const _ExecOutcome(this.content, this.tokensIn, this.tokensOut);
}

/// v0.7.0 U4：AI 陪读结果（ai / offline / degraded 三态）
class CompanionAdvice {
  final String text;
  final String mode;
  const CompanionAdvice({required this.text, required this.mode});
  bool get isOffline => mode != 'ai';
  String get label => switch (mode) {
        'ai' => 'AI 陪读',
        'degraded' => 'AI 暂不可用 · 离线建议',
        _ => '离线建议',
      };
}

/// AI 通道运行态（用于 UI 展示模式与红点）
class AiRuntimeStatus {
  final bool configured;
  final bool hasKey;
  final bool pureRss;
  final bool breakerOpen;
  final String? breakerCauseCode;
  final DateTime? breakerOpenedAt;

  const AiRuntimeStatus({
    required this.configured,
    required this.hasKey,
    required this.pureRss,
    required this.breakerOpen,
    this.breakerCauseCode,
    this.breakerOpenedAt,
  });

  /// AI 是否处于可用状态（未熔断、未关闭、已配置密钥）
  bool get aiActive => configured && hasKey && !pureRss && !breakerOpen;

  String get breakerCauseLabel {
    final code = breakerCauseCode;
    if (code == null) return '';
    for (final k in AiErrorKind.values) {
      if (k.name == code) return k.label;
    }
    return code;
  }
}

class AiTagResult {
  final Map<int, double> topics;
  final String? summary;
  const AiTagResult(this.topics, this.summary);
}

class BridgeCardData {
  final List<String> known;
  final String reach;
  const BridgeCardData({required this.known, required this.reach});

  Map<String, dynamic> toJson() => {'known': known, 'reach': reach};

  static BridgeCardData? fromJson(Map<String, dynamic>? m) {
    if (m == null) return null;
    final known = (m['known'] is List) ? (m['known'] as List).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList() : <String>[];
    final reach = (m['reach'] ?? '').toString().trim();
    if (reach.isEmpty) return null;
    return BridgeCardData(known: known.take(2).toList(), reach: reach);
  }
}

class ConceptCard {
  final String term;
  final String explanation;
  const ConceptCard({required this.term, required this.explanation});

  Map<String, dynamic> toJson() => {'term': term, 'explanation': explanation};

  static ConceptCard? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final term = (raw['term'] ?? '').toString().trim();
    final exp = (raw['explanation'] ?? '').toString().trim();
    if (term.isEmpty || exp.isEmpty) return null;
    return ConceptCard(term: term, explanation: exp);
  }
}

/// AI 任务服务：任务表 + 重试 + 熔断降级 + 各 AI 能力的高层封装。
///
/// 任何 AI 能力在不可用/失败时都返回 null，由调用方走降级路径，绝不阻断主流程。
class AiTaskService {
  final AppDatabase db;
  final KeyValueStore kv;
  final KeyStore keyStore;
  final AiClient client;
  final AnalyticsService analytics;
  final Duration retryBaseDelay;

  static const String storageKeyName = 'provider_api_key_default';

  AiTaskService({
    required this.db,
    required this.kv,
    required this.keyStore,
    required this.client,
    required this.analytics,
    this.retryBaseDelay = const Duration(milliseconds: 500),
  });

  // ---------------------------------------------------------------------------
  // 配置与运行状态
  // ---------------------------------------------------------------------------

  Future<ProviderConfig?> getConfig() async {
    final rows = await (db.select(db.providerConfigs)..orderBy([(t) => OrderingTerm.asc(t.id)])..limit(1)).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<AiRuntimeStatus> runtimeStatus() async {
    final cfg = await getConfig();
    final key = cfg == null ? null : await keyStore.read(storageKeyName);
    final pureRss = await kv.getBool(StateKeys.pureRss);
    final breakerOpen = await kv.getBool(StateKeys.breakerOpen);
    final cause = await kv.get(StateKeys.breakerCause);
    final openedAt = DateTime.tryParse((await kv.get(StateKeys.breakerOpenedAt)) ?? '');
    final configured = cfg != null && cfg.enabled && cfg.baseUrl.trim().isNotEmpty && cfg.model.trim().isNotEmpty;
    return AiRuntimeStatus(
      configured: configured,
      hasKey: key != null && key.trim().isNotEmpty,
      pureRss: pureRss,
      breakerOpen: breakerOpen,
      breakerCauseCode: cause,
      breakerOpenedAt: openedAt,
    );
  }

  Future<AiEndpointConfig?> endpointConfig() async {
    final status = await runtimeStatus();
    if (!status.configured || !status.hasKey) return null;
    final cfg = (await getConfig())!;
    final key = (await keyStore.read(storageKeyName)) ?? '';
    return AiEndpointConfig(
      baseUrl: cfg.baseUrl,
      apiKey: key,
      model: cfg.model,
      temperature: cfg.temperature,
      timeoutMs: cfg.timeoutMs,
    );
  }

  /// 是否可以对 AI 发起调用（已配置 + 有 Key + 非纯 RSS + 未熔断）
  Future<bool> isAvailable() async => (await runtimeStatus()).aiActive;

  /// 保存配置（单行）。apiKey 传空字符串表示沿用已保存的密钥。
  Future<ProviderConfig> saveConfig({
    required String baseUrl,
    required String apiKey,
    required String model,
    double temperature = RuleConstants.defaultTemperature,
    int timeoutMs = RuleConstants.defaultTimeoutMs,
    bool enabled = true,
    bool allowEmptyKey = false,
  }) async {
    final url = baseUrl.trim();
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(url)) {
      throw const AiConfigException('Base URL 需以 http:// 或 https:// 开头');
    }
    if (model.trim().isEmpty) {
      throw const AiConfigException('请填写模型名称');
    }
    final existingKey = await keyStore.read(storageKeyName);
    final key = apiKey.trim();
    if (key.isNotEmpty) {
      await keyStore.write(storageKeyName, key);
    } else if ((existingKey == null || existingKey.isEmpty) && !allowEmptyKey) {
      throw const AiConfigException('请填写 API Key');
    }
    final existing = await getConfig();
    final t = temperature.clamp(0.0, 2.0).toDouble();
    final ms = timeoutMs.clamp(3000, 120000);
    if (existing == null) {
      final id = await db.into(db.providerConfigs).insert(ProviderConfigsCompanion.insert(
            baseUrl: url,
            apiKeyCipher: const Value(storageKeyName),
            model: model.trim(),
            temperature: Value(t),
            timeoutMs: Value(ms),
            enabled: Value(enabled),
          ));
      return (await (db.select(db.providerConfigs)..where((x) => x.id.equals(id))).getSingle());
    }
    await (db.update(db.providerConfigs)..where((x) => x.id.equals(existing.id))).write(ProviderConfigsCompanion(
          baseUrl: Value(url),
          apiKeyCipher: const Value(storageKeyName),
          model: Value(model.trim()),
          temperature: Value(t),
          timeoutMs: Value(ms),
          enabled: Value(enabled),
        ));
    return (await (db.select(db.providerConfigs)..where((x) => x.id.equals(existing.id))).getSingle());
  }

  /// 保存配置并做连接测试；测试成功会自动解除熔断（§6.3）。
  Future<AiTestResult> saveAndTest({
    required String baseUrl,
    required String apiKey,
    required String model,
    double temperature = RuleConstants.defaultTemperature,
    int timeoutMs = RuleConstants.defaultTimeoutMs,
  }) async {
    final cfg = await saveConfig(
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
      temperature: temperature,
      timeoutMs: timeoutMs,
    );
    final key = (await keyStore.read(storageKeyName)) ?? '';
    final endpoint = AiEndpointConfig(
      baseUrl: cfg.baseUrl,
      apiKey: key,
      model: cfg.model,
      temperature: cfg.temperature,
      timeoutMs: cfg.timeoutMs,
    );
    final result = await client.test(endpoint);
    await (db.update(db.providerConfigs)..where((x) => x.id.equals(cfg.id))).write(ProviderConfigsCompanion(
          lastTestAt: Value(DateTime.now()),
          lastTestResult: Value(result.ok ? 'ok:${result.latencyMs}ms' : 'fail:${result.error?.name}:${result.message}'),
        ));
    if (result.ok) {
      await closeBreaker();
    }
    return result;
  }

  Future<void> setPureRss(bool on) => kv.setBool(StateKeys.pureRss, on);

  /// v0.5.1（规格 §6.3）：手动「解除熔断」不能凭空点掉——必须先用已保存的配置做一次
  /// 真实连接测试，成功才关闭熔断；失败时保持熔断并返回失败原因。
  Future<AiTestResult> testBeforeCloseBreaker() async {
    final cfg = await getConfig();
    final key = (await keyStore.read(storageKeyName)) ?? '';
    if (cfg == null || cfg.baseUrl.trim().isEmpty || cfg.model.trim().isEmpty || key.trim().isEmpty) {
      return const AiTestResult(
        ok: false,
        error: AiErrorKind.notConfigured,
        message: '还没有完整的 AI 配置（Base URL / 模型 / API Key），请先填写并保存，再测试连接',
        latencyMs: 0,
      );
    }
    final endpoint = AiEndpointConfig(
      baseUrl: cfg.baseUrl,
      apiKey: key,
      model: cfg.model,
      temperature: cfg.temperature,
      timeoutMs: cfg.timeoutMs,
    );
    final result = await client.test(endpoint);
    await (db.update(db.providerConfigs)..where((x) => x.id.equals(cfg.id))).write(ProviderConfigsCompanion(
          lastTestAt: Value(DateTime.now()),
          lastTestResult: Value(result.ok ? 'ok:${result.latencyMs}ms' : 'fail:${result.error?.name}:${result.message}'),
        ));
    if (result.ok) await closeBreaker();
    return result;
  }

  Future<void> closeBreaker() async {
    await kv.remove(StateKeys.breakerOpen);
    await kv.remove(StateKeys.breakerCause);
    await kv.remove(StateKeys.breakerOpenedAt);
    await kv.set(StateKeys.breakerConsecutive, '0');
    await kv.set(StateKeys.breakerLastCode, '');
  }

  Future<void> _openBreaker(AiErrorKind kind) async {
    await kv.setBool(StateKeys.breakerOpen, true);
    await kv.set(StateKeys.breakerCause, kind.name);
    await kv.set(StateKeys.breakerOpenedAt, DateTime.now().toIso8601String());
    final openCount = int.tryParse((await kv.get(StateKeys.breakerOpenCount)) ?? '0') ?? 0;
    await kv.set(StateKeys.breakerOpenCount, '${openCount + 1}');
    // 本会话剩余排队任务全部置 skipped
    await (db.update(db.aiTasks)..where((t) => t.state.isIn([AiTaskState.queued, AiTaskState.calling]))).write(
      const AiTasksCompanion(state: Value(AiTaskState.skipped)),
    );
    await analytics.log(AnalyticsEvents.breakerOpen, payload: {'cause': kind.name, 'count': openCount + 1});
  }

  Future<void> _recordFailure(AiErrorKind kind) async {
    final last = await kv.get(StateKeys.breakerLastCode);
    final prev = int.tryParse((await kv.get(StateKeys.breakerConsecutive)) ?? '0') ?? 0;
    final consecutive = (last == kind.name ? prev : 0) + 1;
    await kv.set(StateKeys.breakerLastCode, kind.name);
    await kv.set(StateKeys.breakerConsecutive, '$consecutive');
    if (consecutive >= RuleConstants.aiBreakerThreshold) {
      await _openBreaker(kind);
    }
  }

  // ---------------------------------------------------------------------------
  // 任务执行（重试 + 熔断）
  // ---------------------------------------------------------------------------

  static const String llmCacheKind = 'llm_cache';

  Future<int> _todayTokensSpent() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final rows = await db.select(db.aiTasks).get();
    var sum = 0;
    for (final t in rows) {
      if (!t.createdAt.isBefore(start)) sum += t.tokensIn + t.tokensOut;
    }
    return sum;
  }

  Future<void> _bumpCacheStat(String key, int delta, {bool addToSaved = false}) async {
    if (addToSaved) {
      final saved = int.tryParse((await kv.get(StateKeys.aiCacheSavedTokens)) ?? '') ?? 0;
      await kv.set(StateKeys.aiCacheSavedTokens, '${saved + delta}');
    } else {
      final cur = int.tryParse((await kv.get(key)) ?? '') ?? 0;
      await kv.set(key, '${cur + delta}');
    }
  }

  int _savedTokensOf(AiArtifact artifact) {
    try {
      final m = jsonDecode(artifact.contentJson);
      if (m is Map) {
        final tin = int.tryParse('${m['tokens_in'] ?? 0}') ?? 0;
        final tout = int.tryParse('${m['tokens_out'] ?? 0}') ?? 0;
        final text = (m['text'] ?? '').toString();
        if (tin + tout > 0) return tin + tout;
        final inp = (m['cache_input'] ?? '').toString();
        return estimateTokenCount(inp) + estimateTokenCount(text);
      }
    } catch (_) {}
    return 0;
  }

  Future<_ExecOutcome> _executeOutcome(
    String type,
    String payloadRef,
    Future<AiResponse> Function(AiEndpointConfig cfg, ProviderConfig row) call,
  ) async {
    final status = await runtimeStatus();
    if (!status.aiActive) return const _ExecOutcome(null, 0, 0);
    // v0.6.1 G1 ⑥：每日 token 上限（可选项，0/空 = 不限）；到达上限后静默跳过，不报错不弹窗
    final limit = int.tryParse((await kv.get(StateKeys.aiDailyTokenLimit)) ?? '') ?? 0;
    if (limit > 0 && await _todayTokensSpent() >= limit) {
      return const _ExecOutcome(null, 0, 0);
    }
    final cfg = await endpointConfig();
    final row = await getConfig();
    if (cfg == null || row == null) return const _ExecOutcome(null, 0, 0);

    final taskId = await db.into(db.aiTasks).insert(AiTasksCompanion.insert(
          type: type,
          payloadRef: payloadRef,
          providerConfigId: Value(row.id),
        ));
    Future<void> setTask(AiTasksCompanion patch) async {
      await (db.update(db.aiTasks)..where((t) => t.id.equals(taskId))).write(patch);
    }

    await setTask(const AiTasksCompanion(state: Value(AiTaskState.calling)));
    var retries = 0;
    while (true) {
      try {
        final res = await call(cfg, row);
        await setTask(AiTasksCompanion(
          state: const Value(AiTaskState.succeeded),
          tokensIn: Value(res.tokensIn),
          tokensOut: Value(res.tokensOut),
          errorCode: const Value(null),
          doneAt: Value(DateTime.now()),
        ));
        // 成功一次即清零「连续失败」计数（仅在确实需要变化时写入，避免无意义触发 app_state 监听器）
        final prevConsecutive = await kv.get(StateKeys.breakerConsecutive);
        if (prevConsecutive != null && prevConsecutive != '0') {
          await kv.set(StateKeys.breakerConsecutive, '0');
        }
        final prevLastCode = await kv.get(StateKeys.breakerLastCode);
        if (prevLastCode != null && prevLastCode.isNotEmpty) {
          await kv.set(StateKeys.breakerLastCode, '');
        }
        return _ExecOutcome(res.content, res.tokensIn, res.tokensOut);
      } on AiException catch (e) {
        if (retries < RuleConstants.aiMaxRetries) {
          retries++;
          final delay = retryBaseDelay * (1 << (retries - 1));
          await setTask(AiTasksCompanion(
            state: const Value(AiTaskState.queued),
            retries: Value(retries),
            errorCode: Value(e.kind.name),
            nextRetryAt: Value(DateTime.now().add(delay)),
          ));
          await Future<void>.delayed(delay);
          await setTask(const AiTasksCompanion(state: Value(AiTaskState.calling), nextRetryAt: Value(null)));
          continue;
        }
        await setTask(AiTasksCompanion(
          state: const Value(AiTaskState.failed),
          retries: Value(retries),
          errorCode: Value(e.kind.name),
          doneAt: Value(DateTime.now()),
        ));
        await _recordFailure(e.kind);
        return const _ExecOutcome(null, 0, 0);
      } catch (e) {
        // 非网络类异常（多为输出解析失败）：按 badResponse 记一次失败，不重试
        await setTask(AiTasksCompanion(
          state: const Value(AiTaskState.failed),
          errorCode: Value(AiErrorKind.badResponse.name),
          doneAt: Value(DateTime.now()),
        ));
        return const _ExecOutcome(null, 0, 0);
      }
    }
  }

  Future<String?> _execute(
    String type,
    String payloadRef,
    Future<AiResponse> Function(AiEndpointConfig cfg, ProviderConfig row) call,
  ) async {
    return (await _executeOutcome(type, payloadRef, call)).content;
  }

  /// v0.6.1 G1 ①：内容哈希缓存（ai_artifacts kind=llm_cache，TTL 30 天）。
  /// 命中直接返回缓存文本，不发请求；未命中走 _executeOutcome，成功写回缓存。
  Future<String?> _executeCached({
    required String type,
    required String payloadRef,
    required String cacheInput,
    required Future<AiResponse> Function(AiEndpointConfig cfg, ProviderConfig row) call,
    bool Function(String raw)? acceptRaw,
  }) async {
    final row = await getConfig();
    if (row == null) return null;
    final trimmedModel = await keyStore.read(storageKeyName);
    if (trimmedModel == null || trimmedModel.trim().isEmpty) return null;
    final key = buildLlmCacheKey(providerId: row.id, model: row.model, taskType: type, normalizedInput: cacheInput);
    final existing = await getArtifact(llmCacheKind, key);
    if (existing != null) {
      final fresh = DateTime.now().difference(existing.createdAt) <= const Duration(days: RuleConstants.aiCacheTtlDays);
      if (fresh) {
        final saved = _savedTokensOf(existing);
        try {
          final m = jsonDecode(existing.contentJson);
          final text = m is Map ? (m['text'] ?? '').toString() : '';
          if (text.isNotEmpty && (acceptRaw == null || acceptRaw(text))) {
            await _bumpCacheStat(StateKeys.aiCacheHits, 1);
            await _bumpCacheStat(StateKeys.aiCacheSavedTokens, saved, addToSaved: true);
            return text;
          }
        } catch (_) {}
      }
    }
    if (!await isAvailable()) return null;
    await _bumpCacheStat(StateKeys.aiCacheMisses, 1);
    final out = await _executeOutcome(type, payloadRef, call);
    if (out.content == null) return null;
    // v0.7.1 M3：校验失败（提示词回显等）不写入 llm_cache，避免脏内容落库
    if (acceptRaw != null && !acceptRaw(out.content!)) return null;
    await putArtifact(
      llmCacheKind,
      key,
      jsonEncode({
        'text': out.content,
        'tokens_in': out.tokensIn,
        'tokens_out': out.tokensOut,
        'cache_input': cacheInput.length > 2000 ? cacheInput.substring(0, 2000) : cacheInput,
      }),
    );
    return out.content;
  }

  /// 只读检查内容哈希缓存（命中则计入命中统计并返回；未命中不计数，留给真正发起请求的路径统计）。
  Future<String?> cachedLlmText(String type, String cacheInput) async {
    final row = await getConfig();
    if (row == null) return null;
    final key = buildLlmCacheKey(providerId: row.id, model: row.model, taskType: type, normalizedInput: cacheInput);
    final existing = await getArtifact(llmCacheKind, key);
    if (existing == null) return null;
    if (DateTime.now().difference(existing.createdAt) > const Duration(days: RuleConstants.aiCacheTtlDays)) return null;
    try {
      final m = jsonDecode(existing.contentJson);
      final text = m is Map ? (m['text'] ?? '').toString() : '';
      if (text.isEmpty) return null;
      await _bumpCacheStat(StateKeys.aiCacheHits, 1);
      await _bumpCacheStat(StateKeys.aiCacheSavedTokens, _savedTokensOf(existing), addToSaved: true);
      return text;
    } catch (_) {
      return null;
    }
  }

  /// v0.6.1 G1 ②：画像固定段（逐字稳定，放 system 前缀尾部；不同文章保持一致以利前缀缓存）
  Future<String> _profileFixedBlock() async {
    final rows = await (db.select(db.userProfiles)..limit(1)).get();
    if (rows.isEmpty) return '【用户画像固定段】\n（尚未填写画像）';
    final p = rows.first;
    return '【用户画像固定段】\n阶段：${p.stage.trim()}\n目标：${p.goal.trim()}\n'
        '偏好深度：${p.depthPref.trim()}\n不喜欢：${p.dislikes.trim()}\n已有基础领域：${p.knownDomains.trim()}';
  }

  // ---------------------------------------------------------------------------
  // AI 能力 1：领域标注 + 摘要（合并为一次请求以节省 token）
  // ---------------------------------------------------------------------------

  Future<AiTagResult?> tagAndSummarize({
    required Article article,
    List<String> existingDomainNames = const [],
  }) async {
    final content = excerpt(article.plainTextCache, 2000);
    // v0.6.1 G1 ②：system 指令 + 已有领域词表 + 画像固定段逐字稳定放最前；标题/正文动态放 user
    final domains = existingDomainNames.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
    final profileBlock = await _profileFixedBlock();
    final system = '你是一个严谨的中文阅读助手。只输出 JSON，不要输出解释或 Markdown。\n'
        '请完成两件事：\n'
        '1. 为文章打 3–8 个知识领域标签，每个标签给出 0–1 的相关度；优先复用【已有领域词表】里的名称，确实都不合适时才新建简短领域名（不超过 20 字）。\n'
        '2. 写一句不超过 80 字的中文摘要，只概括原文，不添加原文没有的事实或观点。\n'
        '只输出一个 JSON 对象，格式：{"tags":[{"name":"领域名","relevance":0.8}],"summary":"摘要"}\n\n'
        '【已有领域词表】\n${domains.isEmpty ? '（暂无，可新建简短领域名）' : domains.take(40).join('、')}\n\n'
        '$profileBlock';
    final user = '标题：${article.title}\n正文节选（前 2000 字）：\n$content';
    final cacheInput = '$system\n$user';

    final raw = await _executeCached(
      type: '领域标注',
      payloadRef: 'article:${article.id}',
      cacheInput: cacheInput,
      call: (cfg, row) => client.chat(
        cfg,
        [
          AiChatMessage('system', system, cacheControl: supportsPromptCacheControl(cfg)),
          AiChatMessage('user', user),
        ],
        maxTokens: RuleConstants.aiTagMaxTokens,
      ),
    );
    if (raw == null) return null;
    final json = extractJsonObject(raw);
    if (json == null) return null;

    final topics = <int, double>{};
    final tagsRaw = json['tags'];
    if (tagsRaw is List) {
      final existing = await (db.select(db.domains)).get();
      final byName = {for (final d in existing) d.name: d};
      // v0.5.1：新领域遵守墓碑与总量上限（与本地自动识别 ensureLocalDomains 口径一致）：
      // - 用户手动删过的领域（domain.deleted.<name>）不再由 AI 建回来；
      // - 「AI聚类」来源的领域总数最多 maxAiCreatedDomains 个，超出后只复用已有领域，不再新建。
      final aiCreated = existing.where((d) => d.source == 'AI聚类').length;
      var created = 0;
      for (final t in tagsRaw) {
        if (created + topics.length >= 8) break;
        String name;
        double rel;
        if (t is Map) {
          name = (t['name'] ?? '').toString().trim();
          rel = double.tryParse('${t['relevance'] ?? 0.5}') ?? 0.5;
        } else {
          name = t.toString().trim();
          rel = 0.5;
        }
        if (name.isEmpty) continue;
        if (name.length > 20) name = name.substring(0, 20);
        Domain? domain = byName[name];
        if (domain == null) {
          // 尝试包含匹配
          for (final d in existing) {
            if (d.name.contains(name) || name.contains(d.name)) {
              domain = d;
              break;
            }
          }
        }
        if (domain == null) {
          if (await kv.getBool(StateKeys.domainDeleted(name))) continue; // 用户删除过的领域：不重建
          if (aiCreated + created >= RuleConstants.maxAiCreatedDomains) continue; // 达到上限：只复用，不新建
          final id = await db.into(db.domains).insert(DomainsCompanion.insert(
                name: name,
                source: const Value('AI聚类'),
                waterLevel: const Value(RuleConstants.defaultLevelOtherDomain),
                createdAt: Value(DateTime.now()),
                levelUpdatedAt: Value(DateTime.now()),
              ));
          domain = Domain(
            id: id,
            name: name,
            source: 'AI聚类',
            waterLevel: RuleConstants.defaultLevelOtherDomain,
            levelUpdatedAt: DateTime.now(),
            createdAt: DateTime.now(),
          );
          byName[name] = domain;
          created++;
        }
        final prev = topics[domain.id] ?? 0;
        if (rel > prev) topics[domain.id] = rel.clamp(0.0, 1.0).toDouble();
      }
    }
    var summary = (json['summary'] ?? '').toString().replaceAll('\n', ' ').trim();
    if (summary.length > 80) summary = '${summary.substring(0, 79)}…';
    if (topics.isEmpty && summary.isEmpty) return null;
    await (db.update(db.articles)..where((t) => t.id.equals(article.id))).write(ArticlesCompanion(
          topics: Value(encodeTopics(topics)),
          summary: Value(summary.isEmpty ? article.summary : summary),
          status: article.readAt == null && article.status == ArticleStatus.fetched
              ? const Value(ArticleStatus.scored)
              : const Value.absent(),
        ));
    return AiTagResult(topics, summary.isEmpty ? null : summary);
  }

  // ---------------------------------------------------------------------------
  // AI 能力 2：相关理由（≤40 字，必须引用用户真实行为）
  // ---------------------------------------------------------------------------

  String _reasonSystem(String profileBlock) => '你是克制、诚实的中文阅读推荐助手。\n'
      '请写一句不超过 40 字的中文推荐理由，告诉用户「这篇为什么与你有关」。\n'
      '要求：必须明确引用给定证据里的某一条（领域名、读过的文章、标注过的话题或目标）；不得编造证据之外的行为；语气克制，不夸张。\n'
      '只输出理由本身，不要引号、不要前缀。\n\n$profileBlock';

  String _reasonUserPrompt(Article article, String waterMark, List<String> topEvidence) {
    final summary = (article.summary ?? '').trim().isNotEmpty
        ? article.summary!.trim()
        : excerpt(article.plainTextCache ?? '', 160);
    final ev = topEvidence.take(RuleConstants.aiReasonEvidenceTopK).map((e) => '- $e').join('\n');
    return '文章标题：${article.title}\n'
        '摘要：$summary\n'
        '水位标记：$waterMark\n'
        '最相关证据（只能从这里引用）：\n$ev';
  }

  String _acceptReason(String raw, List<String> evidence) {
    // v0.7.1 M3 / v0.7.2 N1：先拦截提示词回显 / 多行原始 prompt / 指令式模板，命中即判无效，由上层回退本地理由
    if (looksLikeReasonPromptLeak(raw)) return '';
    var r = raw.trim().split('\n').first.trim();
    r = r.replaceAll(RegExp(r'^(推荐理由|理由|推荐语)[:：]\s*'), '');
    r = r.replaceAll(RegExp(r'^["“「」『』]+|["“「」『』]+$'), '').trim();
    if (r.isEmpty) return '';
    if (r.length > 60) r = '${r.substring(0, 39)}…';
    if (r.length > 40 && !r.endsWith('…')) r = '${r.substring(0, 39)}…';
    // v0.7.2 N1：清洗后的理由仍不得含规则元描述词 / 引号模板 / 冒号指令
    if (looksLikeReasonPromptLeak(r)) return '';
    // 防幻觉校验：输出需与证据有实际字面重合
    final rTokens = tokenize(r);
    final evTokens = tokenize(evidence.join(' '));
    final overlap = rTokens.where(evTokens.contains).length;
    if (overlap == 0) return '';
    return r;
  }

  /// v0.6.1 G1：只读检查推荐理由缓存（命中计统计，不发请求）
  Future<String?> cachedReasonText({
    required Article article,
    required String waterMark,
    required List<String> evidence,
  }) async {
    final top = selectTopEvidenceForReason(
      title: article.title,
      summary: article.summary ?? excerpt(article.plainTextCache ?? '', 160),
      evidence: evidence,
    );
    if (top.isEmpty) return null;
    final sys = _reasonSystem(await _profileFixedBlock());
    final usr = _reasonUserPrompt(article, waterMark, top);
    final cached = await cachedLlmText('相关性', '$sys\n$usr');
    if (cached == null) return null;
    final r = _acceptReason(cached, top);
    return r.isEmpty ? null : r;
  }

  Future<String?> generateReason({
    required Article article,
    required String waterMark,
    required List<String> evidence,
  }) async {
    if (evidence.isEmpty) return null;
    // v0.6.1 G1 ③：只带标题 + 已有摘要 + 词面重合 top-5 证据，不再重发 2000 字正文
    final top = selectTopEvidenceForReason(
      title: article.title,
      summary: article.summary ?? excerpt(article.plainTextCache ?? '', 160),
      evidence: evidence,
    );
    if (top.isEmpty) return null;
    final sys = _reasonSystem(await _profileFixedBlock());
    final usr = _reasonUserPrompt(article, waterMark, top);
    final raw = await _executeCached(
      type: '相关性',
      payloadRef: 'article:${article.id}',
      cacheInput: '$sys\n$usr',
      acceptRaw: (r) => _acceptReason(r, top).isNotEmpty,
      call: (cfg, row) => client.chat(
        cfg,
        [
          AiChatMessage('system', sys, cacheControl: supportsPromptCacheControl(cfg)),
          AiChatMessage('user', usr),
        ],
        maxTokens: RuleConstants.aiReasonMaxTokens,
      ),
    );
    if (raw == null) return null;
    final r = _acceptReason(raw, top);
    return r.isEmpty ? null : r;
  }

  /// v0.6.1 G1 ④：多条推荐理由合并为 1 次 JSON 数组请求（maxTokens 600）；
  /// 解析失败返回 null，由调用方逐条降级。成功后把每条按单篇缓存键写入 llm_cache。
  Future<Map<int, String>?> generateReasonsBatch(List<ReasonBatchItem> items) async {
    if (items.isEmpty) return null;
    final sys = _reasonSystem(await _profileFixedBlock());
    final buf = StringBuffer();
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      buf.writeln('[$i] ${_reasonUserPrompt(it.article, it.waterMark, it.evidence)}');
      buf.writeln();
    }
    buf
      ..writeln('请为以上 ${items.length} 篇文章各写一句不超过 40 字的中文推荐理由，规则同上。')
      ..writeln('只输出 JSON 数组，每项格式：{"i":序号,"reason":"理由"}，不要输出解释或 Markdown');
    final usr = buf.toString();
    final raw = await _execute(
      '相关性',
      'batch:${items.map((e) => e.pickId).join(',')}',
      (cfg, row) => client.chat(
        cfg,
        [
          AiChatMessage('system', sys, cacheControl: supportsPromptCacheControl(cfg)),
          AiChatMessage('user', usr),
        ],
        maxTokens: RuleConstants.aiReasonBatchMaxTokens,
      ),
    );
    if (raw == null) return null;
    final arr = extractJsonArray(raw);
    if (arr == null) return null;
    final out = <int, String>{};
    final row = await getConfig();
    for (final e in arr) {
      if (e is! Map) continue;
      final idx = int.tryParse('${e['i'] ?? ''}');
      if (idx == null || idx < 0 || idx >= items.length) continue;
      final it = items[idx];
      final r = _acceptReason((e['reason'] ?? '').toString(), it.evidence);
      if (r.isEmpty) continue;
      out[it.pickId] = r;
      if (row != null) {
        final singleUsr = _reasonUserPrompt(it.article, it.waterMark, it.evidence);
        final key = buildLlmCacheKey(providerId: row.id, model: row.model, taskType: '相关性', normalizedInput: '$sys\n$singleUsr');
        await putArtifact(
          llmCacheKind,
          key,
          jsonEncode({
            'text': r,
            'tokens_in': estimateTokenCount('$sys\n$singleUsr'),
            'tokens_out': estimateTokenCount(r),
            'cache_input': singleUsr,
          }),
        );
      }
    }
    return out.isEmpty ? null : out;
  }

  // ---------------------------------------------------------------------------
  // AI 能力 3：桥接卡（≤3 行）
  // ---------------------------------------------------------------------------

  Future<BridgeCardData?> generateBridgeCard({
    required Article article,
    required List<String> knownConcepts,
    required String goal,
    bool dense = false,
  }) async {
    if (knownConcepts.isEmpty) return null;
    final knownList = knownConcepts.take(16).map((e) => '- $e').join('\n');
    final profileBlock = await _profileFixedBlock();
    final system = '你是善于搭脚手架的中文阅读教练。只输出 JSON。\n'
        '请生成一张「桥接卡」，把这篇新内容挂到用户已知的概念上。\n'
        '要求：known 最多 2 项，必须原样取自「用户已知概念」；reach 用不超过 24 字说明这篇会带用户到哪里；不要编造用户没读过的东西。\n'
        '只输出 JSON：{"known":["…","…"],"reach":"…"}\n\n$profileBlock';
    final user = StringBuffer()
      ..writeln('文章标题：${article.title}')
      ..writeln('文章内容节选：${excerpt(article.plainTextCache, 1500)}')
      ..writeln('用户的阅读目标：${goal.trim().isEmpty ? '（未填写）' : goal.trim()}')
      ..writeln('用户已知概念（只能从这里挑「需知 A、B」）：')
      ..writeln(knownList)
      ..writeln(dense
          ? '用户在这类内容上刚标过「没读过」，请把脚手架搭得更密：先用更通俗的话解释前提，再说明这篇要带他到哪里。'
          : '请生成一张「桥接卡」，把这篇新内容挂到用户已知的概念上。');
    final usr = user.toString();
    final raw = await _executeCached(
      type: '桥接卡',
      payloadRef: 'article:${article.id}',
      cacheInput: '$system\n$usr',
      acceptRaw: (r) => !looksLikePromptLeak(r, allowMultiline: true),
      call: (cfg, row) => client.chat(
        cfg,
        [
          AiChatMessage('system', system, cacheControl: supportsPromptCacheControl(cfg)),
          AiChatMessage('user', usr),
        ],
        maxTokens: 220,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    final json = extractJsonObject(raw);
    if (json == null) return null;
    final parsed = BridgeCardData.fromJson(json);
    if (parsed == null) return null;
    if (parsed.known.any((e) => looksLikePromptLeak(e)) || looksLikePromptLeak(parsed.reach)) return null;
    final knownTokens = knownConcepts.map(tokenize).toList();
    final verified = <String>[];
    for (final k in parsed.known) {
      final kt = tokenize(k);
      final ok = kt.isNotEmpty && knownTokens.any((src) => src.isNotEmpty && (kt.any(src.contains) || src.any(kt.contains)));
      if (ok) verified.add(k);
    }
    if (verified.isEmpty) return null;
    final card = BridgeCardData(
      known: verified.take(2).toList(),
      reach: parsed.reach.length > 40 ? '${parsed.reach.substring(0, 38)}…' : parsed.reach,
    );
    await putArtifact('bridge', '${article.id}', jsonEncode(card.toJson()));
    return card;
  }

  Future<BridgeCardData?> cachedBridge(int articleId) async {
    final a = await getArtifact('bridge', '$articleId');
    if (a == null) return null;
    try {
      final m = jsonDecode(a.contentJson);
      if (m is! Map) return null;
      final card = BridgeCardData.fromJson(Map<String, dynamic>.from(m));
      if (card == null) return null;
      if (card.known.any((e) => looksLikePromptLeak(e)) || looksLikePromptLeak(card.reach)) return null;
      return card;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // AI 能力 4：前置概念解释卡（最多 3 张）
  // ---------------------------------------------------------------------------

  Future<List<ConceptCard>?> generateConceptCards({required Article article}) async {
    final profileBlock = await _profileFixedBlock();
    final system = '你是耐心的中文科普作者。只输出 JSON。\n'
        '请找出读懂这篇文章最需要的 1–3 个前置概念，每个用不超过 80 字的中文解释清楚，不添加原文没有的事实。\n'
        '只输出 JSON：{"concepts":[{"term":"概念名","explanation":"解释"}]}\n\n$profileBlock';
    final usr = '文章标题：${article.title}\n文章内容节选：${excerpt(article.plainTextCache, 1800)}';
    final raw = await _executeCached(
      type: '前置概念',
      payloadRef: 'article:${article.id}',
      cacheInput: '$system\n$usr',
      acceptRaw: (r) => !looksLikePromptLeak(r, allowMultiline: true),
      call: (cfg, row) => client.chat(
        cfg,
        [
          AiChatMessage('system', system, cacheControl: supportsPromptCacheControl(cfg)),
          AiChatMessage('user', usr),
        ],
        maxTokens: RuleConstants.aiConceptMaxTokens,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    final json = extractJsonObject(raw);
    if (json == null) return null;
    final listRaw = json['concepts'];
    if (listRaw is! List) return null;
    final out = <ConceptCard>[];
    for (final c in listRaw) {
      final card = ConceptCard.fromJson(c);
      if (card != null && !looksLikePromptLeak(card.term) && !looksLikePromptLeak(card.explanation)) {
        out.add(ConceptCard(
          term: card.term.length > 24 ? card.term.substring(0, 24) : card.term,
          explanation: card.explanation.length > 120 ? '${card.explanation.substring(0, 118)}…' : card.explanation,
        ));
      }
      if (out.length >= 3) break;
    }
    if (out.isEmpty) return null;
    await putArtifact('concepts', '${article.id}', jsonEncode(out.map((e) => e.toJson()).toList()));
    return out;
  }

  Future<List<ConceptCard>?> cachedConcepts(int articleId) async {
    final a = await getArtifact('concepts', '$articleId');
    if (a == null) return null;
    try {
      final list = jsonDecode(a.contentJson);
      if (list is! List) return null;
      final cards = list
          .map(ConceptCard.fromJson)
          .whereType<ConceptCard>()
          .where((c) => !looksLikePromptLeak(c.term) && !looksLikePromptLeak(c.explanation))
          .toList();
      return cards.isEmpty ? null : cards;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // v0.7.0 U4：路径级 AI 陪读（带离线降级；熔断时绝不发请求）
  // ---------------------------------------------------------------------------

  Future<CompanionAdvice> pathCompanion({required String context, required String offlineText}) async {
    final status = await runtimeStatus();
    if (!status.configured || !status.hasKey || status.pureRss) {
      return CompanionAdvice(text: offlineText, mode: 'offline');
    }
    if (status.breakerOpen) {
      return CompanionAdvice(text: 'AI 陪读暂时熔断（${status.breakerCauseLabel}），先用离线建议：$offlineText', mode: 'degraded');
    }
    final prompt = StringBuffer()
      ..writeln('以下是用户当前 7 天路线、最近成长证据册与水位变化（均来自本机真实记录）：')
      ..writeln(context.trim().isEmpty ? '（暂无记录）' : context.trim())
      ..writeln()
      ..writeln('请用不超过 110 字中文回答三件事：① 你现在卡在哪一层；② 下一步读什么；③ 为什么。只能依据上面的记录，不要编造，不要制造焦虑。只输出这三句建议。');
    final raw = await _execute(
      '陪读',
      'path-companion',
      (cfg, row) => client.chat(
        cfg,
        [
          const AiChatMessage('system', '你是克制、具体的中文阅读陪读助手。'),
          AiChatMessage('user', prompt.toString()),
        ],
        maxTokens: 240,
      ),
    );
    if (raw == null || raw.trim().isEmpty || looksLikePromptLeak(raw, allowMultiline: true)) {
      final nowStatus = await runtimeStatus();
      final cause = nowStatus.breakerOpen ? '暂时熔断（${nowStatus.breakerCauseLabel}）' : '暂时不可用';
      return CompanionAdvice(text: 'AI 陪读$cause，先用离线建议：$offlineText', mode: 'degraded');
    }
    final text = raw.trim().replaceAll('\n', ' ');
    if (looksLikePromptLeak(text, allowMultiline: true)) {
      return CompanionAdvice(text: offlineText, mode: 'degraded');
    }
    return CompanionAdvice(text: text.length > 220 ? '${text.substring(0, 218)}…' : text, mode: 'ai');
  }

  // ---------------------------------------------------------------------------
  // AI 能力 5：周度成长时刻 Top1
  // ---------------------------------------------------------------------------

  Future<String?> generateWeeklyGrowth({required String weekKey, required String context}) async {
    final prompt = StringBuffer()
      ..writeln('以下是用户本周的真实阅读记录（来自本地数据）：')
      ..writeln(context.trim().isEmpty ? '（本周暂无记录）' : context)
      ..writeln()
      ..writeln('请挑出「你从不懂到懂」的一个成长时刻，用不超过 60 字写成一句克制、具体的中文总结。只能引用上面的记录，不要编造。只输出这句话。');
    final raw = await _execute(
      '回顾',
      'week:$weekKey',
      (cfg, row) => client.chat(
        cfg,
        [
          const AiChatMessage('system', '你是诚实克制的中文学习复盘助手。'),
          AiChatMessage('user', prompt.toString()),
        ],
        maxTokens: 160,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    final t = raw.trim().replaceAll('\n', ' ').replaceAll(RegExp(r'^["“「]|["”」]$'), '');
    if (t.isEmpty || looksLikePromptLeak(t, allowMultiline: true)) return null;
    final out = t.length > 80 ? '${t.substring(0, 78)}…' : t;
    if (looksLikePromptLeak(out, allowMultiline: true)) return null;
    await putArtifact('weekly', weekKey, jsonEncode({'text': out}));
    return out;
  }

  Future<String?> cachedWeeklyGrowth(String weekKey) async {
    final a = await getArtifact('weekly', weekKey);
    if (a == null) return null;
    try {
      final m = jsonDecode(a.contentJson);
      final text = m is Map ? (m['text'] ?? '').toString() : null;
      if (text == null || text.trim().isEmpty || looksLikePromptLeak(text, allowMultiline: true)) return null;
      return text;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // AI 能力 6：和这篇文章聊聊（带上下文的多轮问答，v0.2）
  // ---------------------------------------------------------------------------

  /// [history] 只含此前的对话轮次（不含本次 [question]）。
  /// 回答只依据文章正文节选；文章没写到的会明说「文章没提到」，不编造原文观点。
  Future<String?> askAboutArticle({
    required Article article,
    List<AiChatTurn> history = const [],
    required String question,
  }) async {
    final q = question.trim();
    if (q.isEmpty) return null;
    final prompt = StringBuffer()
      ..writeln('文章标题：${article.title}')
      ..writeln('文章正文节选（最多 3500 字）：')
      ..writeln(excerpt(article.plainTextCache, 3500))
      ..writeln();
    if (history.isNotEmpty) {
      prompt.writeln('之前的对话（从早到晚）：');
      final recent = history.length > 6 ? history.sublist(history.length - 6) : history;
      for (final t in recent) {
        prompt.writeln('${t.role == AiChatTurn.user ? '用户' : '助手'}：${excerpt(t.content, 260)}');
      }
      prompt.writeln();
    }
    prompt
      ..writeln('用户的问题：$q')
      ..writeln()
      ..writeln('回答要求：先直接回答，再给出原文依据（可引用原文短句）；原文里没有写到的，明确说「文章没提到」，可补充常识但标注「补充」；不要编造原文观点。中文，不超过 180 字。');
    final raw = await _execute(
      '文章问答',
      'article:${article.id}',
      (cfg, row) => client.chat(
        cfg,
        [
          const AiChatMessage('system', '你是严谨、克制的中文阅读助手，只依据给定文章回答。'),
          AiChatMessage('user', prompt.toString()),
        ],
        maxTokens: 420,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    var text = raw.trim();
    if (text.length > 520) text = '${text.substring(0, 519)}…';
    return text.isEmpty ? null : text;
  }

  // ---------------------------------------------------------------------------
  // AI 能力 7：划词解释（选中一句话 → 用人话解释，v0.2）
  // ---------------------------------------------------------------------------

  Future<String?> explainSelection({required Article article, required String selectedText}) async {
    final sel = selectedText.trim();
    if (sel.isEmpty) return null;
    final prompt = StringBuffer()
      ..writeln('文章标题：${article.title}')
      ..writeln('文章上下文节选：${excerpt(article.plainTextCache, 1500)}')
      ..writeln('用户划选的句子或段落：「${excerpt(sel, 500)}」')
      ..writeln()
      ..writeln('请用不超过 120 字的中文解释这段话的意思（说人话，必要时打个比方）；如有术语，顺带一句话说明。只解释，不评价。');
    final raw = await _execute(
      '划词解释',
      'article:${article.id}',
      (cfg, row) => client.chat(
        cfg,
        [
          const AiChatMessage('system', '你是耐心的中文科普作者，善于把难句子讲成大白话。'),
          AiChatMessage('user', prompt.toString()),
        ],
        maxTokens: 260,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    var text = raw.trim().replaceAll(RegExp(r'^(解释|这段话的意思是|意思是)[:：]\s*'), '');
    if (text.length > 260) text = '${text.substring(0, 259)}…';
    if (looksLikePromptLeak(text, allowMultiline: true)) return null;
    return text.isEmpty ? null : text;
  }

  // ---------------------------------------------------------------------------
  // AI 能力 8：一键生成读书笔记（v0.2）
  // ---------------------------------------------------------------------------

  Future<String?> generateReadingNote({required Article article}) async {
    final prompt = StringBuffer()
      ..writeln('文章标题：${article.title}')
      ..writeln('文章正文节选：')
      ..writeln(excerpt(article.plainTextCache, 2400))
      ..writeln()
      ..writeln('请为这篇文章写一则不超过 120 字的中文读书笔记：开头用一句话概括核心观点，再用「•」列 2 条要点（或 1 个可以继续追问的问题）。只依据原文，不要编造；直接输出笔记正文，不要标题、不要 Markdown 语法。');
    final raw = await _execute(
      'AI笔记',
      'article:${article.id}',
      (cfg, row) => client.chat(
        cfg,
        [
          const AiChatMessage('system', '你是克制、准确的中文读书笔记助手。'),
          AiChatMessage('user', prompt.toString()),
        ],
        maxTokens: 320,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    var text = raw.trim().replaceAll(RegExp(r'^```[a-z]*\n?|\n?```$'), '').replaceAll('**', '').trim();
    if (text.length > 400) text = '${text.substring(0, 399)}…';
    if (looksLikePromptLeak(text, allowMultiline: true)) return null;
    return text.isEmpty ? null : text;
  }

  // ---------------------------------------------------------------------------
  // AI 能力 9：今日阅读简报（v0.3，跨文章，缓存到 ai_artifacts kind=briefing）
  // ---------------------------------------------------------------------------

  Future<String?> generateDailyBriefing({required String date, required List<DailyBriefItem> items}) async {
    if (items.isEmpty) return null;
    // v0.7.1 M2：简报固定只基于「今日精选前 10 条」，不随加载更多膨胀；文案写实际列出条数
    final top = items.take(10).toList();
    final listed = top.length;
    // v0.7.2 N1：传入的旧理由也先走展示端过滤，避免脏文案污染简报输入
    final list = top
        .map((e) => '- 《${e.title}》（${e.source}）｜推荐理由：${safeReasonForDisplay(e.reason, waterMark: WaterMark.review)}')
        .join('\n');
    final prompt = StringBuffer()
      ..writeln('以下是基于今日精选 $listed 条（最多前 10 条）整理的清单：')
      ..writeln(list)
      ..writeln()
      ..writeln('请写一份「今日阅读简报」，要求：')
      ..writeln('1) 用不超过 120 字的中文，2–3 句话；')
      ..writeln('2) 先点出今天这批文章的共同主题，再建议先读哪 1–2 篇、为什么（必须引用上面的标题或理由）；')
      ..writeln('3) 不得编造列表以外的事实，不要用 Markdown、不要标题、不要引号。');
    final raw = await _execute(
      '今日简报',
      'day:$date',
      (cfg, row) => client.chat(
        cfg,
        [
          const AiChatMessage('system', '你是克制、诚实的中文阅读编辑，只依据给定列表说话。'),
          AiChatMessage('user', prompt.toString()),
        ],
        maxTokens: 260,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    var text = raw.trim().replaceAll(RegExp(r'^```[a-z]*\n?|\n?```$'), '').replaceAll('**', '').replaceAll('\n', ' ').trim();
    text = text.replaceAll(RegExp(r'^["“「]|["”」]$'), '');
    if (text.isEmpty || looksLikePromptLeak(text, allowMultiline: true)) return null;
    if (text.length > 220) text = '${text.substring(0, 218)}…';
    // v0.7.1 M2：缓存键保持不变，写入版本与依据条数；旧版无版本缓存读取时判为过期并重新生成
    await putArtifact('briefing', date, jsonEncode({'text': text, 'briefingVersion': 2, 'basedOn': listed}));
    return text;
  }

  Future<String?> cachedDailyBriefing(String date) async {
    final a = await getArtifact('briefing', date);
    if (a == null) return null;
    try {
      final m = jsonDecode(a.contentJson);
      if (m is! Map) return null;
      final ver = (m['briefingVersion'] is num) ? (m['briefingVersion'] as num).toInt() : 0;
      final text = (m['text'] ?? '').toString();
      if (ver < 2 || text.trim().isEmpty || looksLikePromptLeak(text, allowMultiline: true)) return null;
      return text;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // AI 能力 10：三句话速览（v0.3，文章详情页，缓存 kind=tldr）
  // ---------------------------------------------------------------------------

  Future<String?> generateTldr({required Article article}) async {
    final profileBlock = await _profileFixedBlock();
    final system = '你是准确、克制的中文阅读助手，只依据原文。\n'
        '请写「三句话速览」：\n'
        '1. 这篇文章到底想说什么；2. 它最关键的一个论据或事实；3. 读完能带走什么（一个结论、方法或值得追问的问题）。\n'
        '要求：每句不超过 50 字，只依据原文，不编造；分 3 行输出，每行以「1. 」「2. 」「3. 」开头，不要多余解释。\n\n$profileBlock';
    final usr = '文章标题：${article.title}\n文章正文节选：\n${excerpt(article.plainTextCache, 2600)}';
    final raw = await _executeCached(
      type: '三句话',
      payloadRef: 'article:${article.id}',
      cacheInput: '$system\n$usr',
      acceptRaw: (r) => !looksLikePromptLeak(r, allowMultiline: true),
      call: (cfg, row) => client.chat(
        cfg,
        [
          AiChatMessage('system', system, cacheControl: supportsPromptCacheControl(cfg)),
          AiChatMessage('user', usr),
        ],
        maxTokens: 300,
      ),
    );
    if (raw == null) return null;
    if (looksLikePromptLeak(raw, allowMultiline: true)) return null;
    final lines = raw
        .trim()
        .replaceAll('**', '')
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;
    final out = lines.take(4).map((e) => e.length > 90 ? '${e.substring(0, 88)}…' : e).join('\n');
    if (out.length > 360) return null;
    if (looksLikePromptLeak(out, allowMultiline: true)) return null;
    await putArtifact('tldr', '${article.id}', jsonEncode({'text': out}));
    return out;
  }

  Future<String?> cachedTldr(int articleId) async {
    final a = await getArtifact('tldr', '$articleId');
    if (a == null) return null;
    try {
      final m = jsonDecode(a.contentJson);
      final text = m is Map ? (m['text'] ?? '').toString() : null;
      if (text == null || text.trim().isEmpty || looksLikePromptLeak(text, allowMultiline: true)) return null;
      return text;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // v0.5.1：「和这篇聊聊」对话持久化（存 ai_artifacts，kind=chat，entity_key=articleId）
  // 关闭弹层 / 退出 App 后再打开仍能看到历史；不新增表结构。
  // ---------------------------------------------------------------------------

  static const String chatArtifactKind = 'chat';
  static const int maxStoredChatTurns = 40;

  Future<List<AiChatTurn>> loadChatTurns(int articleId) async {
    final a = await getArtifact(chatArtifactKind, '$articleId');
    if (a == null) return const [];
    try {
      final list = jsonDecode(a.contentJson);
      if (list is! List) return const [];
      final out = <AiChatTurn>[];
      for (final e in list) {
        if (e is! Map) continue;
        final role = (e['role'] ?? '').toString() == AiChatTurn.user ? AiChatTurn.user : AiChatTurn.assistant;
        final content = (e['content'] ?? '').toString();
        if (content.trim().isEmpty) continue;
        out.add(AiChatTurn(role, content));
      }
      return out.length > maxStoredChatTurns ? out.sublist(out.length - maxStoredChatTurns) : out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveChatTurns(int articleId, List<AiChatTurn> turns) async {
    final clipped = turns.length > maxStoredChatTurns ? turns.sublist(turns.length - maxStoredChatTurns) : turns;
    final payload = clipped.map((t) => {'role': t.role, 'content': t.content}).toList();
    await putArtifact(chatArtifactKind, '$articleId', jsonEncode(payload));
  }

  Future<void> clearChatTurns(int articleId) async {
    await (db.delete(db.aiArtifacts)..where((t) => t.kind.equals(chatArtifactKind) & t.entityKey.equals('$articleId'))).go();
  }

  // ---------------------------------------------------------------------------
  // AI 产物缓存
  // ---------------------------------------------------------------------------

  Future<void> putArtifact(String kind, String entityKey, String contentJson) async {
    final model = (await getConfig())?.model;
    final existing = await getArtifact(kind, entityKey);
    if (existing != null) {
      await (db.update(db.aiArtifacts)..where((t) => t.id.equals(existing.id))).write(AiArtifactsCompanion(
        contentJson: Value(contentJson),
        model: Value(model),
        createdAt: Value(DateTime.now()),
      ));
    } else {
      await db.into(db.aiArtifacts).insert(AiArtifactsCompanion.insert(
            kind: kind,
            entityKey: entityKey,
            contentJson: contentJson,
            model: Value(model),
          ));
    }
  }

  Future<AiArtifact?> getArtifact(String kind, String entityKey) async {
    return (db.select(db.aiArtifacts)
          ..where((t) => t.kind.equals(kind) & t.entityKey.equals(entityKey))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<AiArtifact>> artifactsOfKind(String kind) {
    return (db.select(db.aiArtifacts)..where((t) => t.kind.equals(kind))).get();
  }

  /// v0.7.2 N1：一次性历史脏数据清洗。
  /// 1) daily_picks.reason_text 命中提示词泄漏 / 规则元描述 → 改为本地规则人话理由；
  /// 2) ai_artifacts 缓存（llm_cache / tldr / briefing / weekly / 桥接卡 / 概念卡 / chat）中
  ///    命中泄漏的内容删除，让下次按正常流程重新生成或回退本地兜底；
  /// 3) 写入 migrationV72 标记，失败下次启动重试。返回清洗条数（供测试与日志）。
  Future<int> cleanLeakedDataV72({DateTime? at}) async {
    var cleaned = 0;
    final picks = await db.select(db.dailyPicks).get();
    for (final p in picks) {
      final bad = p.reasonText.trim().isEmpty || looksLikeAnyPromptLeak(p.reasonText);
      if (!bad) continue;
      final fallback = localRuleReason(p.waterMark);
      if (p.reasonText == fallback) continue;
      await (db.update(db.dailyPicks)..where((t) => t.id.equals(p.id))).write(DailyPicksCompanion(reasonText: Value(fallback)));
      cleaned++;
    }
    final artifacts = await db.select(db.aiArtifacts).get();
    for (final a in artifacts) {
      var dirty = false;
      try {
        final decoded = jsonDecode(a.contentJson);
        dirty = _artifactContainsLeak(decoded);
      } catch (_) {
        dirty = looksLikeAnyPromptLeak(a.contentJson);
      }
      if (!dirty) continue;
      await (db.delete(db.aiArtifacts)..where((t) => t.id.equals(a.id))).go();
      cleaned++;
    }
    await kv.setBool(StateKeys.migrationV72, true);
    return cleaned;
  }

  static bool _artifactContainsLeak(dynamic node) {
    if (node == null) return false;
    if (node is String) return looksLikePromptLeak(node, allowMultiline: true);
    if (node is List) return node.any(_artifactContainsLeak);
    if (node is Map) {
      // llm_cache 会保存 cache_input / prompt 原文，不能拿它判断是否泄漏；只扫真正会展示的字段
      for (final e in node.entries) {
        final k = e.key.toString();
        if (k == 'cache_input' || k == 'prompt') continue;
        if (k == 'tokens_in' || k == 'tokens_out' || k == 'tokens' || k == 'briefingVersion' || k == 'basedOn') continue;
        if (_artifactContainsLeak(e.value)) return true;
      }
    }
    return false;
  }
}

/// 今日阅读简报的输入条目（v0.3）
class DailyBriefItem {
  final String title;
  final String reason;
  final String source;
  const DailyBriefItem({required this.title, required this.reason, required this.source});
}

/// 文章内问答的一轮对话（v0.2）
class AiChatTurn {
  static const user = 'user';
  static const assistant = 'assistant';
  final String role;
  final String content;
  const AiChatTurn(this.role, this.content);
}

/// AI 任务状态（§6.3）
class AiTaskState {
  static const queued = 'queued';
  static const calling = 'calling';
  static const succeeded = 'succeeded';
  static const failed = 'failed';
  static const skipped = 'skipped';
}

class AiConfigException implements Exception {
  final String message;
  const AiConfigException(this.message);

  @override
  String toString() => message;
}

/// 从模型输出中稳健地抽取 JSON 对象（容忍 ```json 围栏与前后废话）
Map<String, dynamic>? extractJsonObject(String raw) {
  var s = raw.trim();
  s = s.replaceAll(RegExp(r'^```[a-zA-Z]*\s*'), '').replaceAll(RegExp(r'\s*```\s*$'), '');
  final start = s.indexOf('{');
  final end = s.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    final d = jsonDecode(s.substring(start, end + 1));
    if (d is Map) return Map<String, dynamic>.from(d);
  } catch (_) {}
  return null;
}