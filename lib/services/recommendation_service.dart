import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/interest_model.dart';
import '../domain/recommendation.dart';
import '../domain/text_utils.dart';
import 'ai_task_service.dart';
import 'analytics_service.dart';
import 'article_service.dart';
import 'cooldown_service.dart';
import 'embedding_service.dart';
import 'feed_service.dart';
import 'key_value.dart';
import 'offline_pack_service.dart';
import 'profile_service.dart';
import 'water_level_service.dart';

class NoteResurface {
  final UserNote note;
  final String articleTitle;
  const NoteResurface(this.note, this.articleTitle);
}

/// 选文编排：过期处理、冷却激活、每日精选落库、AI 标注与 AI 理由增强。
class RecommendationService {
  final AppDatabase db;
  final KeyValueStore kv;
  final ProfileService profile;
  final WaterLevelService water;
  final CooldownService cooldown;
  final ArticleService articles;
  final AiTaskService ai;
  final AnalyticsService analytics;

  /// 端侧语义引擎数据层（v0.3，可选；为 null 或模型不可用时完全不影响推荐）
  EmbeddingService? embeddings;

  /// 内容供给第三层（v0.6 S4）：内置离线内容包，外部内容不足 10 条时按水位补位
  OfflinePackService? offlinePack;

  bool _enhancing = false;

  ArticleView _toView(Article a, Map<int, String> subTitle, Map<int, double> sourceWeights) => ArticleView(
        id: a.id,
        subscriptionId: a.subscriptionId,
        sourceTitle: displaySourceTitle(a.subscriptionId, subTitle),
        title: a.title,
        summary: a.summary,
        plainText: a.plainTextCache,
        topics: decodeTopics(a.topics),
        depthTag: a.depthTag,
        publishedAt: a.publishedAt,
        fetchedAt: a.fetchedAt,
        readAt: a.readAt,
        status: a.status,
        skipCount: a.skipCount,
        sourceWeight: sourceWeights[a.subscriptionId] ?? 1.0,
      );

  /// v0.6 S2：订阅源健康权重映射（正常 1.0 / 降级 0.5 / 长期无更新 0.25）
  Future<Map<int, double>> _sourceWeights(DateTime now) async {
    try {
      final health = await FeedService(db).healthList(now: now);
      return {for (final e in health.entries) e.key: e.value.weight};
    } catch (_) {
      return const {};
    }
  }

  RecommendationService({
    required this.db,
    required this.kv,
    required this.profile,
    required this.water,
    required this.cooldown,
    required this.articles,
    required this.ai,
    required this.analytics,
    this.embeddings,
    this.offlinePack,
  });

  // ---------------------------------------------------------------------------
  // 行为数据量（AC-03：≥20 篇行为数据后才启用 AI 理由）
  // ---------------------------------------------------------------------------

  Future<int> behaviorCount() async {
    final arts = await db.select(db.articles).get();
    final ids = <int>{};
    for (final a in arts) {
      if (a.readAt != null || a.favoritedAt != null || a.skipCount > 0) ids.add(a.id);
    }
    final notes = await db.select(db.userNotes).get();
    for (final n in notes) {
      ids.add(n.articleId);
    }
    return ids.length;
  }

  // ---------------------------------------------------------------------------
  // 离线兴趣模型的数据来源（v0.2）：全部来自本机数据库，不联网、不调 AI
  // ---------------------------------------------------------------------------

