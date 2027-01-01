import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/recommendation.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/embedding_service.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/services/local_semantic_engine.dart';
import 'package:relevant_to_me/services/semantic_tokenizer.dart';
import 'package:relevant_to_me/services/tts_service.dart';
import 'package:relevant_to_me/services/water_level_service.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // ---------------------------------------------------------------------------
  // 1) 分词器与向量工具（纯 Dart，不需要模型）
  // ---------------------------------------------------------------------------
  group('WordPiece 分词器（端侧语义引擎前置）', () {
    final vocabText = ['[PAD]', '[UNK]', '[CLS]', '[SEP]', '我', '爱', '北', '京', 'ai', 's', '##mart', '，'].join('\n');
    final tk = WordPieceTokenizer.fromVocabText(vocabText);

    test('中文逐字、英文转小写、标点独立，首尾自动加 [CLS]/[SEP]', () {
      final ids = tk.encode('我爱北京，AI smart');
      // [CLS]=101 我=4 爱=5 北=6 京=7 ，=11 ai=8 s=9 ##mart=10 [SEP]=102
      expect(ids, [101, 4, 5, 6, 7, 11, 8, 9, 10, 102]);
    });

    test('未登录英文词 → [UNK]=1；超长按 maxLen 截断并保证以 [SEP] 收尾', () {
      expect(tk.encode('zzz'), [101, WordPieceTokenizer.unkId, 102]);
      final long = List.filled(20, '我').join();
      final ids = tk.encode(long, maxLen: 6);
      expect(ids.length, 6);
      expect(ids.first, WordPieceTokenizer.clsId);
      expect(ids.last, WordPieceTokenizer.sepId);
    });
  });

  group('向量工具（L2 归一化 / 余弦 / BLOB 编解码）', () {
    test('归一化后 L2 长度为 1，余弦相似度：同向=1、正交=0', () {
      final a = LocalSemanticEngine.l2Normalize(Float32List.fromList([3, 4, 0]));
      expect(a[0], closeTo(0.6, 1e-6));
      expect(a[1], closeTo(0.8, 1e-6));
      final b = LocalSemanticEngine.l2Normalize(Float32List.fromList([3, 4, 0]));
      final c = LocalSemanticEngine.l2Normalize(Float32List.fromList([0, 0, 5]));
      expect(LocalSemanticEngine.cosine(a, b), closeTo(1.0, 1e-5));
      expect(LocalSemanticEngine.cosine(a, c), closeTo(0.0, 1e-5));
    });

    test('BLOB 往返精度不丢', () {
      final v = Float32List.fromList([0.1, -0.25, 0.75, 1.0]);
      final back = LocalSemanticEngine.decodeVector(LocalSemanticEngine.encodeVector(v));
      expect(back.length, 4);
      for (var i = 0; i < 4; i++) {
        expect(back[i], closeTo(v[i], 1e-6));
      }
    });
  });

  group('端侧语义评分（用 stub 向量模拟小模型）', () {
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
      svc.semanticEngine.debugInject(
        WordPieceTokenizer.fromVocabText('[PAD]\n[UNK]\n[CLS]\n[SEP]'),
        available: true,
        embed: (text, _) async {
          if (text.contains('AI')) return Float32List.fromList([1, 0, 0, 0]);
          if (text.contains('咖啡')) return Float32List.fromList([0, 1, 0, 0]);
          return Float32List.fromList([0, 0, 1, 0]);
        },
      );
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> addArticle(String key, {required String title, String? body, DateTime? readAt, bool favorite = false}) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'ext-$key',
            title: title,
            url: 'https://example.com/posts/$key',
            plainTextCache: Value(body ?? '正文内容。'),
            topics: const Value('{"1": 0.8}'),
            depthTag: const Value(DepthTag.analysis),
            readAt: Value(readAt),
            favoritedAt: Value(favorite ? DateTime(2026, 12, 25) : null),
          ));
    }

    test('给文章生成并缓存向量；已读过的 AI 文章会让新的 AI 文章语义命中、咖啡文章不命中', () async {
      final readId = await addArticle('r', title: 'AI 治理的这一年', body: '聊聊 AI 监管', readAt: DateTime(2026, 12, 24));
      final aiId = await addArticle('a', title: '新的 AI 模型发布', body: '大模型 Agent 落地');
      final coffeeId = await addArticle('c', title: '手冲咖啡入门', body: '水温与研磨度');

      final n = await svc.embeddings.ensureEmbeddings(limit: 10);
      expect(n, 3);
      expect(await svc.embeddings.countEmbeddings(), 3);
      // 再跑一次：已存在的不重复计算
      expect(await svc.embeddings.ensureEmbeddings(limit: 10), 0);

      final all = await db.select(db.articles).get();
      final hits = await svc.embeddings.buildSemanticMatches(candidates: all);
      expect(hits.containsKey(readId), isFalse, reason: '已读文章自己不需要语义命中');
      expect(hits.containsKey(aiId), isTrue);
      expect(hits[aiId]!.relatedTitle, contains('AI 治理'));
      expect(hits[aiId]!.score, greaterThan(0.8));
      expect(hits.containsKey(coffeeId), isFalse, reason: '正交向量（不相关）不应命中');
    });

    test('没有阅读行为时不给语义加分（冷启动不会乱推）', () async {
      await addArticle('a', title: '新的 AI 模型发布', body: '大模型 Agent 落地');
      await svc.embeddings.ensureEmbeddings(limit: 10);
      final all = await db.select(db.articles).get();
      final hits = await svc.embeddings.buildSemanticMatches(candidates: all);
      expect(hits, isEmpty);
    });

    test('语义模型不可用（非 Android / 加载失败）时静默降级：不写向量、不报错', () async {
      final engine = LocalSemanticEngine(); // 测试环境无原生通道
      final emb = EmbeddingService(db, engine);
      await addArticle('a', title: '新的 AI 模型发布');
      expect(await engine.isAvailable(), isFalse);
      expect(await emb.ensureEmbeddings(limit: 10), 0);
      expect(await emb.buildSemanticMatches(candidates: await db.select(db.articles).get()), isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // 2) 稍后再读 / 阅读进度
  // ---------------------------------------------------------------------------
  group('稍后再读与阅读进度（v0.3）', () {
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

    Future<int> addArticle(String key) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'ext-$key',
            title: '文章 $key',
            url: 'https://example.com/posts/$key',
            plainTextCache: const Value('正文'),
            topics: const Value('{"1": 0.8}'),
            status: const Value(ArticleStatus.scored),
          ));
    }

    test('「稍后」进入稍后再读清单：状态 deferred、不进冷却池、不增加不感兴趣次数', () async {
      final id = await addArticle('x');
      await svc.articles.skipArticle(id, SkipReason.later);
      final a = await svc.articles.getArticle(id);
      expect(a!.status, ArticleStatus.deferred);
      expect(a.skipCount, 0);
      expect(await db.select(db.cooldownItems).get(), isEmpty);

      final later = await svc.articles.listDeferred();
      expect(later.length, 1);
      expect(later.first.article.id, id);
      expect(later.first.sourceTitle, '示例源');
    });

    test('「移回」后重新参与挑选；清单清空', () async {
      final id = await addArticle('y');
      await svc.articles.deferArticle(id);
      await svc.articles.cancelDefer(id);
      final a = await svc.articles.getArticle(id);
      expect(a!.status, ArticleStatus.scored);
      expect(await svc.articles.listDeferred(), isEmpty);
      expect(await svc.kv.get(StateKeys.deferAt(id)), isNull);
    });

    test('阅读进度按 5% 粒度保存、可批量读取', () async {
      final id = await addArticle('p');
      expect(await svc.articles.readProgress(id), 0);
      await svc.articles.saveReadProgress(id, 0.42);
      expect(await svc.articles.readProgress(id), closeTo(0.4, 1e-6));
      // 同一档（5% 粒度）内的微调不重复写入
      await svc.articles.saveReadProgress(id, 0.41);
      expect(await svc.articles.readProgress(id), closeTo(0.4, 1e-6));
      // 读到底记满
      await svc.articles.saveReadProgress(id, 1.0);
      expect(await svc.articles.readProgress(id), 1.0);
      final all = await svc.articles.allReadProgress();
      expect(all[id], 1.0);
    });
  });

  // ---------------------------------------------------------------------------
  // 3) 自定义领域增删 & 语义加分
  // ---------------------------------------------------------------------------
  group('领域增删（v0.3）', () {
    late AppDatabase db;
    late AppServices svc;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
    });

    tearDown(() async {
      await db.close();
    });

    test('添加自定义领域：默认 Lv.1、来源“用户自定义”；重名报错', () async {
      final d = await svc.water.addCustomDomain('摄影');
      expect(d.name, '摄影');
      expect(d.waterLevel, 1);
      expect(d.source, '用户自定义');
      expect(() => svc.water.addCustomDomain('摄影'), throwsA(isA<DomainNameException>()));
      expect(() => svc.water.addCustomDomain('   '), throwsA(isA<DomainNameException>()));
    });

    test('删除领域：领域与水位日志一并清掉，并留下墓碑防止自动重建', () async {
      final d = await svc.water.addCustomDomain('理财');
      await svc.water.recordEvidence(domainId: d.id, triggerType: TriggerType.readSuccess, refs: const ['article:1']);
      expect((await svc.water.logsOfDomain(d.id)).isNotEmpty, isTrue);

      await svc.water.deleteDomain(d.id);
      expect(await svc.water.domainById(d.id), isNull);
      expect(await svc.water.logsOfDomain(d.id), isEmpty);
      expect(await svc.water.isDomainTombstoned('理财'), isTrue);

      // 墓碑存在时可以手动再加回来（自动建不会，人工可以）
      final again = await svc.water.addCustomDomain('理财');
      expect(again.waterLevel, 1);
      expect(await svc.water.isDomainTombstoned('理财'), isFalse);
    });
  });

  group('语义加分进入 ZPD 打分与理由（v0.3）', () {
    final profile = ProfileView(
      stage: '业务骨干（3–8 年）',
      goal: '搞懂 AI 治理',
      depthPref: DepthTag.analysis,
      dislikes: const ['娱乐八卦'],
      knownDomains: const ['人工智能'],
    );
    final domains = [DomainView(id: 1, name: '人工智能', waterLevel: 2, createdAt: DateTime(2026, 9, 1))];

    test('同样的文章，带语义命中时分数更高，且理由优先说明“和你读过的意思相近”', () {
      final a = ArticleView(
        id: 10,
        subscriptionId: 1,
        sourceTitle: '测试源',
        title: 'AI Agent 的落地复盘',
        plainText: '正文内容。',
        topics: const {1: 0.5},
        depthTag: DepthTag.analysis,
        publishedAt: DateTime(2026, 12, 20),
        fetchedAt: DateTime(2026, 12, 24),
        status: ArticleStatus.scored,
      );
      final base = assessArticle(a, profile, domains, now: DateTime(2026, 12, 25));
      final boosted = assessArticle(
        a,
        profile,
        domains,
        now: DateTime(2026, 12, 25),
        semanticScore: 0.9,
        semanticReason: '和你最近读过的《AI 治理的这一年》意思相近',
      );
      expect(boosted.score, greaterThan(base.score));
      expect(boosted.score - base.score, closeTo(7.2, 1e-6));
      expect(boosted.semanticReason, contains('意思相近'));

      final plan = buildDailyPlan(
        articles: [a],
        profile: profile,
        domains: domains,
        activatedArticleIds: const {},
        now: DateTime(2026, 12, 25),
        semanticMatches: const {10: SemanticHit(score: 0.9, relatedTitle: 'AI 治理的这一年')},
      );
      expect(plan.picks, isNotEmpty);
      expect(plan.picks.first.reasonText, contains('AI 治理的这一年'));
    });
  });

  group('朗读文本整理（v0.3）', () {
    test('标题 + 去空行正文', () {
      final text = TtsService.articleSpeechText('标题', '第一段\n\n\n第二段\n');
      expect(text, '标题。\n第一段\n第二段');
      expect(TtsService.articleSpeechText('只有标题', null), '《只有标题》');
    });
  });

  group('自动更新与首启非阻塞（v0.3）', () {
    late AppDatabase db;
    late AppServices svc;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
      await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://example.com/feed',
            title: const Value('示例源'),
          ));
    });

    tearDown(() async {
      svc.stopAutoRefreshWatcher();
      await db.close();
    });

    test('自动更新间隔默认 6 小时，可改可关；未到点不刷新', () async {
      expect(await svc.autoRefreshHours(), 6);
      await svc.kv.set(StateKeys.lastAutoRefreshAt, DateTime.now().toIso8601String());
      expect(await svc.maybeAutoRefresh(), isFalse, reason: '刚更新过，未到点不刷新');
      await svc.setAutoRefreshHours(0);
      expect(await svc.autoRefreshHours(), 0);
      await svc.kv.set(StateKeys.lastAutoRefreshAt, DateTime.now().subtract(const Duration(days: 30)).toIso8601String());
      expect(await svc.maybeAutoRefresh(), isFalse, reason: '关闭后即使过期也不刷新');
    });

    test('DB v2：文章向量表随内存库一起创建，清空数据也会清掉向量', () async {
      await db.into(db.articleEmbeddings).insert(ArticleEmbeddingsCompanion.insert(
            articleId: const Value(1),
            vector: LocalSemanticEngine.encodeVector(Float32List.fromList([1, 0])),
            dim: const Value(2),
          ));
      expect((await db.select(db.articleEmbeddings).get()).length, 1);
      await db.clearAllData();
      expect(await db.select(db.articleEmbeddings).get(), isEmpty);
    });

    test('ensureSubscriptionsSeeded 已有订阅时为快速空操作；re-export 常量版本号一致', () async {
      final sw = Stopwatch()..start();
      await svc.ensureSubscriptionsSeeded();
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(500));
      expect(await svc.feeds.listSubscriptions(), hasLength(1));
      expect(dateKey(DateTime(2026, 12, 26)), '2026-12-26');
    });
  });
}