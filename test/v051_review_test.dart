import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/article_html.dart';
import 'package:relevant_to_me/domain/offline_cards.dart';
import 'package:relevant_to_me/domain/reader_marks.dart';
import 'package:relevant_to_me/services/ai_task_service.dart';
import 'package:relevant_to_me/services/analytics_service.dart';
import 'package:relevant_to_me/ui/search/search_page.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/services/tts_service.dart';

/// v0.5.1 第三方评审修复的回归测试。
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('v0.5.1 备份与恢复（内存 SQLite）', () {
    late AppDatabase db;
    late AppServices svc;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> seedArticle() async {
      final sub = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://example.com/feed.xml',
            title: const Value('示例源'),
          ));
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: sub,
            externalId: 'ext-1',
            title: '带语义向量的文章',
            url: 'https://example.com/posts/1',
          ));
    }

    test('导出包含 article_embeddings（base64），清空后导入能原样恢复', () async {
      final aid = await seedArticle();
      final vec = Uint8List.fromList(List<int>.generate(512 * 4, (i) => i % 251));
      await db.into(db.articleEmbeddings).insert(ArticleEmbeddingsCompanion.insert(
            articleId: Value(aid),
            vector: vec,
          ));

      final jsonText = await svc.export.exportToJson(now: DateTime(2026, 12, 26, 10));
      final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
      final tables = decoded['tables'] as Map<String, dynamic>;
      final rows = tables['article_embeddings'] as List;
      expect(rows.length, 1, reason: 'v0.5 导出漏了向量表；v0.5.1 必须带上');
      expect(rows.first['vector_b64'], base64Encode(vec));
      expect(rows.first['dim'], 512);

      await svc.export.clearAll();
      expect(await db.select(db.articleEmbeddings).get(), isEmpty);

      await svc.export.importJson(jsonText);
      final restored = await db.select(db.articleEmbeddings).getSingle();
      expect(restored.articleId, aid);
      expect(restored.vector, vec);
      expect(restored.dim, 512);
      expect(restored.model, 'bge-small-zh-v1.5');
    });

    test('旧备份（没有 article_embeddings 表 / 向量损坏）仍可导入，损坏行被跳过', () async {
      await seedArticle();
      final jsonText = await svc.export.exportToJson(now: DateTime(2026, 12, 26, 10));
      final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
      final tables = decoded['tables'] as Map<String, dynamic>;
      tables.remove('article_embeddings');
      await svc.export.importJson(jsonEncode(decoded));
      expect((await db.select(db.articles).get()).length, 1);
      expect(await db.select(db.articleEmbeddings).get(), isEmpty);

      // 损坏的向量行：长度不对 / 非法 base64 → 跳过，不影响其余数据
      tables['article_embeddings'] = [
        {'article_id': 1, 'model': 'bge-small-zh-v1.5', 'dim': 512, 'vector_b64': 'not-base64!!', 'updated_at': ''},
        {'article_id': 1, 'model': 'bge-small-zh-v1.5', 'dim': 512, 'vector_b64': base64Encode([1, 2, 3]), 'updated_at': ''},
      ];
      await svc.export.importJson(jsonEncode(decoded));
      expect((await db.select(db.articles).get()).length, 1);
      expect(await db.select(db.articleEmbeddings).get(), isEmpty);
    });
  });

  group('v0.5.1 解除熔断必须先通过真实连接测试', () {
    test('测试失败 → 熔断保持；测试成功 → 熔断解除', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter();
      final svc = AppServices(db: db, keyStore: MemoryKeyStore(), dio: Dio()..httpClientAdapter = adapter);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      await svc.kv.setBool(StateKeys.breakerOpen, true);

      adapter.respond((o) => _jsonResp(o, 401, {'error': {'message': 'invalid api key'}}));
      final bad = await svc.ai.testBeforeCloseBreaker();
      expect(bad.ok, isFalse);
      expect(await svc.kv.getBool(StateKeys.breakerOpen), isTrue, reason: '测试失败不能凭空解除熔断');
      expect(adapter.requests.length, 1, reason: '必须真的发起了连接测试请求');

      adapter.respond((o) => _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': 'OK'}}
            ],
          }));
      final good = await svc.ai.testBeforeCloseBreaker();
      expect(good.ok, isTrue);
      expect(await svc.kv.getBool(StateKeys.breakerOpen), isFalse);
    });

    test('还没配置 Key 时不会解除熔断', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      await svc.kv.setBool(StateKeys.breakerOpen, true);
      final r = await svc.ai.testBeforeCloseBreaker();
      expect(r.ok, isFalse);
      expect(await svc.kv.getBool(StateKeys.breakerOpen), isTrue);
    });
  });

  group('v0.5.1 正文 HTML 解析（富文本渲染的数据层）', () {
    test('标题 / 段落（加粗、斜体、行内代码、链接）/ 图片 / 代码块 / 引用 / 列表 / 表格 都能解析', () {
      final parsed = parseArticleHtml('''
        <div class="article">
          <script>alert(1)</script><style>p{color:red}</style>
          <h2>小标题</h2>
          <p>普通文字，<strong>加粗</strong>，<em>斜体</em>，<code>inline()</code>，<a href="https://example.com/x">链接</a>，<a href="javascript:evil()">坏链接</a>。</p>
          <p><img src="https://img.example.com/a.png" alt="配图"></p>
          <img data-src="/relative.png" alt="相对地址不加载">
          <pre><code>void main() {\\n  print('hi');\\n}</code></pre>
          <blockquote>引用一句话</blockquote>
          <ul><li>要点一</li><li>要点二</li></ul>
          <ol><li>第一步</li><li>第二步</li></ol>
          <table><tr><th>列A</th><th>列B</th></tr><tr><td>1</td><td>2</td></tr></table>
          <div>收尾文字</div>
          <iframe src="https://evil.example.com"></iframe>
        </div>
      ''');
      expect(parsed.hasTextBlocks, isTrue);
      expect(parsed.blocks.whereType<HeadingBlock>().single.level, 2);
      expect(parsed.blocks.whereType<HeadingBlock>().single.plainText, '小标题');

      final paras = parsed.blocks.whereType<ParagraphBlock>().toList();
      final first = paras.first;
      expect(first.plainText, contains('普通文字，加粗，斜体，inline()，链接，坏链接。'));
      final bold = first.inlines.firstWhere((e) => e.text.contains('加粗'));
      expect(bold.bold, isTrue);
      final italic = first.inlines.firstWhere((e) => e.text.contains('斜体'));
      expect(italic.italic, isTrue);
      final code = first.inlines.firstWhere((e) => e.text.contains('inline()'));
      expect(code.code, isTrue);
      final link = first.inlines.firstWhere((e) => e.text.contains('链接'));
      expect(link.href, 'https://example.com/x');
      // javascript: 链接不保留 href，且整段文本里不能出现脚本内容
      expect(parsed.plainText, isNot(contains('alert')));
      expect(parsed.plainText, isNot(contains('color:red')));
      expect(parsed.plainText, isNot(contains('iframe')));
      expect(first.inlines.any((e) => e.href != null && e.href!.startsWith('javascript')), isFalse);

      final imgs = parsed.blocks.whereType<ImageBlock>().toList();
      expect(imgs.length, 1, reason: '只接受 http/https 图片；相对地址不加载');
      expect(imgs.single.src, 'https://img.example.com/a.png');
      expect(imgs.single.alt, '配图');

      final codeBlock = parsed.blocks.whereType<CodeBlock>().single;
      expect(codeBlock.code, contains("void main() {"));
      expect(codeBlock.code, contains("print('hi');"));

      expect(parsed.blocks.whereType<QuoteBlock>().single.plainText, '引用一句话');
      final lists = parsed.blocks.whereType<ListBlock>().toList();
      expect(lists[0].ordered, isFalse);
      expect(lists[0].items, ['要点一', '要点二']);
      expect(lists[1].ordered, isTrue);
      expect(lists[1].items, ['第一步', '第二步']);
      final table = parsed.blocks.whereType<TableBlock>().single;
      expect(table.rows, [
        ['列A', '列B'],
        ['1', '2'],
      ]);
      expect(parsed.blocks.whereType<ParagraphBlock>().last.plainText, '收尾文字');

      // plainStart 单调递增，且与 plainText 对齐（用于高亮偏移）
      var cursor = 0;
      for (final b in parsed.blocks) {
        expect(b.plainStart, cursor);
        if (b.plainText.isNotEmpty) {
          expect(parsed.plainText.substring(b.plainStart, b.plainStart + b.plainText.length), b.plainText);
        }
        cursor = b.plainStart + b.plainText.length + 2;
      }
    });

    test('空 HTML / 纯空白 / 只有脚本 → 返回空结果（调用方退回纯文本）', () {
      expect(parseArticleHtml(null).isEmpty, isTrue);
      expect(parseArticleHtml('   ').isEmpty, isTrue);
      expect(parseArticleHtml('<script>var a=1;</script>').isEmpty, isTrue);
    });
  });

  group('v0.5.1 AI 侧修复', () {
    late AppDatabase db;
    late _FakeAdapter adapter;
    late AppServices svc;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      adapter = _FakeAdapter();
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), dio: Dio()..httpClientAdapter = adapter);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> addArticle(String key, {String title = '测试文章', String topics = '{}', String status = ArticleStatus.scored}) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'ext-$key',
            title: title,
            url: 'https://example.com/$key',
            plainTextCache: const Value('这是一段正文，讲大模型与智能体的应用。'),
            topics: Value(topics),
            status: Value(status),
          ));
    }

    void respondJson(Map<String, dynamic> content) {
      adapter.respond((o) => _jsonResp(o, 200, {
            'choices': [
              {
                'message': {'content': jsonEncode(content)}
              }
            ],
          }));
    }

    test('AI 领域标注：不重建用户删除过的领域（墓碑），且 AI 新建领域有总量上限', () async {
      await svc.kv.setBool(StateKeys.domainDeleted('被删领域'), true);
      final a1 = await addArticle('tag1');
      respondJson({
        'tags': [
          {'name': '被删领域', 'relevance': 0.9},
          {'name': '新领域A', 'relevance': 0.8},
        ],
        'summary': '一句话摘要',
      });
      final r1 = await svc.ai.tagAndSummarize(article: (await svc.articles.getArticle(a1))!, existingDomainNames: const []);
      expect(r1, isNotNull);
      var domains = await db.select(db.domains).get();
      expect(domains.any((d) => d.name == '被删领域'), isFalse, reason: '墓碑领域不能被 AI 建回来');
      expect(domains.any((d) => d.name == '新领域A'), isTrue);

      // 预置到上限：再让 AI 提新领域名，不应再新建
      for (var i = 0; i < RuleConstants.maxAiCreatedDomains - 1; i++) {
        await db.into(db.domains).insert(DomainsCompanion.insert(name: 'AI已建$i', source: const Value('AI聚类'), waterLevel: const Value(1)));
      }
      final a2 = await addArticle('tag2');
      respondJson({
        'tags': [
          {'name': '超出上限的新领域', 'relevance': 0.9},
        ],
        'summary': '摘要2',
      });
      await svc.ai.tagAndSummarize(article: (await svc.articles.getArticle(a2))!, existingDomainNames: const []);
      domains = await db.select(db.domains).get();
      expect(domains.where((d) => d.source == 'AI聚类').length, RuleConstants.maxAiCreatedDomains);
      expect(domains.any((d) => d.name == '超出上限的新领域'), isFalse);
    });

    test('「和这篇聊聊」对话持久化：保存 → 读回 → 超长截断到 40 轮 → 清空', () async {
      expect(await svc.ai.loadChatTurns(7), isEmpty);
      final turns = [
        const AiChatTurn(AiChatTurn.user, '这篇文章讲了什么？'),
        const AiChatTurn(AiChatTurn.assistant, '它讲了三个要点。'),
      ];
      await svc.ai.saveChatTurns(7, turns);
      final loaded = await svc.ai.loadChatTurns(7);
      expect(loaded.length, 2);
      expect(loaded.first.role, AiChatTurn.user);
      expect(loaded.last.content, '它讲了三个要点。');
      expect(await svc.ai.loadChatTurns(8), isEmpty, reason: '按文章隔离');

      await svc.ai.saveChatTurns(7, [for (var i = 0; i < 45; i++) AiChatTurn(i.isEven ? AiChatTurn.user : AiChatTurn.assistant, '第 $i 轮')]);
      final clipped = await svc.ai.loadChatTurns(7);
      expect(clipped.length, AiTaskService.maxStoredChatTurns);
      expect(clipped.last.content, '第 44 轮');

      await svc.ai.clearChatTurns(7);
      expect(await svc.ai.loadChatTurns(7), isEmpty);
    });

    test('AI 理由增强：≥3 篇行为即触发（不再等 20 篇），并把理由写回精选；熔断时不调用', () async {
      await svc.profile.saveProfile(stage: '在职', goal: '搞懂 AI', dislikes: const [], depthPref: 'analysis', knownDomains: const ['人工智能']);
      final ids = <int>[];
      for (var i = 0; i < 3; i++) {
        final id = await addArticle('beh$i', title: 'AI 文章 $i', topics: '{"1": 0.8}');
        await (db.update(db.articles)..where((t) => t.id.equals(id))).write(ArticlesCompanion(readAt: Value(DateTime(2026, 12, 25, 8, i))));
        ids.add(id);
      }
      await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
            date: '2026-12-26',
            articleId: ids.first,
            position: 1,
            reasonText: '离线理由',
            waterMark: '复习',
          ));
      expect(await svc.recommend.behaviorCount(), lessThan(RuleConstants.skippedOnboardingBehaviorThreshold), reason: '行为数 < 旧的 20 门槛');

      adapter.respond((o) => _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': '你读过「人工智能」领域的文章，这篇接着讲它的应用'}}
            ],
          }));
      await svc.recommend.enhanceReasonsWithAi('2026-12-26');
      var pick = await (db.select(db.dailyPicks)..where((t) => t.articleId.equals(ids.first))).getSingle();
      expect(pick.reasonText, contains('人工智能'), reason: 'AI 理由应写回 daily_picks');
      expect(adapter.requests.length, 1);

      // 熔断：保持原理由，不再发请求
      await svc.kv.setBool(StateKeys.breakerOpen, true);
      await (db.update(db.dailyPicks)..where((t) => t.articleId.equals(ids.first))).write(const DailyPicksCompanion(reasonText: Value('离线理由2')));
      await svc.recommend.enhanceReasonsWithAi('2026-12-26');
      pick = await (db.select(db.dailyPicks)..where((t) => t.articleId.equals(ids.first))).getSingle();
      expect(pick.reasonText, '离线理由2');
      expect(adapter.requests.length, 1, reason: '熔断后不应再请求');
    });

    test('抓取后的本地标注：95 篇 fetched 会被分批全部处理完（不再只处理 40 篇）', () async {
      await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(url: 'https://example.com/feed.xml', title: const Value('源')));
      for (var i = 0; i < 95; i++) {
        await addArticle('drain$i', title: '普通文章 $i', status: ArticleStatus.fetched);
      }
      final n = await svc.articles.processFetchedArticles(limit: 40);
      expect(n, 95);
      expect((await db.select(db.articles).get()).where((a) => a.status == ArticleStatus.fetched).length, 0);

      for (var i = 0; i < 60; i++) {
        await addArticle('one$i', title: '再加一篇 $i', status: ArticleStatus.fetched);
      }
      final onlyOneBatch = await svc.articles.processFetchedArticles(limit: 40, drainAll: false);
      expect(onlyOneBatch, 40, reason: 'drainAll=false 保留旧的单批行为');
    });
  });

  group('v0.5.1 详情页：离线规则卡 / 高亮分段 / 朗读分句', () {
    test('离线桥接卡：只依据已知领域 + 标题拼装，无已知项也能给出 reach', () {
      final c1 = buildOfflineBridge(title: '一文看懂大模型推理成本', known: const ['人工智能', '创业投资', '额外领域']);
      expect(c1.known, ['人工智能', '创业投资']);
      expect(c1.reach, contains('一文看懂大模型推理成本'));
      final c2 = buildOfflineBridge(title: '标题', known: const [], goal: '搞懂 AI 怎么挣钱');
      expect(c2.known, isEmpty);
      expect(c2.reach, contains('搞懂 AI 怎么挣钱'));
      final c3 = buildOfflineBridge(title: '标题', known: const ['人工智能'], dense: true);
      expect(c3.reach, contains('人工智能'));
    });

    test('离线概念卡：只从内置词表与文中原句拼装，不编造定义', () {
      final cards = buildOfflineConcepts(
        title: '算力租赁为什么火了',
        plainText: '今年以来，人工智能大模型带动算力需求暴涨。算力租赁成为不少公司的选择。另一段讲消费。',
      );
      expect(cards, isNotEmpty);
      expect(cards.length, lessThanOrEqualTo(3));
      expect(cards.any((c) => c.term == '算力'), isTrue);
      for (final c in cards) {
        expect(c.explanation, startsWith('离线规则卡：'));
        expect(c.explanation, contains('文中原句'));
      }
      expect(buildOfflineConcepts(title: '', plainText: ''), isEmpty);
    });

    test('高亮分段：裁剪越界、并集着色、当前朗读句单独标记', () {
      const text = '第一句话讲大模型。第二句话讲算力。第三句收尾。';
      const marks = [
        ReaderMark(start: 100, end: 101, quote: '越界', noteId: 1),
        ReaderMark(start: 6, end: 12, quote: '讲大模型。第', noteId: 2),
      ];
      final segs = segmentMarkedText(text: text, baseOffset: 4, marks: marks);
      expect(segs.map((e) => e.text).join(), text, reason: '分段后文本必须无缝还原');
      final hl = segs.where((e) => e.highlighted).toList();
      expect(hl.length, 1);
      expect(hl.single.text, '句话讲大模型');
      expect(hl.single.mark?.noteId, 2);

      final activeSegs = segmentMarkedText(text: text, baseOffset: 0, marks: marks, activeStart: 12, activeEnd: 20);
      expect(activeSegs.map((e) => e.text).join(), text);
      final act = activeSegs.where((e) => e.active).toList();
      expect(act.length, 1);
      expect(act.single.text, text.substring(12, 20));
      expect(segmentMarkedText(text: '', baseOffset: 0, marks: marks), isEmpty);
    });

    test('块偏移定位：blockIndexAtOffset 找到包含当前句的块', () {
      const blocks = [(start: 0, length: 5), (start: 7, length: 10)];
      expect(blockIndexAtOffset(blocks, 0), 0);
      expect(blockIndexAtOffset(blocks, 4), 0);
      expect(blockIndexAtOffset(blocks, 6), -1);
      expect(blockIndexAtOffset(blocks, 16), 1);
      expect(blockIndexAtOffset(blocks, 17), -1);
    });

    test('朗读分句与时长估算：按中文标点切句、纯符号丢弃、时长有上下限', () {
      final s = TtsService.splitSentences('标题。第一句，还没结束；第二句来了！\n第三句？……');
      expect(s.first, '标题。');
      expect(s.any((e) => e.contains('第二句来了！')), isTrue);
      expect(s.any((e) => e.contains('第三句？')), isTrue);
      expect(s.any((e) => e.replaceAll(RegExp(r'[\s。！？!?；;…]'), '').isEmpty), isFalse);
      expect(TtsService.splitSentences('   '), isEmpty);
      expect(TtsService.estimateSentenceDuration('好'), const Duration(milliseconds: 900));
      expect(TtsService.estimateSentenceDuration('一' * 45), const Duration(seconds: 10));
      expect(TtsService.estimateSentenceDuration('一' * 5000), const Duration(seconds: 60));
    });

    test('高亮偏移真实保存：addHighlight 写入 offset_start / offset_end，读回可定位', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore(), dio: Dio()..httpClientAdapter = _FakeAdapter());
      final id = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'hl1',
            title: '带偏移的高亮',
            url: 'https://example.com/hl1',
            plainTextCache: const Value('第一句话。第二句话讲大模型。'),
            topics: const Value('{}'),
            status: const Value(ArticleStatus.scored),
          ));
      await svc.articles.addHighlight(articleId: id, quote: '第二句话讲大模型。', offsetStart: 5, offsetEnd: 14, rating: SelfRating.understood);
      final rows = await db.select(db.userNotes).get();
      expect(rows.single.offsetStart, 5);
      expect(rows.single.offsetEnd, 14);
      expect(rows.single.selfRating, SelfRating.understood);
      await db.close();
    });

    test('首启「第一批提前出片」：仍在抓取时就已生成今日精选，全部抓完仍保留（回归 v0.5.0 未验证项）', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      final adapter = _FakeAdapter();
      final items = StringBuffer();
      for (var i = 1; i <= 8; i++) {
        items.write('''
    <item>
      <title>人工智能与大模型如何改变工作方式（第 $i 篇）</title>
      <link>https://example.com/posts/$i</link>
      <guid isPermaLink="false">boot-$i</guid>
      <pubDate>Fri, 26 Dec 2026 0${i % 9}:00:00 GMT</pubDate>
      <description><![CDATA[<p>关于人工智能、机器学习与内容生产的实践文章。</p>]]></description>
    </item>''');
      }
      final xml = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel><title>测试源</title><link>https://example.com</link><description>d</description>$items</channel></rss>''';
      adapter.respond((o) => ResponseBody.fromString(xml, 200, headers: {
            Headers.contentTypeHeader: ['application/xml; charset=utf-8'],
          }));
      final svc = AppServices(db: db, keyStore: MemoryKeyStore(), dio: Dio()..httpClientAdapter = adapter, aiRetryBaseDelay: const Duration(milliseconds: 1));
      await svc.profile.saveProfile(stage: '在校学生', goal: '搞懂人工智能怎么应用', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const ['人工智能']);

      var earlyPicksSeenWhileRunning = false;
      void listener() {
        final b = svc.boot.value;
        if (b.running && b.hasPicks) earlyPicksSeenWhileRunning = true;
      }

      svc.boot.addListener(listener);
      await svc.ensureSubscriptionsSeeded();
      final outcome = await svc.ensureDefaultsSeeded();
      svc.boot.removeListener(listener);

      expect(outcome, isNotNull);
      expect(adapter.requests.where((u) => u.path.endsWith('.xml') || u.path.endsWith('/feed') || u.hasScheme).length, greaterThanOrEqualTo(1));
      expect(earlyPicksSeenWhileRunning, isTrue, reason: '第一批整理完就应出片（boot 仍在 running 时 hasPicks=true），而不是等所有信源抓完');
      final picks = await db.select(db.dailyPicks).get();
      expect(picks, isNotEmpty);
      expect(svc.boot.value.running, isFalse);
      expect(svc.boot.value.hasPicks, isTrue);
      await db.close();
    });

    test('搜索命中高亮：忽略大小写、多段命中、拼接后原文无损', () {
      const text = 'AI 正在改变 ai 时代，Ai 无处不在';
      final spans = highlightSpans(text, 'ai');
      expect(spans.map((e) => e.text).join(), text);
      final hit = spans.where((e) => e.style?.backgroundColor != null).toList();
      expect(hit.map((e) => e.text).toList(), ['AI', 'ai', 'Ai']);
      expect(highlightSpans(text, '   ').length, 1);
      expect(highlightSpans('没有关键词', 'xyz').map((e) => e.text).join(), '没有关键词');
    });

    test('本地统计：累计 / 今日 / 本周（周一起）与事件分布都在本机计算', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      final svc = AnalyticsService(db);
      final now = DateTime(2026, 12, 26, 10); // 周六
      Future<void> add(String ev, DateTime at) => db.into(db.analyticsLocal).insert(
            AnalyticsLocalCompanion.insert(event: ev, payload: const Value(null), createdAt: Value(at)),
          );
      await add('app_open', DateTime(2026, 12, 26, 8)); // 今天
      await add('note_highlight', DateTime(2026, 12, 26, 9)); // 今天
      await add('card_open', DateTime(2026, 12, 21, 9)); // 本周一（本周从 12-21 周一开始）
      await add('card_open', DateTime(2026, 12, 20, 9)); // 上周日（不是本周）
      await add('favorite', DateTime(2026, 12, 1, 9)); // 更早
      final s = await svc.summary(now: now, recentLimit: 3);
      expect(s.total, 5);
      expect(s.today, 2);
      expect(s.week, 3);
      expect(s.byEvent['card_open'], 2);
      expect(s.byEvent['app_open'], 1);
      expect(s.recent.length, 3, reason: '最近事件按条数上限截断');
      expect(s.recent.first.id, greaterThan(s.recent.last.id), reason: '最近事件按新到旧');
      expect(AnalyticsSummary.labelOf('note_highlight'), '高亮并自评');
      expect(AnalyticsSummary.labelOf('unknown_event'), 'unknown_event');
      await db.close();
    });
  });
}

class _FakeAdapter implements HttpClientAdapter {
  late ResponseBody Function(RequestOptions) _handler;
  final List<Uri> requests = [];

  void respond(ResponseBody Function(RequestOptions) h) => _handler = h;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options.uri);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResp(RequestOptions opts, int status, Map<String, dynamic> body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );