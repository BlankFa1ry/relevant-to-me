import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/feed_health.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/subscription/subscription_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('S2 源健康度纯函数', () {
    final now = DateTime(2026, 12, 27, 12);
    test('正常：成功抓取且在 30 天内有文章，权重 1.0', () {
      final h = computeFeedHealth(
        subscriptionId: 1,
        lastFetchAt: now.subtract(const Duration(hours: 1)),
        lastSuccessAt: now.subtract(const Duration(hours: 1)),
        errorCount: 0,
        articles30d: 12,
        now: now,
      );
      expect(h.state, FeedHealthState.normal);
      expect(h.label, '正常');
      expect(h.weight, 1.0);
      expect(h.needsAttention, isFalse);
      expect(h.userHint, isEmpty);
    });

    test('连续失败 1 次即降级，权重 0.5，失败次数累计', () {
      final h = computeFeedHealth(
        subscriptionId: 2,
        lastFetchAt: now.subtract(const Duration(minutes: 5)),
        lastSuccessAt: now.subtract(const Duration(hours: 3)),
        errorCount: 2,
        articles30d: 3,
        lastError: '连接超时',
        now: now,
      );
      expect(h.state, FeedHealthState.degraded);
      expect(h.label, '降级');
      expect(h.weight, 0.5);
      expect(h.weight, lessThan(1.0));
      expect(h.consecutiveFailures, 2);
      expect(h.userHint, contains('连续失败 2 次'));
      expect(h.userHint, contains('连接超时'));
    });

    test('长期无更新：超过 14 天没有成功抓取，权重 0.25', () {
      final h = computeFeedHealth(
        subscriptionId: 3,
        lastFetchAt: now.subtract(const Duration(days: 20)),
        lastSuccessAt: now.subtract(const Duration(days: 20)),
        errorCount: 0,
        articles30d: 0,
        now: now,
      );
      expect(h.state, FeedHealthState.stale);
      expect(h.label, '长期无更新');
      expect(h.weight, 0.25);
      expect(h.weight, lessThan(0.5));
      expect(h.userHint, contains('该源可能已停更'));
    });

    test('长期无更新优先于降级', () {
      final h = computeFeedHealth(
        subscriptionId: 4,
        lastFetchAt: now.subtract(const Duration(days: 20)),
        lastSuccessAt: now.subtract(const Duration(days: 20)),
        errorCount: 5,
        articles30d: 0,
        now: now,
      );
      expect(h.state, FeedHealthState.stale);
    });
  });

  group('S2 源健康看板集成 + 订阅页 smoke', () {
    late AppDatabase db;
    late AppServices svc;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore());
    });

    tearDown(() async {
      // 页面流订阅仍在时强等 close 会挂住测试收尾（同 app_flow_test 的做法）
      db.close();
    });

    test('FeedService.healthList 读取最近成功时间、连续失败与近 30 天文章数', () async {
      final now = DateTime.now();
      final id = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://ok.example/feed',
            title: const Value('正常源'),
          ));
      final badId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://bad.example/feed',
            title: const Value('降级源'),
            errorCount: const Value(2),
            lastError: const Value('连接超时'),
          ));
      await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: id,
            externalId: 'a1',
            title: '新文章',
            url: 'https://ok.example/1',
            fetchedAt: Value(now.subtract(const Duration(days: 2))),
          ));
      await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: id,
            externalId: 'a2',
            title: '旧文章',
            url: 'https://ok.example/2',
            fetchedAt: Value(now.subtract(const Duration(days: 40))),
          ));
      await db.into(db.appStates).insertOnConflictUpdate(AppStatesCompanion.insert(
            key: StateKeys.feedLastSuccess(id),
            value: now.subtract(const Duration(hours: 2)).toIso8601String(),
          ));
      final map = await svc.feeds.healthList(now: now);
      expect(map[id]!.state, FeedHealthState.normal);
      expect(map[id]!.articles30d, 1);
      expect(map[id]!.lastSuccessAt, isNotNull);
      expect(map[badId]!.state, FeedHealthState.degraded);
      expect(map[badId]!.consecutiveFailures, 2);
    });

    testWidgets('订阅页 smoke：展示三态徽标、断流提示与一键替换 / 关闭入口', (tester) async {
      final now = DateTime.now();
      final badId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://bad.example/feed',
            title: const Value('降级源'),
            errorCount: const Value(2),
            lastError: const Value('连接超时'),
          ));
      final staleId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://stale.example/feed',
            title: const Value('停更源'),
            lastFetchAt: Value(now.subtract(const Duration(days: 30))),
          ));
      await db.into(db.appStates).insertOnConflictUpdate(AppStatesCompanion.insert(
            key: StateKeys.feedLastSuccess(staleId),
            value: now.subtract(const Duration(days: 30)).toIso8601String(),
          ));
      expect(badId, greaterThan(0));

      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const SubscriptionPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('降级'), findsOneWidget);
      expect(find.text('长期无更新'), findsOneWidget);
      expect(find.textContaining('连续失败 2 次'), findsOneWidget);
      expect(find.textContaining('该源可能已停更'), findsOneWidget);
      expect(find.text('一键替换'), findsNWidgets(2));
      expect(find.text('关闭该源'), findsNWidgets(2));
      expect(find.textContaining('近30天'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  });
}