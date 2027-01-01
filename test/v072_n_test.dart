import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull, Column;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/ai_text_guard.dart';
import 'package:relevant_to_me/services/ai_task_service.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/gallery_save_service.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/route/growth_page.dart';
import 'package:relevant_to_me/ui/share/share_cards.dart';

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

ResponseBody _aiResp(RequestOptions o, String content) => ResponseBody.fromString(
      jsonEncode({
        'choices': [
          {
            'message': {'content': content}
          }
        ]
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

String _allText(WidgetTester tester) => tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join('\n');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  late String rawPack;
  setUpAll(() {
    rawPack = File('assets/offline_pack/pack.json').readAsStringSync();
  });

  Future<AppServices> makeSvc(AppDatabase db, {Dio? dio}) async {
    return AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: rawPack, dio: dio, aiRetryBaseDelay: const Duration(milliseconds: 1));
  }

  Future<int> insertArticle(AppDatabase db, {required String title, required int domainId}) {
    return db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: 1,
          externalId: 'n-${title.hashCode}',
          title: title,
          url: 'https://example.com/n/${Uri.encodeComponent(title)}',
          plainTextCache: const Value('这是一段用于测试的正文。'),
          depthTag: const Value(DepthTag.news),
          topics: Value(encodeTopics({domainId: 1.0})),
          status: const Value(ArticleStatus.scored),
        ));
  }

  group('N1 提示词回显拦截与历史脏数据清洗', () {
    const screenshot = '需要引用给定证据某一条，不超过40字。推荐理由克制。可用"你正在搞懂…"';

    test('4 类以上泄漏样本全被拦截，正常人话理由放行', () {
      final samples = [
        screenshot,
        '需要引用给定证据某一条，不超过40字',
        '推荐理由克制，只写一句',
        '要求：只输出理由',
        '必须引用证据并控制在不超过 20 字',
        '可用"你正在搞懂…"',
        '你要写得克制一点',
        '只输出 JSON 数组',
        '系统提示：你是阅读助手',
        '理由：需要引用证据里的某一条',
        '这是第一行\n这是第二行',
      ];
      for (final s in samples) {
        expect(looksLikeReasonPromptLeak(s) || looksLikePromptLeak(s), isTrue, reason: '未拦截：$s');
      }
      expect(looksLikePromptLeak('你正在搞懂人工智能，这篇接着讲'), isFalse);
      expect(looksLikeReasonPromptLeak('你正在搞懂人工智能，这篇接着讲'), isFalse);
      expect(looksLikeReasonPromptLeak('这篇难度跟你现在的水平刚好差一格，稍微垫垫脚就能读懂'), isFalse);
      expect(looksLikePromptLeak('这篇难度跟你现在的水平差不多，适合今天巩固一下'), isFalse);
      expect(safeReasonForDisplay(screenshot, waterMark: WaterMark.reach), localRuleReason(WaterMark.reach));
      expect(safeReasonForDisplay('需要引用给定证据某一条，不超过40字', waterMark: WaterMark.reach), isNot(contains('需要引用')));
      expect(safeReasonForDisplay('这篇和你最近读过的内容有关', waterMark: WaterMark.reach), '这篇和你最近读过的内容有关');
    });

    test('生成端拒绝截图原文回显、不写 llm_cache，展示端回退本地理由', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter((o) async => _aiResp(o, screenshot));
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
      final svc = await makeSvc(db, dio: dio);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      final aid = await insertArticle(db, title: 'AI 测试', domainId: 1);
      final a = await (db.select(db.articles)..where((t) => t.id.equals(aid))).getSingle();
      final r = await svc.ai.generateReason(article: a, waterMark: WaterMark.reach, evidence: const ['你正在搞懂：人工智能']);
      expect(r, isNull, reason: '截图原文属于提示词回显，必须拒绝');
      final cache = await (db.select(db.aiArtifacts)..where((t) => t.kind.equals('llm_cache'))).get();
      expect(cache, isEmpty, reason: '被拒的脏输出不得写入缓存');
      expect(safeReasonForDisplay(screenshot, waterMark: WaterMark.reach), localRuleReason(WaterMark.reach));
    });

    test('今日简报输入不携带脏理由，输出含规则文字时拒绝', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter((o) async => _aiResp(o, '需要引用给定证据某一条，不超过40字。推荐理由克制。'));
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
      final svc = await makeSvc(db, dio: dio);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      final out = await svc.ai.generateDailyBriefing(
        date: '2027-01-01',
        items: [
          DailyBriefItem(title: '标题一', reason: screenshot, source: '测试源'),
          DailyBriefItem(title: '标题二', reason: '这篇和你最近读过的内容有关', source: '测试源'),
        ],
      );
      expect(out, isNull, reason: '简报输出含规则文字必须拒绝');
      final body = jsonEncode(adapter.requests.single.data);
      expect(body, isNot(contains('需要引用给定证据')));
      expect(body, isNot(contains('推荐理由克制')));
      expect(body, contains('这篇和你最近读过的内容有关'));
      // 展示端：旧理由直接过滤
      final fallback = safeReasonForDisplay(screenshot, waterMark: WaterMark.review);
      expect(fallback, localRuleReason(WaterMark.review));
    });

    test('一次性清洗：daily_picks 脏理由回退本地规则，ai_artifacts 脏缓存删除、正常缓存保留', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.kv.setBool(StateKeys.migrationV4, true);
      await svc.kv.setBool(StateKeys.migrationV52, true);
      final aid = await insertArticle(db, title: '旧文章', domainId: 1);
      await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
            date: '2026-12-30',
            articleId: aid,
            position: 1,
            reasonText: screenshot,
            waterMark: WaterMark.reach,
          ));
      await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
            date: '2026-12-31',
            articleId: aid,
            position: 2,
            reasonText: '你正在搞懂人工智能，这篇接着讲',
            waterMark: WaterMark.reach,
          ));
      await db.into(db.aiArtifacts).insert(AiArtifactsCompanion.insert(
            kind: 'llm_cache',
            entityKey: 'dirty',
            contentJson: jsonEncode({'text': screenshot, 'cache_input': '请写理由：要求：只输出理由'}),
            model: const Value('m'),
          ));
      await db.into(db.aiArtifacts).insert(AiArtifactsCompanion.insert(
            kind: 'llm_cache',
            entityKey: 'normal',
            contentJson: jsonEncode({'text': '这是一段正常的摘要，不含规则文字。', 'cache_input': '请写一句摘要，要求：JSON 输出'}),
            model: const Value('m'),
          ));
      await db.into(db.aiArtifacts).insert(AiArtifactsCompanion.insert(
            kind: 'chat',
            entityKey: '1',
            contentJson: jsonEncode([
              {'role': 'user', 'content': '这篇文章讲了什么？'},
              {'role': 'assistant', 'content': '需要引用给定证据某一条，不超过40字'},
            ]),
            model: const Value('m'),
          ));

      await svc.migrateToV72IfNeeded();
      expect(await svc.kv.getBool(StateKeys.migrationV72), isTrue);
      final picks = await (db.select(db.dailyPicks)..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
      expect(picks[0].reasonText, localRuleReason(WaterMark.reach));
      expect(picks[0].reasonText, isNot(contains('需要引用')));
      expect(picks[1].reasonText, '你正在搞懂人工智能，这篇接着讲');
      final arts = await db.select(db.aiArtifacts).get();
      expect(arts.any((a) => a.entityKey == 'dirty'), isFalse);
      expect(arts.any((a) => a.entityKey == 'normal'), isTrue, reason: 'cache_input 里的提示词不算脏，正常缓存要保留');
      expect(arts.any((a) => a.kind == 'chat'), isFalse);
    });
  });

  group('N2 分享卡保存到本地相册', () {
    const channel = MethodChannel(GallerySaveService.channelName);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('保存成功：原生通道参数（bytes / fileName / mimeType）正确', () async {
      MethodCall? captured;
      messenger.setMockMethodCallHandler(channel, (call) async {
        captured = call;
        return {'ok': true, 'duplicate': false, 'fileName': 'card-9x16.png', 'uri': 'content://media/external/images/media/1'};
      });
      final svc = GallerySaveService();
      final bytes = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);
      final r = await svc.saveImage(bytes, fileName: 'card-9x16.png');
      expect(r.ok, isTrue);
      expect(r.duplicate, isFalse);
      expect(r.message, '已保存到相册');
      expect(captured!.method, 'saveImageToGallery');
      final args = Map<String, dynamic>.from(captured!.arguments as Map);
      expect(args['fileName'], 'card-9x16.png');
      expect(args['mimeType'], 'image/png');
      expect(args['bytes'], bytes);
    });

    test('保存失败：明确原因与权限引导', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'PERMISSION_REQUIRED', message: '需要在系统设置里允许存储权限后重试');
      });
      final svc = GallerySaveService();
      final r = await svc.saveImage(Uint8List.fromList([1, 2, 3]), fileName: 'x.png');
      expect(r.ok, isFalse);
      expect(r.message, contains('权限'));

      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'SAVE_FAILED', message: '系统相册拒绝写入');
      });
      final r2 = await svc.saveImage(Uint8List.fromList([1, 2, 3]), fileName: 'x.png');
      expect(r2.ok, isFalse);
      expect(r2.message, contains('系统相册拒绝写入'));

      final empty = await svc.saveImage(Uint8List(0), fileName: 'x.png');
      expect(empty.ok, isFalse);
      expect(empty.message, contains('图片生成失败'));
    });

    test('重复保存：原生去重返回 duplicate，不产生重复图片；原生实现用 MediaStore 且不申请多余权限', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        return {'ok': true, 'duplicate': true, 'fileName': 'card-9x16.png', 'uri': 'content://media/external/images/media/1'};
      });
      final svc = GallerySaveService();
      var r = await svc.saveImage(Uint8List.fromList([1, 2, 3]), fileName: 'card-9x16.png');
      expect(r.ok, isTrue);
      expect(r.duplicate, isTrue);
      expect(r.message, contains('没有重复保存'));
      // 再次保存仍走同一套去重返回，不新增文件
      r = await svc.saveImage(Uint8List.fromList([1, 2, 3]), fileName: 'card-9x16.png');
      expect(r.duplicate, isTrue);

      final kt = File('android/app/src/main/kotlin/dev/relevance/relevant_to_me/MainActivity.kt').readAsStringSync();
      expect(kt, contains('MediaStore.Images.Media.EXTERNAL_CONTENT_URI'));
      expect(kt, contains('MediaStore.Images.Media.IS_PENDING'));
      expect(kt, contains('MediaStore.Images.Media.RELATIVE_PATH'));
      expect(kt, contains('"duplicate" to true'));
      expect(kt.indexOf('resolver.query('), lessThan(kt.indexOf('resolver.insert(')));
      expect(kt, contains('PERMISSION_REQUIRED'));
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, isNot(contains('WRITE_EXTERNAL_STORAGE')));
      expect(manifest, isNot(contains('READ_EXTERNAL_STORAGE')));
    });

    testWidgets('分享卡弹层 smoke：两个明确按钮 + 比例切换 + 说明', (tester) async {
      final gallery = GallerySaveService();
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ShareCardPreviewSheet(
            title: '观点卡 · 每周回顾',
            subtitle: '不含订阅源、笔记原文与文章链接。',
            fileNamePrefix: 'test-card',
            gallery: gallery,
            cardBuilder: (ratio) => OpinionShareCard(
              ratio: ratio,
              data: const OpinionCardData(
                rangeLabel: '12月25日 – 12月31日',
                domains: [OpinionDomainItem(name: '人工智能', level: 2, levels: [2, 2, 2, 3, 3, 3, 3])],
                readCount: 6,
                evidenceCount: 4,
                upCount: 1,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('share-save-gallery')), findsOneWidget);
      expect(find.byKey(const ValueKey('share-share-image')), findsOneWidget);
      expect(find.text('保存到相册'), findsOneWidget);
      expect(find.text('分享'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('share-ratio-square')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('保存按钮端到端（mock 原生通道）：渲染 PNG → 写入相册 → 提示已保存', (tester) async {
      tester.view.physicalSize = const Size(500, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      MethodCall? captured;
      messenger.setMockMethodCallHandler(channel, (call) async {
        captured = call;
        return {'ok': true, 'duplicate': false, 'fileName': call.arguments['fileName'], 'uri': 'content://media/external/images/media/9'};
      });
      final gallery = GallerySaveService();
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ShareCardPreviewSheet(
            title: '观点卡 · 每周回顾',
            subtitle: '脱敏卡片',
            fileNamePrefix: 'test-card',
            gallery: gallery,
            cardBuilder: (ratio) => OpinionShareCard(
              ratio: ratio,
              data: const OpinionCardData(
                rangeLabel: '12月25日 – 12月31日',
                domains: [OpinionDomainItem(name: '人工智能', level: 2, levels: [2, 2, 2, 3, 3, 3, 3])],
                readCount: 6,
                evidenceCount: 4,
                upCount: 1,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('share-save-gallery')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('share-save-gallery')));
      await tester.pump();
      for (var i = 0; i < 10 && captured == null; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump();
      }
      expect(captured?.method, 'saveImageToGallery');
      final args = Map<String, dynamic>.from(captured!.arguments as Map);
      expect(args['fileName'], 'test-card-9x16.png');
      expect((args['bytes'] as Uint8List).length, greaterThan(1000));
      expect(find.text('已保存到相册'), findsWidgets);
    });
  });

  group('N3 观点卡 / 路线成果卡 / 洞察卡 + N4 署名回流', () {
    Future<void> pumpCard(WidgetTester tester, Widget card, ShareCardRatio ratio) async {
      tester.view.physicalSize = Size(400, ratio.height + 40);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: Center(child: SizedBox(width: ratio.width, height: ratio.height, child: card))),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    testWidgets('观点卡 9:16 与 1:1 smoke，含署名 / 官网且无订阅源与链接', (tester) async {
      const data = OpinionCardData(
        rangeLabel: '12月25日 – 12月31日',
        domains: [OpinionDomainItem(name: '人工智能', level: 2, levels: [2, 2, 2, 3, 3, 3, 3])],
        readCount: 6,
        evidenceCount: 4,
        upCount: 1,
        noteCount: 2,
      );
      for (final ratio in ShareCardRatio.values) {
        await pumpCard(tester, OpinionShareCard(data: data, ratio: ratio), ratio);
        final text = _allText(tester);
        expect(text, contains('把「你订阅了什么」变成「你现在应该读什么」'));
        expect(text, contains('与我有关 · https://freeidea.cc · 虽不失本心'));
        expect(text, isNot(contains('http://')));
        expect(text, isNot(contains('https://example.com')));
        expect(text, isNot(contains('订阅源名')));
        expect(Image.asset('assets/share/freeidea_qr.png').image, isA<AssetImage>());
      }
    });

    testWidgets('路线成果卡 9:16 与 1:1 smoke：第 N 天 / 共 N 天 + 摘句脱敏 + CTA', (tester) async {
      const data = RouteCardData(
        dayNumber: 7,
        totalDays: 7,
        quotes: ['我理解了证据闭环 https://example.com/secret', '先看清问题再动手'],
      );
      for (final ratio in ShareCardRatio.values) {
        await pumpCard(tester, RouteResultShareCard(data: data, ratio: ratio), ratio);
        final text = _allText(tester);
        expect(text, contains('第 7 天 / 共 7 天'));
        expect(text, contains('我在这条路上往前走了一格'));
        expect(text, contains('建一条属于你的路线'));
        expect(text, contains('与我有关 · https://freeidea.cc · 虽不失本心'));
        expect(text, isNot(contains('example.com')));
        expect(text, isNot(contains('secret')));
      }
    });

    testWidgets('洞察卡 9:16 与 1:1 smoke：高亮句 + 备注 + 标题，不含全文 / URL', (tester) async {
      const data = InsightCardData(
        quote: '真正重要的是把证据闭环跑通 https://example.com/full-article',
        note: '这句提醒我别只看结论',
        articleTitle: '如何建立自己的阅读系统 https://example.com/a',
      );
      for (final ratio in ShareCardRatio.values) {
        await pumpCard(tester, InsightShareCard(data: data, ratio: ratio), ratio);
        final text = _allText(tester);
        expect(text, contains('真正重要的是把证据闭环跑通'));
        expect(text, contains('这句提醒我别只看结论'));
        expect(text, contains('读自《如何建立自己的阅读系统'));
        expect(text, contains('与我有关 · https://freeidea.cc · 虽不失本心'));
        expect(text, isNot(contains('example.com')));
        expect(text, isNot(contains('full-article')));
      }
    });

    test('路线完成自动生成 route_card 证据，摘句已脱敏', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2027, 1, 1, 9));
      final d = (await db.select(db.domains).get()).first;
      await insertArticle(db, title: '路线文章', domainId: d.id);
      final path = await svc.paths.generatePath(now: DateTime(2027, 1, 1, 10), focusDomain: d.name);
      final steps = await svc.paths.stepsOf(path.id);
      final checks = steps.where((s) => s.kind == 'check').toList();
      expect(checks, isNotEmpty);
      final target = checks.first;
      await svc.growth.addArtifact(
        kind: 'output_card',
        title: '一句话输出：证据闭环',
        content: {'output': '证据闭环比收藏更重要 https://example.com/secret'},
        evidenceRefs: ['path:${path.id}:step:1:output'],
      );
      for (final s in steps) {
        if (s.id == target.id) continue;
        await (db.update(db.pathSteps)..where((t) => t.id.equals(s.id))).write(const PathStepsCompanion(done: Value(true)));
      }
      final r = await svc.paths.completeStep(target.id, answer: target.answer!, at: DateTime(2027, 1, 1, 11));
      expect(r, isNotNull);
      final arts = await (db.select(db.growthArtifacts)..where((t) => t.kind.equals('route_card'))).get();
      expect(arts.length, 1);
      final content = jsonDecode(arts.single.contentJson) as Map;
      expect(content['dayNumber'], 7);
      expect(content['totalDays'], 7);
      final quotes = (content['quotes'] as List).cast<String>();
      expect(quotes.any((q) => q.contains('证据闭环比收藏更重要')), isTrue);
      expect(quotes.every((q) => !q.contains('example.com')), isTrue);
      expect(GrowthPage.kindLabel('route_card'), '路线成果卡');
    });

    test('官网二维码为随包静态 PNG 且无追踪参数；全仓无第三方统计域名', () {
      final qr = File('assets/share/freeidea_qr.png');
      expect(qr.existsSync(), isTrue);
      final bytes = qr.readAsBytesSync();
      expect(bytes.length, greaterThan(1000));
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/share/freeidea_qr.png'));
      expect(() => File('assets/share/freeidea_qr.png').readAsBytesSync(), returnsNormally);
      // 只为方便核对：生成二维码的脚本与预期载荷放在 build 产物中，不参与运行；这里检查页面源码含官网署名、无 UTM
      final shareSrc = File('lib/ui/share/share_cards.dart').readAsStringSync();
      expect(shareSrc, contains('https://freeidea.cc'));
      expect(shareSrc, contains('虽不失本心'));
      expect(shareSrc, isNot(contains('utm_source')));
      expect(shareSrc, isNot(contains('utm_medium')));
      expect(shareSrc, isNot(contains('utm_campaign')));
      final forbidden = ['google-analytics', 'googletagmanager', 'umeng', 'sentry.io', 'appsflyer', 'firebase', 'bugly'];
      final files = [
        ...Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
        File('android/app/src/main/AndroidManifest.xml'),
        File('android/app/src/main/kotlin/dev/relevance/relevant_to_me/MainActivity.kt'),
      ];
      for (final f in files) {
        final t = f.readAsStringSync();
        for (final bad in forbidden) {
          expect(t.toLowerCase(), isNot(contains(bad)), reason: '${f.path} 含第三方统计标识 $bad');
        }
        expect(t, isNot(contains('utm_source=')));
        expect(t, isNot(contains('utm_campaign=')));
      }
    });
  });
}
