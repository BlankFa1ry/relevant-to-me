import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/offline_cards.dart';
import 'package:relevant_to_me/domain/offline_pack_item.dart';
import 'package:relevant_to_me/domain/path_planner.dart';
import 'package:relevant_to_me/domain/recommendation.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';

void main() {
  final packFile = File('assets/offline_pack/pack.json');
  late String raw;
  late List<OfflinePackItem> items;

  setUpAll(() {
    raw = packFile.readAsStringSync();
    items = parseOfflinePackJson(raw);
  });

  group('S4 内置离线内容包完整性', () {
    test('每条含领域 / 水位(0–5) / 类型 / 来源 / 许可字段，许可非空且仅公版或 CC0', () {
      expect(items.length, greaterThanOrEqualTo(20));
      expect(items.map((e) => e.id).toSet().length, items.length);
      for (final it in items) {
        expect(it.id.trim(), isNotEmpty);
        expect(it.title.trim(), isNotEmpty);
        expect(it.domain.trim(), isNotEmpty);
        expect(it.type.trim(), isNotEmpty);
        expect(it.source.trim(), isNotEmpty);
        expect(it.license.trim(), isNotEmpty, reason: '${it.id} 许可不能为空');
        expect(it.content.trim().length, greaterThan(30), reason: '${it.id} 正文过短');
        expect(it.level, inInclusiveRange(0, 5), reason: '${it.id} 水位应在 0–5');
        final licOk = it.license.contains('公版') || it.license.contains('CC0');
        expect(licOk, isTrue, reason: '${it.id} 许可必须是公版或 CC0：${it.license}');
      }
      // 水位覆盖 0–5 全档
      expect(items.map((e) => e.level).toSet(), containsAll([0, 1, 2, 3, 4, 5]));
      // 文体齐全：书摘 / 长文 / 概念卡 / 自检题
      expect(items.map((e) => e.type).toSet(), containsAll(['书摘', '长文', '概念卡', '自检题']));
    });

    test('水文映射与 ZPD requiredLevelFor 对齐（1–5 级），体积 < 2MB', () {
      for (final it in items.where((e) => e.level >= 1)) {
        final req = requiredLevelFor(offlineDepthTagForLevel(it.level), offlineRelevanceForLevel(it.level));
        expect(req, it.level, reason: '${it.id} Lv.${it.level} 映射成了 Lv.$req');
      }
      final size = packFile.lengthSync();
      expect(size, lessThan(2 * 1024 * 1024), reason: '离线包体积应 < 2MB，实际 $size');
    });

    test('损坏 / 缺字段 / 水位越界 / id 重复会被拒绝', () {
      expect(() => parseOfflinePackJson('{"items":[{"id":"x","title":"t"}]}'), throwsFormatException);
      expect(
        () => parseOfflinePackJson('{"items":[{"id":"x","title":"t","domain":"d","level":9,"type":"书摘","source":"s","license":"CC0","content":"c"}]}'),
        throwsFormatException,
      );
      expect(
        () => parseOfflinePackJson('{"items":['
            '{"id":"x","title":"t","domain":"d","level":1,"type":"书摘","source":"s","license":"","content":"c"}'
            ']}'),
        throwsFormatException,
      );
      expect(
        () => parseOfflinePackJson('{"items":['
            '{"id":"x","title":"t","domain":"d","level":1,"type":"书摘","source":"s","license":"CC0","content":"c1"},'
            '{"id":"x","title":"t2","domain":"d","level":1,"type":"书摘","source":"s","license":"CC0","content":"c2"}'
            ']}'),
        throwsFormatException,
      );
    });

    test('离线桥接卡 / 前置概念卡 / 自检题可直接由离线内容包生成（不联网、不调 AI）', () {
      final bridge = buildOfflinePackBridge(items.first);
      expect(bridge.known, isNotEmpty);
      expect(bridge.reach, isNotEmpty);
      expect(bridge.reach.length, lessThanOrEqualTo(48));
      final concepts = buildOfflinePackConcepts(items, domain: '商业财经');
      expect(concepts, isNotEmpty);
      expect(concepts.first.explanation, contains('内置内容'));
      final checks = buildOfflinePackSelfChecks(items);
      expect(checks.length, greaterThanOrEqualTo(2));
    });
  });

  group('S4 外部全断 + 离线包补位集成', () {
    late AppDatabase db;
    late AppServices svc;

    setUp(() {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: raw);
    });

    tearDown(() async {
      await db.close();
    });

    test('外部文章为 0（所有订阅源断开）时，今日流由离线内容包补到 10 条且全部标注「内置内容」', () async {
      // 模拟外部全断：有订阅源但全部处于长期失败，且没有任何外部文章
      await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: 'https://broken.example/feed',
            title: const Value('断开的源'),
            errorCount: const Value(9),
            lastError: const Value('连接失败'),
          ));
      final n = await svc.recommend.ensureTodayPicks(now: DateTime(2026, 12, 27, 9), withAiEnhance: false);
      expect(n, RuleConstants.dailyPickLimit, reason: '离线包应补满 10 条');

      final picks = await db.select(db.dailyPicks).get();
      final arts = await db.select(db.articles).get();
      final byId = {for (final a in arts) a.id: a};
      expect(picks.length, 10);
      for (final p in picks) {
        final a = byId[p.articleId]!;
        expect(a.subscriptionId, kOfflinePackSubscriptionId, reason: '补位内容必须来自内置离线包');
        expect(displaySourceTitle(a.subscriptionId, const {}), '内置内容');
        expect(p.reasonText, contains('内置内容'));
        expect(p.waterMark, isNot('略挑战'));
        expect(p.waterMark, isNot('太远'));
      }

      // far 不进精选：已落库的离线文章里存在「太远」条目，但它不能出现在今日流
      final domains = await db.select(db.domains).get();
      final domById = {for (final d in domains) d.id: d};
      var farCount = 0;
      for (final a in arts.where((e) => e.subscriptionId == kOfflinePackSubscriptionId)) {
        final topics = decodeTopicsForTest(a.topics);
        if (topics.isEmpty) continue;
        final e = topics.entries.first;
        final d = domById[e.key];
        if (d == null) continue;
        final req = requiredLevelFor(a.depthTag, e.value);
        if (zoneFor(req, d.waterLevel) == CooldownZone.far) {
          farCount++;
          expect(picks.any((p) => p.articleId == a.id), isFalse, reason: 'far 文章不能进精选：${a.title}');
        }
      }
      expect(farCount, greaterThan(0), reason: '离线包中应有明显太远的条目用于验证守门');

      // 幂等：重复 seed 不重复写
      expect(await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 27, 10)), 0);
    });

    test('无网络环境下可完成今日流与离线路线：路线只含复习 / 够得着，且卡片可离线生成', () async {
      await svc.recommend.ensureTodayPicks(now: DateTime(2026, 12, 27, 9), withAiEnhance: false);
      final domains = await db.select(db.domains).get();
      final water = {for (final d in domains) d.name: d.waterLevel};
      final route = planOfflineRoute(items: items, domainWaterLevels: water, days: 7, perDay: 2);
      expect(route.length, greaterThanOrEqualTo(5), reason: '无网络时离线路线仍应可生成');
      for (final s in route) {
        final w = water[s.domain] ?? 1;
        final req = requiredLevelFor(offlineDepthTagForLevel(s.level), offlineRelevanceForLevel(s.level));
        expect(zoneFor(req, w), isNot(CooldownZone.far), reason: '${s.title} 不应越级');
        expect(s.license.trim(), isNotEmpty);
        expect(s.why, anyOf(contains('复习'), contains('够得着')));
      }
      final bridge = buildOfflinePackBridge(items.firstWhere((e) => e.id == route.first.itemId));
      expect(bridge.reach, isNotEmpty);
      // 模拟「打开补位文章」：取今日第一条完全离线文章
      final picks = await db.select(db.dailyPicks).get();
      final a = await (db.select(db.articles)..where((t) => t.id.equals(picks.first.articleId))).getSingle();
      expect(a.plainTextCache, isNotEmpty);
      expect(a.contentHtmlCache, contains('<p>'));
      expect(a.url, startsWith('offline://pack/'));
      // 离线文章详情也有概念卡 / 自检内容可读
      final concepts = buildOfflinePackConcepts(items, domain: domains.firstWhere((d) => d.name == '商业财经').name);
      expect(concepts, isNotEmpty);
    });
  });
}

Map<int, double> decodeTopicsForTest(String raw) {
  final out = <int, double>{};
  final m = RegExp(r'"(\d+)"\s*:\s*([0-9.]+)').allMatches(raw);
  for (final x in m) {
    out[int.parse(x.group(1)!)] = double.parse(x.group(2)!);
  }
  return out;
}