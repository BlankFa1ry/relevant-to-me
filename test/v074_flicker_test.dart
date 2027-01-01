import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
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
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body);
  final Map<String, dynamic> body;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late String rawPack;
  setUpAll(() {
    rawPack = File('assets/offline_pack/pack.json').readAsStringSync();
  });

  test('KeyValueStore 同值写入不触发 app_state 变更流', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: rawPack);
    var emissions = 0;
    final sub = svc.kv.watchAll().listen((_) => emissions++);
    addTearDown(sub.cancel);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await svc.kv.set('flicker.test.key', 'v');
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final afterFirst = emissions;
    await svc.kv.set('flicker.test.key', 'v');
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(emissions, afterFirst, reason: '同值写入不应再触发 app_state 监听器');
  });

  testWidgets('有路线且配置 AI 时今日流陪读只请求一次，不循环刷新', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final adapter = _FakeAdapter({
      'choices': [
        {
          'message': {'content': '你卡在“知道概念但没用起来”这一层；下一步读 3 天后的复习卡；因为连续两次答错说明还差一次主动复述。'}
        }
      ],
    });
    final svc = AppServices(
      db: db,
      keyStore: MemoryKeyStore(),
      offlinePackJson: rawPack,
      dio: Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter,
    );
    await tester.runAsync(() async {
      await svc.kv.setBool(StateKeys.migrationV4, true);
      await svc.kv.setBool(StateKeys.migrationV52, true);
      await svc.kv.setBool(StateKeys.defaultsSeeded, true);
      await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
      await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
      await svc.kv.setBool(StateKeys.booksImportHintSeen, true);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'flicker-route-article',
            title: '陪读刷新回归文章',
            url: 'https://example.com/flicker',
            plainTextCache: const Value('这是一段用于路线生成的正文。'),
            depthTag: const Value(DepthTag.news),
            topics: Value(encodeTopics({d.id: 1.0})),
            status: const Value(ArticleStatus.scored),
          ));
      await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      await svc.ai.saveConfig(baseUrl: 'https://example.com/v1', apiKey: 'sk-test', model: 'mock-model');
    });
    tester.view.physicalSize = const Size(500, 2000);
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
      for (var i = 0; i < 60 && find.byKey(const ValueKey('today-path-progress')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byKey(const ValueKey('today-path-progress')), findsOneWidget);
      // v0.8.1：陪读详情收在「今日安排」里，展开后再核对
      await tester.tap(find.byKey(const ValueKey('today-agenda-toggle')));
      await tester.pump();

      for (var i = 0; i < 60 && find.textContaining('下一步读 3 天后的复习卡').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.textContaining('下一步读 3 天后的复习卡'), findsWidgets);
      expect(adapter.requests.length, 1, reason: '首屏陪读只应调用一次 AI');

      // 多停留一会儿：修复前这里会因 kv 写入触发 app_state 监听而无限重复请求。
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(adapter.requests.length, 1, reason: '陪读不应因为写回熔断状态而循环刷新');
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    }
  });
}
