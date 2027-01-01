import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/home/map_page.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';
import 'package:relevant_to_me/ui/route/review_page.dart';
import 'package:relevant_to_me/ui/widgets/delight.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late String rawPack;
  setUpAll(() {
    rawPack = File('assets/offline_pack/pack.json').readAsStringSync();
  });

  Future<AppServices> makeSvc(AppDatabase db) async {
    final svc = AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: rawPack);
    await svc.kv.setBool(StateKeys.migrationV4, true);
    await svc.kv.setBool(StateKeys.migrationV52, true);
    await svc.kv.setBool(StateKeys.defaultsSeeded, true);
    await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
    await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
    await svc.kv.setBool(StateKeys.booksImportHintSeen, true);
    return svc;
  }

  test('每日阅读签：同一天稳定，换一签会拿到不同签语', () {
    final a = dailyOracleFor(DateTime(2027, 1, 1));
    final b = dailyOracleFor(DateTime(2027, 1, 1));
    expect(a.seal, b.seal);
    expect(a.line, b.line);
    final next = dailyOracleFor(DateTime(2027, 1, 1), shift: 1);
    expect(next.seal != a.seal || next.line != a.line, isTrue);
    expect(kDailyOracles.length, greaterThanOrEqualTo(10));
  });

  test('路线幂等回执：步骤已完成时 completionOfStep 返回完成回执，pathViewById 可读 completed 路线', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    final pid = await db.into(db.learningPaths).insert(LearningPathsCompanion.insert(goal: const Value('通关测试'), status: const Value('completed')));
    final sid = await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
          pathId: pid,
          dayIndex: 7,
          position: 1,
          kind: 'concept',
          title: '最后一张概念卡',
          done: const Value(true),
        ));
    await db.into(db.pathProgress).insert(PathProgressCompanion.insert(pathId: pid, stepId: sid, dayIndex: 7, kind: 'concept'));
    expect(await svc.paths.isStepDone(sid), isTrue);
    final comp = await svc.paths.completionOfStep(sid);
    expect(comp, isNotNull);
    expect(comp!.step.id, sid);
    expect(comp.progress.stepId, sid);
    final view = await svc.paths.pathViewById(pid);
    expect(view, isNotNull);
    expect(view!.completed, isTrue);
    expect(view.steps.single.title, '最后一张概念卡');
  });

  test('删除订阅会清掉未完成的路线文章步骤，不留死步骤', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    final aid = await db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: 1,
          externalId: 'del-sub-art',
          title: '待删订阅文章',
          url: 'https://example.com/del',
        ));
    final pid = await db.into(db.learningPaths).insert(LearningPathsCompanion.insert(goal: const Value('删订阅测试')));
    final undone = await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
          pathId: pid,
          dayIndex: 1,
          position: 1,
          kind: 'article',
          articleId: Value(aid),
          title: '待删订阅文章',
        ));
    final done = await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
          pathId: pid,
          dayIndex: 1,
          position: 2,
          kind: 'article',
          articleId: Value(aid),
          title: '已读历史步骤',
          done: const Value(true),
        ));
    await svc.feeds.hardDeleteSubscription(1);
    final left = await db.select(db.pathSteps).get();
    expect(left.any((s) => s.id == undone), isFalse);
    expect(left.any((s) => s.id == done), isTrue);
    expect(await db.select(db.articles).get(), isEmpty);
  });

  testWidgets('今日阅读签卡片可渲染、可换一签', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: DailyOracleCard(date: null))),
    ));
    expect(find.byKey(const ValueKey('daily-oracle-card')), findsOneWidget);
    final before = dailyOracleFor(DateTime.now());
    expect(find.text(before.line), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('daily-oracle-shuffle')));
    await tester.pumpAndSettle();
    final after = dailyOracleFor(DateTime.now(), shift: 1);
    expect(find.text(after.line), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('今日流：有首读 Hero、每日签与紧凑工具入口', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    await tester.runAsync(() async {
      await svc.offlinePack.ensureSeeded(now: DateTime.now());
      await svc.kv.setBool(StateKeys.onboardingHomeGuideDone, true);
    });
    tester.view.physicalSize = const Size(500, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appServicesProvider.overrideWithValue(svc),
        bootProgressProvider.overrideWith((ref) => Stream<BootState>.value(const BootState())),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: const TodayPage()),
    ));
    try {
      for (var i = 0; i < 60 && find.byKey(const ValueKey('today-hero-pick')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byKey(const ValueKey('daily-oracle-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-hero-pick')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-agenda-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-agenda-toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-shortcuts')), findsNothing, reason: '工具入口已收进右上角「···」菜单');
      expect(find.byKey(const ValueKey('today-search')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-more-menu')), findsOneWidget);
      expect(find.text('今日首读'), findsOneWidget);
      // v0.8.1：默认收起——路线/复习/简报/上手卡不占首屏，点开才展开
      expect(find.byKey(const ValueKey('today-path-entry')), findsOneWidget, reason: '无路线时常驻入口仍在那一行里');
      expect(find.byKey(const ValueKey('today-path-entry-detail')), findsNothing);
      expect(find.byKey(const ValueKey('today-review-entry-detail')), findsNothing);
      expect(find.text('今日安排'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('today-agenda-toggle')));
      for (var i = 0; i < 20 && find.byKey(const ValueKey('today-path-entry-detail')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('today-path-entry-detail')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-review-entry-detail')), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    }
  });

  testWidgets('知识地图：水位地形图按等级展示领域', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    await tester.runAsync(() async {
      await db.into(db.domains).insert(DomainsCompanion.insert(
            name: '人工智能',
            source: const Value('测试'),
            waterLevel: const Value(2),
            createdAt: Value(DateTime(2026, 10, 1)),
            levelUpdatedAt: Value(DateTime(2026, 10, 1)),
          ));
      await db.into(db.domains).insert(DomainsCompanion.insert(
            name: '写作',
            source: const Value('测试'),
            waterLevel: const Value(4),
            createdAt: Value(DateTime(2026, 10, 1)),
            levelUpdatedAt: Value(DateTime(2026, 10, 1)),
          ));
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [appServicesProvider.overrideWithValue(svc)],
      child: MaterialApp(theme: buildAppTheme(), home: const MapPage()),
    ));
    try {
      for (var i = 0; i < 40 && find.byKey(const ValueKey('water-terrace-card')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byKey(const ValueKey('water-terrace-card')), findsOneWidget);
      expect(find.text('水位地形图'), findsOneWidget);
      expect(find.textContaining('人工智能'), findsWidgets);
      expect(find.textContaining('写作'), findsWidgets);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    }
  });

  testWidgets('复习页：答错后卡片留在页面展示解析和加回路线入口，不再转圈', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    late int rid;
    await tester.runAsync(() async {
      rid = await db.into(db.reviewItems).insert(ReviewItemsCompanion.insert(
            kind: const Value('check'),
            title: '复习回归题',
            body: const Value('题干：选一个正确答案'),
            answer: const Value('正确答案A'),
            optionsJson: Value(jsonEncode(['正确答案A', '干扰项B'])),
            explanation: const Value('因为 A 才是对的'),
            domainName: const Value(''),
            dueAt: Value(DateTime.now().subtract(const Duration(hours: 1))),
            streak: const Value(0),
            createdAt: Value(DateTime.now().subtract(const Duration(days: 3))),
          ));
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [appServicesProvider.overrideWithValue(svc)],
      child: MaterialApp(theme: buildAppTheme(), home: const ReviewPage()),
    ));
    try {
      for (var i = 0; i < 40 && find.text('干扰项B').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('复习回归题'), findsOneWidget);
      await tester.tap(find.text('干扰项B'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(ValueKey('review-wrong-card-$rid')), findsOneWidget);
      expect(find.textContaining('正确答案：正确答案A'), findsOneWidget);
      expect(find.textContaining('解析：因为 A 才是对的'), findsOneWidget);
      expect(find.byKey(ValueKey('review-reenter-$rid')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    }
  });
}
