import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/article_html.dart';
import 'package:relevant_to_me/domain/feed_health.dart';
import 'package:relevant_to_me/domain/reader_marks.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/ai_usage_service.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/ai/ai_config_page.dart';
import 'package:relevant_to_me/ui/article/article_detail_page.dart';
import 'package:relevant_to_me/ui/cooldown/cooldown_page.dart';
import 'package:relevant_to_me/ui/data/data_page.dart';
import 'package:relevant_to_me/ui/home/notes_page.dart';
import 'package:relevant_to_me/ui/home/settings_page.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';
import 'package:relevant_to_me/ui/search/search_page.dart';
import 'package:relevant_to_me/ui/subscription/subscription_page.dart';
import 'package:relevant_to_me/ui/widgets/common.dart';

class _FeedFakeAdapter implements HttpClientAdapter {
  final String body;
  _FeedFakeAdapter(this.body);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return ResponseBody.fromString(body, 200, headers: {
      Headers.contentTypeHeader: ['application/rss+xml; charset=utf-8'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<int> seedArticle(AppServices svc, {String? html}) async {
    final db = svc.db;
    final subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
          url: 'https://example.com/feed',
          title: const Value('测试源'),
        ));
    final content = html ??
        '<p>注意力是一种有限的资源。我们在同一时间里只能把意识集中在少数事情上。</p>'
            '<p>深度工作需要长时间不被打断的专注。频繁切换任务会留下注意力残留，让人需要更长时间才能重新进入状态。</p>'
            '<p>因此，给重要的事情留出整块时间，比把它切碎插进空隙里更有效。</p>'
            '<p>算法推荐正在改变我们的注意力分配方式，值得每个人提高警惕。</p>';
    final plain = parseArticleHtml(content).plainText;
    return db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: subId,
          externalId: 'fix-1',
          title: '注意力与深度工作',
          url: 'https://example.com/a',
          contentHtmlCache: Value(content),
          plainTextCache: Value(plain),
          depthTag: const Value('分析解读'),
        ));
  }

  Future<void> pumpDetail(WidgetTester tester, AppServices svc, int id) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [appServicesProvider.overrideWithValue(svc)],
      child: MaterialApp(theme: buildAppTheme(), home: ArticleDetailPage(articleId: id)),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> dragUntil(WidgetTester tester, Finder target, {double dy = -260, int max = 12}) async {
    for (var i = 0; i < max; i++) {
      if (target.evaluate().isNotEmpty) return;
      await tester.drag(find.byType(Scrollable).first, Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  }

  group('F1 收藏入口去重', () {
    testWidgets('详情页仅底部一个收藏入口，收藏 / 取消收藏与「沉淀→收藏」同步', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() {
        db.close();
      });
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final id = await seedArticle(svc);
      await pumpDetail(tester, svc, id);

      // 顶栏旧收藏按钮已删除：无「收藏」tooltip，仅底部工具栏一个「收藏」文案与一个书签图标
      expect(find.byTooltip('收藏'), findsNothing);
      expect(find.text('收藏'), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('收藏'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final a = await (db.select(db.articles)..where((t) => t.id.equals(id))).getSingle();
      expect(a.favoritedAt, isNotNull);
      expect(find.text('已收藏'), findsOneWidget);
      // 清掉收藏提示 SnackBar，避免遮挡底栏点击
      ScaffoldMessenger.of(tester.element(find.text('已收藏'))).clearSnackBars();
      await tester.pumpAndSettle();

      // 切到「沉淀」→ 收藏，能看到同一篇
      await tester.pumpWidget(ProviderScope(
        key: const ValueKey('notes-scope'),
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(key: const ValueKey('notes-app'), theme: buildAppTheme(), home: const NotesPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('收藏 1'), findsOneWidget);
      await tester.tap(find.textContaining('收藏 1'));
      await tester.pumpAndSettle();
      expect(find.text('注意力与深度工作'), findsOneWidget);

      // 再回详情页取消收藏，笔记收藏同步清空
      await tester.pumpWidget(ProviderScope(
        key: const ValueKey('detail2-scope'),
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(key: const ValueKey('detail2-app'), theme: buildAppTheme(), home: ArticleDetailPage(articleId: id)),
      ));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('已收藏'), findsOneWidget);
      await tester.tap(find.text('已收藏'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final b = await (db.select(db.articles)..where((t) => t.id.equals(id))).getSingle();
      expect(b.favoritedAt, isNull);
      expect(find.text('收藏'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('F2 AI 卡片排版统一 smoke', () {
    testWidgets('离线规则卡状态：桥接卡 / 前置概念卡 / 速览按钮渲染无溢出', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() {
        db.close();
      });
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final id = await seedArticle(svc);
      await pumpDetail(tester, svc, id);

      // 未配置 AI：不显示 AI 速览/聊聊，桥接卡 / 概念卡走离线规则卡
      expect(find.text('AI 三句话速览：这篇到底说了啥'), findsNothing);
      await dragUntil(tester, find.text('桥接卡'));
      expect(find.text('桥接卡'), findsOneWidget);
      expect(find.text('离线规则卡'), findsWidgets);
      await dragUntil(tester, find.text('前置概念解释卡'));
      expect(find.text('前置概念解释卡'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('配置 AI 状态：速览 / 聊聊 / 桥接 / 概念四个统一按钮渲染无溢出', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() {
        db.close();
      });
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final id = await seedArticle(svc);
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
      await pumpDetail(tester, svc, id);

      expect(find.text('AI 三句话速览：这篇到底说了啥'), findsOneWidget);
      await dragUntil(tester, find.text('和这篇聊聊'));
      expect(find.text('和这篇聊聊'), findsOneWidget);
      expect(find.text('就这篇提问'), findsOneWidget);
      await dragUntil(tester, find.text('生成桥接卡：这篇挂在你已知的哪个概念上？'));
      expect(find.text('生成桥接卡：这篇挂在你已知的哪个概念上？'), findsOneWidget);
      await dragUntil(tester, find.text('生成前置概念解释卡（最多 3 张）'));
      expect(find.text('生成前置概念解释卡（最多 3 张）'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('AiPanelCard / AiPanelActionButton 窄屏 + 大字号不溢出', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                AiPanelCard(
                  title: '前置概念解释卡（很长很长的标题用来验证单行省略）',
                  icon: Icons.layers_outlined,
                  trailing: const Pill(text: '离线规则卡', fg: AppColors.inkSoft, bg: Color(0xFFE9EEE9), fontSize: 11),
                  child: Text('很长的正文内容，用来验证窄屏和大字号下不会出现横向溢出，文字会自动换行。' * 3),
                ),
                const SizedBox(height: 10),
                AiPanelActionButton(label: '生成前置概念解释卡（最多 3 张，很长很长的按钮文案用来验证省略）', icon: Icons.layers_outlined, onPressed: () {}),
              ],
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(AiPanelCard), findsOneWidget);
      expect(find.byType(AiPanelActionButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('F3 高亮块内定位 + 模糊兜底', () {
    test('精确偏移：返回块号、块内字符比例与绝对区间', () {
      final parsed = parseArticleHtml('<p>第一段内容：注意力是一种有限的资源。</p><p>第二段内容：深度工作需要长时间不被打断的专注。</p>');
      final b0 = parsed.blocks[0];
      final relStart = b0.plainText.indexOf('注意力');
      final quote = '注意力是一种有限的资源';
      final mark = ReaderMark(start: b0.plainStart + relStart, end: b0.plainStart + relStart + quote.length, quote: quote, noteId: 7);
      final loc = locateMarkInBlocks(parsed, mark);
      expect(loc, isNotNull);
      expect(loc!.blockIndex, 0);
      expect(loc.fuzzy, isFalse);
      expect(loc.reason, isEmpty);
      expect(loc.relStart, relStart);
      expect(loc.fraction, closeTo(relStart / b0.plainText.length, 0.001));
    });

    test('偏移失配：按引文模糊匹配到新位置并说明原因（含空白差异）', () {
      final parsed = parseArticleHtml('<p>开头一段无关的话。</p><p>后来正文改成了：深度工作需要  长时间不被打断的专注。</p>');
      // 旧偏移指向第一段且范围对不上
      final mark = ReaderMark(start: 0, end: 4, quote: '深度工作需要长时间不被打断的专注。', noteId: 8);
      final loc = locateMarkInBlocks(parsed, mark);
      expect(loc, isNotNull);
      expect(loc!.blockIndex, 1);
      expect(loc.fuzzy, isTrue);
      expect(loc.reason, contains('偏移'));
      expect(loc.relStart, greaterThan(0));
      expect(loc.fraction, inInclusiveRange(0.0, 1.0));
      final matched = parsed.blocks[1].plainText.substring(loc.relStart, loc.relEnd);
      expect(matched.replaceAll(' ', ''), '深度工作需要长时间不被打断的专注。');
    });

    test('全篇找不到引文时返回 null（UI 会提示原因）', () {
      final parsed = parseArticleHtml('<p>第一段内容：注意力是一种有限的资源。</p>');
      final loc = locateMarkInBlocks(parsed, const ReaderMark(start: 1, end: 5, quote: '完全不存在的一段引文', noteId: 9));
      expect(loc, isNull);
    });

    test('分段器支持闪烁区间标记（1.2 秒闪烁的渲染基础）', () {
      final segs = segmentMarkedText(text: '注意力是一种有限的资源', baseOffset: 0, marks: const [ReaderMark(start: 0, end: 3, quote: '注意力', noteId: 1)], flashStart: 0, flashEnd: 5);
      final flashText = segs.where((s) => s.flash).map((s) => s.text).join();
      expect(flashText, '注意力是一');
      expect(markFlashDuration.inMilliseconds, 1200);
    });
  });

  group('F4 不感兴趣透明度与信源差自动降权', () {
    test('四项冷却时长与后果文案明确，且提示「跳过不会立刻补位」', () {
      expect(SkipReason.cooldownDays(SkipReason.tooHard), 3);
      expect(SkipReason.cooldownDays(SkipReason.irrelevant), 30);
      expect(SkipReason.cooldownDays(SkipReason.duplicate), 14);
      expect(SkipReason.cooldownDays(SkipReason.badSource), 30);
      expect(SkipReason.consequence(SkipReason.tooHard), contains('3 天内不再推这篇'));
      expect(SkipReason.consequence(SkipReason.irrelevant), contains('30 天内不再推这篇'));
      expect(SkipReason.consequence(SkipReason.duplicate), contains('14 天内不再推这篇'));
      expect(SkipReason.consequence(SkipReason.badSource), contains('30 天内不再推该文章，并降低该来源权重'));
      expect(SkipReason.badSourceDownweightThreshold, 2);
      expect(SkipReason.noBackfillHint, contains('跳过不会立刻补位'));
      expect(SkipReason.noBackfillHint, contains('今日 10 条保持不变'));
      expect(SkipReason.noBackfillHint, contains('加载更多'));
    });

    test('信源差计数：第 1 次不降权，连续 2 次自动降权并降低来源权重（30 天冷却）', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://bad.example/feed',
            title: const Value('不靠谱来源'),
          ));
      final a1 = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'bad-1',
            title: '第一篇',
            url: 'https://bad.example/1',
          ));
      final a2 = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'bad-2',
            title: '第二篇',
            url: 'https://bad.example/2',
          ));
      final t0 = DateTime.now();
      await svc.articles.skipArticle(a1, SkipReason.badSource, at: t0);
      expect(await svc.articles.sourceBadCount(subId), 1);
      expect(await svc.articles.isSourceDownweighted(subId), isFalse);
      var h = (await svc.feeds.healthList(now: t0))[subId]!;
      expect(h.weight, 1.0);
      expect(h.needsAttention, isFalse);

      final cd1 = await (db.select(db.cooldownItems)..where((t) => t.articleId.equals(a1))).getSingle();
      expect(cd1.zone, CooldownZone.watch);
      expect(cd1.expireAt.difference(t0).inHours, inInclusiveRange(719, 720), reason: '信源差冷却 30 天');

      await svc.articles.skipArticle(a2, SkipReason.badSource, at: t0);
      expect(await svc.articles.sourceBadCount(subId), 2);
      expect(await svc.articles.isSourceDownweighted(subId), isTrue);
      h = (await svc.feeds.healthList(now: t0))[subId]!;
      expect(h.feedbackDownweighted, isTrue);
      expect(h.weight, 0.5);
      expect(h.needsAttention, isTrue);
      expect(h.boardLabel, '已降权');
      expect(h.userHint, contains('连续 2 次被标记「信源差」'));
      expect(h.userHint, contains('已自动降低该来源权重'));
    });
  });

  group('F5 冷却池原理说明', () {
    testWidgets('顶部白话说明 + 已激活动作下一步说明与实现一致', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://example.com/feed',
            title: const Value('测试源'),
          ));
      final aid = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'cd-1',
            title: '一篇暂时太远的文章',
            url: 'https://example.com/cd-1',
          ));
      final now = DateTime.now();
      await db.into(db.cooldownItems).insert(CooldownItemsCompanion.insert(
            articleId: aid,
            zone: CooldownZone.far,
            expireAt: now.subtract(const Duration(hours: 1)),
            reason: const Value('用户标记：太难'),
            activated: const Value(true),
            activatedAt: Value(now),
          ));
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const CooldownPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('这里放的是被你跳过或暂时太难的文章；到期后会按条件重新进入候选，「太远」区还要等对应领域水位涨上来。'), findsOneWidget);
      expect(find.text('已激活 · 待精选'), findsOneWidget);
      expect(find.textContaining('下一步在下次刷新 / 生成今日流时，按你当前的水位重新参与挑选'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('F6 设置页入口重排', () {
    testWidgets('设置页只保留配置项；沉淀只保留 笔记 / 高亮 / 收藏 三个胶囊（v0.6.1 G2+G4）', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      tester.view.physicalSize = const Size(500, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const SettingsPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('稍后再读'), findsNothing);
      expect(find.text('每周回顾'), findsNothing);
      expect(find.text('冷却池'), findsNothing);
      expect(find.text('本地统计'), findsNothing, reason: 'v0.6.1 G2：设置页不再保留本地统计入口');
      for (final t in ['我的画像', 'AI 配置', '订阅管理', '存文章请点首页右上角', '高级选项', '纯 RSS 模式', '自动更新', '本地语义引擎', '数据管理', '关于「与我有关」']) {
        expect(find.text(t), findsOneWidget, reason: '设置页应保留配置项 $t');
      }
      // v0.6.2 H3：自定义 RSSHub 桥接折叠在「高级选项」里，展开后带醒目副标题
      expect(find.text('自定义订阅桥接（可选）'), findsNothing);
      await tester.tap(find.text('高级选项'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('自定义订阅桥接（可选）'), findsOneWidget);
      expect(find.text('需自建 RSSHub 服务器，普通用户请用首页右上角「存文章」'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(ProviderScope(
        key: const ValueKey('notes-f6'),
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(key: const ValueKey('notes-f6-app'), theme: buildAppTheme(), home: const NotesPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('沉淀'), findsWidgets);
      expect(find.text('我的''沉淀'), findsNothing);
      expect(find.text('稍后再读'), findsNothing);
      expect(find.textContaining('笔记 0'), findsOneWidget);
      expect(find.textContaining('高亮 0'), findsOneWidget);
      expect(find.textContaining('收藏 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('今日流顶栏提供搜索图标与「···」更多菜单（成长回顾 / 冷却池 / 稍后再读 / 刷新）', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      tester.view.physicalSize = const Size(500, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      // 固定 boot 为非运行态，并预先完成迁移/默认源标记，避免测试环境后台抓取把页面停在加载页
      await tester.runAsync(() async {
        await svc.kv.setBool(StateKeys.migrationV4, true);
        await svc.kv.setBool(StateKeys.migrationV52, true);
        await svc.kv.setBool(StateKeys.defaultsSeeded, true);
        await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
        await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
        await svc.kv.setBool(StateKeys.onboardingHomeGuideDone, true);
        await svc.feeds.addSubscription('https://example.com/feed', title: '示例源', fetchNow: false);
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appServicesProvider.overrideWithValue(svc),
          bootProgressProvider.overrideWith((ref) => Stream<BootState>.value(const BootState())),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const TodayPage()),
      ));
      for (var i = 0; i < 30 && find.byKey(const ValueKey('today-agenda-bar')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('today-search')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-more-menu')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-shortcuts')), findsNothing, reason: '四入口不再占据今日流首屏');
      // 展开「···」：四个入口都收在菜单里
      await tester.tap(find.byKey(const ValueKey('today-more-menu')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('成长回顾'), findsOneWidget);
      expect(find.text('冷却池'), findsOneWidget);
      expect(find.text('稍后再读'), findsOneWidget);
      expect(find.text('刷新今日流'), findsOneWidget);
      // 点「成长回顾」进入二级页签：本地统计 + 每周回顾
      await tester.tap(find.text('成长回顾'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('成长回顾'), findsWidgets);
      expect(find.text('本地统计'), findsOneWidget);
      expect(find.text('每周回顾'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('F7 纯跳转摘要源标记', () {
    test('单条识别：只有跳转链接的短提示 → 摘要；有实质文字或没有链接 → 不是', () {
      expect(isJumpOnlySummaryHtml('<p><a href="https://www.infoq.cn/article/x">点击查看原文</a></p>'), isTrue);
      expect(isJumpOnlySummaryHtml('<a href="https://example.com/a">阅读原文</a>'), isTrue);
      expect(isJumpOnlySummaryHtml('<p>这是一段有实质内容的摘要，介绍了大模型推理优化的三个方向，并附上<a href="https://example.com/a">阅读原文</a>链接供参考。</p>'), isFalse);
      expect(isJumpOnlySummaryHtml('<p>点击查看原文</p>'), isFalse);
      expect(isJumpOnlySummaryHtml(''), isFalse);
      expect(isJumpOnlySummaryHtml(null), isFalse);
    });

    test('整源识别：≥60% 条目是纯跳转提示才判为摘要源', () {
      final jump = '<p><a href="https://example.com/x">点击查看原文</a></p>';
      expect(looksLikeSummaryOnlyFeed([jump, jump, jump, jump]), isTrue);
      expect(looksLikeSummaryOnlyFeed([jump, jump, jump, '<p>正常的摘要内容，有足够的信息量来说明文章主题。</p>']), isTrue);
      expect(looksLikeSummaryOnlyFeed([jump, '<p>正常的摘要内容一。</p>', '<p>正常的摘要内容二。</p>', '']), isFalse);
      expect(looksLikeSummaryOnlyFeed(const [null, '']), isFalse);
    });

    test('抓取 InfoQ 样例 feed：成功计数、不报失败、健康看板标记摘要源', () async {
      final rss = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel>
<title>InfoQ 中文</title><link>https://www.infoq.cn/</link><description>示例</description>
<item><title>文章一</title><link>https://www.infoq.cn/a/1</link><description><![CDATA[<p><a href="https://www.infoq.cn/a/1">点击查看原文</a></p>]]></description></item>
<item><title>文章二</title><link>https://www.infoq.cn/a/2</link><description><![CDATA[<p><a href="https://www.infoq.cn/a/2">点击查看原文</a></p>]]></description></item>
<item><title>文章三</title><link>https://www.infoq.cn/a/3</link><description><![CDATA[<p><a href="https://www.infoq.cn/a/3">点击查看原文</a></p>]]></description></item>
</channel></rss>''';
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = _FeedFakeAdapter(rss);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore(), dio: dio);
      final sub = await svc.feeds.addSubscription('https://www.infoq.cn/feed', title: 'InfoQ 中文', fetchNow: false);
      final out = await svc.feeds.refreshOne(sub.id);
      expect(out.hasErrors, isFalse, reason: out.summary);
      final row = await (db.select(db.subscriptions)..where((t) => t.id.equals(sub.id))).getSingle();
      expect(row.errorCount, 0);
      final arts = await db.select(db.articles).get();
      expect(arts.length, 3);
      final h = (await svc.feeds.healthList())[sub.id]!;
      expect(h.summaryOnly, isTrue);
      expect(h.state, FeedHealthState.normal);
      expect(h.needsAttention, isFalse);
      expect(h.boardLabel, '摘要源');
      expect(h.summaryHint, contains('该源只提供摘要'));
      expect(h.summaryHint, contains('不是抓取失败'));
    });

    testWidgets('订阅页健康看板显示「已降权」与「摘要源」，摘要源不误报失败', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final downId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://down.example/feed',
            title: const Value('被降权源'),
            lastFetchAt: Value(DateTime.now()),
          ));
      final sumId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://www.infoq.cn/feed',
            title: const Value('InfoQ 中文'),
            lastFetchAt: Value(DateTime.now()),
          ));
      await svc.kv.set(StateKeys.sourceBadCount(downId), '2');
      await svc.kv.setBool(StateKeys.sourceDownweighted(downId), true);
      await svc.kv.set(StateKeys.feedLastSuccess(downId), DateTime.now().toIso8601String());
      await svc.kv.set(StateKeys.feedSummaryOnly(sumId), '1');
      await svc.kv.set(StateKeys.feedLastSuccess(sumId), DateTime.now().toIso8601String());
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const SubscriptionPage()),
      ));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('已降权'), findsOneWidget);
      expect(find.text('摘要源'), findsOneWidget);
      expect(find.textContaining('连续 2 次被标记「信源差」'), findsOneWidget);
      expect(find.textContaining('不是抓取失败'), findsOneWidget);
      expect(find.text('降级'), findsNothing);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('摘要源文章详情页给出「该源只提供摘要，点此存一篇好文章」引导', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://www.infoq.cn/feed',
            title: const Value('InfoQ 中文'),
          ));
      await svc.kv.set(StateKeys.feedSummaryOnly(subId), '1');
      final id = await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'infoq-1',
            title: 'InfoQ 文章',
            url: 'https://www.infoq.cn/a/1',
            contentHtmlCache: const Value('<p><a href="https://www.infoq.cn/a/1">点击查看原文</a></p>'),
            plainTextCache: const Value('点击查看原文'),
          ));
      await pumpDetail(tester, svc, id);
      expect(find.text('该源只提供摘要，点此存一篇好文章'), findsOneWidget);
      await tester.tap(find.text('该源只提供摘要，点此存一篇好文章'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      // 弹层打开且预填了原文链接
      expect(find.text('存一篇好文章'), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.controller?.text, 'https://www.infoq.cn/a/1');
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('F8 搜索范围说明与截断', () {
    test('范围说明与截断文案（纯函数）', () {
      expect(searchScopeHint, contains('搜索范围为全部已抓取文章'));
      expect(searchScopeHint, contains('不受今日流筛选与水位限制'));
      final trunc = searchResultLabel(total: 150, shown: 100, hasFilter: true, maxResults: 100);
      expect(trunc, contains('找到 150 篇'));
      expect(trunc, contains('仅显示前 100 条'));
      expect(searchResultLabel(total: 50, shown: 50, hasFilter: true), '找到 50 篇');
      final recent = searchResultLabel(total: 35, shown: 20, hasFilter: false);
      expect(recent, contains('共 35 篇'));
      expect(recent, contains('显示最近收录的 20 篇'));
      expect(searchResultLabel(total: 8, shown: 8, hasFilter: false), contains('最近收录的 8 篇'));
    });

    test('搜索高亮不回归', () {
      final spans = highlightSpans('Flutter 和 flutter 都可以', 'flutter');
      expect(spans.where((s) => s.style?.backgroundColor != null).length, 2);
    });
  });

  group('F9 数据管理说明与按钮层级', () {
    testWidgets('文章数说明、三操作按钮层级与清空红色警示', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://example.com/feed',
            title: const Value('测试源'),
          ));
      for (var i = 0; i < 3; i++) {
        await db.into(db.articles).insert(ArticlesCompanion.insert(
              subscriptionId: subId,
              externalId: 'd-$i',
              title: '文章 $i',
              url: 'https://example.com/d-$i',
            ));
      }
      tester.view.physicalSize = const Size(500, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const DataPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('文章是本机抓取的内容池，每日精选从中按水位挑选 10 条。'), findsOneWidget);
      expect(find.textContaining('按钮样式统一为描边按钮'), findsOneWidget, reason: 'v0.6.1 G3：三个操作统一为描边按钮');
      expect(find.text('导出并分享备份文件'), findsOneWidget);
      expect(find.text('选择备份文件并预览'), findsOneWidget);
      expect(find.text('清空全部数据…'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is FilledButton), findsNothing);
      expect(find.byWidgetPredicate((w) => w is OutlinedButton), findsNWidgets(3));
      OutlinedButton btnOf(String label) => tester.widget<OutlinedButton>(find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is OutlinedButton),
          ));
      expect(btnOf('导出并分享备份文件').style?.foregroundColor?.resolve({}), AppColors.brand);
      expect(btnOf('选择备份文件并预览').style?.foregroundColor?.resolve({}), AppColors.inkSoft);
      expect(btnOf('清空全部数据…').style?.foregroundColor?.resolve({}), AppColors.danger);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('F10 AI 用量与费用估算', () {
    test('用量汇总：总次数、按 type 分组、tokens 合计、近 7 天趋势', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      final now = DateTime(2026, 12, 29, 12);
      Future<void> addTask(String type, int tin, int tout, String state, DateTime at) async {
        await db.into(db.aiTasks).insert(AiTasksCompanion.insert(
              type: type,
              payloadRef: 'ref',
              tokensIn: Value(tin),
              tokensOut: Value(tout),
              state: Value(state),
              createdAt: Value(at),
            ));
      }

      await addTask('领域标注', 1000, 200, 'succeeded', now.subtract(const Duration(hours: 1)));
      await addTask('领域标注', 500, 100, 'failed', now.subtract(const Duration(days: 2)));
      await addTask('桥接卡', 2000, 400, 'succeeded', now.subtract(const Duration(days: 6)));
      await addTask('回顾', 300, 50, 'succeeded', now.subtract(const Duration(days: 10)));

      final u = summarizeAiUsage(await db.select(db.aiTasks).get(), now: now);
      expect(u.totalCalls, 4);
      expect(u.succeededCalls, 3);
      expect(u.failedCalls, 1);
      expect(u.byType['领域标注'], 2);
      expect(u.byType['桥接卡'], 1);
      expect(u.byType['回顾'], 1);
      expect(u.tokensIn, 3800);
      expect(u.tokensOut, 750);
      expect(u.totalTokens, 4550);
      expect(u.dailyCalls.length, 7);
      expect(u.dailyCalls.last, 1); // 今天
      expect(u.dailyCalls[4], 1); // 2 天前
      expect(u.dailyCalls[0], 1); // 6 天前
      expect(u.dailyCalls[1], 0); // 10 天前不计入近 7 天
      expect(u.days.last, DateTime(2026, 12, 29));

      final svcSummary = await svc.aiUsage.summary(now: now);
      expect(svcSummary.totalCalls, 4);
    });

    test('费用估算：单价为空不估算；按每百万 token 单价计算并持久化', () async {
      expect(estimateAiCost(tokensIn: 1000000, tokensOut: 500000), isNull);
      expect(estimateAiCost(tokensIn: 1000000, tokensOut: 500000, priceInPerMillion: null, priceOutPerMillion: null), isNull);
      expect(estimateAiCost(tokensIn: 1000000, tokensOut: 500000, priceInPerMillion: 2, priceOutPerMillion: 8), 6.0);
      // 只填输入单价：只按输入 token 估
      expect(estimateAiCost(tokensIn: 1000000, tokensOut: 500000, priceInPerMillion: 2), 2.0);
      expect(parsePricePerMillion(''), isNull);
      expect(parsePricePerMillion('abc'), isNull);
      expect(parsePricePerMillion('-1'), isNull);
      expect(parsePricePerMillion('2.5'), 2.5);

      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      expect(await svc.aiUsage.priceIn(), isNull);
      await svc.aiUsage.setPriceIn('2.5');
      await svc.aiUsage.setPriceOut('8');
      expect(await svc.aiUsage.priceIn(), 2.5);
      expect(await svc.aiUsage.priceOut(), 8);
      await svc.aiUsage.setPriceIn('');
      expect(await svc.aiUsage.priceIn(), isNull);
    });

    testWidgets('AI 配置页「AI 用量」区块 smoke：统计展示、单价为空不显示金额、填写后出现估算标注', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      await db.into(db.aiTasks).insert(AiTasksCompanion.insert(
            type: '领域标注',
            payloadRef: 'article:1',
            state: const Value('succeeded'),
            tokensIn: const Value(1000000),
            tokensOut: const Value(500000),
          ));
      tester.view.physicalSize = const Size(500, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const AiConfigPage()),
      ));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 12 && find.text('AI 用量').evaluate().isEmpty; i++) {
        await tester.drag(scrollable, const Offset(0, -260));
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.text('AI 用量'), findsOneWidget);
      expect(find.text('总调用 1 次（成功 1 · 失败 0）'), findsOneWidget);
      expect(find.text('累计输入 1,000,000 tokens · 输出 500,000 tokens'), findsOneWidget);
      expect(find.text('领域标注 ×1'), findsOneWidget);
      expect(find.text('近 7 天调用趋势'), findsOneWidget);
      expect(find.text('每百万 token 单价（输入）'), findsOneWidget);
      expect(find.text('每百万 token 单价（输出）'), findsOneWidget);
      // 单价为空：不显示估算金额
      expect(find.textContaining('估算花费约'), findsNothing);
      expect(find.textContaining('¥'), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, '每百万 token 单价（输入）'), '2');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.widgetWithText(TextField, '每百万 token 单价（输出）'), '8');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('估算花费约 ¥6.0000（估算，以服务商账单为准）'), findsOneWidget);
      expect(find.textContaining('本月估算花费约 ¥6.0000'), findsOneWidget);
      expect(find.textContaining('估算，以服务商账单为准'), findsWidgets);
      expect(await svc.aiUsage.priceIn(), 2);
      expect(await svc.aiUsage.priceOut(), 8);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });
}