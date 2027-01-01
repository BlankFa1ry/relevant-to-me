import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/offline_pack_item.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late String raw;
  late List<OfflinePackItem> packItems;

  setUpAll(() {
    raw = File('assets/offline_pack/pack.json').readAsStringSync();
    packItems = parseOfflinePackJson(raw);
  });

  Future<AppServices> makeSvc(AppDatabase db) async {
    final svc = AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: raw);
    return svc;
  }

  Future<int> insertArticle(
    AppDatabase db, {
    required String title,
    required int domainId,
    required double rel,
    required String depthTag,
    String status = ArticleStatus.scored,
    int subId = 1,
  }) {
    return db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: subId,
          externalId: 'p-${title.hashCode}',
          title: title,
          url: 'https://example.com/p/${Uri.encodeComponent(title)}',
          plainTextCache: const Value('路线测试正文'),
          depthTag: Value(depthTag),
          topics: Value(encodeTopics({domainId: rel})),
          status: Value(status),
        ));
  }

  test('H4 far 不进路线；只收水位内 / +1；不重复文章；每天配概念卡与自检题（无 AI Key）', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 10));
    final domains = await db.select(db.domains).get();
    expect(domains, isNotEmpty);
    for (final d in domains) {
      await (db.update(db.domains)..where((t) => t.id.equals(d.id))).write(const DomainsCompanion(waterLevel: Value(1)));
    }
    final d = domains.first;
    final farId = await insertArticle(db, title: 'FAR_UNIQUE_太远长文', domainId: d.id, rel: 1.0, depthTag: DepthTag.longform);
    final level2Id = await insertArticle(db, title: 'REACH_OK_快讯', domainId: d.id, rel: 1.0, depthTag: DepthTag.news);

    final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 11), focusDomain: d.name);
    final steps = await svc.paths.stepsOf(path.id);
    expect(steps, isNotEmpty);
    expect(path.days, 7);
    final articleSteps = steps.where((s) => s.kind == 'article').toList();
    expect(articleSteps.any((s) => s.articleId == farId), isFalse, reason: 'far 绝不能进路线');
    expect(articleSteps.any((s) => s.articleId == level2Id), isTrue);
    for (final s in articleSteps) {
      expect(s.waterZone, isNot(CooldownZone.far));
      expect([WaterMark.review, WaterMark.reach], contains(s.waterZone));
      final a = await (db.select(db.articles)..where((t) => t.id.equals(s.articleId!))).getSingle();
      // 离线包条目按水位（1..5）严格守门：当前水 1，只能出现 level<=2
      if (a.externalId.startsWith('offline:')) {
        final oid = a.externalId.substring('offline:'.length);
        final it = packItems.firstWhere((e) => e.id == oid);
        expect(it.level, lessThanOrEqualTo(2), reason: '不足时不得放宽 ZPD：${it.title} Lv.${it.level}');
      }
    }
    final ids = articleSteps.map((s) => s.articleId).toList();
    expect(ids.toSet().length, ids.length, reason: '同一路线内文章不重复');
    for (var day = 1; day <= 7; day++) {
      final ds = steps.where((s) => s.dayIndex == day).toList();
      expect(ds.where((s) => s.kind == 'article').length, lessThanOrEqualTo(3));
      expect(ds.where((s) => s.kind == 'concept').length, 1, reason: '每天一张离线概念卡');
      expect(ds.where((s) => s.kind == 'check').length, 1, reason: '每天一道自检题');
    }
  });

  test('H4 内容不足时减少当天篇数并绝不放 far；无 AI Key 可完成一步→进度与真实水位证据写入', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    // 故意不传 offlinePackJson，且只放 1 篇水位内文章 + 1 篇 far 文章
    final svc = AppServices(db: db, keyStore: MemoryKeyStore());
    final domId = await db.into(db.domains).insert(DomainsCompanion.insert(
          name: '人工智能',
          source: const Value('测试'),
          waterLevel: const Value(1),
        ));
    final okId = await insertArticle(db, title: '唯一够得着', domainId: domId, rel: 1.0, depthTag: DepthTag.news);
    final farId = await insertArticle(db, title: '唯一但太远', domainId: domId, rel: 1.0, depthTag: DepthTag.longform);
    final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10));
    final steps = await svc.paths.stepsOf(path.id);
    final articleSteps = steps.where((s) => s.kind == 'article').toList();
    expect(articleSteps.map((s) => s.articleId).toList(), [okId], reason: '不足时只放够得着的 1 篇，far 不进');
    expect(articleSteps.any((s) => s.articleId == farId), isFalse);
    expect(steps.where((s) => s.kind == 'concept').isEmpty, isTrue, reason: '没有离线包时不伪造概念卡');

    // v0.7.0 U1：点按钮不能伪造读完——article 直接完成必须返回 null、不写证据
    final beforeLogs = await db.select(db.waterLevelLogs).get();
    expect(await svc.paths.completeStep(articleSteps.first.id, at: DateTime(2026, 12, 29, 12)), isNull);
    expect((await db.select(db.waterLevelLogs).get()).length, beforeLogs.length);
    expect(await svc.paths.syncArticleCompletion(okId, at: DateTime(2026, 12, 29, 12)), isNull, reason: '未真正读完时同步也不能完成');

    // 真实读完（由详情页按滚到底 / 有效停留 45 秒触发）→ 自动回写步骤并共用 readSuccess 证据
    await svc.articles.recordFinishReading(okId, at: DateTime(2026, 12, 29, 12));
    final r = await svc.paths.syncArticleCompletion(okId, at: DateTime(2026, 12, 29, 12));
    expect(r, isNotNull);
    expect(r!.step.done, isTrue);
    expect(r.step.evidenceWritten, isTrue);
    expect(r.progress.pathId, path.id);
    expect(r.progress.dayIndex, 1);
    final logs = await db.select(db.waterLevelLogs).get();
    expect(logs.length, beforeLogs.length + 1);
    expect(logs.last.triggerType, TriggerType.readSuccess);
    expect(jsonDecode(logs.last.evidenceRefs), contains('article:$okId'));
    final progs = await db.select(db.pathProgress).get();
    expect(progs, hasLength(1));
    // 幂等：同一步重复同步不重复写
    expect(await svc.paths.syncArticleCompletion(okId), isNull);
    expect((await db.select(db.pathProgress).get()).length, 1);
    // 全部步骤（若有）按真实动作逐个完成，最终路线标 completed
    for (final s in steps.where((s) => !s.done)) {
      if (s.kind == 'check') {
        await svc.paths.completeStep(s.id, answer: s.answer);
      } else if (s.kind == 'concept') {
        await svc.paths.completeStep(s.id, conceptFeedback: '我看懂了');
      }
    }
    final updated = await (db.select(db.learningPaths)..where((t) => t.id.equals(path.id))).getSingle();
    expect(updated.status, 'completed');
  });

  test('H4 路线三张表随备份导出 / 清空 / 导入原样恢复', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = await makeSvc(db);
    await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 10));
    final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10));
    final steps = await svc.paths.stepsOf(path.id);
    final first = steps.firstWhere((s) => s.kind == 'article');
    await svc.articles.recordFinishReading(first.articleId!);
    await svc.paths.syncArticleCompletion(first.articleId!);
    final exp = await svc.export.buildExport();
    final tables = exp['tables'] as Map<String, dynamic>;
    expect((tables['learning_paths'] as List).length, 1);
    expect((tables['path_steps'] as List).length, steps.length);
    expect((tables['path_progress'] as List).length, 1);

    await svc.export.clearAll();
    expect(await db.select(db.learningPaths).get(), isEmpty);
    expect(await db.select(db.pathSteps).get(), isEmpty);
    expect(await db.select(db.pathProgress).get(), isEmpty);

    await svc.export.importJson(jsonEncode(exp));
    final paths = await db.select(db.learningPaths).get();
    final restoredSteps = await db.select(db.pathSteps).get();
    final restoredProg = await db.select(db.pathProgress).get();
    expect(paths, hasLength(1));
    expect(paths.first.id, path.id);
    expect(paths.first.goal, path.goal);
    expect(restoredSteps, hasLength(steps.length));
    expect(restoredSteps.firstWhere((s) => s.id == first.id).done, isTrue);
    expect(restoredProg, hasLength(1));
    expect(restoredProg.first.stepId, first.id);
  });
}