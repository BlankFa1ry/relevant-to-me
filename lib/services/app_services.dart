import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import 'ai_client.dart';
import 'ai_task_service.dart';
import 'ai_usage_service.dart';
import 'analytics_service.dart';
import 'article_service.dart';
import 'book_service.dart';
import 'cooldown_service.dart';
import 'embedding_service.dart';
import 'export_service.dart';
import 'feed_service.dart';
import 'gallery_save_service.dart';
import 'growth_service.dart';
import 'key_value.dart';
import 'keystore.dart';
import 'local_semantic_engine.dart';
import 'offline_pack_service.dart';
import 'path_service.dart';
import 'profile_service.dart';
import 'recommendation_service.dart';
import 'review_service.dart';
import 'tts_service.dart';
import 'url_import_service.dart';
import 'water_level_service.dart';
import 'weekly_service.dart';

/// 首次启动「边抓边出片」的后台进度（v0.3）。
/// TodayPage 监听它：还在跑且一篇文章都没有时显示进度页；一旦出片立刻展示，不等全部信源。
class BootState {
  final bool running;
  final int done;
  final int total;
  final String title;
  final int newArticles;
  final bool hasPicks;

  /// 每次状态变化 +1，UI 用它判断「有新东西了，该 invalidate 了」
  final int version;

  const BootState({
    this.running = false,
    this.done = 0,
    this.total = 0,
    this.title = '',
    this.newArticles = 0,
    this.hasPicks = false,
    this.version = 0,
  });
}

/// 应用服务容器（依赖注入根）
class AppServices {
  final AppDatabase db;
  final KeyStore keyStore;

  late final KeyValueStore kv;
  late final AnalyticsService analytics;
  late final AiClient aiClient;
  late final AiTaskService ai;
  /// v0.6.0 F10：AI 用量与本地费用估算
  late final AiUsageService aiUsage;
  late final FeedService feeds;
  late final WaterLevelService water;
  late final CooldownService cooldown;
  late final ArticleService articles;
  late final ProfileService profile;
  late final LocalSemanticEngine semanticEngine;
  late final EmbeddingService embeddings;
  late final TtsService speaker;
  late final RecommendationService recommend;
  late final ExportService export;
  late final WeeklyService weekly;

  /// 内容供给第二层（v0.6 S3）：用户主动「存一篇好文章」带入的文章
  late final UrlImportService urlImport;

  /// 内容供给第三层（v0.6 S4）：内置离线内容包（完全自有兜底）
  late final OfflinePackService offlinePack;

  /// v0.6.2 H4：7 天主题路线最小闭环
  late final PathService paths;

  /// v0.7.0：成长证据册 / 间隔复习 / 本地书架
  late final GrowthService growth;
  late final ReviewService reviews;
  late final BookService books;
  /// v0.7.2 N2：分享卡保存到系统相册
  late final GallerySaveService gallery;

  /// 首启后台抓取进度（v0.3）
  final ValueNotifier<BootState> boot = ValueNotifier(const BootState());

  /// 外部数据变化版本号（自动更新完成后 +1，UI 监听后刷新）
  final ValueNotifier<int> dataVersion = ValueNotifier(0);

  /// v0.7.1 M1：根导航当前页（0 今日 / 1 书架 / 2 地图 / 3 沉淀 / 4 设置）
  final ValueNotifier<int> rootTab = ValueNotifier(0);

  AppServices({
    required this.db,
    required this.keyStore,
    Dio? dio,
    Duration aiRetryBaseDelay = const Duration(milliseconds: 500),
    String? offlinePackJson,
  }) {
    kv = KeyValueStore(db);
    analytics = AnalyticsService(db);
    aiClient = dio == null ? AiClient() : AiClient(dio: dio);
    ai = AiTaskService(db: db, kv: kv, keyStore: keyStore, client: aiClient, analytics: analytics, retryBaseDelay: aiRetryBaseDelay);
    aiUsage = AiUsageService(db: db, kv: kv);
    feeds = dio == null ? FeedService(db) : FeedService(db, dio: dio);
    water = WaterLevelService(db, kv);
    cooldown = CooldownService(db);
    growth = GrowthService(db: db, kv: kv, water: water);
    gallery = GallerySaveService();
    reviews = ReviewService(db: db, water: water, growth: growth);
    articles = ArticleService(db: db, kv: kv, water: water, cooldown: cooldown, ai: ai, analytics: analytics, growth: growth);
    profile = ProfileService(db, kv);
    semanticEngine = LocalSemanticEngine();
    embeddings = EmbeddingService(db, semanticEngine);
    speaker = TtsService();
    offlinePack = OfflinePackService(db: db, articles: articles, rawJson: offlinePackJson);
    books = BookService(db: db, water: water, kv: kv, growth: growth);
    paths = PathService(db: db, water: water, offlinePack: offlinePack, books: books, reviews: reviews, growth: growth);
    recommend = RecommendationService(
      db: db,
      kv: kv,
      profile: profile,
      water: water,
      cooldown: cooldown,
      articles: articles,
      ai: ai,
      analytics: analytics,
      embeddings: embeddings,
      offlinePack: offlinePack,
    );
    export = ExportService(db);
    weekly = WeeklyService(db: db, water: water, ai: ai);
    urlImport = UrlImportService(db: db, articles: articles, kv: kv, analytics: analytics, recommend: recommend, dio: dio);
  }

  Future<void>? _seedFuture;
  Future<RefreshOutcome?>? _bootRefreshFuture;
  void Function(int done, int total, String title)? _bootProgressCallback;

  /// 首次启动的内置默认源引导（v0.2 引入，v0.3 改为「不阻塞首屏」）：
  /// - 用户已有订阅：什么都不做；
  /// - 一个订阅都没有：立刻写入 9 个内置源（本地毫秒级完成），然后**在后台**并发抓取；
  ///   抓到第一批就先生成今日精选并展示，不等慢源，全部抓完后再重排一次。
  /// 首屏（todayInfoProvider）只等 [ensureSubscriptionsSeeded]；完整问卷的「生成中」页用
  /// [ensureDefaultsSeeded] 等待全部抓完并拿到结果。多次调用共享同一个 Future。
  Future<void> ensureSubscriptionsSeeded() => _seedFuture ??= _seedAndKick();

  Future<RefreshOutcome?> ensureDefaultsSeeded({void Function(int done, int total, String title)? onProgress}) async {
    if (onProgress != null) _bootProgressCallback = onProgress;
    await ensureSubscriptionsSeeded();
    final f = _bootRefreshFuture;
    if (f == null) return null;
    return f;
  }

  /// v0.4 升级迁移（只在首次升级后跑一次，失败下次启动重试）：
  /// 1) 「本地识别」的自动领域水位 Lv.2 → Lv.1（无水位证据的才降），知识地图不再满屏「有基础」；
  /// 2) 作废 v0.3 用旧规则生成、用户还没动过的今日精选，让今日流按新画像 + 新打分重排。
  Future<void> migrateToV4IfNeeded() async {
    if (_v4Migrating) return;
    if (await kv.getBool(StateKeys.migrationV4)) return;
    _v4Migrating = true;
    try {
      await water.normalizeAutoDomainLevels();
      await recommend.clearTodayPicksIfUntouched();
      await kv.setBool(StateKeys.migrationV4, true);
    } catch (_) {
      // 迁移失败不阻塞启动，下次再试
    } finally {
      _v4Migrating = false;
    }
  }

  bool _v4Migrating = false;

  bool _v52Migrating = false;

  bool _v72Migrating = false;

  /// v0.7.2 N1 升级迁移（只跑一次）：清洗旧库残留的提示词回显理由与脏 AI 缓存。
  Future<void> migrateToV72IfNeeded() async {
    if (_v72Migrating) return;
    if (await kv.getBool(StateKeys.migrationV72)) return;
    _v72Migrating = true;
    try {
      await ai.cleanLeakedDataV72();
      await kv.setBool(StateKeys.migrationV72, true);
    } catch (_) {
      // 迁移失败不阻塞启动，下次再试
    } finally {
      _v72Migrating = false;
    }
  }

  /// v0.5.2 升级迁移（只跑一次）：
  /// 1) 按问卷阶段 + 深度偏好给「本地识别」且无证据的自动领域重定动态初始水位（1–3，上限 Lv.3）；
  /// 2) 清掉旧版增量缓存，让本地领域识别用新缓存重新统计一遍；
  /// 3) 作废旧规则生成、用户还没动过的今日精选，让今日流按恢复后的 ZPD 守门重排。
  Future<void> migrateToV52IfNeeded() async {
    if (_v52Migrating) return;
    if (await kv.getBool(StateKeys.migrationV52)) return;
    _v52Migrating = true;
    try {
      final target = await water.dynamicAutoInitialLevel();
      await water.retuneAutoDomainLevels(target);
      try {
        await kv.remove(StateKeys.autoDomainHitsCache);
      } catch (_) {}
      await recommend.clearTodayPicksIfUntouched();
      await kv.setBool(StateKeys.migrationV52, true);
    } catch (_) {
      // 迁移失败不阻塞启动，下次再试
    } finally {
      _v52Migrating = false;
    }
  }

  Future<void> _seedAndKick() async {
    try {
      await migrateToV4IfNeeded();
      await migrateToV52IfNeeded();
      await migrateToV72IfNeeded();
      final subs = await feeds.listSubscriptions();
      final seeded = await kv.getBool(StateKeys.defaultsSeeded);
      var added = 0;
      if (subs.isEmpty && !seeded) {
        // 全新用户：写入全部内置信源
        added = await feeds.seedDefaultSubscriptions();
        await kv.setBool(StateKeys.defaultsSeeded, true);
        await kv.setBool(StateKeys.defaultsSeededV4, true);
        await kv.setBool(StateKeys.defaultsSeededV5, true);
      } else if (!seeded) {
        // 用户在引导页自己挑过源：尊重用户选择，不补内置源
        await kv.setBool(StateKeys.defaultsSeeded, true);
        await kv.setBool(StateKeys.defaultsSeededV4, true);
        await kv.setBool(StateKeys.defaultsSeededV5, true);
      } else {
        // 老用户升级：逐版补齐新增的内置信源（已存在的 URL 自动跳过，不重复）
        if (!await kv.getBool(StateKeys.defaultsSeededV4)) {
          added += await feeds.seedDefaultSubscriptions();
          await kv.setBool(StateKeys.defaultsSeededV4, true);
        }
        if (!await kv.getBool(StateKeys.defaultsSeededV5)) {
          added += await feeds.seedDefaultSubscriptions();
          await kv.setBool(StateKeys.defaultsSeededV5, true);
        }
      }
      if (added == 0) return;
      if (_bootRefreshFuture == null) {
        // 先记下开始时间：避免回前台/自动检查在首启抓取期间又并发触发一轮
        try {
          await kv.set(StateKeys.lastAutoRefreshAt, DateTime.now().toIso8601String());
        } catch (_) {}
        boot.value = BootState(running: true, total: added, title: '正在连接你的 ${kBuiltinFeeds.length} 个信源…', version: boot.value.version + 1);
        _bootRefreshFuture = _runBootRefresh();
      }
    } catch (_) {
      // 默认源写入失败不阻塞启动
    }
  }

  bool _processingBoot = false;

  Future<RefreshOutcome?> _runBootRefresh() async {
    var processed = false;
    try {
      Future<void> onFeedDone(RefreshOutcome out) async {
        if (_processingBoot) return; // 上一批还在整理，由收尾阶段统一处理
        _processingBoot = true;
        try {
          await articles.processFetchedArticles();
          processed = true;
          if (!boot.value.hasPicks && out.newArticles > 0) {
            final n = await recommend.ensureTodayPicks(withAiEnhance: true, forceRegenerate: true);
            if (n > 0) {
              await recommend.markDelivered(dateKey(DateTime.now()));
              final cur = boot.value;
              boot.value = BootState(
                running: true,
                done: cur.done,
                total: cur.total,
                title: cur.title,
                newArticles: out.newArticles,
                hasPicks: true,
                version: cur.version + 1,
              );
              dataVersion.value++;
            }
          }
        } catch (_) {
          // 单批整理失败不影响后续
        } finally {
          _processingBoot = false;
        }
      }

      final outcome = await feeds.refreshAll(
        onProgress: (done, total, title) {
          _bootProgressCallback?.call(done, total, title);
          final cur = boot.value;
          boot.value = BootState(
            running: true,
            done: done,
            total: total,
            title: '正在抓取：$title',
            newArticles: cur.newArticles,
            hasPicks: cur.hasPicks,
            version: cur.version + 1,
          );
        },
        onFeedDone: (out) {
          unawaited(onFeedDone(out));
        },
      );
      // 等最后一批整理完成
      var guard = 0;
      while (_processingBoot && guard < 200) {
        await Future<void>.delayed(const Duration(milliseconds: 60));
        guard++;
      }
      try {
        await articles.processFetchedArticles();
        processed = true;
      } catch (_) {}
      // 端侧语义引擎：给最新文章算向量（失败/不可用时静默跳过）
      try {
        if (await embeddings.isAvailable()) {
          final cur = boot.value;
          boot.value = BootState(
            running: true,
            done: outcome.feedsAttempted,
            total: outcome.feedsAttempted,
            title: '本地小模型正在理解今天的文章…',
            newArticles: outcome.newArticles,
            hasPicks: cur.hasPicks,
            version: cur.version + 1,
          );
          await embeddings.ensureEmbeddings(limit: 36);
          await embeddings.pruneOrphans();
        }
      } catch (_) {}
      // v0.5.1：首启即配好 Key 的用户也要进入 AI 标注链路（领域 + 摘要）；未配置 / 纯 RSS / 已熔断时 runAiTagging 内部直接返回 0。
      try {
        if (await ai.isAvailable()) {
          final cur = boot.value;
          boot.value = BootState(
            running: true,
            done: outcome.feedsAttempted,
            total: outcome.feedsAttempted,
            title: 'AI 正在给新文章标注领域与摘要…',
            newArticles: outcome.newArticles,
            hasPicks: cur.hasPicks,
            version: cur.version + 1,
          );
          await recommend.runAiTagging(max: 6);
        }
      } catch (_) {}
      try {
        // 全部抓完后再排一次（只有用户完全没动过今天这份精选时才会重排）；v0.5.1 起首启也接 AI 理由增强
        await recommend.ensureTodayPicks(withAiEnhance: true, forceRegenerate: true);
        await recommend.markDelivered(dateKey(DateTime.now()));
      } catch (_) {}
      await kv.set(StateKeys.lastAutoRefreshAt, DateTime.now().toIso8601String());
      boot.value = BootState(
        running: false,
        done: outcome.feedsAttempted,
        total: outcome.feedsAttempted,
        title: '',
        newArticles: outcome.newArticles,
        hasPicks: boot.value.hasPicks,
        version: boot.value.version + 1,
      );
      dataVersion.value++;
      if (processed) {
        await analytics.log('boot_refresh_done', payload: {'new': outcome.newArticles, 'failed': outcome.errors.length});
      }
      return outcome;
    } catch (_) {
      boot.value = BootState(running: false, version: boot.value.version + 1);
      return null;
    }
  }

