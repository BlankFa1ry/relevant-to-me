import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/recommendation.dart';
import 'package:relevant_to_me/services/ai_client.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';

/// v0.5 新能力测试：
/// 1) AI 连接测试兼容性（推理模型空正文 / 缺 /v1 / temperature 被拒 / 数组 content / SSE）
/// 2) 今日流滑到底加载更多（10 → 20 → 30 → 40，不重复、不超上限、到底返回 exhausted）
/// 3) 画像补充信息（职位 / 现状 / 期望 / 项目）入库并参与目标理解与推荐理由
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final now = DateTime(2026, 12, 26, 9, 0);

  // ---------------------------------------------------------------------------
  // 1) AI 连接测试兼容性
  // ---------------------------------------------------------------------------
  group('v0.5 AI 连接的兼容性加固', () {
    late _FakeAdapter adapter;
    late AiClient client;

    setUp(() {
      adapter = _FakeAdapter();
      client = AiClient(dio: Dio()..httpClientAdapter = adapter);
    });

    AiEndpointConfig cfg({String base = 'https://api.example.com/v1', int timeout = 5000}) =>
        AiEndpointConfig(baseUrl: base, apiKey: 'sk-test', model: 'test-model', timeoutMs: timeout);

    test('测试连接使用足够大的 max_tokens（不再是 4），推理模型只回思维链 / 空正文也算连通', () async {
      // 模拟推理模型：64 token 全花在 reasoning_content，content 为空
      adapter.respond((opts) => _jsonResp(opts, 200, {
            'choices': [
              {'index': 0, 'finish_reason': 'length', 'message': {'role': 'assistant', 'content': '', 'reasoning_content': '思考中...'}}
            ],
            'usage': {'prompt_tokens': 10, 'completion_tokens': 64},
          }));
      final r = await client.test(cfg());
      expect(r.ok, isTrue, reason: '模型已应答就应判成功，不应把空正文当失败：${r.message}');
      expect(r.message, contains('模型已应答'));
      final sent = adapter.requests.single;
      expect((sent.body['max_tokens'] as int), greaterThanOrEqualTo(32), reason: '旧版 max_tokens=4 会把推理模型正文挤空');
    });

    test('只返回 choices 但正文为空：连接测试仍成功（不误报「模型返回了空内容」）', () async {
      adapter.respond((opts) => _jsonResp(opts, 200, {
            'choices': [
              {'index': 0, 'finish_reason': 'stop', 'message': {'role': 'assistant', 'content': null}}
            ],
          }));
      final r = await client.test(cfg());
      expect(r.ok, isTrue);
    });

    test('Base URL 漏写 /v1：先试 /chat/completions 得到 404，再自动改用 /v1/chat/completions 并成功', () async {
      adapter.respond((opts) {
        if (opts.uri.path == '/v1/chat/completions') {
          return _jsonResp(opts, 200, {
            'choices': [
              {'message': {'role': 'assistant', 'content': 'OK'}}
            ],
          });
        }
        return _jsonResp(opts, 404, {'error': {'message': 'Not Found'}});
      });
      final r = await client.test(cfg(base: 'https://api.example.com/'));
      expect(r.ok, isTrue, reason: r.message);
      expect(adapter.requests.map((e) => e.uri.path).toList(), ['/chat/completions', '/v1/chat/completions']);
    });

    test('用户直接粘贴了完整 .../chat/completions 地址（含结尾斜杠与零宽字符）也能用', () async {
      adapter.respond((opts) => _jsonResp(opts, 200, {
            'choices': [
              {'message': {'content': 'OK'}}
            ],
          }));
      final r = await client.test(cfg(base: '\u200Bhttps://api.example.com/v1/chat/completions/ '));
      expect(r.ok, isTrue, reason: r.message);
      expect(adapter.requests.single.uri.toString(), 'https://api.example.com/v1/chat/completions');
    });

    test('推理模型拒绝 temperature / max_tokens（400）：自动去掉可选参数重试并成功', () async {
      adapter.respond((opts) {
        final body = adapter.requests.last.body;
        if (body.containsKey('temperature') || body.containsKey('max_tokens')) {
          return _jsonResp(opts, 400, {'error': {'message': "Unsupported parameter: 'temperature' is not supported with this model."}});
        }
        return _jsonResp(opts, 200, {
          'choices': [
            {'message': {'content': 'OK'}}
          ],
        });
      });
      final r = await client.test(cfg());
      expect(r.ok, isTrue, reason: r.message);
      expect(adapter.requests.length, 2);
      expect(adapter.requests.last.body.containsKey('temperature'), isFalse);
      expect(adapter.requests.last.body.containsKey('max_tokens'), isFalse);
    });

    test('兼容 content 为数组（多段文本）、纯文本 JSON 响应、SSE 响应', () async {
      adapter.respond((opts) => _textResp(opts, 200, jsonEncode({
            'choices': [
              {
                'message': {
                  'content': [
                    {'type': 'text', 'text': '第一段'},
                    {'type': 'text', 'text': '第二段'}
                  ]
                }
              }
            ]
          }), 'text/plain'));
      final r1 = await client.chat(cfg(), const [AiChatMessage('user', 'hi')]);
      expect(r1.content, '第一段\n第二段');

      adapter.respond((opts) => _textResp(opts, 200,
          'data: {"choices":[{"delta":{"content":"流"}}]}\n\ndata: {"choices":[{"delta":{"content":"式"}}]}\n\ndata: [DONE]\n', 'text/event-stream'));
      final r2 = await client.chat(cfg(), const [AiChatMessage('user', 'hi')]);
      expect(r2.content, isNotEmpty);
    });

    test('401 明确提示 Key 无效；404 带服务端原文与排查建议', () async {
      adapter.respond((opts) => _jsonResp(opts, 401, {'error': {'message': 'Incorrect API key provided'}}));
      final r = await client.test(cfg());
      expect(r.ok, isFalse);
      expect(r.error, AiErrorKind.unauthorized);
      expect(r.message, contains('API Key'));

      adapter.respond((opts) => _jsonResp(opts, 404, {'error': {'message': 'model not exist'}}));
      final r2 = await client.test(cfg());
      expect(r2.ok, isFalse);
      expect(r2.error, AiErrorKind.badResponse);
      expect(r2.message, contains('model not exist'));
      expect(r2.message, contains('Base URL'));
    });

    test('正式对话遇空内容且 finish_reason=length 时给出可读提示（连接测试除外）', () async {
      adapter.respond((opts) => _jsonResp(opts, 200, {
            'choices': [
              {'finish_reason': 'length', 'message': {'content': '', 'reasoning_content': ''}}
            ],
          }));
      await expectLater(
        client.chat(cfg(), const [AiChatMessage('user', 'hi')], maxTokens: 4),
        throwsA(isA<AiException>().having((e) => e.message, 'message', contains('空内容'))),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 2) 今日流加载更多 + 画像补充信息
  // ---------------------------------------------------------------------------
  group('v0.5 服务层（内存 SQLite）', () {
    late AppDatabase db;
    late AppServices svc;

    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      svc = AppServices(db: db, keyStore: MemoryKeyStore(), aiRetryBaseDelay: const Duration(milliseconds: 1));
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> addSub(String url) =>
        db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(url: url, title: Value('源$url')));

    Future<int> addArticle(int subId, String key, {required String title, String? plainText, String topics = '{}', String depth = DepthTag.analysis}) {
      return db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: subId,
            externalId: 'ext-$key',
            title: title,
            url: 'https://example.com/posts/$key',
            plainTextCache: Value(plainText ?? '这是一段普通的正文内容，用来测试。'),
            topics: Value(topics),
            depthTag: Value(depth),
            status: const Value(ArticleStatus.scored),
          ));
    }

    test('加载更多：10 → 20 → 30 → 40，条目不重复、位置连续，超过每日上限返回 exhausted', () async {
      // 8 个来源 × 5 篇 = 40 篇；6 个领域 Lv.2，分析文 → 都在复习区，够得着
      final domIds = <int>[];
      for (var d = 1; d <= 6; d++) {
        domIds.add(await db.into(db.domains).insert(DomainsCompanion.insert(
              name: '领域$d',
              source: const Value('问卷'),
              waterLevel: const Value(2),
              createdAt: Value(DateTime(2026, 12, 1)),
              levelUpdatedAt: Value(DateTime(2026, 12, 1)),
            )));
      }
      for (var s = 1; s <= 8; s++) {
        final sub = await addSub('https://example.com/$s.xml');
        for (var k = 1; k <= 5; k++) {
          final idx = (s + k) % 6;
          await addArticle(sub, 's${s}k$k', title: '领域${idx + 1}的普通分析文章 $s-$k', topics: '{"${domIds[idx]}": 0.6}', depth: DepthTag.analysis);
        }
      }
      final first = await svc.recommend.ensureTodayPicks(now: now);
      expect(first, RuleConstants.dailyPickLimit);

      final r1 = await svc.recommend.loadMoreTodayPicks(now: now);
      expect(r1.added, 10);
      expect(r1.total, 20);
      expect(r1.exhausted, isFalse);

      final r2 = await svc.recommend.loadMoreTodayPicks(now: now);
      expect(r2.total, 30);
      var guard = 0;
      ({int added, int total, bool exhausted}) last = r2;
      while (guard < 10) {
        last = await svc.recommend.loadMoreTodayPicks(now: now);
        guard++;
        if (last.added == 0 || last.exhausted) break;
      }
      expect(last.total, greaterThanOrEqualTo(35), reason: '一天内可以一路加载到接近 40 条');
      expect(last.total, lessThanOrEqualTo(RuleConstants.dailyPickHardLimit));
      expect(last.exhausted, isTrue);
      final again = await svc.recommend.loadMoreTodayPicks(now: now);
      expect(again.added, 0, reason: '到底后再拉不会新增');
      expect(again.total, last.total);

      final picks = await (db.select(db.dailyPicks)..orderBy([(t) => OrderingTerm(expression: t.position)])).get();
      expect(picks.length, last.total);
      expect(picks.map((p) => p.articleId).toSet().length, picks.length, reason: '不允许重复推荐同一篇');
      expect(picks.map((p) => p.position).toList(), [for (var i = 1; i <= picks.length; i++) i], reason: '位置连续，前端顺序稳定');
      expect(picks.every((p) => p.status == PickStatus.pending), isTrue);
      final arts = await db.select(db.articles).get();
      expect(arts.where((a) => a.status == ArticleStatus.selectedToday).length, picks.length);
    });

    test('文章不够时不硬凑：加载更多返回 added=0、exhausted=true', () async {
      final sub = await addSub('https://example.com/one.xml');
      await db.into(db.domains).insert(DomainsCompanion.insert(name: '领域1', source: const Value('问卷'), waterLevel: const Value(2), createdAt: Value(DateTime(2026, 12, 1))));
      for (var k = 1; k <= 3; k++) {
        await addArticle(sub, 'k$k', title: '普通文章 $k', topics: '{"1": 0.6}', depth: DepthTag.news);
      }
      final first = await svc.recommend.ensureTodayPicks(now: now);
      expect(first, 3);
      final r = await svc.recommend.loadMoreTodayPicks(now: now);
      expect(r.added, 0);
      expect(r.total, 3, reason: '只有 3 篇就只推 3 篇，不重复凑数');
      expect(r.exhausted, isTrue);
    });

    test('画像补充信息：保存后读回；职位 / 期望参与目标理解与推荐理由（没写目标也能生效）', () async {
      await svc.profile.saveProfile(
        stage: '在职',
        goal: '',
        dislikes: const [],
        depthPref: DepthTag.analysis,
        knownDomains: const [],
        extra: {
          'role': '产品经理',
          'situation': '刚接手一个 To B 产品，团队 3 人',
          'expectation': '半年内做出稳定副业收入',
          'projects': '在做公司内部的数据看板；业余写公众号',
        },
      );
      final pv = await svc.profile.getProfileView();
      expect(pv.role, '产品经理');
      expect(pv.expectation, '半年内做出稳定副业收入');
      expect(pv.projects, contains('公众号'));
      expect(pv.isEmpty, isFalse);
      expect(pv.goalLabel, '半年内做出稳定副业收入', reason: '没写目标时，理由引用最靠前的期望');
      expect(pv.intentText, contains('产品经理'));
      expect(pv.intentText, contains('副业'));

      // 目标句为空，仅靠补充信息：副业文与产品文都应命中并加分
      final sub = await addSub('https://example.com/p.xml');
      final domainId = await db.into(db.domains).insert(DomainsCompanion.insert(name: '职场', source: const Value('问卷'), waterLevel: const Value(2), createdAt: Value(DateTime(2026, 12, 1))));
      final money = 'money';
      final product = 'product';
      final random = 'random';
      await addArticle(sub, money, title: '下班后做副业：普通人如何稳定变现', topics: '{"$domainId": 0.5}', depth: DepthTag.news);
      await addArticle(sub, product, title: '产品经理如何做用户增长与需求分析', topics: '{"$domainId": 0.5}', depth: DepthTag.news);
      await addArticle(sub, random, title: '周末城市漫步指南', topics: '{"$domainId": 0.5}', depth: DepthTag.news);
      final rows = await db.select(db.articles).get();
      Article rowByKey(String k) => rows.firstWhere((a) => a.externalId == 'ext-$k');

      final p = const ProfileView(stage: '在职', goal: '', role: '产品经理', expectation: '半年内做出稳定副业收入', projects: '在做公司内部的数据看板；业余写公众号');
      final domains = [DomainView(id: domainId, name: '职场', waterLevel: 2, createdAt: DateTime(2026, 12, 1))];
      ArticleView viewOf(Article a) => ArticleView(id: a.id, subscriptionId: a.subscriptionId, sourceTitle: '源', title: a.title, plainText: a.plainTextCache, topics: decodeTopics(a.topics), depthTag: a.depthTag, fetchedAt: now, status: ArticleStatus.scored, skipCount: 0);
      final mvMoney = viewOf(rowByKey(money));
      final asMoney = assessArticle(mvMoney, p, domains, now: now);
      final asProduct = assessArticle(viewOf(rowByKey(product)), p, domains, now: now);
      final asRandom = assessArticle(viewOf(rowByKey(random)), p, domains, now: now);
      expect(asMoney.goalScore, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
      expect(asProduct.goalScore, greaterThanOrEqualTo(RuleConstants.goalOverrideThreshold));
      expect(asRandom.goalScore, lessThan(0.1));
      expect(heuristicReason(mvMoney, asMoney, p), contains('结合你的画像「半年内做出稳定副业收'));
      expect(asMoney.score, greaterThan(asRandom.score + 10));

      // 语义锚点文本包含目标 + 期望 + 项目
      expect(p.semanticGoalText, contains('半年内做出稳定副业收入'));
      expect(p.semanticGoalText, contains('公众号'));
    });

    test('信源矩阵 v0.6 S1：11 个首启内置 + 67 个可选 = 78 个，URL 全不重复，覆盖 14+ 品类', () {
      final builtin = kBuiltinFeeds;
      final optional = kFeedPresets.where((f) => !f.builtin).toList();
      expect(builtin.length, 11);
      expect(optional.length, 67);
      expect(kFeedPresets.length, 78);
      final urls = kFeedPresets.map((f) => f.url).toSet();
      expect(urls.length, kFeedPresets.length, reason: '内置 / 可选之间也不能有重复 URL');
      final cats = kFeedPresets.map((f) => f.category).toSet();
      expect(cats.length, greaterThanOrEqualTo(14));
      expect(cats, containsAll(['综合新闻', '财经', '社会', '体育', '生活方式', '健康医学', '教育学习', '影视娱乐', '汽车出行', '心理成长', '产品与职场', '科学科普', '商业科技', '文化读书']));
      // S1 后：中新网 / 英文源压回可选；中文深度源顶进首启
      expect(builtin.map((f) => f.title), containsAll(['中国新闻网', '中新网财经', '界面新闻', '华尔街见闻', '虎嗅', '钛媒体', '量子位', '少数派', '阮一峰的网络日志', 'InfoQ 中文']));
      expect(optional.map((f) => f.title), containsAll(['中新网国际', '中新网国内', '中新网社会', '中新网体育', '东方财富', 'NPR News', 'Lifehacker', 'Apartment Therapy']));
    });

    test('画像补充信息字段过长会被截断到 300 字；skipOnboarding 会清空', () async {
      final long = '字' * 500;
      await svc.profile.saveProfile(stage: '', goal: '', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const [], extra: {'role': long, 'situation': '', 'expectation': '', 'projects': ''});
      final pv = await svc.profile.getProfileView();
      expect(pv.role.length, 300);
      await svc.profile.skipOnboarding();
      final cleared = await svc.profile.getProfileView();
      expect(cleared.role, isEmpty);
      expect(cleared.isEmpty, isTrue);
    });
  });
}

// -----------------------------------------------------------------------------
// 假 HTTP 适配器：不联网，按规则返回响应并记录请求
// -----------------------------------------------------------------------------
class _FakeAdapter implements HttpClientAdapter {
  late ResponseBody Function(RequestOptions) _handler;
  final List<({Uri uri, Map<String, dynamic> body, Map<String, dynamic> headers})> requests = [];

  void respond(ResponseBody Function(RequestOptions) h) => _handler = h;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    Map<String, dynamic> body = {};
    final data = options.data;
    if (data is Map) {
      body = Map<String, dynamic>.from(data);
    } else if (data is String) {
      try {
        body = Map<String, dynamic>.from(jsonDecode(data) as Map);
      } catch (_) {}
    }
    requests.add((uri: options.uri, body: body, headers: Map<String, dynamic>.from(options.headers)));
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResp(RequestOptions opts, int status, Map<String, dynamic> body) => _textResp(opts, status, jsonEncode(body), 'application/json');

ResponseBody _textResp(RequestOptions opts, int status, String body, String contentType) =>
    ResponseBody.fromString(body, status, headers: {
      Headers.contentTypeHeader: [contentType],
    });