import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/text_utils.dart';
import '../domain/water_rules.dart';
import 'key_value.dart';

class WaterChange {
  final int oldLevel;
  final int newLevel;
  final String domainName;
  final int domainId;

  const WaterChange({required this.oldLevel, required this.newLevel, required this.domainName, required this.domainId});

  bool get leveledUp => newLevel > oldLevel;
}

/// 领域 + 知识水位：证据写入、升级规则、手动校准。
class WaterLevelService {
  final AppDatabase db;
  final KeyValueStore kv;

  WaterLevelService(this.db, this.kv);

  Future<List<Domain>> listDomains() {
    return (db.select(db.domains)..orderBy([(t) => OrderingTerm.desc(t.waterLevel), (t) => OrderingTerm.asc(t.name)])).get();
  }

  Stream<List<Domain>> watchDomains() {
    return (db.select(db.domains)
          ..orderBy([(t) => OrderingTerm.desc(t.waterLevel), (t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Future<Domain?> domainById(int id) {
    return (db.select(db.domains)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<Domain> ensureDomain(String rawName, {String source = 'AI聚类', int initialLevel = RuleConstants.defaultLevelOtherDomain}) async {
    final name = rawName.trim();
    final existing = await (db.select(db.domains)..where((t) => t.name.equals(name))).getSingleOrNull();
    if (existing != null) return existing;
    final now = DateTime.now();
    final id = await db.into(db.domains).insert(DomainsCompanion.insert(
          name: name,
          source: Value(source),
          waterLevel: Value(initialLevel.clamp(0, RuleConstants.maxWaterLevel)),
          createdAt: Value(now),
          levelUpdatedAt: Value(now),
        ));
    return Domain(
      id: id,
      name: name,
      source: source,
      waterLevel: initialLevel.clamp(0, RuleConstants.maxWaterLevel),
      createdAt: now,
      levelUpdatedAt: now,
    );
  }

  /// 按时间升序取某领域的全部日志
  Future<List<WaterLevelLog>> logsOfDomain(int domainId) {
    return (db.select(db.waterLevelLogs)
          ..where((t) => t.domainId.equals(domainId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<Map<int, List<WaterLevelLog>>> logsGroupedByDomain() async {
    final all = await (db.select(db.waterLevelLogs)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
    final map = <int, List<WaterLevelLog>>{};
    for (final l in all) {
      map.putIfAbsent(l.domainId, () => []).add(l);
    }
    return map;
  }

  static WaterLogView toView(WaterLevelLog l) {
    List<String> refs = const [];
    try {
      final raw = jsonDecode(l.evidenceRefs);
      if (raw is List) refs = raw.map((e) => e.toString()).toList();
    } catch (_) {}
    return WaterLogView(
      oldLevel: l.oldLevel,
      newLevel: l.newLevel,
      triggerType: l.triggerType,
      createdAt: l.createdAt,
      refs: refs,
    );
  }

  /// 记录一次水位证据；返回变化结果。dedupe=true 时同一 trigger + ref 不重复记。
  /// v0.5.2（P2-29）：[delta] < 0 时走自动下降通道（每次 -1 级，仍受 14 天冷静期 / 手动校准 7 天冻结约束）。
  Future<WaterChange?> recordEvidence({
    required int domainId,
    required String triggerType,
    List<String> refs = const [],
    DateTime? at,
    bool dedupe = false,
    int delta = 0,
  }) async {
    final domain = await domainById(domainId);
    if (domain == null) return null;
    final logs = await logsOfDomain(domainId);
    if (dedupe && refs.isNotEmpty || triggerType == TriggerType.readSuccess && refs.isNotEmpty) {
      for (final l in logs) {
        if (l.triggerType != triggerType) continue;
        try {
          final prevRefs = (jsonDecode(l.evidenceRefs) as List).map((e) => e.toString()).toSet();
          if (refs.any(prevRefs.contains)) return null;
        } catch (_) {}
      }
    }
    final now = at ?? DateTime.now();
    final history = logs.map(toView).toList();
    final newLevel = evaluateWaterAfterEvidence(
      history: history,
      currentLevel: domain.waterLevel,
      triggerType: triggerType,
      now: now,
      currentRefs: refs,
      forceDowngrade: delta < 0,
    );
    await db.into(db.waterLevelLogs).insert(WaterLevelLogsCompanion.insert(
          domainId: domainId,
          oldLevel: domain.waterLevel,
          newLevel: newLevel,
          triggerType: triggerType,
          evidenceRefs: Value(jsonEncode(refs)),
          createdAt: Value(now),
        ));
    if (newLevel != domain.waterLevel) {
      await (db.update(db.domains)..where((t) => t.id.equals(domainId))).write(DomainsCompanion(
        waterLevel: Value(newLevel),
        levelUpdatedAt: Value(now),
      ));
    }
    return WaterChange(
      oldLevel: domain.waterLevel,
      newLevel: newLevel,
      domainName: domain.name,
      domainId: domainId,
    );
  }

  /// 用户手动校准水位（trigger_type=manual）
  Future<bool> manualCalibrate(int domainId, int level, {DateTime? at}) async {
    final domain = await domainById(domainId);
    if (domain == null) return false;
    final target = level.clamp(RuleConstants.minWaterLevel, RuleConstants.maxWaterLevel);
    if (target == domain.waterLevel) return false;
    final now = at ?? DateTime.now();
    await db.into(db.waterLevelLogs).insert(WaterLevelLogsCompanion.insert(
          domainId: domainId,
          oldLevel: domain.waterLevel,
          newLevel: target,
          triggerType: TriggerType.manual,
          evidenceRefs: const Value('[]'),
          createdAt: Value(now),
        ));
    await (db.update(db.domains)..where((t) => t.id.equals(domainId))).write(DomainsCompanion(
          waterLevel: Value(target),
          levelUpdatedAt: Value(now),
        ));
    return true;
  }

  Future<int> strongStreak(int domainId) async {
    final logs = await logsOfDomain(domainId);
    return currentStrongStreak(logs.map(toView).toList());
  }

  Future<bool> hasLeveledUpThisWeek(int domainId, {DateTime? now}) async {
    final logs = await logsOfDomain(domainId);
    return leveledUpThisWeek(logs.map(toView).toList(), now ?? DateTime.now());
  }

  /// 证据按领域计数（自 since 起）
  Future<Map<int, int>> evidenceCountsSince(DateTime since) async {
    final logs = await db.select(db.waterLevelLogs).get();
    final out = <int, int>{};
    for (final l in logs) {
      if (!l.createdAt.isBefore(since)) {
        out[l.domainId] = (out[l.domainId] ?? 0) + 1;
      }
    }
    return out;
  }

  // ---------------------------------------------------------------------------
  // v0.3：用户自行添加 / 删除领域
  // ---------------------------------------------------------------------------

  /// 添加一个自定义领域（默认 Lv.1「刚起步」）。重名时抛 [DomainNameException]。
  Future<Domain> addCustomDomain(String rawName, {int initialLevel = RuleConstants.defaultLevelOtherDomain}) async {
    final name = rawName.trim();
    if (name.isEmpty) throw const DomainNameException('请输入领域名称');
    if (name.length > 12) throw const DomainNameException('领域名称最多 12 个字');
    final existing = await (db.select(db.domains)..where((t) => t.name.equals(name))).getSingleOrNull();
    if (existing != null) throw DomainNameException('已经有「$name」这个领域了');
    // 如果之前被删过，解除墓碑
    await kv.remove(StateKeys.domainDeleted(name));
    final now = DateTime.now();
    final lv = initialLevel.clamp(RuleConstants.minWaterLevel, RuleConstants.maxWaterLevel);
    final id = await db.into(db.domains).insert(DomainsCompanion.insert(
          name: name,
          source: const Value('用户自定义'),
          waterLevel: Value(lv),
          createdAt: Value(now),
          levelUpdatedAt: Value(now),
        ));
    final all = await db.select(db.domains).get();
    // 给已有文章补标这个新领域（按关键词 / 名称命中）
    final rows = await db.select(db.articles).get();
    for (final a in rows) {
      if (const {ArticleStatus.skipped, ArticleStatus.cooldown, ArticleStatus.expired}.contains(a.status)) continue;
      final topics = Map<int, double>.from(decodeTopics(a.topics));
      final kws = kDomainKeywords[name];
      final text = '${a.title}\n${excerpt(a.plainTextCache, 1500)}';
      double? rel;
      if (kws != null) {
        if (matchedKeywords(text, kws).isNotEmpty) rel = 0.6;
      } else if (text.toLowerCase().contains(name.toLowerCase())) {
        rel = 0.6;
      }
      if (rel != null && !topics.containsKey(id)) {
        topics[id] = rel;
        await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(ArticlesCompanion(topics: Value(encodeTopics(topics))));
      }
    }
    return all.firstWhere((d) => d.id == id, orElse: () => Domain(id: id, name: name, source: '用户自定义', waterLevel: lv, createdAt: now, levelUpdatedAt: now));
  }

  /// 删除领域：同时清掉它的水位日志、从画像的「已有基础领域」与文章 topics 里摘掉；
  /// 记一个墓碑，避免本地领域自动生长 / AI 聚类又把它建回来。
  Future<void> deleteDomain(int domainId) async {
    final domain = await domainById(domainId);
    if (domain == null) return;
    await db.transaction(() async {
      await (db.delete(db.waterLevelLogs)..where((t) => t.domainId.equals(domainId))).go();
      await (db.delete(db.domains)..where((t) => t.id.equals(domainId))).go();
      final rows = await db.select(db.articles).get();
      for (final a in rows) {
        final topics = decodeTopics(a.topics);
        if (!topics.containsKey(domainId)) continue;
        topics.remove(domainId);
        await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(ArticlesCompanion(topics: Value(encodeTopics(topics))));
      }
      final profile = await (db.select(db.userProfiles)..where((t) => t.id.equals(1))).getSingleOrNull();
      if (profile != null) {
        final known = decodeStringList(profile.knownDomains);
        if (known.contains(domain.name)) {
          known.remove(domain.name);
          await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(UserProfilesCompanion(knownDomains: Value(encodeList(known))));
        }
      }
      await kv.set(StateKeys.domainDeleted(domain.name), '1');
    });
  }

  /// v0.4 迁移：v0.3 里「本地识别」的自动领域一律起步 Lv.2（知识地图上全显示「有基础」）。
  /// 升级后：凡是从来没有过水位证据（water_logs 为空）的自动领域，水位改回 Lv.1「入门」——
  /// 它只代表「你订阅的内容里这类话题多」，不代表用户有基础；已有证据 / 手动校准过的不动。
  Future<int> normalizeAutoDomainLevels() async {
    final auto = await (db.select(db.domains)..where((t) => t.source.equals('本地识别'))).get();
    var changed = 0;
    for (final d in auto) {
      if (d.waterLevel != RuleConstants.defaultLevelKnownDomain) continue;
      final logs = await (db.select(db.waterLevelLogs)..where((t) => t.domainId.equals(d.id))).get();
      if (logs.isNotEmpty) continue;
      await (db.update(db.domains)..where((t) => t.id.equals(d.id))).write(DomainsCompanion(
            waterLevel: const Value(RuleConstants.defaultLevelAutoDomain),
            levelUpdatedAt: Value(DateTime.now()),
          ));
      changed++;
    }
    return changed;
  }

  /// v0.5.2（P2-28）：按当前画像的阶段 + 深度偏好算出自动领域的动态起步水位。
  Future<int> dynamicAutoInitialLevel() async {
    final p = await (db.select(db.userProfiles)..where((t) => t.id.equals(1))).getSingleOrNull();
    return initialAutoDomainLevel(
      stage: p?.stage ?? '',
      depthPref: p?.depthPref ?? DepthTag.analysis,
    );
  }

  /// v0.5.2 迁移：把「本地识别」且没有任何水位日志（没证据、没手动校准）的自动领域，
  /// 按动态初始水位规则重定起步水位（1–3）；有日志 / 用户自定义 / 问卷领域不动。
  Future<int> retuneAutoDomainLevels(int targetLevel) async {
    final target = targetLevel.clamp(RuleConstants.defaultLevelAutoDomain, RuleConstants.maxAutoDomainInitialLevel);
    final auto = await (db.select(db.domains)..where((t) => t.source.equals('本地识别'))).get();
    var changed = 0;
    for (final d in auto) {
      if (d.waterLevel == target) continue;
      final logs = await (db.select(db.waterLevelLogs)..where((t) => t.domainId.equals(d.id))).get();
      if (logs.isNotEmpty) continue;
      await (db.update(db.domains)..where((t) => t.id.equals(d.id))).write(DomainsCompanion(
            waterLevel: Value(target),
            levelUpdatedAt: Value(DateTime.now()),
          ));
      changed++;
    }
    return changed;
  }

  Future<bool> isDomainTombstoned(String name) async => kv.getBool(StateKeys.domainDeleted(name));
}

class DomainNameException implements Exception {
  final String message;
  const DomainNameException(this.message);

  @override
  String toString() => message;
}