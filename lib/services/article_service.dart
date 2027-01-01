import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/text_utils.dart';
import '../domain/water_rules.dart';
import 'ai_task_service.dart';
import 'analytics_service.dart';
import 'cooldown_service.dart';
import 'growth_service.dart';
import 'key_value.dart';
import 'water_level_service.dart';

/// 「稍后再读」清单条目（v0.3）
class DeferredArticle {
  final Article article;
  final String sourceTitle;
  final DateTime deferredAt;

  /// 阅读进度 0–1
  final double progress;

  const DeferredArticle({required this.article, required this.sourceTitle, required this.deferredAt, required this.progress});
}

/// 文章相关的用户行为：打开、阅读原文、高亮、笔记、收藏、跳过、本地领域标注。
class ArticleService {
  final AppDatabase db;
  final KeyValueStore kv;
  final WaterLevelService water;
  final CooldownService cooldown;
  final AiTaskService ai;
  final AnalyticsService analytics;
  final GrowthService? growth;

  ArticleService({
    required this.db,
    required this.kv,
    required this.water,
    required this.cooldown,
    required this.ai,
    required this.analytics,
    this.growth,
  });

  Future<Article?> getArticle(int id) {
    return (db.select(db.articles)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<Article?> watchArticle(int id) {
    return (db.select(db.articles)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// 按 topics 相关度最高且仍存在的领域
  static int? primaryDomainId(Article a, List<Domain> domains) {
    final topics = decodeTopics(a.topics);
    if (topics.isEmpty) return null;
    final ids = domains.map((e) => e.id).toSet();
    int? best;
    double bestRel = -1;
    topics.forEach((id, rel) {
      if (!ids.contains(id)) return;
      if (rel > bestRel) {
        bestRel = rel;
        best = id;
      }
    });
    return best;
  }

  Future<Domain?> primaryDomain(Article a) async {
    final domains = await db.select(db.domains).get();
    final id = primaryDomainId(a, domains);
    if (id == null) return null;
    for (final d in domains) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// 打开详情即视为「已读」（今日流命中率口径），但不直接产生水位证据。
  Future<void> markOpened(int articleId, {DateTime? at}) async {
    final a = await getArticle(articleId);
    if (a == null) return;
    final now = at ?? DateTime.now();
    // v0.3：「稍后再读」里的文章打开后仍留在稍后再读清单（只记阅读进度），直到用户点「移回」
    final keepDeferred = a.status == ArticleStatus.deferred;
    await db.transaction(() async {
      if (a.readAt == null || (!keepDeferred && a.status != ArticleStatus.read)) {
        await (db.update(db.articles)..where((t) => t.id.equals(articleId))).write(ArticlesCompanion(
          readAt: Value(a.readAt ?? now),
          status: keepDeferred ? const Value.absent() : const Value(ArticleStatus.read),
        ));
      }
      await (db.update(db.dailyPicks)..where((t) => t.articleId.equals(articleId) & t.status.equals(PickStatus.pending)))
          .write(const DailyPicksCompanion(status: Value(PickStatus.read)));
    });
  }

  /// v0.5.1：点「阅读原文」只算「打开过原文」（命中率口径），**不再直接写 read_success 水位证据**；
  /// 「读完」证据改由真实阅读行为触发（见 [recordFinishReading]）。
  Future<void> recordOriginalOpen(int articleId, {DateTime? at}) async {
    await markOpened(articleId, at: at);
    await analytics.log('original_open', payload: {'articleId': articleId});
  }

  /// v0.5.1：真实阅读证据。滚到底（进度 ≥97%）或有效停留（≥45 秒且读到一半）时调用；
  /// 同一篇只记一次 read_success（[WaterLevelService.recordEvidence] 按 `article:<id>` 去重）。
  /// 返回水位变化；没归入领域或已记过返回 null。
  Future<WaterChange?> recordFinishReading(int articleId, {DateTime? at}) async {
    await markOpened(articleId, at: at);
    final now = at ?? DateTime.now();
    final a = await getArticle(articleId);
    if (a == null || a.topics == '{}') return null;
    final d = await primaryDomain(a);
    if (d == null) return null;
    final change = await water.recordEvidence(
      domainId: d.id,
      triggerType: TriggerType.readSuccess,
      refs: ['article:$articleId'],
      at: now,
      dedupe: true,
    );
    if (change != null) {
      await kv.set(StateKeys.readDone(articleId), now.toIso8601String());
      await analytics.log('read_finish', payload: {'articleId': articleId});
      await growth?.recordReadingDay(at: now);
      await growth?.checkMilestones(now: now);
    }
    return change;
  }

  /// 是否已经留下「读完」证据（v0.5.1）
  Future<bool> hasFinishedReading(int articleId) async => (await kv.get(StateKeys.readDone(articleId))) != null;

  /// v0.6.2 H6：读完后轻量三选反馈（懂了 / 半懂 / 没懂）。
  /// 不替代滚到底 / 停留 45 秒的真实读完判定；按 v0.5.2 双向校准规则写入领域水位证据：
  /// 懂了 → 强证据（连续 3 次可升级）；半懂 → 模糊，不升降；没懂 → 连续 2 次且近 14 天无强证据可触发 -1 级。
  Future<WaterChange?> recordReadFeedback(int articleId, String feedback, {DateTime? at}) async {
    if (!ReadFeedback.all.contains(feedback)) return null;
    final a = await getArticle(articleId);
    if (a == null || a.topics == '{}') return null;
    final d = await primaryDomain(a);
    if (d == null) return null;
    final now = at ?? DateTime.now();
    final change = await water.recordEvidence(
      domainId: d.id,
      triggerType: ReadFeedback.toTrigger(feedback),
      refs: ['read_feedback:$articleId:$feedback', 'article:$articleId'],
      at: now,
      dedupe: true,
    );
    await kv.set(StateKeys.readFeedback(articleId), feedback);
    await analytics.log('read_feedback', payload: {'articleId': articleId, 'feedback': feedback});
    // v0.7.0 U3：读完三选纳入成长证据册（只记判断与文章标题，不存正文）
    try {
      await growth?.addArtifact(
        kind: 'check_card',
        title: '读完三选：${feedback} · ${a.title.length > 40 ? '${a.title.substring(0, 38)}…' : a.title}',
        content: {'articleId': articleId, 'feedback': feedback, 'trigger': ReadFeedback.toTrigger(feedback)},
        domainName: d.name,
        evidenceRefs: ['read_feedback:$articleId:$feedback', 'article:$articleId'],
        at: now,
      );
    } catch (_) {}
    return change;
  }

  Future<WaterChange?> _ratingEvidence(Article a, String rating, {String? ref}) async {
    final d = await primaryDomain(a);
    if (d == null) return null;
    return water.recordEvidence(
      domainId: d.id,
      triggerType: SelfRating.toTrigger(rating),
      refs: [if (ref != null) ref, 'article:${a.id}'],
    );
  }

  /// 保存高亮；带自评时立刻写入水位证据。返回水位变化（可能为 null）。
  Future<WaterChange?> addHighlight({
    required int articleId,
    required String quote,
    int offsetStart = 0,
    int offsetEnd = 0,
    String? rating,
  }) async {
    final a = await getArticle(articleId);
    if (a == null) return null;
    final cleanQuote = quote.trim();
    if (cleanQuote.isEmpty) return null;
    final noteId = await db.into(db.userNotes).insert(UserNotesCompanion.insert(
          articleId: articleId,
          quoteText: Value(cleanQuote.length > 800 ? cleanQuote.substring(0, 800) : cleanQuote),
          offsetStart: Value(offsetStart.clamp(0, 10000000)),
          offsetEnd: Value(offsetEnd.clamp(0, 10000000)),
          selfRating: Value(rating != null && SelfRating.all.contains(rating) ? rating : null),
        ));
    await markOpened(articleId);
    await analytics.log(AnalyticsEvents.highlight, payload: {'articleId': articleId, 'rating': rating, 'noteId': noteId});
    if (rating == null) return null;
    if (rating == SelfRating.notRead) {
      final concepts = await ai.cachedConcepts(articleId);
      if ((concepts?.length ?? 0) >= 2) {
        await kv.setBool(StateKeys.bridgeDense(articleId), true);
      }
    }
    return _ratingEvidence(a, rating, ref: 'note:$noteId');
  }

  /// 保存一条笔记（可带划词引用）
  Future<int?> addNote({required int articleId, String quote = '', required String noteText}) async {
    final a = await getArticle(articleId);
    if (a == null) return null;
    final text = noteText.trim();
    final q = quote.trim();
    if (text.isEmpty && q.isEmpty) return null;
    final noteId = await db.into(db.userNotes).insert(UserNotesCompanion.insert(
          articleId: articleId,
          quoteText: Value(q.length > 800 ? q.substring(0, 800) : q),
          noteText: Value(text.length > 4000 ? text.substring(0, 4000) : text),
        ));
    await markOpened(articleId);
    await analytics.log(AnalyticsEvents.noteCreated, payload: {'articleId': articleId, 'noteId': noteId});
    return noteId;
  }

  /// 删除一条笔记（高亮）记录；已写入的水位日志不会回退
  Future<void> deleteNote(int noteId) async {
    await (db.delete(db.userNotes)..where((t) => t.id.equals(noteId))).go();
  }

  Future<bool> toggleFavorite(int articleId) async {
    final a = await getArticle(articleId);
    if (a == null) return false;
    final on = a.favoritedAt == null;
    await (db.update(db.articles)..where((t) => t.id.equals(articleId))).write(ArticlesCompanion(
      favoritedAt: Value(on ? DateTime.now() : null),
    ));
    await markOpened(articleId);
    await analytics.log(AnalyticsEvents.favorite, payload: {'articleId': articleId, 'on': on});
    return on;
  }

  /// 跳过 / 不感兴趣 / 稍后：文章进入冷却池，必要时记录「太难」证据。
  Future<void> skipArticle(int articleId, String reason, {DateTime? at}) async {
    final a = await getArticle(articleId);
    if (a == null) return;
    final now = at ?? DateTime.now();
    final d = await primaryDomain(a);
    final level = d?.waterLevel ?? 0;

    String zone;
    Duration expire;
    String status;
    switch (reason) {
      case SkipReason.tooHard:
        zone = CooldownZone.far;
        expire = const Duration(days: 3);
        status = ArticleStatus.skipped;
        break;
      case SkipReason.irrelevant:
        zone = CooldownZone.duplicate;
        expire = const Duration(days: 30);
        status = ArticleStatus.skipped;
        break;
      case SkipReason.duplicate:
        zone = CooldownZone.duplicate;
        expire = const Duration(days: 14);
        status = ArticleStatus.skipped;
        break;
      case SkipReason.badSource:
        zone = CooldownZone.watch;
        expire = const Duration(days: 30);
        status = ArticleStatus.skipped;
        break;
      case SkipReason.later:
        zone = CooldownZone.far;
        expire = const Duration(days: 1);
        status = ArticleStatus.deferred;
        break;
      default:
        zone = CooldownZone.duplicate;
        expire = const Duration(days: 14);
        status = ArticleStatus.skipped;
    }

    // v0.3：「稍后」不再进冷却池，而是进「稍后再读」清单（用户主动想看，只是现在没空）
    if (reason == SkipReason.later) {
      await deferArticle(articleId, at: now);
      return;
    }

    await db.transaction(() async {
      await (db.update(db.articles)..where((t) => t.id.equals(articleId))).write(ArticlesCompanion(
        status: Value(status),
        skipCount: Value(a.skipCount + 1),
      ));
      await (db.update(db.dailyPicks)..where((t) => t.articleId.equals(articleId) & t.status.equals(PickStatus.pending)))
          .write(const DailyPicksCompanion(status: Value(PickStatus.skipped)));
    });
    await cooldown.addOrUpdate(
      articleId: articleId,
      zone: zone,
      expireAt: now.add(expire),
      reason: '用户标记：$reason',
      domainId: reason == SkipReason.tooHard ? d?.id : null,
      levelAtEntry: level,
    );
    // v0.6.0 F4：同一订阅源被标记「信源差」累计计数；达到 2 次自动降权（写入 kv，不改表结构）
    if (reason == SkipReason.badSource && a.subscriptionId > 0) {
      final prev = int.tryParse((await kv.get(StateKeys.sourceBadCount(a.subscriptionId))) ?? '') ?? 0;
      final next = prev + 1;
      await kv.set(StateKeys.sourceBadCount(a.subscriptionId), '$next');
      if (next >= SkipReason.badSourceDownweightThreshold) {
        await kv.setBool(StateKeys.sourceDownweighted(a.subscriptionId), true);
      }
    }
    await analytics.log('skip_reason', payload: {'reason': reason, 'articleId': articleId});
    if (reason == SkipReason.tooHard && d != null) {
      await water.recordEvidence(
        domainId: d.id,
        triggerType: TriggerType.skipTooHard,
        refs: ['article:$articleId'],
      );
    }
  }

  /// v0.6.0 F4：某订阅源累计被标记「信源差」的次数。
  Future<int> sourceBadCount(int subscriptionId) async =>
      int.tryParse((await kv.get(StateKeys.sourceBadCount(subscriptionId))) ?? '') ?? 0;

  /// v0.6.0 F4：该订阅源是否已因连续 2 次「信源差」被自动降权。
  Future<bool> isSourceDownweighted(int subscriptionId) => kv.getBool(StateKeys.sourceDownweighted(subscriptionId));

  // ---------------------------------------------------------------------------
  // v0.3：稍后再读清单 + 阅读进度（都存 app_state 键值表，不改表结构）
  // ---------------------------------------------------------------------------

  /// 把文章放进「稍后再读」：不再出现在今日流，但随时可在「稍后再读」里找回；不扣分、不进水位数。
  Future<void> deferArticle(int articleId, {DateTime? at}) async {
    final a = await getArticle(articleId);
    if (a == null) return;
    final now = at ?? DateTime.now();
    // 如果曾经进过冷却池（例如跨日过期），把冷却项移除，避免状态互相打架
    final cd = await (db.select(db.cooldownItems)..where((t) => t.articleId.equals(articleId))).get();
    for (final c in cd) {
      await (db.delete(db.cooldownItems)..where((t) => t.id.equals(c.id))).go();
    }
    await db.transaction(() async {
      await (db.update(db.articles)..where((t) => t.id.equals(articleId))).write(const ArticlesCompanion(status: Value(ArticleStatus.deferred)));
      await (db.update(db.dailyPicks)..where((t) => t.articleId.equals(articleId) & t.status.equals(PickStatus.pending)))
          .write(const DailyPicksCompanion(status: Value(PickStatus.skipped)));
      await kv.set(StateKeys.deferAt(articleId), now.toIso8601String());
    });
    await analytics.log('defer_add', payload: {'articleId': articleId});
  }

  /// 从「稍后再读」移回今日流（状态回到 scored，等下一次刷新/生成时重新参与挑选）
  Future<void> cancelDefer(int articleId) async {
    final a = await getArticle(articleId);
    if (a == null) return;
    await kv.remove(StateKeys.deferAt(articleId));
    if (a.status == ArticleStatus.deferred) {
      await (db.update(db.articles)..where((t) => t.id.equals(articleId))).write(ArticlesCompanion(
        status: Value(a.readAt != null ? ArticleStatus.read : ArticleStatus.scored),
      ));
    }
    await analytics.log('defer_remove', payload: {'articleId': articleId});
  }

  /// 「稍后再读」清单（按加入时间倒序）
  Future<List<DeferredArticle>> listDeferred() async {
    final rows = await (db.select(db.articles)..where((t) => t.status.equals(ArticleStatus.deferred))).get();
    final subs = await db.select(db.subscriptions).get();
    final subTitle = {for (final s in subs) s.id: s.title};
    final out = <DeferredArticle>[];
    for (final a in rows) {
      final raw = await kv.get(StateKeys.deferAt(a.id));
      final at = DateTime.tryParse(raw ?? '') ?? a.fetchedAt;
      final p = double.tryParse((await kv.get(StateKeys.readProgress(a.id))) ?? '') ?? 0;
      out.add(DeferredArticle(article: a, sourceTitle: displaySourceTitle(a.subscriptionId, subTitle), deferredAt: at, progress: p.clamp(0.0, 1.0).toDouble()));
    }
    out.sort((x, y) => y.deferredAt.compareTo(x.deferredAt));
    return out;
  }

  /// 阅读进度（0–1）：按滚动比例，最多每 5% 写一次库
  Future<void> saveReadProgress(int articleId, double fraction) async {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0).toDouble();
    final rounded = (f * 20).round() / 20; // 5% 一档，减少写入
    final prev = double.tryParse((await kv.get(StateKeys.readProgress(articleId))) ?? '') ?? 0;
    if ((rounded - prev).abs() < 0.049) return;
    if (rounded <= 0.02) return;
    await kv.set(StateKeys.readProgress(articleId), rounded.toStringAsFixed(2));
  }

  Future<double> readProgress(int articleId) async {
    final v = double.tryParse((await kv.get(StateKeys.readProgress(articleId))) ?? '') ?? 0;
    return v.clamp(0.0, 1.0).toDouble();
  }

  Future<Map<int, double>> allReadProgress() async {
    final m = await kv.getAll();
    final out = <int, double>{};
    m.forEach((k, v) {
      if (!k.startsWith('read.progress.')) return;
      final id = int.tryParse(k.substring('read.progress.'.length));
      final p = double.tryParse(v);
      if (id != null && p != null && p > 0.02) out[id] = p.clamp(0.0, 1.0).toDouble();
    });
    return out;
  }

  /// 无 AI 时的本地领域标注：用内置领域关键词表做关键词命中，输出 {领域id: 相关度}。
  static Map<int, double> localTopicScores(Article a, List<Domain> domains) {
    final text = '${a.title}\n${excerpt(a.plainTextCache, 1500)}';
    final titleLower = a.title.toLowerCase();
    final scores = <int, double>{};
    for (final d in domains) {
      final kws = kDomainKeywords[d.name];
      if (kws != null) {
        final hits = matchedKeywords(text, kws);
        if (hits.isEmpty) continue;
        final titleHits = matchedKeywords(titleLower, kws);
        var rel = 0.35 + 0.1 * hits.length + (titleHits.isNotEmpty ? 0.1 : 0);
        rel = rel.clamp(0.3, 0.9).toDouble();
        scores[d.id] = rel;
      } else if (d.name.length >= 2 && text.toLowerCase().contains(d.name.toLowerCase())) {
        scores[d.id] = 0.5;
      }
    }
    final sorted = scores.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
    return {for (final e in sorted.take(4)) e.key: double.parse(e.value.toStringAsFixed(2))};
  }

  /// v0.2 离线个性化引擎之一：**本地领域自动生长**。
  ///
  /// 用户跳过问卷、或选了「已有基础领域」之外的领域时，知识地图原本是空的。
  /// 这里在完全不联网、不用 AI 的情况下，拿已抓取的文章对照内置主题词库 [kDomainKeywords]，
  /// 哪个主题在订阅内容里反复出现（按文章池大小：≥120 篇要 4 篇命中，≥40 篇 3 篇，≥12 篇 2 篇，很少时 1 篇）
  /// 就把它建成一个领域；一次最多自动长出 8 个（按命中篇数取前几名），避免知识地图被宽泛词灌满。
  /// v0.4：起步水位改为 **Lv.1「入门」**（source = 本地识别）——它只表示「你订阅的内容里这类话题多」，
  /// 不再假装是「有基础（Lv.2）」；用户真实有基础的领域由问卷 Q5 设为 Lv.2（source = 问卷）。
  /// 目标命中的文章在打分时会越过冷却限制（见 `recommendation.dart`），所以 Lv.1 起步也不会让用户无文可读。
  /// 随后给所有已标注文章补标 topics，让它们立刻进入 ZPD 评估。
  /// v0.5.2（P2-31）：改为**增量扫描**——把「已扫过的最大文章 id + 各领域命中篇数 + 流转中文章池大小」
/// 缓存在 `app_state`（StateKeys.autoDomainHitsCache），之后只扫 `id > lastId` 且仍在流转中的新文章；
/// 只有首次调用 / 缓存损坏时才全量扫一次。建出领域后仍需回填一次 topics（只在 created>0 时发生）。
/// v0.5.2（P2-28）：新建领域的初始水位不再是写死的 Lv.1，而是按问卷阶段 + 深度偏好动态计算（1–3，见 initialAutoDomainLevel）。
Future<int> ensureLocalDomains() async {
    final existing = await db.select(db.domains).get();
    final names = existing.map((e) => e.name).toSet();

    // 读取增量缓存
    var lastId = 0;
    var poolCount = 0;
    final counts = <String, int>{};
    final cached = await kv.get(StateKeys.autoDomainHitsCache);
    if (cached != null && cached.trim().isNotEmpty) {
      try {
        final m = jsonDecode(cached);
        if (m is Map) {
          lastId = (m['lastId'] as num?)?.toInt() ?? 0;
          poolCount = (m['pool'] as num?)?.toInt() ?? 0;
          final c = m['counts'];
          if (c is Map) {
            c.forEach((k, v) {
              final n = (v as num?)?.toInt() ?? 0;
              if (n > 0) counts['$k'] = n;
            });
          }
        }
      } catch (_) {
        lastId = 0;
        poolCount = 0;
        counts.clear();
      }
    }

    // 只扫新增的、还在流转中的文章（跳过 / 冷却 / 已读很久的不参与建领域）
    final rows = await db.customSelect(
      "SELECT id, title, plain_text_cache FROM articles WHERE id > ? AND status NOT IN (?, ?, ?) ORDER BY id ASC",
      variables: [
        Variable.withInt(lastId),
        Variable.withString(ArticleStatus.skipped),
        Variable.withString(ArticleStatus.cooldown),
        Variable.withString(ArticleStatus.expired),
      ],
      readsFrom: {db.articles},
    ).get();

    // 预先筛出候选词表（尚未建过的领域 + 未墓碑 + 内置词库里有）
    final entries = <(String, List<String>)>[];
    for (final entry in kDomainKeywords.entries) {
      if (names.contains(entry.key)) continue;
      if (await kv.getBool(StateKeys.domainDeleted(entry.key))) continue;
      entries.add((entry.key, entry.value));
    }

    var newMaxId = lastId;
    for (final r in rows) {
      final id = r.read<int>('id');
      if (id > newMaxId) newMaxId = id;
      poolCount++;
      final title = r.read<String>('title');
      final body = excerpt(r.read<String?>('plain_text_cache') ?? '', 1200);
      for (final e in entries) {
        if (matchedKeywords(title, e.$2).isNotEmpty) {
          counts[e.$1] = (counts[e.$1] ?? 0) + 1;
        } else if (matchedKeywords(body, e.$2).length >= 2) {
          counts[e.$1] = (counts[e.$1] ?? 0) + 1;
        }
      }
    }
    if (poolCount == 0) {
      // 仍要把扫描位置推进（空库/全是冷却文章时保持幂等）
      await kv.set(StateKeys.autoDomainHitsCache, jsonEncode({'lastId': newMaxId, 'pool': 0, 'counts': {}}));
      return 0;
    }

    // 文章池越大，门槛越高：120+ 篇要 4 篇命中，40+ 篇 3 篇，12+ 篇 2 篇，很少时 1 篇
    final threshold = poolCount >= 120 ? 4 : (poolCount >= 40 ? 3 : (poolCount >= 12 ? 2 : 1));

    final now = DateTime.now();
    var created = 0;
    final autoNow = existing.where((d) => d.source == '本地识别').length;
    // 最多自动长出 8 个「本地识别」领域；按命中篇数取前几名
    const maxAutoDomains = 8;
    final candidates = <(int, String, int)>[]; // (词库原始顺序, 名称, 命中篇数)
    var order = 0;
    for (final entry in kDomainKeywords.entries) {
      final idx = order++;
      if (names.contains(entry.key)) continue;
      final hits = counts[entry.key] ?? 0;
      if (hits >= threshold) candidates.add((idx, entry.key, hits));
    }
    candidates.sort((a, b) {
      final byHits = b.$3.compareTo(a.$3);
      return byHits != 0 ? byHits : a.$1.compareTo(b.$1);
    });
    final initialLevel = await _dynamicAutoLevel();
    for (final c in candidates) {
      if (autoNow + created >= maxAutoDomains) break;
      await db.into(db.domains).insert(DomainsCompanion.insert(
            name: c.$2,
            source: const Value('本地识别'),
            waterLevel: Value(initialLevel),
            createdAt: Value(now),
            levelUpdatedAt: Value(now),
          ));
      names.add(c.$2);
      created++;
    }

    // 写回增量缓存（只保留还没建成领域的计数，建成的扔掉即可）
    final remainCounts = <String, int>{
      for (final e in kDomainKeywords.entries)
        if (!names.contains(e.key) && (counts[e.key] ?? 0) > 0) e.key: counts[e.key]!,
    };
    await kv.set(StateKeys.autoDomainHitsCache, jsonEncode({'lastId': newMaxId, 'pool': poolCount, 'counts': remainCounts}));

    // 新领域建好后，把已标注（非 skipped/cooldown/expired）的文章按新领域表重新补标 topics
    if (created > 0) {
      final all = await db.select(db.domains).get();
      final arts = await (db.select(db.articles)
            ..where((t) => t.status.isNotIn([ArticleStatus.skipped, ArticleStatus.cooldown, ArticleStatus.expired])))
          .get();
      for (final a in arts) {
        // 合并：已有领域标签保留，只补充 / 更新本次按词表算出的标签，避免把问卷映射或手工标签冲掉
        final merged = <int, double>{...decodeTopics(a.topics), ...localTopicScores(a, all)};
        final encoded = encodeTopics(merged);
        if (encoded != a.topics) {
          await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(ArticlesCompanion(topics: Value(encoded)));
        }
      }
    }
    return created;
  }

  Future<int> _dynamicAutoLevel() async {
    final p = await (db.select(db.userProfiles)..where((t) => t.id.equals(1))).getSingleOrNull();
    return initialAutoDomainLevel(
      stage: p?.stage ?? '',
      depthPref: p?.depthPref ?? DepthTag.analysis,
    );
  }

  /// v0.5.1：默认分批循环处理到队列清空（每批 limit 篇，批与批之间 await 让出 UI 线程）。
  /// v0.5 及以前只处理一批（40 篇），首启抓几百篇时大量文章滞留在 fetched 无 ZPD 评估。
  /// [drainAll] = false 时只处理一批（保留旧行为，供需要限量的调用方使用）。
  Future<int> processFetchedArticles({int limit = 40, bool drainAll = true}) async {
    await ensureLocalDomains();
    var total = 0;
    var rounds = 0;
    while (true) {
      final pending = await (db.select(db.articles)
            ..where((t) => t.status.equals(ArticleStatus.fetched))
            ..orderBy([(t) => OrderingTerm.desc(t.id)])
            ..limit(limit))
          .get();
      if (pending.isEmpty) break;
      final domains = await db.select(db.domains).get();
      for (final a in pending) {
        final topics = localTopicScores(a, domains);
        await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(ArticlesCompanion(
          topics: Value(encodeTopics(topics)),
          status: const Value(ArticleStatus.scored),
        ));
      }
      total += pending.length;
      rounds++;
      // 防御上限：一轮最多处理 50 批（2000 篇），避免异常数据导致死循环
      if (!drainAll || rounds >= 50) break;
    }
    return total;
  }
}