  /// 从本地行为派生兴趣事件：阅读、高亮 / 笔记、收藏、跳过
  Future<List<InterestEvent>> collectInterestEvents() async {
    final arts = await db.select(db.articles).get();
    final notes = await db.select(db.userNotes).get();
    final noteTokensByArticle = <int, Set<String>>{};
    final noteAt = <int, DateTime>{};
    for (final n in notes) {
      final text = '${n.quoteText} ${n.noteText}'.trim();
      if (text.isEmpty) continue;
      noteTokensByArticle.putIfAbsent(n.articleId, () => <String>{}).addAll(tokenize(text));
      final prev = noteAt[n.articleId];
      if (prev == null || n.createdAt.isAfter(prev)) noteAt[n.articleId] = n.createdAt;
    }
    final events = <InterestEvent>[];
    for (final a in arts) {
      final topics = decodeTopics(a.topics);
      final titleTokens = tokenize(a.title);
      if (a.readAt != null) {
        events.add(InterestEvent(kind: InterestWeights.read, at: a.readAt!, topics: topics));
      }
      final nt = noteTokensByArticle[a.id];
      if (nt != null) {
        events.add(InterestEvent(
          kind: InterestWeights.highlight,
          at: noteAt[a.id] ?? a.fetchedAt,
          topics: topics,
          tokens: {...titleTokens, ...nt},
        ));
      }
      if (a.favoritedAt != null) {
        events.add(InterestEvent(kind: InterestWeights.favorite, at: a.favoritedAt!, topics: topics, tokens: titleTokens));
      }
      if (a.status == ArticleStatus.skipped && a.skipCount > 0) {
        events.add(InterestEvent(kind: InterestWeights.skip, at: a.fetchedAt, topics: topics));
      }
    }
    return events;
  }

  Future<List<String>> _recentNoteQuotes({int max = 6}) async {
    final rows = await (db.select(db.userNotes)
          ..where((t) => t.quoteText.isNotValue(''))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(max))
        .get();
    return rows.map((n) => n.quoteText.replaceAll('\n', ' ').trim()).where((s) => s.isNotEmpty).toList();
  }

