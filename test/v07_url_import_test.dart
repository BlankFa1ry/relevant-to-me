import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/recommendation.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/services/url_import_service.dart';

/// 本地假 HTTP 适配器：不发任何真实网络请求
class _FakeAdapter implements HttpClientAdapter {
  final Map<String, _FakeResp> routes;
  _FakeAdapter(this.routes);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final r = routes[options.uri.toString()];
    if (r == null) {
      throw DioException(requestOptions: options, type: DioExceptionType.connectionError, message: 'no route');
    }
    return ResponseBody.fromString(
      r.body,
      r.status,
      headers: {
        Headers.contentTypeHeader: [_FakeResp.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeResp {
  final String body;
  final int status;
  static const contentType = 'text/html; charset=utf-8';
  const _FakeResp(this.body, this.status);
}

String _page(String title, String body) => '''<!doctype html><html><head>
<meta charset="utf-8"><title>$title - 示例站</title><meta property="og:title" content="$title">
<meta name="author" content="测试作者"><meta property="article:published_time" content="2026-12-20T08:00:00+08:00">
<script>window.evil = 1;</script><style>.x{color:red}</style></head>
<body><nav>首页 导航 广告</nav>
<article><h1>$title</h1>$body<script>alert('x')</script><form>搜索</form></article>
<footer>版权 页脚</footer></body></html>''';

void main() {
  late AppDatabase db;
  late AppServices svc;

  setUp(() async {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    svc = AppServices(db: db, keyStore: MemoryKeyStore());
  });

  tearDown(() async {
    db.close();
  });

  UrlImportService makeSvc(Map<String, _FakeResp> routes) {
    final dio = Dio(BaseOptions(validateStatus: (_) => true));
    dio.httpClientAdapter = _FakeAdapter(routes);
    return UrlImportService(db: db, articles: svc.articles, kv: svc.kv, analytics: svc.analytics, recommend: svc.recommend, dio: dio);
  }

  test('1) 合法链接解析入库：来源=用户带入，与 RSS 同库（articles），可被搜索/导出', () async {
    final body = '<p>${'人工智能正在改变知识工作者的阅读方式。' * 30}</p><p>第二段正文内容。</p>';
    final svc2 = makeSvc({'https://example.com/a1': _FakeResp(_page('一篇好文章', body), 200)});
    final r = await svc2.importUrl('  https://example.com/a1#frag  ');
    expect(r.ok, isTrue, reason: r.error);
    expect(r.articleId, greaterThan(0));
    expect(r.title, '一篇好文章');
    final row = await db.select(db.articles).getSingle();
    expect(row.id, r.articleId);
    expect(row.subscriptionId, kUserImportSubscriptionId);
    expect(row.url, 'https://example.com/a1');
    expect(row.title, '一篇好文章');
    expect(row.status, anyOf(ArticleStatus.scored, ArticleStatus.delivered));
    expect(row.author, '测试作者');
    expect(row.publishedAt, isNotNull);
    expect(row.plainTextCache, contains('人工智能正在改变'));
    expect(row.plainTextCache, isNot(contains('alert(')));
    expect(row.contentHtmlCache, contains('第二段正文内容'));
    expect(row.contentHtmlCache, isNot(contains('<script')));
    expect(row.contentHtmlCache, isNot(contains('<nav')));
    expect(displaySourceTitle(row.subscriptionId, const {}), '用户带入');
    expect(decodeTopics(row.topics), isA<Map<int, double>>());
    final logs = await db.select(db.analyticsLocal).get();
    expect(logs.any((l) => l.event == 'url_import'), isTrue);
  });

  test('2) 非 http(s) 拒绝：javascript: / file:// / 空串 都不发请求、不入库', () async {
    final svc2 = makeSvc(const {});
    for (final bad in ['javascript:alert(1)', 'file:///etc/passwd', 'ftp://example.com/a', 'not a url', '']) {
      final r = await svc2.importUrl(bad);
      expect(r.ok, isFalse, reason: bad);
      expect(r.error, contains('只支持 http(s)'));
      expect(r.canOpenInBrowser, isFalse);
    }
    expect(await db.select(db.articles).get(), isEmpty);
  });

  test('3) 失败不写 read_success：401/403 停止、错误明确、不产生文章与水位证据', () async {
    final svc2 = makeSvc({
      'https://example.com/401': const _FakeResp('need login', 401),
      'https://example.com/403': const _FakeResp('forbidden', 403),
      'https://example.com/500': const _FakeResp('boom', 500),
    });
    final r401 = await svc2.importUrl('https://example.com/401');
    expect(r401.ok, isFalse);
    expect(r401.error, contains('401'));
    expect(r401.error, contains('不绕过登录'));
    expect(r401.canOpenInBrowser, isTrue);
    final r403 = await svc2.importUrl('https://example.com/403');
    expect(r403.ok, isFalse);
    final r500 = await svc2.importUrl('https://example.com/500');
    expect(r500.ok, isFalse);
    expect(await db.select(db.articles).get(), isEmpty);
    final logs = await db.select(db.waterLevelLogs).get();
    expect(logs.where((l) => l.triggerType == TriggerType.readSuccess), isEmpty);
    expect(await (db.select(db.dailyPicks)).get(), isEmpty);
  });

  test('4) 重复链接不重复入库：第二次直接返回已有文章', () async {
    final body = '<p>${'重复链接去重测试正文。' * 30}</p>';
    final svc2 = makeSvc({'https://example.com/dup': _FakeResp(_page('去重文章', body), 200)});
    final r1 = await svc2.importUrl('https://example.com/dup');
    final r2 = await svc2.importUrl('https://example.com/dup#section-2');
    expect(r1.ok, isTrue);
    expect(r2.ok, isTrue);
    expect(r2.articleId, r1.articleId);
    expect((await db.select(db.articles).get()).length, 1);
  });

  test('5) 同库参与 ZPD 评估：太远不进今日精选，水位涨到够得着后成为候选', () async {
    final domainId = await db.into(db.domains).insert(DomainsCompanion.insert(
          name: '人工智能',
          source: const Value('用户手动'),
          waterLevel: const Value(2),
        ));
    final longBody = '<p>${'人工智能与机器学习正在重塑内容行业，这篇长文讨论其中的方法与实践。' * 90}</p>';
    final svc2 = makeSvc({'https://example.com/ai-long': _FakeResp(_page('人工智能深度长文', longBody), 200)});
    final r = await svc2.importUrl('https://example.com/ai-long');
    expect(r.ok, isTrue, reason: r.error);
    final row = await (db.select(db.articles)..where((t) => t.id.equals(r.articleId!))).getSingle();
    expect(row.depthTag, DepthTag.longform);
    final topics = decodeTopics(row.topics);
    expect(topics[domainId], isNotNull);
    final required = requiredLevelFor(row.depthTag, (topics[domainId] as num).toDouble());
    expect(required, greaterThan(3)); // 水位 2 时属于「太远」
    expect(zoneFor(required, 2), CooldownZone.far);

    // 水位 2：不进今日精选，也不写挑战 / 冷却后门
    await svc.recommend.ensureTodayPicks(now: DateTime(2026, 12, 27, 9));
    var picks = await db.select(db.dailyPicks).get();
    expect(picks.any((p) => p.articleId == r.articleId), isFalse);

    // 水位涨到够得着（required - 1）：冷却池按水位激活后可以进精选
    await (db.update(db.domains)..where((t) => t.id.equals(domainId))).write(DomainsCompanion(waterLevel: Value(required - 1)));
    await svc.cooldown.processActivations(now: DateTime(2027, 1, 20));
    await (db.delete(db.dailyPicks)).go();
    await svc.recommend.ensureTodayPicks(now: DateTime(2027, 1, 20, 9));
    picks = await db.select(db.dailyPicks).get();
    expect(picks.any((p) => p.articleId == r.articleId), isTrue);
    final pick = picks.firstWhere((p) => p.articleId == r.articleId);
    expect(pick.waterMark, WaterMark.reach);
    expect(pick.reasonText, contains('用户带入'));
  });

  test('6) 用户带入同水位内排序高于外部源，但不放宽 ZPD', () async {
    final domain = DomainView(id: 1, name: '人工智能', waterLevel: 2, createdAt: DateTime(2026, 12, 1));
    final domains = [domain];
    const profile = ProfileView(depthPref: DepthTag.analysis);
    final external = ArticleView(
      id: 1,
      subscriptionId: 9,
      sourceTitle: '某外部源',
      title: '外部文章',
      plainText: '人工智能 内容',
      topics: const {1: 0.8},
      depthTag: DepthTag.analysis,
      fetchedAt: DateTime(2026, 12, 27),
      sourceWeight: 1.0,
    );
    final imported = ArticleView(
      id: 2,
      subscriptionId: kUserImportSubscriptionId,
      sourceTitle: kUserImportSourceTitle,
      title: '你贴的文章',
      plainText: '人工智能 内容',
      topics: const {1: 0.8},
      depthTag: DepthTag.analysis,
      fetchedAt: DateTime(2026, 12, 27),
      sourceWeight: 1.0,
    );
    final farImported = ArticleView(
      id: 3,
      subscriptionId: kUserImportSubscriptionId,
      sourceTitle: kUserImportSourceTitle,
      title: '你贴的太远文章',
      plainText: '人工智能 内容',
      topics: const {1: 0.8},
      depthTag: DepthTag.longform,
      fetchedAt: DateTime(2026, 12, 27),
    );
    final a = assessArticle(external, profile, domains);
    final b = assessArticle(imported, profile, domains);
    final c = assessArticle(farImported, profile, domains);
    expect(a.zone, b.zone);
    expect(b.score, greaterThan(a.score));
    expect(c.zone, CooldownZone.far, reason: '用户带入也不能越级放行 far');
  });

  test('7) H2 存入成功不写读完 / 水位证据；进「沉淀→收藏」，可搜索可高亮', () async {
    final body = '<p>${'把读过的好文章存进本地，可搜索可高亮可记笔记。' * 40}</p><p>H2_SEARCH_MARKER 段落。</p>';
    final svc2 = makeSvc({'https://example.com/archive': _FakeResp(_page('存进来的好文章', body), 200)});
    final r = await svc2.importUrl('https://example.com/archive');
    expect(r.ok, isTrue, reason: r.error);
    final row = await (db.select(db.articles)..where((t) => t.id.equals(r.articleId!))).getSingle();
    // 收藏里有它 → 沉淀可见
    expect(row.favoritedAt, isNotNull);
    // 没有读完 / 水位证据（今日精选可照常生成，但不算读完）
    expect(await db.select(db.waterLevelLogs).get(), isEmpty);
    final doneKeys = await (db.select(db.appStates)..where((t) => t.key.equals(StateKeys.readDone(row.id)))).get();
    expect(doneKeys, isEmpty);
    expect(row.readAt, isNull);
    // 搜索：标题 / 正文均可命中
    final kw = row.plainTextCache!.contains('H2_SEARCH_MARKER');
    expect(row.title.contains('好文章') && kw, isTrue);
    // 高亮 + 笔记可用（真实 offsets）
    final hl = await svc.articles.addHighlight(articleId: row.id, quote: row.title, offsetStart: 0, offsetEnd: row.title.length);
    expect(hl, isNull); // 仅高亮不写水位证据；但记录已保存
    final notes = await db.select(db.userNotes).get();
    expect(notes.any((n) => n.articleId == row.id && n.quoteText == row.title && n.offsetEnd == row.title.length), isTrue);
  });

  test('8) H2 兜底：只存链接 + 一句话备注，不抓取；标题/URL/备注/来源=用户带入，后续可补正文', () async {
    final svc2 = makeSvc({'https://example.com/403': const _FakeResp('forbidden', 403)});
    final bad = await svc2.importUrl('https://example.com/403');
    expect(bad.ok, isFalse);
    // 非法链接拒绝
    final invalid = await svc2.saveLinkOnly('javascript:alert(1)', title: 'x', note: 'y');
    expect(invalid.ok, isFalse);
    expect(invalid.error, contains('只支持 http(s)'));
    final r = await svc2.saveLinkOnly(
      'https://example.com/403#frag',
      title: '一篇需要登录的好文章',
      note: '先留着，周末补正文',
      now: DateTime(2026, 12, 29, 10),
    );
    expect(r.ok, isTrue);
    final row = await (db.select(db.articles)..where((t) => t.id.equals(r.articleId!))).getSingle();
    expect(row.title, '一篇需要登录的好文章');
    expect(row.url, 'https://example.com/403');
    expect(row.summary, '先留着，周末补正文');
    expect(row.plainTextCache, '先留着，周末补正文');
    expect(row.subscriptionId, kUserImportSubscriptionId);
    expect(row.favoritedAt, isNotNull);
    expect(row.depthTag, DepthTag.news);
    expect(await db.select(db.waterLevelLogs).get(), isEmpty, reason: '只存链接不写水位证据');
    expect(await db.select(db.dailyPicks).get(), isEmpty);
    // 仅传 URL 时标题兜底为域名
    final r2 = await svc2.saveLinkOnly('https://second.example.com/x');
    expect(r2.ok, isTrue);
    final row2 = await (db.select(db.articles)..where((t) => t.id.equals(r2.articleId!))).getSingle();
    expect(row2.title, 'second.example.com');
    // 重复链接幂等
    final r3 = await svc2.saveLinkOnly('https://example.com/403');
    expect(r3.articleId, row.id);
  });
}