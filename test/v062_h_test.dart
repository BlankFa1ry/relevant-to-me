import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/ai_usage_service.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/ai/ai_config_page.dart';
import 'package:relevant_to_me/ui/article/article_detail_page.dart';
import 'package:relevant_to_me/ui/home/notes_page.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> settle(WidgetTester tester, {int times = 10, int ms = 100}) async {
    for (var i = 0; i < times; i++) {
      await tester.pump(Duration(milliseconds: ms));
    }
  }

  Future<void> prepareToday(AppServices svc) async {
    await svc.kv.setBool(StateKeys.migrationV4, true);
    await svc.kv.setBool(StateKeys.migrationV52, true);
    await svc.kv.setBool(StateKeys.defaultsSeeded, true);
    await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
    await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
    await svc.feeds.addSubscription('https://example.com/feed', title: '示例源', fetchNow: false);
  }

  group('H1 笔记页滑动动效与单状态源', () {
    testWidgets('点击 / 左右滑动 / 快速连点，选中态一致且不回跳', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const NotesPage()),
      ));
      for (var i = 0; i < 30 && find.byType(PageView).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(PageView), findsOneWidget);
      expect(find.byKey(const ValueKey('notes-seg-selected-0')), findsOneWidget);

      // 点击：走 animateToPage，最终由 onPageChanged 写选中态
      await tester.tap(find.textContaining('高亮 0'));
      await settle(tester, times: 6, ms: 80);
      expect(find.byKey(const ValueKey('notes-seg-selected-1')), findsOneWidget);

      // 手指左滑：从高亮滑到收藏
      await tester.drag(find.byType(PageView), const Offset(-360, 0));
      await settle(tester, times: 6, ms: 80);
      expect(find.byKey(const ValueKey('notes-seg-selected-2')), findsOneWidget);

      // 快速连点：动画期间第二次点击被防抖忽略
      await tester.tap(find.textContaining('笔记 0'));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.tap(find.textContaining('收藏 0'));
      await tester.pump(const Duration(milliseconds: 16));
      await settle(tester, times: 6, ms: 80);
      expect(find.byKey(const ValueKey('notes-seg-selected-0')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('H3 首次 3 步上手引导与入口文字化', () {
    testWidgets('首次显示卡片、关闭后持久化不再出现；首页右上角为「存文章」文字按钮', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      await tester.runAsync(() => prepareToday(svc));
      tester.view.physicalSize = const Size(500, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      Widget app(Key key) => ProviderScope(
            key: key,
            overrides: [
              appServicesProvider.overrideWithValue(svc),
              bootProgressProvider.overrideWith((ref) => Stream<BootState>.value(const BootState())),
            ],
            child: MaterialApp(theme: buildAppTheme(), home: const TodayPage()),
          );
      await tester.pumpWidget(app(const ValueKey('today-1')));
      for (var i = 0; i < 40 && find.text('3 步上手').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('3 步上手'), findsOneWidget,
          reason: '当前页面文本: ${tester.widgetList<Text>(find.byType(Text)).map((e) => e.data).toList()}');
      expect(find.text('① 存一篇你最近读到的好文章（留住它，不用重读）'), findsOneWidget);
      expect(find.text('② 今天先读这 3 条'), findsOneWidget);
      expect(find.text('③ 建一条 7 天路线'), findsOneWidget);
      expect(find.text('存文章'), findsOneWidget, reason: '首页右上角必须是图标+文字，不再是光秃秃链接图标');
      expect(find.text('去建路线'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home-guide-close')));
      await settle(tester, times: 6, ms: 100);
      expect(find.text('3 步上手'), findsNothing);
      expect(await tester.runAsync(() => svc.kv.get(StateKeys.onboardingHomeGuideDone)), '1');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(app(const ValueKey('today-2')));
      await settle(tester, times: 12, ms: 100);
      expect(find.text('3 步上手'), findsNothing, reason: '关闭后重开不再出现');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('H5 导出瘦身与恢复演练', () {
    test('1000+ 篇样例：剥离 content_html_cache 后体积明显下降；清空导入后数据全部还原且不含 API Key', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      await svc.keyStore.write('ai.api_key', 'sk-H5_SECRET_KEY_DO_NOT_EXPORT');
      final domainId = await db.into(db.domains).insert(DomainsCompanion.insert(name: '人工智能', source: const Value('测试'), waterLevel: const Value(2)));
      final html = '<div class="article"><p>${'冗余 HTML 标签与样式内容 ' * 150}</p></div>';
      final plain = '纯文本正文 ${'可读内容 ' * 120}';
      const total = 1000;
      final htmlById = <int, String>{};
      await db.batch((b) {
        for (var i = 0; i < total; i++) {
          b.insert(db.articles, ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'bulk-$i',
            title: '批量文章 $i',
            url: 'https://example.com/bulk/$i',
            contentHtmlCache: Value(html),
            plainTextCache: Value(plain),
            summary: const Value('摘要内容'),
            topics: Value(encodeTopics({domainId: 0.9})),
            status: const Value(ArticleStatus.scored),
          ));
        }
      });
      final rows = await db.select(db.articles).get();
      for (final r in rows) {
        htmlById[r.id] = r.contentHtmlCache!;
      }
      final aid = rows.first.id;
      await db.into(db.userNotes).insert(UserNotesCompanion.insert(articleId: aid, noteText: const Value('一条笔记'), quoteText: const Value('纯文本正文')));
      await db.into(db.waterLevelLogs).insert(WaterLevelLogsCompanion.insert(
            domainId: domainId,
            oldLevel: 1,
            newLevel: 2,
            triggerType: TriggerType.readSuccess,
            evidenceRefs: Value('["article:$aid"]'),
          ));
      final vecBytes = Float32List.fromList([1, 2, 3, 4]).buffer.asUint8List();
      await db.into(db.articleEmbeddings).insert(ArticleEmbeddingsCompanion.insert(
            articleId: Value(aid),
            model: const Value('test-embed'),
            dim: const Value(4),
            vector: vecBytes,
          ));
      final pathId = await db.into(db.learningPaths).insert(LearningPathsCompanion.insert(goal: const Value('测试路线')));
      final stepId = await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
            pathId: pathId,
            dayIndex: 1,
            position: 1,
            kind: 'article',
            articleId: Value(aid),
            title: '批量文章 0',
            domain: const Value('人工智能'),
          ));
      await db.into(db.pathProgress).insert(PathProgressCompanion.insert(pathId: pathId, stepId: stepId, dayIndex: 1, kind: 'article'));
      await svc.kv.set('backup.demo.setting', 'keep-me');

      final exp = await svc.export.buildExport(now: DateTime(2026, 12, 29, 10));
      expect(exp['exportFormatVersion'], 2);
      expect(exp['contentHtmlStripped'], true);
      final newText = jsonEncode(exp);
      // 模拟旧口径（把 content_html_cache 加回去）算导出前体积
      final legacy = jsonDecode(newText) as Map<String, dynamic>;
      final legacyTables = legacy['tables'] as Map<String, dynamic>;
      final legacyArts = legacyTables['articles'] as List;
      for (final r in legacyArts) {
        final m = r as Map<String, dynamic>;
        m['content_html_cache'] = htmlById[m['id'] as int];
      }
      legacy['exportFormatVersion'] = 1;
      legacy.remove('contentHtmlStripped');
      final legacyText = jsonEncode(legacy);
      final oldBytes = utf8.encode(legacyText).length;
      final newBytes = utf8.encode(newText).length;
      // ignore: avoid_print
      print('H5_EXPORT_SIZE 1000篇: 旧=$oldBytes 字节 新=$newBytes 字节 下降=${oldBytes - newBytes} 字节 (${((oldBytes - newBytes) * 100 / oldBytes).toStringAsFixed(1)}%)');
      expect(newBytes, lessThan(oldBytes * 0.75));
      expect(newBytes, lessThan(64 * 1024 * 1024));
      expect(newText, isNot(contains('sk-H5_SECRET_KEY_DO_NOT_EXPORT')));
      expect(newText, isNot(contains('<div class="article">')));

      // 清空 → 导入，校验文章 / 笔记 / 水位 / 向量 / 路线 / 设置全部还原
      await svc.export.clearAll();
      expect(await db.select(db.articles).get(), isEmpty);
      await svc.export.importJson(newText);
      final restored = await db.select(db.articles).get();
      expect(restored.length, total);
      expect(restored.first.plainTextCache, plain);
      expect(restored.first.contentHtmlCache, isNull, reason: 'v2 备份导入后 HTML 缓存为空，纯文本可用');
      expect(await db.select(db.userNotes).get(), hasLength(1));
      expect(await db.select(db.waterLevelLogs).get(), hasLength(1));
      final embs = await db.select(db.articleEmbeddings).get();
      expect(embs, hasLength(1));
      expect(embs.first.vector, vecBytes);
      expect(await db.select(db.learningPaths).get(), hasLength(1));
      expect(await db.select(db.pathSteps).get(), hasLength(1));
      expect(await db.select(db.pathProgress).get(), hasLength(1));
      expect(await svc.kv.get('backup.demo.setting'), 'keep-me');
      expect(newText, isNot(contains('sk-H5_SECRET_KEY_DO_NOT_EXPORT')));
    });
  });

  group('H6 读完三选与 AI 用量可读性', () {
    test('三选反馈写入 v0.5.2 双向校准水位证据，且不写 readDone / 不替代读完判定', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final domId = await db.into(db.domains).insert(DomainsCompanion.insert(name: '人工智能', source: const Value('测试'), waterLevel: const Value(2)));
      final aid = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'fb-1',
            title: '反馈测试文章',
            url: 'https://example.com/fb/1',
            plainTextCache: const Value('正文'),
            topics: Value(encodeTopics({domId: 1.0})),
          ));
      final a = await svc.articles.recordReadFeedback(aid, ReadFeedback.understood);
      expect(a, isNotNull);
      var logs = await db.select(db.waterLevelLogs).get();
      expect(logs.last.triggerType, TriggerType.highlightUnderstood);
      expect(await svc.kv.get(StateKeys.readFeedback(aid)), ReadFeedback.understood);
      expect(await svc.articles.hasFinishedReading(aid), isFalse, reason: '三选反馈不替代滚到底/停留 45 秒的真实读完判定');

      await svc.articles.recordReadFeedback(aid, ReadFeedback.half);
      logs = await db.select(db.waterLevelLogs).get();
      expect(logs.last.triggerType, TriggerType.highlightBlurry);
      await svc.articles.recordReadFeedback(aid, ReadFeedback.confused);
      logs = await db.select(db.waterLevelLogs).get();
      expect(logs.last.triggerType, TriggerType.highlightNotRead);
      expect(logs.every((l) => l.domainId == domId), isTrue);
      expect(await svc.articles.recordReadFeedback(aid, '乱写'), isNull);
    });

    test('本月汇总排除上月；缓存节省金额按输入单价折算，未填单价返回 null', () async {
      final now = DateTime(2026, 12, 29, 10);
      AiTask task(int id, DateTime at, int tin, int tout) => AiTask(
            id: id,
            type: 'tag',
            payloadRef: 'p$id',
            state: 'succeeded',
            retries: 0,
            tokensIn: tin,
            tokensOut: tout,
            createdAt: at,
          );
      final tasks = [
        task(1, DateTime(2026, 12, 2), 100000, 20000),
        task(2, DateTime(2026, 12, 29), 50000, 10000),
        task(3, DateTime(2026, 11, 30), 999999, 999999),
      ];
      final u = summarizeAiUsage(tasks, now: now);
      expect(u.monthCalls, 2);
      expect(u.monthTokensIn, 150000);
      expect(u.monthTokensOut, 30000);
      expect(u.totalCalls, 3);
      // 输入 ¥2/百万，输出 ¥8/百万：本月 = 0.15*2 + 0.03*8 = 0.54
      final monthCost = estimateAiCost(tokensIn: u.monthTokensIn, tokensOut: u.monthTokensOut, priceInPerMillion: 2, priceOutPerMillion: 8);
      expect(monthCost, closeTo(0.54, 1e-9));
      // 缓存省下 500000 tokens 按输入单价 2 折算 = ¥1.0；未填单价为 null
      expect(estimateAiCacheSavings(cacheSavedTokens: 500000, priceInPerMillion: 2), closeTo(1.0, 1e-9));
      expect(estimateAiCacheSavings(cacheSavedTokens: 500000, priceInPerMillion: null), isNull);
    });

    testWidgets('AI 用量卡片显示本月估算花费与缓存省下调用/估算金额；单价为空不显示金额', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final now = DateTime.now();
      await db.into(db.aiTasks).insert(AiTasksCompanion.insert(
            type: 'reason_batch',
            payloadRef: 'ui-test',
            state: const Value('succeeded'),
            tokensIn: const Value(100000),
            tokensOut: const Value(20000),
            createdAt: Value(now),
          ));
      await svc.kv.set(StateKeys.aiCacheHits, '3');
      await svc.kv.set(StateKeys.aiCacheSavedTokens, '500000');
      await svc.aiUsage.setPriceIn('2');
      await svc.aiUsage.setPriceOut('8');
      tester.view.physicalSize = const Size(500, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const AiConfigPage()),
      ));
      await settle(tester, times: 10, ms: 100);
      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 20 && find.textContaining('本月估算花费约').evaluate().isEmpty; i++) {
        await tester.drag(scrollable, const Offset(0, -280));
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(find.textContaining('本月估算花费约 ¥'), findsOneWidget);
      expect(find.textContaining('估算，以服务商账单为准'), findsWidgets);
      for (var i = 0; i < 8 && find.textContaining('缓存命中累计省下约 3 次调用').evaluate().isEmpty; i++) {
        await tester.drag(scrollable, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(find.textContaining('缓存命中累计省下约 3 次调用 / 估算金额 ¥1.0000'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('文章详情页在读完判定后显示 懂了 / 半懂 / 没懂 三选反馈', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final domId = await db.into(db.domains).insert(DomainsCompanion.insert(name: '人工智能', source: const Value('测试'), waterLevel: const Value(2)));
      final aid = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'ui-fb-1',
            title: '详情反馈测试文章',
            url: 'https://example.com/feedback/1',
            plainTextCache: const Value('这是一段足够长的正文内容，用来测试读完后的三选反馈卡片是否出现。'),
            topics: Value(encodeTopics({domId: 1.0})),
          ));
      await svc.kv.set(StateKeys.readDone(aid), DateTime.now().toIso8601String());
      tester.view.physicalSize = const Size(500, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: ArticleDetailPage(articleId: aid)),
      ));
      await settle(tester, times: 10, ms: 100);
      expect(find.text('读完这一篇，你现在的感觉是？'), findsOneWidget);
      expect(find.text('懂了'), findsOneWidget);
      expect(find.text('半懂'), findsOneWidget);
      expect(find.text('没懂'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });
  });
}