  /// 领域 id → 最近读过的一篇该领域文章标题
  Future<Map<int, String>> _recentReadTitleByDomain({int max = 6}) async {
    final rows = await (db.select(db.articles)
          ..where((t) => t.readAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.readAt)])
          ..limit(max * 2))
        .get();
    final out = <int, String>{};
    for (final a in rows) {
      final topics = decodeTopics(a.topics);
      int? bestId;
      var best = 0.0;
      topics.forEach((id, rel) {
        if (rel > best) {
          best = rel;
          bestId = id;
        }
      });
      if (bestId != null && !out.containsKey(bestId)) out[bestId!] = a.title;
      if (out.length >= max) break;
    }
    return out;
  }

  // ---------------------------------------------------------------------------
  // 跨日未读 → 过期 → 冷却
  // ---------------------------------------------------------------------------

  Future<int> expireStalePicks({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final today = dateKey(n);
    final stale = await (db.select(db.dailyPicks)..where((t) => t.date.isNotValue(today) & t.status.equals(PickStatus.pending))).get();
    if (stale.isEmpty) return 0;
    for (final p in stale) {
      await (db.update(db.dailyPicks)..where((t) => t.id.equals(p.id))).write(const DailyPicksCompanion(status: Value(PickStatus.expired)));
      final a = await articles.getArticle(p.articleId);
      if (a == null || a.readAt != null) continue;
      if (a.status == ArticleStatus.selectedToday || a.status == ArticleStatus.delivered) {
        await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(const ArticlesCompanion(status: Value(ArticleStatus.expired)));
        final d = await articles.primaryDomain(a);
        await cooldown.addOrUpdate(
          articleId: a.id,
          zone: CooldownZone.watch,
          expireAt: n.add(const Duration(days: 7)),
          reason: '跨日未读，转入冷却观察',
          domainId: d?.id,
          levelAtEntry: d?.waterLevel ?? 0,
        );
        await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(const ArticlesCompanion(status: Value(ArticleStatus.cooldown)));
      }
    }
    return stale.length;
  }

  // ---------------------------------------------------------------------------
  // 每日精选生成
  // ---------------------------------------------------------------------------

  Future<int> ensureTodayPicks({DateTime? now, int limit = RuleConstants.dailyPickLimit, bool withAiEnhance = true, bool forceRegenerate = false}) async {
    final n = now ?? DateTime.now();
    final today = dateKey(n);
    final existing = await (db.select(db.dailyPicks)..where((t) => t.date.equals(today))).get();
    if (existing.isNotEmpty) {
      if (!forceRegenerate) return existing.length;
      // 只允许在「用户完全没动过今天这份精选」时重排
      if (!await _clearTodayIfUntouched(today)) return existing.length;
    }

    await expireStalePicks(now: n);
    await cooldown.processActivations(now: n);
    await articles.processFetchedArticles();

    final profileView = await profile.getProfileView();
    final domains = await db.select(db.domains).get();
    final domainViews = domains
        .map((d) => DomainView(id: d.id, name: d.name, waterLevel: d.waterLevel, createdAt: d.createdAt))
        .toList();

    final rows = await (db.select(db.articles)
          ..where((t) => t.status.isIn([ArticleStatus.scored, ArticleStatus.activated, ArticleStatus.fetched])))
        .get();
    final subs = await db.select(db.subscriptions).get();
    final subTitle = {for (final s in subs) s.id: s.title};
    final sourceWeights = await _sourceWeights(n);

    final activatedItems = await (db.select(db.cooldownItems)..where((t) => t.activated.equals(true))).get();
    final activatedIds = activatedItems.map((e) => e.articleId).toSet();

    final articleViews = rows.map((a) => _toView(a, subTitle, sourceWeights)).toList();

    final interest = buildInterestModel(await collectInterestEvents(), now: n);
    final noteQuotes = await _recentNoteQuotes();
    final readDomainNames = await _recentReadTitleByDomain();

    // 端侧语义小模型（v0.3；v0.4 起同时用「用户目标」做语义锚点，冷启动也生效）：不可用时静默跳过
    var semanticMatches = const <int, SemanticHit>{};
    if (embeddings != null) {
      try {
        if (await embeddings!.isAvailable()) {
          semanticMatches = await embeddings!.buildSemanticMatches(candidates: rows, goal: profileView.semanticGoalText);
        }
      } catch (_) {}
    }

    var plan = buildDailyPlan(
      articles: articleViews,
      profile: profileView,
      domains: domainViews,
      activatedArticleIds: activatedIds,
      now: n,
      limit: limit,
      interest: interest,
      noteQuotes: noteQuotes,
      readDomainNames: readDomainNames,
      semanticMatches: semanticMatches,
    );

    // v0.6 S4：够得着的文章不足 limit 时，由内置离线内容包按当前水位补位；
    // 补位文章同样走 assessArticle / zoneFor 严格守门，far 不进精选。
    if (plan.picks.length < limit && offlinePack != null) {
      try {
        final seeded = await offlinePack!.ensureSeeded(now: n);
        if (seeded > 0) {
          final domains2 = await db.select(db.domains).get();
          final domainViews2 = domains2.map((d) => DomainView(id: d.id, name: d.name, waterLevel: d.waterLevel, createdAt: d.createdAt)).toList();
          final rows2 = await (db.select(db.articles)..where((t) => t.status.isIn([ArticleStatus.scored, ArticleStatus.activated, ArticleStatus.fetched]))).get();
          final views2 = rows2.map((a) => _toView(a, subTitle, sourceWeights)).toList();
          plan = buildDailyPlan(
            articles: views2,
            profile: profileView,
            domains: domainViews2,
            activatedArticleIds: activatedIds,
            now: n,
            limit: limit,
            interest: interest,
            noteQuotes: noteQuotes,
            readDomainNames: readDomainNames,
            semanticMatches: semanticMatches,
          );
        }
      } catch (_) {
        // 离线包损坏也不影响正常推荐
      }
    }

    // 冷却建议
    for (final c in plan.cooldownSuggestions) {
      final a = await articles.getArticle(c.articleId);
      if (a == null || a.readAt != null) continue;
      final exists = await (db.select(db.cooldownItems)..where((t) => t.articleId.equals(c.articleId) & t.activated.equals(false))).get();
      if (exists.isNotEmpty) continue;
      final expire = c.zone == CooldownZone.far ? const Duration(days: 14) : const Duration(days: 30);
      await cooldown.addOrUpdate(
        articleId: c.articleId,
        zone: c.zone,
        expireAt: n.add(expire),
        reason: c.reason,
        domainId: c.zone == CooldownZone.far ? c.domainId : null,
        levelAtEntry: c.levelAtEntry,
      );
      await (db.update(db.articles)..where((t) => t.id.equals(c.articleId))).write(const ArticlesCompanion(status: Value(ArticleStatus.cooldown)));
    }

    // 写入今日精选
    await db.transaction(() async {
      for (final p in plan.picks) {
        final assessment = plan.assessments[p.articleId];
        await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
              date: today,
              articleId: p.articleId,
              position: p.position,
              reasonText: p.reasonText,
              waterMark: p.waterMark,
              status: const Value(PickStatus.pending),
              createdAt: Value(n),
            ));
        await (db.update(db.articles)..where((t) => t.id.equals(p.articleId))).write(ArticlesCompanion(
              status: const Value(ArticleStatus.selectedToday),
              aiScore: Value((assessment?.score ?? p.score) / 100.0),
              reasonText: Value(p.reasonText),
            ));
      }
    });

    if (plan.picks.isNotEmpty) {
      await kv.setBool(StateKeys.firstPickReady, true);
    }
    await kv.set(StateKeys.lastPickDate, today);
    await analytics.log('picks_generated', payload: {'date': today, 'count': plan.picks.length});

    if (withAiEnhance && plan.picks.isNotEmpty) {
      unawaited(enhanceReasonsWithAi(today));
    }
    return plan.picks.length;
  }

  /// v0.5：今日流滑到底加载更多。每次补 10 条，一天最多 40 条；不把文章打进冷却池，
  /// 单领域 / 单来源上限放宽（5 / 3），够得着的按分数补满，不够时用复习区内容补位。
  /// 返回 added=本次新增条数、total=今天累计条数、exhausted=是否已经没得补了。
  Future<({int added, int total, bool exhausted})> loadMoreTodayPicks({
    DateTime? now,
    int pageSize = RuleConstants.dailyPickPageSize,
    int maxTotal = RuleConstants.dailyPickHardLimit,
  }) async {
    final n = now ?? DateTime.now();
    final today = dateKey(n);
    final existing = await (db.select(db.dailyPicks)..where((t) => t.date.equals(today))).get();
    if (existing.isEmpty) {
      final c = await ensureTodayPicks(now: n);
      return (added: c, total: c, exhausted: c < RuleConstants.dailyPickLimit);
    }
    if (existing.length >= maxTotal) {
      return (added: 0, total: existing.length, exhausted: true);
    }
    final existingIds = existing.map((e) => e.articleId).toSet();
    var maxPos = 0;
    for (final e in existing) {
      if (e.position > maxPos) maxPos = e.position;
    }

    await cooldown.processActivations(now: n);
    await articles.processFetchedArticles();

    final profileView = await profile.getProfileView();
    final domains = await db.select(db.domains).get();
    final domainViews = domains
        .map((d) => DomainView(id: d.id, name: d.name, waterLevel: d.waterLevel, createdAt: d.createdAt))
        .toList();

    final rows = await (db.select(db.articles)
          ..where((t) => t.status.isIn([ArticleStatus.scored, ArticleStatus.activated, ArticleStatus.fetched])))
        .get();
    final candidatesRows = rows.where((a) => !existingIds.contains(a.id)).toList();
    if (candidatesRows.isEmpty) {
      return (added: 0, total: existing.length, exhausted: true);
    }
    final subs = await db.select(db.subscriptions).get();
    final subTitle = {for (final s in subs) s.id: s.title};
    final sourceWeights = await _sourceWeights(n);
    final activatedItems = await (db.select(db.cooldownItems)..where((t) => t.activated.equals(true))).get();
    final activatedIds = activatedItems.map((e) => e.articleId).toSet();

    final articleViews = candidatesRows
        .map((a) => ArticleView(
              id: a.id,
              subscriptionId: a.subscriptionId,
              sourceTitle: displaySourceTitle(a.subscriptionId, subTitle),
              title: a.title,
              summary: a.summary,
              plainText: a.plainTextCache,
              topics: decodeTopics(a.topics),
              depthTag: a.depthTag,
              publishedAt: a.publishedAt,
              fetchedAt: a.fetchedAt,
              readAt: a.readAt,
              status: a.status,
              skipCount: a.skipCount,
              sourceWeight: sourceWeights[a.subscriptionId] ?? 1.0,
            ))
        .toList();

    final interest = buildInterestModel(await collectInterestEvents(), now: n);
    final noteQuotes = await _recentNoteQuotes();
    final readDomainNames = await _recentReadTitleByDomain();

    var semanticMatches = const <int, SemanticHit>{};
    if (embeddings != null) {
      try {
        if (await embeddings!.isAvailable()) {
          semanticMatches = await embeddings!.buildSemanticMatches(candidates: candidatesRows, goal: profileView.semanticGoalText);
        }
      } catch (_) {}
    }

    final slots = maxTotal - existing.length;
    final pageLimit = pageSize > slots ? slots : pageSize;
    final plan = buildDailyPlan(
      articles: articleViews,
      profile: profileView,
      domains: domainViews,
      activatedArticleIds: activatedIds,
      now: n,
      limit: pageLimit,
      interest: interest,
      noteQuotes: noteQuotes,
      readDomainNames: readDomainNames,
      semanticMatches: semanticMatches,
      excludeArticleIds: existingIds,
      perDomainCapOverride: 5,
      perSourceCapOverride: 3,
    );

    if (plan.picks.isEmpty) {
      return (added: 0, total: existing.length, exhausted: true);
    }

    await db.transaction(() async {
      for (final p in plan.picks) {
        final assessment = plan.assessments[p.articleId];
        maxPos++;
        await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
              date: today,
              articleId: p.articleId,
              position: maxPos,
              reasonText: p.reasonText,
              waterMark: p.waterMark,
              status: const Value(PickStatus.pending),
              createdAt: Value(n),
            ));
        await (db.update(db.articles)..where((t) => t.id.equals(p.articleId))).write(ArticlesCompanion(
              status: const Value(ArticleStatus.selectedToday),
              aiScore: Value((assessment?.score ?? p.score) / 100.0),
              reasonText: Value(p.reasonText),
            ));
      }
    });

    final total = existing.length + plan.picks.length;
    // 只有「这一次一条都挑不出来」或「已到每日上限」才算到底；凑不满一页但还有剩的，下一次再补
    final exhausted = total >= maxTotal;
    await analytics.log('picks_load_more', payload: {'date': today, 'added': plan.picks.length, 'total': total});
    return (added: plan.picks.length, total: total, exhausted: exhausted);
  }

  /// 今天这份精选用户是否「动过」（读过 / 跳过 / 放进稍后再读 / 换过）
  Future<bool> todayPicksTouched({DateTime? now}) async {
    final today = dateKey(now ?? DateTime.now());
    final existing = await (db.select(db.dailyPicks)..where((t) => t.date.equals(today))).get();
    if (existing.isEmpty) return false;
    if (existing.any((p) => p.status != PickStatus.pending)) return true;
    for (final p in existing) {
      final a = await articles.getArticle(p.articleId);
      if (a?.readAt != null) return true;
    }
    return false;
  }

  /// 若今天的精选用户完全没动过，就删掉并把文章状态复位（selected_today/delivered → scored）。
  /// 返回 true 表示「现在今天没有精选了」或「已清空」；false 表示用户动过了，不能清。
  Future<bool> _clearTodayIfUntouched(String today) async {
    final existing = await (db.select(db.dailyPicks)..where((t) => t.date.equals(today))).get();
    if (existing.isEmpty) return true;
    if (existing.any((p) => p.status != PickStatus.pending)) return false;
    for (final p in existing) {
      final a = await articles.getArticle(p.articleId);
      if (a?.readAt != null) return false;
    }
    final ids = existing.map((p) => p.articleId).toList();
    await db.transaction(() async {
      await (db.delete(db.dailyPicks)..where((t) => t.date.equals(today))).go();
      await (db.update(db.articles)..where((t) => t.id.isIn(ids) & t.status.isIn([ArticleStatus.selectedToday, ArticleStatus.delivered]))).write(
        const ArticlesCompanion(status: Value(ArticleStatus.scored)),
      );
    });
    return true;
  }

  /// v0.4：画像保存后（首次填完问卷 / 修改画像）按新画像重排今天的精选。
  /// - 今天的精选还没被用户动过 → 清空并按新画像重新挑一遍（返回 regenerated=true）；
  /// - 已经动过（读过 / 跳过 / 稍后）→ 不动用户今天的阅读，新画像从明天起生效（regenerated=false）。
  Future<({int count, bool regenerated})> regenerateTodayPicksForProfile({DateTime? now, bool force = false}) async {
    final n = now ?? DateTime.now();
    final today = dateKey(n);
    final existing = await (db.select(db.dailyPicks)..where((t) => t.date.equals(today))).get();
    if (existing.isNotEmpty) {
      // force 只用于「刚填完问卷、确认用户没动过」的场景，仍要遵守「动过就不动」的底线
      final ok = await _clearTodayIfUntouched(today);
      if (!ok) return (count: existing.length, regenerated: false);
    }
    final count = await ensureTodayPicks(now: n, withAiEnhance: true);
    if (count > 0) await markDelivered(today);
    return (count: count, regenerated: true);
  }

  /// v0.4 升级迁移用：把旧规则（未考虑画像）生成、且用户还没动过的今日精选作废，返回清掉的条数。
  /// 之后今日流 / 启动抓取会按新规则重新生成。
  Future<int> clearTodayPicksIfUntouched({DateTime? now}) async {
    final today = dateKey(now ?? DateTime.now());
    final existing = await (db.select(db.dailyPicks)..where((t) => t.date.equals(today))).get();
    if (existing.isEmpty) return 0;
    final ok = await _clearTodayIfUntouched(today);
    return ok ? existing.length : 0;
  }

  /// 今日流首次展示时把 selected_today 推进为 delivered
  Future<void> markDelivered(String date) async {
    final picks = await (db.select(db.dailyPicks)..where((t) => t.date.equals(date))).get();
    final ids = picks.map((e) => e.articleId).toList();
    if (ids.isEmpty) return;
    await (db.update(db.articles)..where((t) => t.id.isIn(ids) & t.status.equals(ArticleStatus.selectedToday)))
        .write(const ArticlesCompanion(status: Value(ArticleStatus.delivered)));
  }

  /// 普通时间流：最新未读文章（无精选时的降级浏览）
  Future<List<Article>> timeFlowArticles({int limit = 10}) async {
    final rows = await db.select(db.articles).get();
    final list = rows.where((a) => a.readAt == null && a.status != ArticleStatus.cooldown).toList()
      ..sort((x, y) => (y.publishedAt ?? y.fetchedAt).compareTo(x.publishedAt ?? x.fetchedAt));
    return list.take(limit).toList();
  }

  /// 空态「笔记再浮现」：取最近 50 条高亮，在 Dart 侧做加权随机（v0.5.2：去掉 ORDER BY RANDOM() 全表排序）。
  /// 权重 = 1 / (1 + 已浮现次数) × 新近度（id 越新权重越高），避免老高亮反复刷屏也避免全表随机排序。
  Future<List<NoteResurface>> resurfaceNotes({int limit = 3, math.Random? random}) async {
    final rows = await db.customSelect(
      "SELECT n.*, COALESCE(a.title, '') AS article_title FROM user_notes n "
      'LEFT JOIN articles a ON a.id = n.article_id '
      "WHERE TRIM(n.quote_text) != '' ORDER BY n.id DESC LIMIT 50",
      readsFrom: {db.userNotes, db.articles},
    ).get();
    if (rows.isEmpty) return const [];
    final rng = random ?? math.Random();
    final pool = <({UserNote note, String title, double weight})>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final note = db.userNotes.map(r.data);
      final recency = 1.0 / (1.0 + i * 0.06); // 最新 = 1.0，第 50 条 ≈ 0.25
      final fatigue = 1.0 / (1.0 + note.surfacedCount); // 浮现越多权重越低
      pool.add((note: note, title: r.read<String>('article_title'), weight: recency * fatigue));
    }
    final chosen = <({UserNote note, String title, double weight})>[];
    final want = limit.clamp(0, pool.length);
    while (chosen.length < want && pool.isNotEmpty) {
      final total = pool.fold<double>(0, (s, e) => s + e.weight);
      var target = rng.nextDouble() * total;
      var idx = pool.length - 1;
      for (var i = 0; i < pool.length; i++) {
        target -= pool[i].weight;
        if (target <= 0) {
          idx = i;
          break;
        }
      }
      chosen.add(pool.removeAt(idx));
    }
    final out = <NoteResurface>[];
    for (final e in chosen) {
      final note = e.note;
      out.add(NoteResurface(note, e.title));
      await (db.update(db.userNotes)..where((t) => t.id.equals(note.id))).write(
        UserNotesCompanion(surfacedCount: Value(note.surfacedCount + 1)),
      );
    }
    return out;
  }

  // ---------------------------------------------------------------------------
  // AI：领域标注 + 摘要（新文章，最多 max 篇）
  // ---------------------------------------------------------------------------

  Future<int> runAiTagging({int max = 8}) async {
    if (!await ai.isAvailable()) return 0;
    // v0.6.1 G1 ⑤：每日上限 20 篇；只处理未标注且未被跳过 / 稍后 / 不感兴趣的文章（skipCount==0 且非 skipped）
    final today = dateKey(DateTime.now());
    var used = 0;
    if ((await kv.get(StateKeys.aiTagDay)) == today) {
      used = int.tryParse((await kv.get(StateKeys.aiTagDayCount)) ?? '') ?? 0;
    }
    final remaining = RuleConstants.aiTagDailyLimit - used;
    if (remaining <= 0) return 0;
    final limit = max < remaining ? max : remaining;
    if (limit <= 0) return 0;
    final rows = await (db.select(db.articles)
          ..where((t) =>
              t.summary.isNull() &
              t.skipCount.equals(0) &
              t.status.isNotValue(ArticleStatus.skipped) &
              t.status.isNotValue(ArticleStatus.deferred) &
              t.status.isIn([ArticleStatus.scored, ArticleStatus.selectedToday, ArticleStatus.delivered]))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(limit))
        .get();
    if (rows.isEmpty) return 0;
    var count = 0;
    for (final a in rows) {
      if (!await ai.isAvailable()) break;
      final domainNames = (await db.select(db.domains).get()).map((d) => d.name).toList();
      final r = await ai.tagAndSummarize(article: a, existingDomainNames: domainNames);
      if (r != null) count++;
      used++;
      await kv.set(StateKeys.aiTagDay, today);
      await kv.set(StateKeys.aiTagDayCount, '$used');
    }
    return count;
  }

  // ---------------------------------------------------------------------------
  // AI：相关理由增强（需要 ≥20 篇行为数据）
  // ---------------------------------------------------------------------------

  Future<List<String>> buildEvidenceLines({int maxNotes = 3, int maxReads = 3}) async {
    final lines = <String>[];
    final p = await profile.getProfileView();
    for (final d in p.knownDomains) {
      lines.add('你选择了「$d」作为已有基础的领域');
    }
    if (p.goal.trim().isNotEmpty) lines.add('你正在搞懂：${p.goal.trim()}');
    if (p.stage.trim().isNotEmpty) lines.add('你当前的阶段：${p.stage.trim()}');
    if (p.dislikes.isNotEmpty) lines.add('你不喜欢看：${p.dislikes.join('、')}');

    final notes = await db.customSelect(
      "SELECT n.quote_text, COALESCE(a.title, '') AS title FROM user_notes n "
      'LEFT JOIN articles a ON a.id = n.article_id '
      "WHERE TRIM(n.quote_text) != '' ORDER BY n.id DESC LIMIT ?",
      variables: [Variable.withInt(maxNotes)],
    ).get();
    for (final r in notes) {
      final q = r.read<String>('quote_text').replaceAll('\n', ' ');
      final title = r.read<String>('title');
      final clip = q.length > 24 ? '${q.substring(0, 24)}…' : q;
      lines.add(title.isEmpty ? '你高亮过「$clip」' : '你高亮过《${title.length > 18 ? '${title.substring(0, 18)}…' : title}》里的「$clip」');
    }

    final readRows = await db.customSelect(
      'SELECT a.title, a.topics FROM articles a WHERE a.read_at IS NOT NULL ORDER BY a.read_at DESC LIMIT ?',
      variables: [Variable.withInt(maxReads)],
    ).get();
    final domains = {for (final d in await db.select(db.domains).get()) d.id: d.name};
    for (final r in readRows) {
      final title = r.read<String>('title');
      final topics = decodeTopics(r.read<String>('topics'));
      String? dn;
      var best = -1.0;
      topics.forEach((id, rel) {
        if (rel > best && domains.containsKey(id)) {
          best = rel;
          dn = domains[id];
        }
      });
      lines.add(dn == null ? '你读过《${title.length > 20 ? '${title.substring(0, 20)}…' : title}》' : '你读过「$dn」领域的《${title.length > 20 ? '${title.substring(0, 20)}…' : title}》');
    }
    return lines;
  }

  Future<void> enhanceReasonsWithAi(String date, {int maxPicks = 10}) async {
    if (_enhancing) return;
    _enhancing = true;
    try {
      if (!await ai.isAvailable()) return;
      // v0.5.1：门槛从「≥20 篇行为」放宽到「≥3 篇行为」（冷启动也能用上 AI 理由）；
      // v0.6.1 G1：先逐篇查内容哈希缓存（命中 0 请求写回）；未命中 ≥2 篇合并为 1 次 JSON 数组请求，失败再逐条降级。
      if (await behaviorCount() < RuleConstants.aiReasonMinBehavior) return;
      final picks = await (db.select(db.dailyPicks)
            ..where((t) => t.date.equals(date))
            ..orderBy([(t) => OrderingTerm.asc(t.position)])
            ..limit(maxPicks))
          .get();
      if (picks.isEmpty) return;
      final evidence = await buildEvidenceLines();
      if (evidence.isEmpty) return;

      Future<void> writeReason(int pickId, int articleId, String r) async {
        await (db.update(db.dailyPicks)..where((t) => t.id.equals(pickId))).write(DailyPicksCompanion(reasonText: Value(r)));
        await (db.update(db.articles)..where((t) => t.id.equals(articleId))).write(ArticlesCompanion(reasonText: Value(r)));
      }

      final pending = <ReasonBatchItem>[];
      for (final p in picks) {
        final a = await articles.getArticle(p.articleId);
        if (a == null) continue;
        final summary = (a.summary ?? '').trim().isNotEmpty ? a.summary!.trim() : excerpt(a.plainTextCache ?? '', 160);
        final top = selectTopEvidenceForReason(title: a.title, summary: summary, evidence: evidence);
        if (top.isEmpty) continue;
        final cached = await ai.cachedReasonText(article: a, waterMark: p.waterMark, evidence: evidence);
        if (cached != null && cached.trim().isNotEmpty) {
          await writeReason(p.id, a.id, cached);
          continue;
        }
        pending.add(ReasonBatchItem(pickId: p.id, article: a, waterMark: p.waterMark, evidence: top));
      }
      if (pending.isEmpty) return;

      Future<void> fallbackSingles(List<ReasonBatchItem> items) async {
        for (final it in items) {
          if (!await ai.isAvailable()) return;
          final r = await ai.generateReason(article: it.article, waterMark: it.waterMark, evidence: it.evidence);
          if (r != null && r.trim().isNotEmpty) {
            await writeReason(it.pickId, it.article.id, r);
          }
        }
      }

      if (pending.length >= 2) {
        final batch = await ai.generateReasonsBatch(pending);
        final left = <ReasonBatchItem>[];
        for (final it in pending) {
          final r = batch?[it.pickId];
          if (r != null && r.trim().isNotEmpty) {
            await writeReason(it.pickId, it.article.id, r);
          } else {
            left.add(it);
          }
        }
        if (left.isNotEmpty) await fallbackSingles(left);
      } else {
        await fallbackSingles(pending);
      }
    } catch (_) {
      // AI 增强失败不影响已生成的结果
    } finally {
      _enhancing = false;
    }
  }
}