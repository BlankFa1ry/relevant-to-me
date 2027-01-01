import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/ai_task_service.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/ai/ai_config_page.dart';
import 'package:relevant_to_me/ui/data/data_page.dart';
import 'package:relevant_to_me/ui/home/growth_review_page.dart';
import 'package:relevant_to_me/ui/home/notes_page.dart';
import 'package:relevant_to_me/ui/home/settings_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('G1 省 token 与缓存命中', () {
    late AppDatabase db;
    late AppServices svc;
    late _FakeAdapter adapter;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      adapter = _FakeAdapter();
      svc = AppServices(
        db: db,
        keyStore: MemoryKeyStore(),
        dio: Dio()..httpClientAdapter = adapter,
        aiRetryBaseDelay: const Duration(milliseconds: 1),
      );
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: 'sk-test', model: 'test-model');
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> addArticle(String key, {String title = '测试文章', String? plain, String? summary, String status = ArticleStatus.scored}) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: 1,
            externalId: 'g-$key',
            title: title,
            url: 'https://example.com/g/$key',
            plainTextCache: Value(plain ?? '这是一段讲人工智能与医疗应用的正文。'),
            summary: Value(summary),
            status: Value(status),
          ));
    }

    Map<String, dynamic> bodyOf(RequestOptions o) => Map<String, dynamic>.from(o.data as Map);
    String textOf(dynamic content) {
      if (content is String) return content;
      if (content is List) {
        return content.map((e) => e is Map ? '${e['text'] ?? ''}' : '$e').join();
      }
      return '$content';
    }

    test('内容哈希缓存：同文章二次调用命中缓存、不再请求；换模型 / 任务 key 不同；30 天过期重请求', () async {
      final id = await addArticle('cache', title: '缓存测试文章');
      final a = (await svc.articles.getArticle(id))!;
      adapter.respond((o) => _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': jsonEncode({'tags': [{'name': '人工智能', 'relevance': 0.9}], 'summary': 'AI 摘要'})}}
            ],
            'usage': {'prompt_tokens': 120, 'completion_tokens': 30},
          }));
      final r1 = await svc.ai.tagAndSummarize(article: a, existingDomainNames: const ['人工智能']);
      final r2 = await svc.ai.tagAndSummarize(article: a, existingDomainNames: const ['人工智能']);
      expect(r1, isNotNull);
      expect(r2?.summary, 'AI 摘要');
      expect(adapter.requests.length, 1, reason: '第二次必须直接命中 llm_cache，不再发请求');

      final artifacts = await (db.select(db.aiArtifacts)..where((t) => t.kind.equals('llm_cache'))).get();
      expect(artifacts, hasLength(1));
      expect(artifacts.first.entityKey.length, 64);
      final u = await svc.aiUsage.summary();
      expect(u.cacheHits, 1);
      expect(u.cacheMisses, 1);
      expect(u.cacheSavedTokens, greaterThan(0));
      expect(u.cacheHitRate, 0.5);

      // key 组成：providerId + model + 任务 + 规范化输入（空白规范化后一致）
      final k1 = buildLlmCacheKey(providerId: 1, model: 'm', taskType: 't', normalizedInput: '标题：A  \n 正文');
      final k2 = buildLlmCacheKey(providerId: 1, model: 'm', taskType: 't', normalizedInput: '  标题：A\n正文  ');
      final k3 = buildLlmCacheKey(providerId: 1, model: 'm2', taskType: 't', normalizedInput: '标题：A\n正文');
      final k4 = buildLlmCacheKey(providerId: 1, model: 'm', taskType: 't2', normalizedInput: '标题：A\n正文');
      expect(k1, k2);
      expect(k1, isNot(k3));
      expect(k1, isNot(k4));

      // 超过 30 天 TTL：重新请求
      await (db.update(db.aiArtifacts)..where((t) => t.kind.equals('llm_cache'))).write(
        AiArtifactsCompanion(createdAt: Value(DateTime.now().subtract(const Duration(days: 31)))),
      );
      await svc.ai.tagAndSummarize(article: a, existingDomainNames: const ['人工智能']);
      expect(adapter.requests.length, 2, reason: '过期缓存必须失效重请求');
    });

    test('领域标注+摘要 / 推荐理由 / TL;DR / 桥接卡 / 概念卡五类全部走内容哈希缓存', () async {
      await svc.profile.saveProfile(stage: '在职', goal: '搞懂人工智能', dislikes: const [], depthPref: 'analysis', knownDomains: const ['人工智能']);
      final id = await addArticle('five', title: '五类缓存', summary: 'AI 摘要');
      final a = (await svc.articles.getArticle(id))!;
      adapter.respond((o) {
        final usr = textOf(bodyOf(o)['messages'][1]['content']);
        String content;
        if (usr.contains('知识领域标签')) {
          content = jsonEncode({'tags': [{'name': '人工智能', 'relevance': 0.9}], 'summary': '一句话摘要'});
        } else if (usr.contains('三句话速览')) {
          content = '1. 第一句\n2. 第二句\n3. 第三句';
        } else if (usr.contains('桥接卡')) {
          content = jsonEncode({'known': ['人工智能'], 'reach': '把概念接到你的基础上'});
        } else if (usr.contains('前置概念')) {
          content = jsonEncode({'concepts': [{'term': '大模型', 'explanation': '用大量文本训练的模型'}]});
        } else {
          content = '你正在搞懂人工智能，这篇接着讲';
        }
        return _jsonResp(o, 200, {
          'choices': [
            {'message': {'content': content}}
          ]
        });
      });
      final ev = ['你正在搞懂：人工智能'];
      await svc.ai.tagAndSummarize(article: a, existingDomainNames: const ['人工智能']);
      await svc.ai.tagAndSummarize(article: a, existingDomainNames: const ['人工智能']);
      await svc.ai.generateReason(article: a, waterMark: '够得着', evidence: ev);
      await svc.ai.generateReason(article: a, waterMark: '够得着', evidence: ev);
      await svc.ai.generateTldr(article: a);
      await svc.ai.generateTldr(article: a);
      await svc.ai.generateBridgeCard(article: a, knownConcepts: const ['人工智能'], goal: '搞懂人工智能');
      await svc.ai.generateBridgeCard(article: a, knownConcepts: const ['人工智能'], goal: '搞懂人工智能');
      await svc.ai.generateConceptCards(article: a);
      await svc.ai.generateConceptCards(article: a);
      expect(adapter.requests.length, 5, reason: '五类各请求 1 次，第二次全部命中缓存');
      final u = await svc.aiUsage.summary();
      expect(u.cacheHits, 5);
    });

    test('Prompt 前缀稳定化：system 指令+领域词表+画像固定段逐字不变放最前；支持端点加 cache_control，不支持自动关闭', () async {
      await svc.profile.saveProfile(stage: '在职', goal: '搞懂 AI 治理', dislikes: const [], depthPref: 'analysis', knownDomains: const ['人工智能']);
      await svc.ai.saveConfig(baseUrl: 'https://api.anthropic.com/v1', apiKey: 'sk-test', model: 'claude-3-5-sonnet');
      final id1 = await addArticle('p1', title: '文章甲', plain: '甲的正文');
      final id2 = await addArticle('p2', title: '文章乙', plain: '乙的正文');
      adapter.respond((o) => _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': jsonEncode({'tags': [{'name': '人工智能', 'relevance': 0.8}], 'summary': '摘要'})}}
            ]
          }));
      await svc.ai.tagAndSummarize(article: (await svc.articles.getArticle(id1))!, existingDomainNames: const ['人工智能', '公共治理']);
      await svc.ai.tagAndSummarize(article: (await svc.articles.getArticle(id2))!, existingDomainNames: const ['人工智能', '公共治理']);
      expect(adapter.requests.length, 2);
      final sys1 = bodyOf(adapter.requests[0])['messages'][0]['content'];
      final sys2 = bodyOf(adapter.requests[1])['messages'][0]['content'];
      expect(sys1, isA<List>());
      expect(sys1, sys2, reason: '稳定前缀必须逐字不变');
      final stableText = textOf(sys1);
      expect(stableText, contains('已有领域词表'));
      expect(stableText, contains('人工智能、公共治理'));
      expect(stableText, contains('用户画像固定段'));
      expect(stableText, contains('搞懂 AI 治理'));
      expect(sys1.first['cache_control'], {'type': 'ephemeral'});
      final usr1 = textOf(bodyOf(adapter.requests[0])['messages'][1]['content']);
      final usr2 = textOf(bodyOf(adapter.requests[1])['messages'][1]['content']);
      expect(usr1, contains('文章甲'));
      expect(usr2, contains('文章乙'));
      expect(usr1, isNot(contains('用户画像固定段')));

      // 不支持的服务商：自动关闭 cache_control 标记（普通字符串）
      await svc.ai.saveConfig(baseUrl: 'https://api.example.com/v1', apiKey: '', model: 'test-model');
      final id3 = await addArticle('p3', title: '文章丙', plain: '丙的正文');
      await svc.ai.tagAndSummarize(article: (await svc.articles.getArticle(id3))!, existingDomainNames: const ['人工智能', '公共治理']);
      final sys3 = bodyOf(adapter.requests[2])['messages'][0]['content'];
      expect(sys3, isA<String>());
      expect(sys3, isNot(contains('cache_control')));
    });

    test('cache_control 不被端点识别时自动去掉标记重试一次且不报错', () async {
      await svc.ai.saveConfig(baseUrl: 'https://api.anthropic.com/v1', apiKey: 'sk-test', model: 'claude-3-5-sonnet');
      final id = await addArticle('fallback', title: '兼容回退', plain: '正文内容');
      final a = (await svc.articles.getArticle(id))!;
      adapter.respond((o) {
        final sys = bodyOf(o)['messages'][0]['content'];
        if (sys is List) {
          return _jsonResp(o, 400, {'error': {'message': 'cache_control is not supported by this endpoint'}});
        }
        return _jsonResp(o, 200, {
          'choices': [
            {'message': {'content': '1. 第一\n2. 第二\n3. 第三'}}
          ]
        });
      });
      final tldr = await svc.ai.generateTldr(article: a);
      expect(tldr, isNotNull);
      expect(adapter.requests.length, 2);
      expect(bodyOf(adapter.requests[1])['messages'][0]['content'], isA<String>());
    });

    test('证据 top-k 与输入裁剪：最多 5 条、不带 2000 字正文、理由 maxTokens 80；标注 350 / 概念 400', () async {
      await svc.profile.saveProfile(stage: '在职', goal: '人工智能医疗', dislikes: const [], depthPref: 'analysis', knownDomains: const ['人工智能']);
      final longBody = '${'正文内容。' * 700}TAIL_SECRET_SHOULD_NOT_SEND';
      final id = await addArticle('topk', title: '人工智能医疗落地', plain: longBody, summary: 'AI 医疗摘要');
      final a = (await svc.articles.getArticle(id))!;

      final evidence = <String>[
        '你选择了「人工智能」作为已有基础的领域',
        '你正在搞懂：人工智能医疗',
        '你读过《医疗大模型评测》',
        for (var i = 0; i < 9; i++) '你读过《无关领域旧文 $i》',
      ];
      final top = selectTopEvidenceForReason(title: a.title, summary: a.summary!, evidence: evidence);
      expect(top.length, 5);
      expect(top, contains('你正在搞懂：人工智能医疗'));
      expect(top, contains('你读过《医疗大模型评测》'));

      adapter.respond((o) {
        final usr = textOf(bodyOf(o)['messages'][1]['content']);
        if (usr.contains('前置概念')) {
          return _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': jsonEncode({'concepts': [{'term': '大模型', 'explanation': '用大量数据训练的模型'}]})}}
            ]
          });
        }
        if (usr.contains('知识领域标签')) {
          return _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': jsonEncode({'tags': [{'name': '人工智能', 'relevance': 0.9}], 'summary': '摘要'})}}
            ]
          });
        }
        return _jsonResp(o, 200, {
          'choices': [
            {'message': {'content': '你正在搞懂人工智能医疗，这篇很相关'}}
          ]
        });
      });

      final reason = await svc.ai.generateReason(article: a, waterMark: '够得着', evidence: evidence);
      expect(reason, isNotNull);
      final reqReason = bodyOf(adapter.requests[0]);
      final usrReason = textOf(reqReason['messages'][1]['content']);
      expect(reqReason['max_tokens'], RuleConstants.aiReasonMaxTokens);
      expect(reqReason['max_tokens'], 80);
      expect(usrReason, isNot(contains('TAIL_SECRET_SHOULD_NOT_SEND')));
      expect(usrReason, contains('AI 医疗摘要'));
      final bulletCount = usrReason.split('\n').where((l) => l.startsWith('- ')).length;
      expect(bulletCount, 5, reason: '证据从 12 条降到 5 条');
      // top-k 保留最相关的前几条，这里 3 条强相关排在前面；最多不会把 9 条无关旧文全部带入
      expect(usrReason, contains('你正在搞懂：人工智能医疗'));
      expect(usrReason, isNot(contains('无关领域旧文 8')));
      expect('无关领域旧文'.allMatches(usrReason).length, lessThanOrEqualTo(2));

      await svc.ai.tagAndSummarize(article: a, existingDomainNames: const ['人工智能']);
      expect(bodyOf(adapter.requests[1])['max_tokens'], RuleConstants.aiTagMaxTokens);
      expect(bodyOf(adapter.requests[1])['max_tokens'], 350);
      await svc.ai.generateConceptCards(article: a);
      expect(bodyOf(adapter.requests[2])['max_tokens'], RuleConstants.aiConceptMaxTokens);
      expect(bodyOf(adapter.requests[2])['max_tokens'], 400);
    });

    Future<void> seedTenPicks({String bodyMarker = ''}) async {
      await svc.profile.saveProfile(stage: '在职', goal: '人工智能', dislikes: const [], depthPref: 'analysis', knownDomains: const ['人工智能']);
      for (var i = 0; i < 3; i++) {
        final rid = await addArticle('read$i', title: '已读文章 $i', summary: '摘要');
        await (db.update(db.articles)..where((t) => t.id.equals(rid))).write(ArticlesCompanion(readAt: Value(DateTime(2026, 12, 25, 8, i))));
      }
      for (var i = 0; i < 10; i++) {
        final id = await addArticle('pick$i', title: 'AI 文章 $i', plain: '正文 $i$bodyMarker', summary: 'AI 摘要 $i');
        await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
              date: '2026-12-29',
              articleId: id,
              position: i + 1,
              reasonText: '离线理由 $i',
              waterMark: '够得着',
            ));
      }
    }

    test('批量合并：10 条推荐理由合并为 1 次 JSON 数组请求（maxTokens 600），不再逐条请求', () async {
      await seedTenPicks(bodyMarker: 'BODY_SECRET_NEVER_RESEND');
      adapter.respond((o) {
        final usr = textOf(bodyOf(o)['messages'][1]['content']);
        expect(usr, contains('只输出 JSON 数组'));
        final arr = [for (var i = 0; i < 10; i++) {'i': i, 'reason': '与你搞懂的人工智能有关，第 $i 篇'}];
        return _jsonResp(o, 200, {
          'choices': [
            {'message': {'content': jsonEncode(arr)}}
          ]
        });
      });
      await svc.recommend.enhanceReasonsWithAi('2026-12-29');
      expect(adapter.requests.length, 1, reason: '10 条合并成 1 次请求');
      final body = bodyOf(adapter.requests[0]);
      expect(body['max_tokens'], RuleConstants.aiReasonBatchMaxTokens);
      expect(body['max_tokens'], 600);
      final usr = textOf(body['messages'][1]['content']);
      expect(usr, contains('AI 文章 0'));
      expect(usr, contains('AI 文章 9'));
      expect(usr, isNot(contains('BODY_SECRET_NEVER_RESEND')));
      final picks = await (db.select(db.dailyPicks)..where((t) => t.date.equals('2026-12-29'))).get();
      expect(picks.every((p) => p.reasonText.contains('人工智能')), isTrue);
    });

    test('批量请求失败时逐条降级，仍能拿到理由且全部缓存', () async {
      await seedTenPicks();
      var calls = 0;
      adapter.respond((o) {
        calls++;
        final usr = textOf(bodyOf(o)['messages'][1]['content']);
        if (usr.contains('只输出 JSON 数组')) {
          return _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': '不是 JSON 的坏输出'}}
            ]
          });
        }
        return _jsonResp(o, 200, {
          'choices': [
            {'message': {'content': '与你搞懂的人工智能有关'}}
          ]
        });
      });
      await svc.recommend.enhanceReasonsWithAi('2026-12-29');
      expect(calls, 11, reason: '1 次批量失败 + 10 次逐条降级');
      final picks = await (db.select(db.dailyPicks)..where((t) => t.date.equals('2026-12-29'))).get();
      expect(picks.every((p) => p.reasonText.contains('人工智能')), isTrue);
      final cached = await (db.select(db.aiArtifacts)..where((t) => t.kind.equals('llm_cache'))).get();
      expect(cached.length, 10);
    });

    test('增量调度：每日上限 20 篇，只处理未标注且未被跳过 / 不感兴趣的文章，次日继续剩余', () async {
      final subId = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(url: 'https://example.com/g/feed', title: const Value('源')));
      for (var i = 0; i < 25; i++) {
        await addArticle('tag$i', title: '待标注 $i', summary: null);
      }
      final skipId = await addArticle('skip', title: 'SKIPPED_TITLE', summary: null);
      await svc.articles.skipArticle(skipId, SkipReason.irrelevant);
      final doneId = await addArticle('done', title: 'DONE_TITLE', summary: '已有摘要');
      await (db.update(db.articles)..where((t) => t.id.equals(doneId))).write(const ArticlesCompanion(summary: Value('已有摘要')));
      expect(subId, greaterThan(0));
      adapter.respond((o) => _jsonResp(o, 200, {
            'choices': [
              {'message': {'content': jsonEncode({'tags': [{'name': '人工智能', 'relevance': 0.8}], 'summary': 'AI 生成的摘要'})}}
            ]
          }));
      final first = await svc.recommend.runAiTagging(max: 25);
      expect(first, 20);
      expect(adapter.requests.length, 20, reason: '每日上限 20 篇');
      final sentFirst = adapter.requests.map((r) => textOf(bodyOf(r)['messages'][1]['content'])).join('\n');
      expect(sentFirst, isNot(contains('SKIPPED_TITLE')), reason: '不感兴趣文章永不送 AI');
      expect(sentFirst, isNot(contains('DONE_TITLE')));
      expect(await svc.recommend.runAiTagging(max: 25), 0, reason: '当天到达上限后不再处理');
      expect(adapter.requests.length, 20);

      // 模拟跨天：还剩 5 篇未标注
      await svc.kv.set(StateKeys.aiTagDay, '2000-01-01');
      final next = await svc.recommend.runAiTagging(max: 25);
      expect(next, 5);
      expect(adapter.requests.length, 25);
      final sentAll = adapter.requests.map((r) => textOf(bodyOf(r)['messages'][1]['content'])).join('\n');
      expect(sentAll, isNot(contains('SKIPPED_TITLE')));
      final skipped = (await svc.articles.getArticle(skipId))!;
      expect(skipped.summary, isNull, reason: '被跳过的文章 summary 不被 AI 写入');
    });

    test('同样 10 篇文章输入输出 token 对比（旧口径 vs v0.6.1）并打印实测估算', () async {
      // 旧口径（v0.6.0）：10 篇正文各 2000 字送标注 + 10 条理由各自带正文 2000 字、摘要和 12 条证据，maxTokens 500/120
      // 新口径（v0.6.1）：10 篇标注（前缀稳定 + 缓存）+ 1 次批量理由（每条仅标题+摘要+5 条证据）、maxTokens 350/600
      String legacyReasonPrompt(int i) => '文章标题：AI 文章 $i\n正文节选：\n${'正' * 2000}\n摘要：AI 摘要 $i\n水位标记：够得着\n用户真实行为（只能从这里引用）：\n${List.generate(12, (j) => '- 证据行 $j 关于人工智能').join('\n')}\n请写一句不超过 40 字的中文推荐理由...';
      String legacyTagPrompt(int i) => '标题：AI 文章 $i\n正文节选（前 2000 字）：\n${'正' * 2000}\n请完成两件事...';
      String newTagPrompt(int i) => '标题：AI 文章 $i\n正文节选（前 2000 字）：\n${'正' * 2000}';
      String newReasonPrompt(int i) => '文章标题：AI 文章 $i\n摘要：AI 摘要 $i\n水位标记：够得着\n最相关证据（只能从这里引用）：\n${List.generate(5, (j) => '- 证据行 $j 关于人工智能').join('\n')}';
      final oldTagIn = List.generate(10, (i) => estimateTokenCount(legacyTagPrompt(i))).fold<int>(0, (a, b) => a + b);
      final oldReasonIn = List.generate(10, (i) => estimateTokenCount(legacyReasonPrompt(i))).fold<int>(0, (a, b) => a + b);
      final newTagIn = List.generate(10, (i) => estimateTokenCount(newTagPrompt(i))).fold<int>(0, (a, b) => a + b);
      final newReasonIn = estimateTokenCount(List.generate(10, (i) => newReasonPrompt(i)).join('\n'));
      const oldTagOutBudget = 10 * 500;
      const oldReasonOutBudget = 10 * 120;
      const newTagOutBudget = 10 * RuleConstants.aiTagMaxTokens;
      const newReasonOutBudget = RuleConstants.aiReasonBatchMaxTokens;
      final oldIn = oldTagIn + oldReasonIn;
      final newIn = newTagIn + newReasonIn;
      // ignore: avoid_print
      print('G1_TOKEN_COMPARE 10篇: 输入旧=$oldIn 新=$newIn 下降=${oldIn - newIn} (${((oldIn - newIn) * 100 / oldIn).round()}%) | 输出预算旧=${oldTagOutBudget + oldReasonOutBudget} 新=${newTagOutBudget + newReasonOutBudget} 下降=${(oldTagOutBudget + oldReasonOutBudget) - (newTagOutBudget + newReasonOutBudget)}');
      expect(newIn, lessThan(oldIn));
      expect(newIn, lessThan((oldIn * 0.75).round()));
      expect(newTagOutBudget + newReasonOutBudget, lessThan((oldTagOutBudget + oldReasonOutBudget) * 0.7));
    });
  });

  group('G1 用量页缓存与每日上限展示', () {
    testWidgets('AI 配置页出现缓存命中次数 / 命中率 / 省下 token 与每日 token 上限输入', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      await svc.kv.set(StateKeys.aiCacheHits, '3');
      await svc.kv.set(StateKeys.aiCacheMisses, '1');
      await svc.kv.set(StateKeys.aiCacheSavedTokens, '1200');
      await svc.aiUsage.setDailyTokenLimit('50000');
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
      for (var i = 0; i < 18 && find.textContaining('缓存命中').evaluate().isEmpty; i++) {
        await tester.drag(scrollable, const Offset(0, -260));
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(find.textContaining('缓存命中 3 次'), findsOneWidget);
      expect(find.textContaining('命中率 75%'), findsOneWidget);
      expect(find.textContaining('估算省下 1,200 tokens'), findsOneWidget);
      expect(find.text('每日 token 上限（可选，留空 = 不限）'), findsOneWidget);
      expect(find.textContaining('今日已用约 0 tokens / 上限 50,000'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('G2-G6 页面精修 smoke', () {
    testWidgets('H1 沉淀 PageView 单状态源：点击 / 滑动 / 快速连点不回跳', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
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
      expect(find.text('沉淀'), findsWidgets);
      expect(find.text('我的''沉淀'), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.byKey(const ValueKey('notes-seg-selected-0')), findsOneWidget);

      // 点击胶囊：只由 animateToPage 驱动，选中态由 onPageChanged 驱动
      await tester.tap(find.textContaining('收藏 0'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byKey(const ValueKey('notes-seg-selected-2')), findsOneWidget);
      // 动画结束后支持手指左右滑动切换
      await tester.drag(find.byType(PageView), const Offset(360, 0));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byKey(const ValueKey('notes-seg-selected-1')), findsOneWidget);
      // 快速连点：动画期间第二次点击被防抖忽略，不会回跳或落到错误页
      await tester.tap(find.textContaining('笔记 0'));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.tap(find.textContaining('收藏 0'));
      await tester.pump(const Duration(milliseconds: 16));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byKey(const ValueKey('notes-seg-selected-0')), findsOneWidget, reason: '动画期间重复点击必须被禁用，最终停在首次点击的目标');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('G6 成长回顾页含本地统计 / 每周回顾两个页签，切换正常', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      tester.view.physicalSize = const Size(500, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const GrowthReviewPage()),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('成长回顾'), findsOneWidget);
      expect(find.text('本地统计'), findsOneWidget);
      expect(find.text('每周回顾'), findsOneWidget);
      expect(find.textContaining('累计事件'), findsOneWidget);
      await tester.tap(find.text('每周回顾'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('这一周，你的水位走到哪了'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('G2 设置页无本地统计；G4 沉淀无稍后再读胶囊', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
      tester.view.physicalSize = const Size(500, 2200);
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
      expect(find.text('本地统计'), findsNothing);
      expect(find.text('我的画像'), findsOneWidget);
      expect(find.text('AI 配置'), findsOneWidget);

      await tester.pumpWidget(ProviderScope(
        key: const ValueKey('notes-g4'),
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(key: const ValueKey('notes-g4-app'), theme: buildAppTheme(), home: const NotesPage()),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('沉淀'), findsWidgets);
      expect(find.text('我的''沉淀'), findsNothing);
      expect(find.textContaining('稍后再读'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('G3 数据管理三个按钮均为 OutlinedButton，语义色导出主色 / 导入中性 / 清空危险红', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(() => db.close());
      final svc = AppServices(db: db, keyStore: MemoryKeyStore());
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
      expect(find.byWidgetPredicate((w) => w is FilledButton), findsNothing);
      expect(find.byWidgetPredicate((w) => w is OutlinedButton), findsNWidgets(3));
      OutlinedButton btnOf(String label) => tester.widget<OutlinedButton>(find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is OutlinedButton),
          ));
      expect(btnOf('导出并分享备份文件').style?.foregroundColor?.resolve({}), AppColors.brand);
      expect(btnOf('选择备份文件并预览').style?.foregroundColor?.resolve({}), AppColors.inkSoft);
      expect(btnOf('清空全部数据…').style?.foregroundColor?.resolve({}), AppColors.danger);
      expect(btnOf('导出并分享备份文件').style?.minimumSize?.resolve({})?.height, 48);
      expect(btnOf('选择备份文件并预览').style?.minimumSize?.resolve({})?.height, 48);
      expect(btnOf('清空全部数据…').style?.minimumSize?.resolve({})?.height, 48);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });
  });
}

class _FakeAdapter implements HttpClientAdapter {
  late ResponseBody Function(RequestOptions) _handler;
  final List<RequestOptions> requests = [];

  void respond(ResponseBody Function(RequestOptions) h) => _handler = h;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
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