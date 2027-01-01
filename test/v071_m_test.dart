import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull, Column;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/ai_text_guard.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/ai_task_service.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/article/url_import_sheet.dart';
import 'package:relevant_to_me/ui/home/map_page.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';
import 'package:relevant_to_me/ui/route/book_reader_page.dart';
import 'package:relevant_to_me/ui/route/path_page.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _aiResp(RequestOptions o, String content, {int status = 200}) => ResponseBody.fromString(
      jsonEncode({
        'choices': [
          {
            'message': {'content': content}
          }
        ]
      }),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

ResponseBody _dioErr(RequestOptions o) => throw DioException(requestOptions: o, type: DioExceptionType.connectionError, message: 'mock block');

String _page(String title, String body) => '''<!doctype html><html><head>
<meta charset="utf-8"><title>$title - 示例站</title><meta property="og:title" content="$title">
<meta name="author" content="测试作者"><meta property="article:published_time" content="2026-12-20T08:00:00+08:00">
</head><body><article><h1>$title</h1>$body</article></body></html>''';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late String rawPack;
  setUpAll(() {
    rawPack = File('assets/offline_pack/pack.json').readAsStringSync();
  });

  Future<AppServices> makeSvc(AppDatabase db, {Dio? dio}) async {
    final svc = AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: rawPack, dio: dio, aiRetryBaseDelay: const Duration(milliseconds: 1));
    return svc;
  }

  Future<void> seedOldProfile(AppServices svc) async {
    await svc.kv.setBool(StateKeys.migrationV4, true);
    await svc.kv.setBool(StateKeys.migrationV52, true);
    await svc.kv.setBool(StateKeys.defaultsSeeded, true);
    await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
    await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
  }

  Future<int> insertArticle(
    AppDatabase db, {
    required String title,
    required int domainId,
    double rel = 1.0,
    String depth = DepthTag.news,
    int subId = 1,
    String? externalId,
  }) {
    return db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: subId,
          externalId: externalId ?? 'm-${title.hashCode}',
          title: title,
          url: 'https://example.com/m/${Uri.encodeComponent(title)}',
          plainTextCache: const Value('这是一段用于统一读完判定的正文。'),
          depthTag: Value(depth),
          topics: Value(encodeTopics({domainId: rel})),
          status: const Value(ArticleStatus.scored),
        ));
  }

  group('M1 存文章入口收敛与命名统一', () {
    test('全仓无旧命名；常驻入口只在首页右上角（场景化引导除外）', () {
      final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();
      final oldA = '我的' + '沉淀';
      final oldB = '我的' + '笔记';
      for (final f in files) {
        final t = f.readAsStringSync();
        expect(t.contains(oldA), isFalse, reason: '${f.path} 仍有旧文案');
        expect(t.contains(oldB), isFalse, reason: '${f.path} 仍有旧文案');
      }
      String read(String p) => File(p).readAsStringSync();
      expect(read('lib/ui/home/root_shell.dart'), contains("label: '沉淀'"));
      expect(read('lib/ui/home/notes_page.dart'), contains("title: const Text('沉淀')"));
      expect(read('lib/ui/home/notes_page.dart').contains('showUrlImportSheet('), isFalse, reason: '沉淀页不再保留常驻入口');
      expect(read('lib/ui/later/later_page.dart').contains('showUrlImportSheet('), isFalse, reason: '稍后页不再保留常驻入口');
      expect(read('lib/ui/home/settings_page.dart').contains('showUrlImportSheet('), isFalse, reason: '设置页不再保留常驻入口');
      expect(read('lib/ui/home/settings_page.dart'), contains('存文章请点首页右上角'));
      final today = read('lib/ui/home/today_page.dart');
      final detail = read('lib/ui/article/article_detail_page.dart');
      expect(RegExp(r'showUrlImportSheet\(').allMatches(today).length, 2, reason: '首页右上角常驻 + 3 步上手卡场景引导');
      expect(RegExp(r'showUrlImportSheet\(').allMatches(detail).length, 1, reason: '摘要源场景引导');
      expect(read('lib/ui/article/url_import_sheet.dart'), contains("已存入「沉淀 → 收藏」"));
    });

    testWidgets('存入成功后提示去向并可定位到沉淀页（rootTab=3）', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter((o) async {
        if (o.uri.toString() == 'https://example.com/m1-save') {
          final body = '<p>${'把读过的好文章存进本地，可搜索可高亮可记笔记。' * 40}</p>';
          return ResponseBody.fromString(_page('存进沉淀的好文章', body), 200, headers: {
            Headers.contentTypeHeader: ['text/html; charset=utf-8'],
          });
        }
        return _dioErr(o);
      });
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
      final svc = await makeSvc(db, dio: dio);
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Consumer(builder: (context, ref, _) {
            return Scaffold(
              appBar: AppBar(actions: [
                TextButton(onPressed: () => showUrlImportSheet(context, ref), child: const Text('存文章')),
              ]),
              body: ValueListenableBuilder<int>(
                valueListenable: svc.rootTab,
                builder: (_, i, __) => Center(child: Text('PAGE:$i')),
              ),
            );
          }),
        ),
      ));
      await tester.tap(find.text('存文章'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'https://example.com/m1-save');
      await tester.tap(find.text('存入沉淀'));
      for (var i = 0; i < 40 && find.byKey(const ValueKey('url-import-go-notes')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('已存入「沉淀 → 收藏」1 篇，收藏 / 搜索里都能找到'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('url-import-go-notes')));
      await tester.tap(find.byKey(const ValueKey('url-import-go-notes')));
      await tester.pumpAndSettle();
      expect(find.text('PAGE:3'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('M2 今日简报口径修正', () {
    test('40 条输入时简报只基于前 10 条且文案一致；旧缓存残留被视为过期', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter((o) async => _aiResp(o, '今天这批文章围绕人工智能展开，先读《条目 0》和《条目 1》，把基础概念和实际案例连起来。'));
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
      final svc = await makeSvc(db, dio: dio);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      final items = [for (var i = 0; i < 40; i++) DailyBriefItem(title: '条目 $i', reason: '与你读过的内容有关', source: '测试源')];
      final text = await svc.ai.generateDailyBriefing(date: '2026-12-29', items: items);
      expect(text, isNotNull);
      expect(text, contains('条目 0'));
      final body = jsonEncode(adapter.requests.single.data);
      expect(body, contains('基于今日精选 10 条'));
      expect(body, contains('条目 9'));
      expect(body, isNot(contains('条目 10')));
      expect(body, isNot(contains('40 篇')));
      final art = await (db.select(db.aiArtifacts)..where((t) => t.kind.equals('briefing'))).getSingle();
      final payload = jsonDecode(art.contentJson) as Map<String, dynamic>;
      expect(payload['briefingVersion'], 2);
      expect(payload['basedOn'], 10);
      expect(await svc.ai.cachedDailyBriefing('2026-12-29'), text);

      // 缓存键不变（kind=briefing, entityKey=date）时的旧格式残留：读取判为过期，不展示旧口径
      await db.into(db.aiArtifacts).insert(AiArtifactsCompanion.insert(
            kind: 'briefing',
            entityKey: '2026-12-28',
            contentJson: jsonEncode({'text': '旧简报：今天为你挑出的 40 篇文章'}),
          ));
      expect(await svc.ai.cachedDailyBriefing('2026-12-28'), isNull);

      // 不足 10 条时如实写实际条数
      final adapter2 = _FakeAdapter((o) async => _aiResp(o, '今天只挑了三条，先读《少 0》，再按兴趣继续。'));
      final dio2 = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter2;
      final svc2 = await makeSvc(db, dio: dio2);
      await svc2.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      final text2 = await svc2.ai.generateDailyBriefing(
        date: '2026-12-30',
        items: [for (var i = 0; i < 3; i++) DailyBriefItem(title: '少 $i', reason: '和你读过的内容有关', source: '测试源')],
      );
      expect(text2, isNotNull);
      final body2 = jsonEncode(adapter2.requests.single.data);
      expect(body2, contains('基于今日精选 3 条'));
      expect(body2, isNot(contains('基于今日精选 10 条')));
    });
  });

  group('M3 提示词防泄漏与人话理由', () {
    test('提示词回显被拒绝并回退本地理由；不写规则理由缓存', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      const echo = '请写一句不超过40字的推荐理由，要求：文章标题：AI 测试\n摘要：这是一段摘要\n最相关证据：你正在搞懂人工智能\n只输出理由。';
      final adapter = _FakeAdapter((o) async => _aiResp(o, echo));
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
      final svc = await makeSvc(db, dio: dio);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      final id = await insertArticle(db, title: 'AI 测试', domainId: 1);
      final a = (await (db.select(db.articles)..where((t) => t.id.equals(id))).getSingle());
      final r = await svc.ai.generateReason(article: a, waterMark: WaterMark.reach, evidence: const ['你正在搞懂：人工智能']);
      expect(r, isNull, reason: '提示词回显必须判无效');
      final cache = await (db.select(db.aiArtifacts)..where((t) => t.kind.equals('llm_cache'))).get();
      expect(cache, isEmpty, reason: '无效回显不得写入缓存');
      final fallback = safeReasonForDisplay(echo, waterMark: WaterMark.reach);
      expect(fallback, localRuleReason(WaterMark.reach));
      expect(fallback, isNot(contains('请写')));
      expect(fallback, isNot(contains('要求')));
      expect(fallback, isNot(contains('JSON')));
      expect(fallback, isNot(contains('最相关证据')));
      expect(safeReasonForDisplay('${'很长的理由' * 30}', waterMark: WaterMark.review), localRuleReason(WaterMark.review));
      expect(looksLikePromptLeak('你正在搞懂人工智能，这篇接着讲'), isFalse);
    });

    test('简报 / TL;DR / 桥接卡 / 概念卡都不露出规则文字', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter((o) async {
        final body = jsonEncode(o.data);
        if (body.contains('今日阅读简报')) {
          return _aiResp(o, '以下是今天为你挑出的 10 篇文章：请写一份阅读简报，要求：JSON 输出');
        }
        if (body.contains('三句话速览')) {
          return _aiResp(o, '要求：只输出三句话\n1. 第一句\n2. 第二句\n3. 第三句');
        }
        if (body.contains('桥接卡')) {
          return _aiResp(o, jsonEncode({'known': ['人工智能'], 'reach': '要求：请写一句接得上的话'}));
        }
        if (body.contains('前置概念')) {
          return _aiResp(o, jsonEncode({'concepts': [{'term': '大模型', 'explanation': '只输出解释 JSON'}]}));
        }
        return _aiResp(o, '测试');
      });
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
      final svc = await makeSvc(db, dio: dio);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      final id = await insertArticle(db, title: '防泄漏文章', domainId: 1);
      final a = (await (db.select(db.articles)..where((t) => t.id.equals(id))).getSingle());
      expect(await svc.ai.generateDailyBriefing(date: '2026-12-29', items: const [DailyBriefItem(title: '标题一', reason: '和你读过的内容有关', source: '测试源')]), isNull);
      expect(await svc.ai.generateTldr(article: a), isNull);
      expect(await svc.ai.generateBridgeCard(article: a, knownConcepts: const ['人工智能'], goal: '搞懂人工智能'), isNull);
      expect(await svc.ai.generateConceptCards(article: a), isNull);
      expect(await svc.ai.cachedBridge(id), isNull);
      expect(await svc.ai.cachedConcepts(id), isNull);
      expect(await svc.ai.cachedTldr(id), isNull);
    });

    test('「为什么是这篇」使用人话，不出现内部术语', () {
      const banned = ['水位', '最近发展区', 'top-k', '证据原文', '提示词'];
      for (final mark in [WaterMark.reach, WaterMark.review, WaterMark.challenge]) {
        final text = whyZoneExplained(mark);
        expect(text.trim(), isNotEmpty);
        for (final b in banned) {
          expect(text.contains(b), isFalse, reason: '$mark 含内部术语 $b');
        }
      }
      expect(whyZoneExplained(WaterMark.reach), contains('差一格'));
    });
  });

  group('M4 不感兴趣弹层小屏可用', () {
    testWidgets('360×640 弹层高度 ≤ 85% 且可滚动，四选项均可点击', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      String? picked;
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Builder(builder: (context) {
          return Scaffold(
            body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('PICKED:${picked ?? '-'}'),
                ElevatedButton(
                  key: const ValueKey('open-skip'),
                  onPressed: () async {
                    final r = await showModalBottomSheet<String>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: AppColors.paper,
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                      builder: (ctx) => const SkipReasonSheet(articleTitle: '一个非常非常长的文章标题，用来验证小屏下弹层标题与四选项不会被裁切', deferOnly: false),
                    );
                    if (r != null) {
                      picked = r;
                      (context as Element).markNeedsBuild();
                    }
                  },
                  child: const Text('打开'),
                ),
              ]),
            ),
          );
        }),
      ));
      for (final reason in SkipReason.all) {
        await tester.tap(find.byKey(const ValueKey('open-skip')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('skip-sheet-scroll')), findsOneWidget);
        final h = tester.getSize(find.byKey(const ValueKey('skip-sheet-scroll'))).height;
        expect(h, lessThanOrEqualTo(640 * 0.85 + 1), reason: '弹层高度应受 85% 上限约束');
        expect(tester.takeException(), isNull);
        final key = find.byKey(ValueKey('skip-reason-$reason'));
        await tester.dragUntilVisible(key, find.byKey(const ValueKey('skip-sheet-scroll')), const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(key, findsOneWidget);
        await tester.tap(key);
        await tester.pumpAndSettle();
        expect(find.text('PICKED:$reason'), findsOneWidget, reason: '$reason 应可点击返回');
      }
    });
  });

  group('M5 书架锚点', () {
    test('连续太难状态判定与锚点人话理由', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final domId = await db.into(db.domains).insert(DomainsCompanion.insert(
            name: '难域',
            source: const Value('测试'),
            waterLevel: const Value(1),
            createdAt: Value(DateTime(2026, 10, 1)),
            levelUpdatedAt: Value(DateTime(2026, 10, 1)),
          ));
      final now = DateTime(2026, 12, 29, 12);
      for (var i = 0; i < 2; i++) {
        await db.into(db.waterLevelLogs).insert(WaterLevelLogsCompanion.insert(
              domainId: domId,
              oldLevel: 1,
              newLevel: 1,
              triggerType: TriggerType.skipTooHard,
              evidenceRefs: Value(jsonEncode(['article:${i + 1}'])),
              createdAt: Value(now.subtract(Duration(hours: i + 1))),
            ));
      }
      final d = await (db.select(db.domains)..where((t) => t.id.equals(domId))).getSingle();
      final allLogs = await db.select(db.waterLevelLogs).get();
      final stat = computeDomainStat(d, allLogs, now);
      expect(stat.hardStreak, 2);
      expect(stat.status, '连续太难');
      expect(domainAnchorReason(stat.status), contains('太难'));
      expect(domainAnchorReason('停滞'), contains('停了两周'));
      expect(domainAnchorReason('新开拓'), contains('入门'));
    });

    testWidgets('地图停滞领域 → 书架自动按领域 + 水位筛选', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      late int domId;
      await tester.runAsync(() async {
        domId = await db.into(db.domains).insert(DomainsCompanion.insert(
              name: '人工智能',
              source: const Value('测试'),
              waterLevel: const Value(1),
              createdAt: Value(DateTime(2026, 10, 1)),
              levelUpdatedAt: Value(DateTime(2026, 10, 1)),
            ));
        await db.into(db.domains).insert(DomainsCompanion.insert(
              name: '健康',
              source: const Value('测试'),
              waterLevel: const Value(3),
              createdAt: Value(DateTime(2026, 10, 1)),
              levelUpdatedAt: Value(DateTime(2026, 10, 1)),
            ));
        final bid = await db.into(db.books).insert(BooksCompanion.insert(title: '地图阶段书', format: const Value('txt'), needsFile: const Value(false), totalChars: const Value(100)));
        await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
              bookId: bid,
              idx: 0,
              title: '可读章节AI',
              body: const Value('人工智能入门章节正文。'),
              charCount: const Value(12),
              difficulty: const Value(2),
              domainName: const Value('人工智能'),
            ));
        await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
              bookId: bid,
              idx: 1,
              title: '太远章节AI',
              body: const Value('人工智能越级章节正文。'),
              charCount: const Value(12),
              difficulty: const Value(4),
              domainName: const Value('人工智能'),
            ));
        await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
              bookId: bid,
              idx: 2,
              title: '健康章节',
              body: const Value('健康入门章节正文。'),
              charCount: const Value(10),
              difficulty: const Value(1),
              domainName: const Value('健康'),
            ));
      });
      tester.view.physicalSize = const Size(500, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const MapPage()),
      ));
      try {
        for (var i = 0; i < 40 && find.byKey(ValueKey('map-book-anchor-$domId')).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(find.byKey(ValueKey('map-book-anchor-$domId')), findsOneWidget);
        expect(find.byKey(ValueKey('map-book-stats-$domId')), findsOneWidget);
        expect(tester.widget<Text>(find.byKey(ValueKey('map-book-stats-$domId'))).data, '本领域已导入 1 本 / 可读章节 1 章');
        expect(tester.widget<Text>(find.byKey(ValueKey('map-book-reason-$domId'))).data, contains('你在这个领域停了两周，读一章比再刷十条资讯更有用'));
        await tester.ensureVisible(find.byKey(ValueKey('map-book-anchor-$domId')));
        await tester.tap(find.byKey(ValueKey('map-book-anchor-$domId')));
        for (var i = 0; i < 40 && find.byKey(const ValueKey('bookshelf-filter-summary')).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(find.byKey(const ValueKey('bookshelf-filter-summary')), findsOneWidget);
        expect(find.textContaining('人工智能'), findsWidgets);
        expect(find.textContaining('水位 Lv.1'), findsWidgets);
        expect(find.textContaining('匹配 1 章'), findsOneWidget);
        expect(find.textContaining('可读章节AI'), findsWidgets);
        expect(find.textContaining('太远章节AI'), findsNothing);
        expect(find.textContaining('健康章节'), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      }
    });

    testWidgets('路线 chapter 步骤显示阶段书并直达章节阅读', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      late int bookChapterId;
      late int stepId;
      late int domId;
      await tester.runAsync(() async {
        domId = await db.into(db.domains).insert(DomainsCompanion.insert(
              name: '测试书域',
              source: const Value('测试'),
              waterLevel: const Value(1),
              createdAt: Value(DateTime(2026, 10, 1)),
              levelUpdatedAt: Value(DateTime(2026, 10, 1)),
            ));
        await insertArticle(db, title: '太远长文', domainId: domId, depth: DepthTag.longform);
        final bookId = await db.into(db.books).insert(BooksCompanion.insert(title: '阶段书', format: const Value('txt'), needsFile: const Value(false)));
        bookChapterId = await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
              bookId: bookId,
              idx: 0,
              title: '够得着的一章',
              body: const Value('测试书域章节正文，难度正好在当前水位加一以内。'),
              charCount: const Value(22),
              difficulty: const Value(2),
              domainName: const Value('测试书域'),
            ));
        final path = await svc.paths.generatePath(now: DateTime.now(), focusDomain: '测试书域');
        final steps = await svc.paths.stepsOf(path.id);
        stepId = steps.firstWhere((s) => s.kind == 'chapter' && s.chapterRef == bookChapterId).id;
      });
      tester.view.physicalSize = const Size(500, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const PathPage()),
      ));
      try {
        for (var i = 0; i < 60 && find.textContaining('本篇阶段书：《阶段书》').evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(find.byKey(ValueKey('path-stage-book-$stepId')), findsOneWidget);
        expect(find.textContaining('本篇阶段书：《阶段书》第 0 章 · 难度 Lv.2'), findsOneWidget);
        await tester.ensureVisible(find.byKey(ValueKey('path-open-chapter-$stepId')));
        await tester.tap(find.byKey(ValueKey('path-open-chapter-$stepId')));
        for (var i = 0; i < 40 && find.textContaining('测试书域章节正文').evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(find.textContaining('测试书域章节正文'), findsWidgets);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      }
    });

    test('今日流补位标注函数：离线包 / 书籍章节说明来源与原因，普通文章不标注', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      Future<Article> art({int sub = 1, String ext = 'x', String title = 't'}) async {
        final id = await db.into(db.articles).insert(ArticlesCompanion.insert(
              subscriptionId: sub,
              externalId: ext,
              title: title,
              url: 'https://example.com/$ext/$title',
            ));
        return (db.select(db.articles)..where((t) => t.id.equals(id))).getSingle();
      }

      final off = pickFillReason(await art(sub: kOfflinePackSubscriptionId, ext: 'offline:a'));
      expect(off, contains('内置离线内容补位'));
      expect(off, contains('不足 10 条'));
      expect(off, contains('不放宽难度'));
      final bk = pickFillReason(await art(ext: 'book:b'));
      expect(bk, contains('书籍章节补位'));
      expect(bk, contains('不放宽难度'));
      expect(pickFillReason(await art()), isNull);
    });

    testWidgets('今日流补位卡片标注与无书一次性轻提示（不重复打扰）', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await tester.runAsync(() async {
        await seedOldProfile(svc);
        await svc.offlinePack.ensureSeeded(now: DateTime.now());
      });
      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 3));
      }

      tester.view.physicalSize = const Size(500, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      Widget app(Key k) => ProviderScope(
            key: k,
            overrides: [
              appServicesProvider.overrideWithValue(svc),
              bootProgressProvider.overrideWith((ref) => Stream<BootState>.value(const BootState())),
            ],
            child: MaterialApp(theme: buildAppTheme(), home: const TodayPage()),
          );
      await tester.pumpWidget(app(const ValueKey('today1')));
      for (var i = 0; i < 60 && find.textContaining('内置离线内容补位').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.textContaining('内置离线内容补位'), findsWidgets, reason: '离线包补位卡片要写明来源与原因');
      expect(find.textContaining('今天够得着的文章不足 10 条'), findsWidgets);
      expect(find.textContaining('想系统补这个领域？去书架导入一本 TXT/MD/EPUB'), findsOneWidget);
      final seen = await tester.runAsync(() => svc.kv.getBool(StateKeys.booksImportHintSeen));
      expect(seen, isTrue);
      await unmount();
      await tester.pumpWidget(app(const ValueKey('today2')));
      for (var i = 0; i < 40 && find.textContaining('内置离线内容补位').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.textContaining('想系统补这个领域？去书架导入一本 TXT/MD/EPUB'), findsNothing, reason: '一次性提示不应重复打扰');
      await unmount();
    });

    testWidgets('书架筛选与阅读页 smoke（领域 / 水位筛选可见）', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await tester.runAsync(() async {
        await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
        await svc.books.importBookBytes(
          fileName: '筛选样书.md',
          bytes: Uint8List.fromList(utf8.encode('# 筛选样书\n\n## 第一章 入门\n\n这是筛选样书的第一章正文。\n\n## 第二章 进阶\n\n第二章正文。')),
          now: DateTime(2026, 12, 29, 10),
        );
      });
      tester.view.physicalSize = const Size(500, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const BookshelfPage(initialDomain: '人工智能', initialWaterLevel: 1)),
      ));
      try {
        for (var i = 0; i < 40 && find.byKey(const ValueKey('bookshelf-filter-summary')).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(find.text('书架'), findsOneWidget);
        expect(find.byKey(const ValueKey('bookshelf-domain-all')), findsOneWidget);
        expect(find.byKey(const ValueKey('bookshelf-level-all')), findsOneWidget);
        expect(find.textContaining('水位 Lv.1'), findsWidgets);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      }
    });
  });
}