  /// 手动「刷新」：并发抓取 → 本地标注 → 端侧语义向量 →（AI 可用时）AI 标注 → 今日精选
  Future<RefreshOutcome> refreshAndProcess({void Function(int done, int total, String title)? onProgress}) async {
    final outcome = await feeds.refreshAll(onProgress: onProgress);
    try {
      await articles.processFetchedArticles();
    } catch (_) {}
    try {
      if (await embeddings.isAvailable()) {
        await embeddings.ensureEmbeddings(limit: 36);
      }
    } catch (_) {}
    try {
      if (await ai.isAvailable()) {
        await recommend.runAiTagging(max: 6);
      }
    } catch (_) {}
    try {
      await recommend.ensureTodayPicks();
    } catch (_) {}
    await kv.set(StateKeys.lastAutoRefreshAt, DateTime.now().toIso8601String());
    return outcome;
  }

  // ---------------------------------------------------------------------------
  // v0.3：自动更新（回前台 / 应用常驻时定时检查；无 WorkManager，零额外依赖）
  // ---------------------------------------------------------------------------

  Timer? _autoRefreshTimer;
  bool _autoRefreshing = false;

  void startAutoRefreshWatcher() {
    _autoRefreshTimer ??= Timer.periodic(const Duration(minutes: 20), (_) {
      unawaited(maybeAutoRefresh());
    });
  }

  void stopAutoRefreshWatcher() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  /// 到点才刷新：默认每 6 小时（可设 6/12/24 小时或关闭）。返回是否真的刷新了。
  Future<bool> maybeAutoRefresh() async {
    // 先完成「写入内置源」的初始化，避免和首启后台抓取撞车
    try {
      await ensureSubscriptionsSeeded();
    } catch (_) {}
    if (_autoRefreshing || boot.value.running) return false;
    final hours = await autoRefreshHours();
    if (hours <= 0) return false;
    final last = DateTime.tryParse((await kv.get(StateKeys.lastAutoRefreshAt)) ?? '');
    if (last != null && DateTime.now().difference(last) < Duration(hours: hours)) return false;
    final subs = await feeds.listSubscriptions();
    if (subs.isEmpty) return false;
    _autoRefreshing = true;
    try {
      await refreshAndProcess();
      dataVersion.value++;
      return true;
    } catch (_) {
      return false;
    } finally {
      _autoRefreshing = false;
    }
  }

  Future<int> autoRefreshHours() async {
    final raw = await kv.get(StateKeys.autoRefreshHours);
    if (raw == null) return 6;
    return int.tryParse(raw) ?? 6;
  }

  Future<void> setAutoRefreshHours(int hours) => kv.set(StateKeys.autoRefreshHours, '$hours');

  Future<void> markManualRefresh() async {
    await kv.set(StateKeys.lastAutoRefreshAt, DateTime.now().toIso8601String());
  }
}