import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/interest_model.dart';
import 'package:relevant_to_me/domain/water_rules.dart';
import 'package:relevant_to_me/services/ai_task_service.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/export_service.dart';
import 'package:relevant_to_me/services/keystore.dart';

/// 始终网络失败的 Dio 适配器，用于验证 AI 任务失败降级与熔断
class _FailingAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls++;
    throw DioException(requestOptions: options, type: DioExceptionType.connectionError, message: 'offline (test)');
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late AppServices svc;
  late int subId;

  setUp(() async {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
    subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
          url: 'https://example.com/feed',
          title: const Value('示例源'),
        ));
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> addArticle(String key, {String topics = '{"1": 0.8}', String depth = DepthTag.analysis, String status = ArticleStatus.scored, String? title}) {
    return db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: subId,
          externalId: 'ext-$key',
          title: title ?? '文章 $key',
          url: 'https://example.com/posts/$key',
          plainTextCache: Value('这是一段正文内容。' * 30),
          topics: Value(topics),
          depthTag: Value(depth),
          status: Value(status),
        ));
  }

  group('画像与水位（真实 SQLite 内存库）', () {
    test('保存问卷画像：已选领域创建为 Lv.2，source=问卷', () async {
      await svc.profile.saveProfile(
        stage: '业务骨干（3–8 年）',
        goal: '搞懂 AI 治理',
        dislikes: const ['娱乐八卦'],
        depthPref: DepthTag.analysis,
        knownDomains: const ['人工智能'],
      );
      final domains = await svc.water.listDomains();
      expect(domains.length, 1);
      final d = domains.single;
      expect(d.name, '人工智能');
      expect(d.waterLevel, RuleConstants.defaultLevelKnownDomain);
      expect(d.source, '问卷');
      final view = await svc.profile.getProfileView();
      expect(view.knownDomains, ['人工智能']);
      expect(view.dislikes, ['娱乐八卦']);
    });

    test('v0.5.1：「点开原文」不算读完；连续 3 次真实读完（滚到底 / 有效停留）升级水位，同一篇不重复计证据', () async {
      await svc.profile.saveProfile(stage: '', goal: 'AI 治理', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      final domain = (await svc.water.listDomains()).single;
      final a1 = await addArticle('a1');
      final a2 = await addArticle('a2');
      final a3 = await addArticle('a3');

      // 点「阅读原文」只记打开过，不再产生 read_success 证据
      await svc.articles.recordOriginalOpen(a1);
      expect(await svc.water.logsOfDomain(domain.id), isEmpty, reason: '点开原文 ≠ 读完');
      expect(await svc.articles.hasFinishedReading(a1), isFalse);

      final c1 = await svc.articles.recordFinishReading(a1);
      expect(c1, isNotNull);
      expect(c1!.oldLevel, 2);
      expect(c1.newLevel, 2);
      expect(await svc.articles.hasFinishedReading(a1), isTrue);
      // 同一篇再读完一次：去重，不再记证据
      final again = await svc.articles.recordFinishReading(a1);
      expect(again, isNull);

      final c2 = await svc.articles.recordFinishReading(a2);
      expect(c2!.newLevel, 2);
      expect(await svc.water.strongStreak(domain.id), 2);

      final c3 = await svc.articles.recordFinishReading(a3);
      expect(c3!.leveledUp, isTrue);
      expect(c3.newLevel, 3);

      final updated = await svc.water.domainById(domain.id);
      expect(updated!.waterLevel, 3);
      expect(await svc.water.strongStreak(domain.id), 0);
      expect(await svc.water.hasLeveledUpThisWeek(domain.id), isTrue);
      final logs = await svc.water.logsOfDomain(domain.id);
      expect(logs.length, 3);
      expect(logs.last.newLevel, 3);
    });

    test('高亮自评：懂→强证据；模糊→打断连续；没读过→记录但不升级；手动校准写入 manual 日志', () async {
      await svc.water.ensureDomain('人工智能', initialLevel: 1);
      final domain = (await svc.water.listDomains()).single;
      final a1 = await addArticle('h1');
      final a2 = await addArticle('h2');
      final a3 = await addArticle('h3');

      final r1 = await svc.articles.addHighlight(articleId: a1, quote: '第一句高亮的句子', rating: SelfRating.understood);
      expect(r1, isNotNull);
      expect(r1!.newLevel, 1);
      final r2 = await svc.articles.addHighlight(articleId: a2, quote: '第二句高亮的句子', rating: SelfRating.blurry);
      expect(r2!.newLevel, 1);
      expect(await svc.water.strongStreak(domain.id), 0);

      final r3 = await svc.articles.addHighlight(articleId: a3, quote: '这句其实第一次见', rating: SelfRating.notRead);
      expect(r3!.newLevel, 1);
      final logs = await svc.water.logsOfDomain(domain.id);
      expect(logs.map((l) => l.triggerType).toList(), [
        TriggerType.highlightUnderstood,
        TriggerType.highlightBlurry,
        TriggerType.highlightNotRead,
      ]);

      // 连续 3 次「懂」
      await svc.articles.addHighlight(articleId: a1, quote: '再来一句懂的', rating: SelfRating.understood);
      await svc.articles.addHighlight(articleId: a1, quote: '再再来一句懂的', rating: SelfRating.understood);
      final up = await svc.articles.addHighlight(articleId: a1, quote: '第三句连续的懂', rating: SelfRating.understood);
      expect(up!.leveledUp, isTrue);
      expect(up.newLevel, 2);

      // 手动校准：Lv.2 → Lv.4
      final ok = await svc.water.manualCalibrate(domain.id, 4);
      expect(ok, isTrue);
      expect((await svc.water.domainById(domain.id))!.waterLevel, 4);
      final manualLogs = (await svc.water.logsOfDomain(domain.id)).where((l) => l.triggerType == TriggerType.manual).toList();
      expect(manualLogs.length, 1);
      expect(manualLogs.single.oldLevel, 2);
      expect(manualLogs.single.newLevel, 4);
      // 越界校准被夹紧
      await svc.water.manualCalibrate(domain.id, 99);
      expect((await svc.water.domainById(domain.id))!.waterLevel, RuleConstants.maxWaterLevel);

      // 笔记表里同时存着 6 条高亮 + 1 条笔记
      final noteId = await svc.articles.addNote(articleId: a1, quote: '引用一句', noteText: '我的想法');
      expect(noteId, isNotNull);
      expect((await db.select(db.userNotes).get()).length, 7);
      await svc.articles.deleteNote(noteId!);
      expect((await db.select(db.userNotes).get()).length, 6);
      expect((await db.select(db.userNotes).get()).any((n) => n.noteText == '我的想法'), isFalse);
    });
  });

  group('今日精选生成（规则模式）', () {
    test('够得着优先、同领域≤3、太远进冷却池、理由非空且 ≤40 字', () async {
      await svc.profile.saveProfile(stage: '业务骨干', goal: '搞懂 AI 治理', dislikes: const ['娱乐八卦'], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      // 4 篇够得着（解读 + 高相关 → 所需 Lv.3，领域 Lv.2）
      for (var i = 1; i <= 4; i++) {
        await addArticle('reach$i', topics: '{"1": 0.85}', depth: DepthTag.analysis);
      }
      // 1 篇太远（长文 + 高相关 → 所需 Lv.5）
      final farId = await addArticle('far', topics: '{"1": 0.9}', depth: DepthTag.longform);
      // 1 篇命中负向标签
      final badId = await addArticle('bad', topics: '{"1": 0.8}', title: '娱乐圈八卦速递：综艺现场');
      // 1 篇复习（快讯 → 所需 Lv.1）
      await addArticle('review', topics: '{"1": 0.6}', depth: DepthTag.news);

      final generated = await svc.recommend.ensureTodayPicks();
      expect(generated, greaterThan(0));
      final picks = await db.select(db.dailyPicks).get();
      // 第二次调用幂等：今日已生成，返回已有的条数、不新增
      expect(await svc.recommend.ensureTodayPicks(), picks.length);
      expect((await db.select(db.dailyPicks).get()).length, picks.length);
      expect(picks.length, lessThanOrEqualTo(RuleConstants.dailyPickLimit));
      expect(picks.any((p) => p.articleId == farId), isFalse);
      expect(picks.any((p) => p.articleId == badId), isFalse);
      // 4 篇够得着 + 1 篇复习都在同一领域「人工智能」→ 同领域上限 3 条：取分数最高的 3 条够得着
      final marks = picks.map((p) => p.waterMark).toList();
      expect(marks.every((m) => m == WaterMark.reach), isTrue);
      expect(picks.length, RuleConstants.maxPicksPerDomain);
      for (final p in picks) {
        expect(p.reasonText.trim(), isNotEmpty);
        expect(p.reasonText.length, lessThanOrEqualTo(40));
        expect(p.status, PickStatus.pending);
      }
      // 太远文章进入冷却池（zone=太远；v0.4 起自动识别领域从 Lv.1 起步，levelAtEntry=1）
      final items = await svc.cooldown.listAll();
      final farItem = items.where((v) => v.item.articleId == farId).toList();
      expect(farItem.length, 1);
      expect(farItem.single.item.zone, CooldownZone.far);
      expect(farItem.single.item.levelAtEntry, RuleConstants.defaultLevelKnownDomain); // v0.5.2：问卷领域 Lv.2
      expect(farItem.single.item.activated, isFalse);
    });
  });

  group('数据主权：导出 JSON → 清空 → 导入恢复', () {
    test('导出结构完整，导入后数据与水位的恢复一致', () async {
      await svc.profile.saveProfile(stage: '业务骨干', goal: '搞懂 AI 治理', dislikes: const ['娱乐八卦'], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      final a1 = await addArticle('e1');
      await svc.articles.addHighlight(articleId: a1, quote: '值得记住的一句', rating: SelfRating.understood);
      await svc.articles.addNote(articleId: a1, noteText: '一条笔记');
      await svc.articles.toggleFavorite(a1);
      await svc.water.manualCalibrate((await svc.water.listDomains()).single.id, 3);

      final jsonText = await svc.export.exportToJson();
      final preview = svc.export.previewImport(jsonText);
      expect(preview.appVersion, kAppVersion);
      expect(preview.counts['subscriptions'], 1);
      expect(preview.counts['articles'], 1);
      expect(preview.counts['user_notes'], 2);
      expect(preview.counts['domains'], 1);
      expect(preview.counts['water_level_logs'], greaterThanOrEqualTo(2));
      expect(preview.counts.containsKey('user_profiles'), isTrue);
      // 导出内容不含密钥字段
      expect(jsonText.contains('api_key'), isFalse);

      await svc.export.clearAll();
      expect(await db.select(db.articles).get(), isEmpty);
      expect(await db.select(db.domains).get(), isEmpty);
      expect(await db.select(db.userNotes).get(), isEmpty);
      expect(await db.select(db.subscriptions).get(), isEmpty);

      await svc.export.importJson(jsonText);
      final domains = await svc.water.listDomains();
      expect(domains.single.name, '人工智能');
      expect(domains.single.waterLevel, 3);
      final arts = await db.select(db.articles).get();
      expect(arts.single.id, a1);
      expect(arts.single.favoritedAt, isNotNull);
      expect(decodeTopics(arts.single.topics)[1], closeTo(0.8, 0.0001));
      final notes = await db.select(db.userNotes).get();
      expect(notes.length, 2);
      expect(notes.any((n) => n.quoteText == '值得记住的一句' && n.selfRating == SelfRating.understood), isTrue);
      final logs = await db.select(db.waterLevelLogs).get();
      expect(logs.length, greaterThanOrEqualTo(2));
      final profile = await svc.profile.getProfileView();
      expect(profile.knownDomains, ['人工智能']);

      // 损坏的 JSON 会抛出格式异常
      expect(() => svc.export.previewImport('{ not json'), throwsA(isA<ExportFormatException>()));
      expect(() => svc.export.previewImport('{"foo": 1}'), throwsA(isA<ExportFormatException>()));
    });
  });

  group('AI 客户端：失败降级与熔断', () {
    test('连续 3 个 AI 任务失败 → 熔断打开，AI 不可用；解除后恢复可用', () async {
      final adapter = _FailingAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final localDb = AppDatabase.withExecutor(NativeDatabase.memory());
      final local = AppServices(db: localDb, keyStore: MemoryKeyStore(), dio: dio, aiRetryBaseDelay: const Duration(milliseconds: 1));
      addTearDown(() async {
        await localDb.close();
        dio.close();
      });

      // 未配置时 AI 不可用
      expect((await local.ai.runtimeStatus()).aiActive, isFalse);
      await local.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test-key', model: 'test-model');
      final status = await local.ai.runtimeStatus();
      expect(status.configured, isTrue);
      expect(status.hasKey, isTrue);
      expect(status.aiActive, isTrue);

      // 插入一篇文章和订阅（外键无强制，直接写）
      final sid = await localDb.into(localDb.subscriptions).insert(SubscriptionsCompanion.insert(url: 'https://example.com/f', title: const Value('源')));
      final aid = await localDb.into(localDb.articles).insert(ArticlesCompanion.insert(
            subscriptionId: sid,
            externalId: 'x1',
            title: 'AI 治理的桥',
            url: 'https://example.com/x1',
            plainTextCache: const Value('正文'),
          ));
      final article = (await local.articles.getArticle(aid))!;

      // 3 个任务都失败（每个任务内部按规则最多尝试 1 + 2 次）
      for (var i = 0; i < RuleConstants.aiBreakerThreshold; i++) {
        final card = await local.ai.generateBridgeCard(article: article, knownConcepts: const ['人工智能'], goal: '搞懂 AI 治理');
        expect(card, isNull);
      }
      final after = await local.ai.runtimeStatus();
      expect(after.breakerOpen, isTrue);
      expect(after.aiActive, isFalse);
      expect(after.breakerCauseCode, isNotNull);
      expect(adapter.calls, RuleConstants.aiBreakerThreshold * (1 + RuleConstants.aiMaxRetries));

      // 熔断期间不再发起网络请求，直接返回 null
      final callsBefore = adapter.calls;
      final cached = await local.ai.generateBridgeCard(article: article, knownConcepts: const ['人工智能'], goal: '');
      expect(cached, isNull);
      expect(adapter.calls, callsBefore);

      // 失败的 3 个任务各自重试 2 次后记为 failed；熔断期间不会再新建任务
      final tasks = await localDb.select(localDb.aiTasks).get();
      expect(tasks.length, RuleConstants.aiBreakerThreshold);
      expect(tasks.every((t) => t.state == 'failed' && t.retries == RuleConstants.aiMaxRetries), isTrue);
      final analytics = await localDb.select(localDb.analyticsLocal).get();
      expect(analytics.any((a) => a.event == 'breaker_open'), isTrue);

      // 手动解除熔断后恢复
      await local.ai.closeBreaker();
      expect((await local.ai.runtimeStatus()).aiActive, isTrue);

      // 纯 RSS 模式：一键停用 AI
      await local.ai.setPureRss(true);
      expect((await local.ai.runtimeStatus()).aiActive, isFalse);
      await local.ai.setPureRss(true);
      await local.ai.setPureRss(false);
      expect((await local.ai.runtimeStatus()).aiActive, isTrue);

      // 未填写有效配置时保存报错
      expect(
        () => local.ai.saveConfig(baseUrl: 'ftp://bad', apiKey: '', model: 'm'),
        throwsA(isA<AiConfigException>()),
      );
    });
  });

  group('每周回顾数据', () {
    test('统计本周证据、精选读完情况与本地兜底成长时刻', () async {
      await svc.profile.saveProfile(stage: '', goal: '', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      final domain = (await svc.water.listDomains()).single;
      final a1 = await addArticle('w1');
      await svc.articles.addHighlight(articleId: a1, quote: '一句高亮', rating: SelfRating.understood);
      final now = DateTime.now();
      final today = dateKey(now);
      await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
            date: today,
            articleId: a1,
            position: 1,
            reasonText: '你选了「人工智能」作为有基础的领域',
            waterMark: WaterMark.reach,
            status: const Value(PickStatus.read),
          ));

      final data = await svc.weekly.build();
      expect(data.days.length, 7);
      expect(data.evidenceCount, 1);
      expect(data.picksTotal, 1);
      expect(data.picksRead, 1);
      expect(data.hitRate, 1.0);
      expect(data.growthText, isNull); // 未调用 AI
      expect(data.fallbackGrowthText, isNotEmpty);
      expect(data.activeSeries.any((s) => s.domain.id == domain.id && s.weekLogs.length == 1), isTrue);
      final series = data.activeSeries.firstWhere((s) => s.domain.id == domain.id);
      expect(series.levels.length, 7);
      expect(series.levels.last, domain.waterLevel);
    });
  });

  group('v0.2 默认源与离线个性化引擎', () {
    test('内置默认源：种子写入全部内置源（跳过已存在的同地址），重复调用不重复写入', () async {
      expect(kBuiltinFeeds, isNotEmpty);
      expect(kBuiltinFeeds.every((p) => p.builtin && p.url.startsWith('http')), isTrue);
      // setUp 里已插入 1 个自定义订阅（https://example.com/feed），不属于内置源
      final added = await svc.feeds.seedDefaultSubscriptions();
      expect(added, kBuiltinFeeds.length);
      final subs = await db.select(db.subscriptions).get();
      expect(subs.length, kBuiltinFeeds.length + 1);
      expect(subs.any((s) => s.url == 'https://example.com/feed'), isTrue);
      // 内置源标题/分类已落库
      final sspai = kBuiltinFeeds.first;
      final row = subs.firstWhere((s) => s.url == sspai.url);
      expect(row.title, sspai.title);
      expect(row.groupName, sspai.category);
      // 重复调用：幂等
      expect(await svc.feeds.seedDefaultSubscriptions(), 0);
      expect((await db.select(db.subscriptions).get()).length, kBuiltinFeeds.length + 1);
    });

    test('本地领域自动生长：没有问卷领域时，从订阅内容里长出「人工智能」并给文章补标 topics', () async {
      // 没有调用 saveProfile：domains 表为空（等价于跳过问卷）
      final ids = <int>[];
      for (var i = 1; i <= 4; i++) {
        ids.add(await addArticle(
          'loc$i',
          title: '大模型与智能体的最新进展 $i',
          topics: '{}',
          depth: DepthTag.analysis,
          status: ArticleStatus.fetched,
        ));
      }
      // 一篇毫不相关的文章：不应被归入任何领域
      final otherId = await addArticle('other', title: '周末城市漫步指南', topics: '{}', depth: DepthTag.news, status: ArticleStatus.fetched);

      final scored = await svc.articles.processFetchedArticles();
      expect(scored, 5);

      final domains = await svc.water.listDomains();
      final ai = domains.where((d) => d.name == '人工智能').firstOrNull;
      expect(ai, isNotNull, reason: '4 篇标题都含「大模型 / 智能体」，应自动建出人工智能领域');
      expect(ai!.source, '本地识别');
      // v0.5.2：自动识别领域按动态初始水位起步——本用例无问卷（默认解读偏好）→ 1 + 1 = Lv.2
      expect(ai.waterLevel, initialAutoDomainLevel(stage: '', depthPref: DepthTag.analysis));
      expect(ai.waterLevel, 2);

      for (final id in ids) {
        final a = (await svc.articles.getArticle(id))!;
        final topics = decodeTopics(a.topics);
        expect(topics[ai.id], isNotNull, reason: '文章 ${a.title} 应补标 ai 领域');
        expect(topics[ai.id]!, greaterThanOrEqualTo(0.3));
        expect(a.status, ArticleStatus.scored);
      }
      final other = (await svc.articles.getArticle(otherId))!;
      expect(decodeTopics(other.topics).containsKey(ai.id), isFalse);

      // 再次调用：领域已存在，不再重复创建
      expect(await svc.articles.ensureLocalDomains(), 0);
    });

    test('本地领域上限：已有 8 个「本地识别」领域后不再自动新建（避免宽泛词灌满知识地图）', () async {
      final now = DateTime.now();
      for (var i = 0; i < 8; i++) {
        await db.into(db.domains).insert(DomainsCompanion.insert(
              name: '自动领域$i',
              source: const Value('本地识别'),
              waterLevel: const Value(RuleConstants.defaultLevelKnownDomain),
              createdAt: Value(now),
              levelUpdatedAt: Value(now),
            ));
      }
      for (var i = 1; i <= 4; i++) {
        await addArticle('cap$i', title: '大模型与智能体的最新进展 $i', topics: '{}', depth: DepthTag.analysis, status: ArticleStatus.fetched);
      }
      await svc.articles.processFetchedArticles();
      final domains = await svc.water.listDomains();
      expect(domains.length, 8);
      expect(domains.any((d) => d.name == '人工智能'), isFalse);
    });

    test('跳过问卷也能直接出「今日精选」：离线规则 + 本地领域，理由非空且 ≤40 字', () async {
      await svc.profile.skipOnboarding();
      for (var i = 1; i <= 4; i++) {
        await addArticle(
          'skip$i',
          title: '大模型与智能体的最新进展 $i',
          topics: '{}',
          depth: DepthTag.analysis,
          status: ArticleStatus.fetched,
        );
      }
      await svc.articles.processFetchedArticles();
      expect(await svc.water.listDomains(), isNotEmpty);

      final generated = await svc.recommend.ensureTodayPicks(withAiEnhance: false);
      expect(generated, greaterThan(0));
      final picks = await db.select(db.dailyPicks).get();
      expect(picks, isNotEmpty);
      for (final p in picks) {
        expect(p.reasonText.trim(), isNotEmpty);
        expect(p.reasonText.length, lessThanOrEqualTo(40));
      }
    });

    test('离线兴趣事件：高亮/笔记与收藏被收成强正向事件并带上文章 topics 与词 tokens', () async {
      await svc.profile.saveProfile(stage: '', goal: '', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);
      final domainId = (await svc.water.listDomains()).single.id;
      final a1 = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'ev1',
            title: '智能体与工作流',
            url: 'https://example.com/ev1',
            plainTextCache: const Value('正文'),
            topics: Value('{"$domainId": 0.7}'),
          ));
      await svc.articles.addHighlight(articleId: a1, quote: '智能体会重塑知识工作', rating: SelfRating.understood);
      await svc.articles.toggleFavorite(a1);

      final events = await svc.recommend.collectInterestEvents();
      final highlight = events.where((e) => e.kind == InterestWeights.highlight).toList();
      final favorite = events.where((e) => e.kind == InterestWeights.favorite).toList();
      expect(highlight, hasLength(1));
      expect(highlight.single.topics[domainId], 0.7);
      expect(highlight.single.tokens, contains('智能'));
      expect(favorite, hasLength(1));

      final model = buildInterestModel(events);
      expect(model.domainWeights[domainId], greaterThan(0));
      expect(model.keywordWeights.containsKey('智能'), isTrue);
      expect(model.domainReadCounts[domainId], greaterThanOrEqualTo(1));
    });

    test('v0.2 AI 新能力在未配置时不发请求、不报错，直接返回 null（纯 RSS 模式）', () async {
      final a1 = await addArticle('ai0', title: 'AI 治理的桥', status: ArticleStatus.scored);
      final article = (await svc.articles.getArticle(a1))!;
      expect((await svc.ai.runtimeStatus()).aiActive, isFalse);
      expect(await svc.ai.askAboutArticle(article: article, question: '这篇讲了什么？'), isNull);
      expect(await svc.ai.explainSelection(article: article, selectedText: '桥'), isNull);
      expect(await svc.ai.generateReadingNote(article: article), isNull);
      expect(await db.select(db.aiTasks).get(), isEmpty);
    });
  });
}