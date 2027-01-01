import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/feed_parser.dart';
import '../domain/feed_health.dart';
import '../domain/text_utils.dart';

class FeedServiceException implements Exception {
  final String message;
  const FeedServiceException(this.message);

  @override
  String toString() => message;
}

class FeedError {
  final String title;
  final String url;
  final String message;
  const FeedError(this.title, this.url, this.message);
}

class RefreshOutcome {
  int feedsAttempted = 0;
  int feedsSucceeded = 0;
  int newArticles = 0;
  final List<FeedError> errors = [];

  bool get hasErrors => errors.isNotEmpty;

  String get summary {
    if (feedsAttempted == 0) return '没有启用中的订阅';
    if (errors.isEmpty) return '刷新完成：$feedsSucceeded 个订阅，新增 $newArticles 篇';
    return '刷新完成：成功 $feedsSucceeded / $feedsAttempted，新增 $newArticles 篇；失败 ${errors.length} 个（${errors.first.message}）';
  }
}

/// RSS / Atom / JSON Feed 抓取与入库。
/// 网络仅访问用户订阅的地址，不带任何身份信息。
class FeedService {
  final AppDatabase db;
  final Dio dio;

  FeedService(this.db, {Dio? dio})
      : dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 20),
              headers: {
                'User-Agent': 'RelevantToMe/0.3 (private RSS reader)',
                'Accept': 'application/rss+xml, application/atom+xml, application/feed+json, application/xml, text/xml, application/json, */*;q=0.5',
              },
            ));

  static const int _maxItemsPerFetch = 40;

  /// 规范化用户输入的订阅地址
  static String normalizeUrl(String input) {
    var s = input.trim();
    if (s.isEmpty) return '';
    if (s.startsWith('feed://')) s = 'https://${s.substring(7)}';
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(s)) {
      if (s.startsWith('//')) {
        s = 'https:$s';
      } else {
        s = 'https://$s';
      }
    }
    final uri = Uri.tryParse(s);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) return '';
    return uri.removeFragment().toString();
  }

  static String fallbackTitle(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    return uri.host.replaceFirst(RegExp(r'^www\.'), '');
  }

  Future<List<Subscription>> listSubscriptions() {
    return (db.select(db.subscriptions)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  /// 新增订阅：立即抓取一次做校验，失败不入库。
  Future<Subscription> addSubscription(String rawUrl, {String? title, String group = '未分组', bool fetchNow = true}) async {
    final url = normalizeUrl(rawUrl);
    if (url.isEmpty) throw const FeedServiceException('请输入有效的网址（http/https）');
    final existing = await (db.select(db.subscriptions)..where((t) => t.url.equals(url))).getSingleOrNull();
    if (existing != null) throw const FeedServiceException('已经订阅过这个地址了');

    final id = await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
          url: url,
          title: Value((title ?? '').trim().isEmpty ? fallbackTitle(url) : title!.trim()),
          type: const Value('rss'),
          groupName: Value(group.trim().isEmpty ? '未分组' : group.trim()),
        ));
    var sub = await _get(id);
    if (!fetchNow) return sub;
    try {
      await _fetchInto(sub);
      sub = await _get(id);
      if (title != null && title.trim().isNotEmpty) {
        await (db.update(db.subscriptions)..where((t) => t.id.equals(id))).write(SubscriptionsCompanion(title: Value(title.trim())));
        sub = await _get(id);
      }
      return sub;
    } catch (e) {
      // 校验失败则回滚
      await hardDeleteSubscription(id);
      throw FeedServiceException(e is FeedServiceException ? e.message : _describeError(e));
    }
  }

  /// 写入内置默认订阅源（只入库、不抓取）。已存在同地址的跳过，返回新增条数。
  /// 用于首次启动「开箱即有内容」：由 [AppServices.ensureDefaultsSeeded] 统一调度。
  Future<int> seedDefaultSubscriptions() async {
    var added = 0;
    final now = DateTime.now();
    for (final p in kBuiltinFeeds) {
      final url = normalizeUrl(p.url);
      if (url.isEmpty) continue;
      final exists = await (db.select(db.subscriptions)..where((t) => t.url.equals(url))).getSingleOrNull();
      if (exists != null) continue;
      await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
            url: url,
            title: Value(p.title),
            type: const Value('rss'),
            groupName: Value(p.category),
            createdAt: Value(now),
          ));
      added++;
    }
    return added;
  }

  Future<Subscription> _get(int id) => (db.select(db.subscriptions)..where((t) => t.id.equals(id))).getSingle();

  Future<void> updateMeta(int id, {String? title, String? group, bool? enabled}) async {
    await (db.update(db.subscriptions)..where((t) => t.id.equals(id))).write(SubscriptionsCompanion(
      title: title == null ? const Value.absent() : Value(title.trim()),
      groupName: group == null ? const Value.absent() : Value(group.trim().isEmpty ? '未分组' : group.trim()),
      enabled: enabled == null ? const Value.absent() : Value(enabled),
    ));
  }

  Future<void> setEnabled(int id, bool enabled) async {
    await (db.update(db.subscriptions)..where((t) => t.id.equals(id))).write(SubscriptionsCompanion(enabled: Value(enabled)));
  }

  /// 删除订阅及其文章、笔记、精选记录、冷却项、AI 缓存
  Future<void> hardDeleteSubscription(int id) async {
    await db.transaction(() async {
      final arts = await (db.select(db.articles)..where((t) => t.subscriptionId.equals(id))).get();
      final artIds = arts.map((e) => e.id).toList();
      if (artIds.isNotEmpty) {
        await (db.delete(db.userNotes)..where((t) => t.articleId.isIn(artIds))).go();
        await (db.delete(db.dailyPicks)..where((t) => t.articleId.isIn(artIds))).go();
        await (db.delete(db.cooldownItems)..where((t) => t.articleId.isIn(artIds))).go();
        await (db.delete(db.aiArtifacts)..where((t) => t.entityKey.isIn(artIds.map((e) => '$e').toList()))).go();
        await (db.delete(db.articleEmbeddings)..where((t) => t.articleId.isIn(artIds))).go();
        // v0.8.0：删除未完成的路线文章步骤，避免路线里留下打不开、永远完不成的死步骤。
        await (db.delete(db.pathSteps)..where((t) => t.articleId.isIn(artIds) & t.done.equals(false))).go();
        await (db.delete(db.articles)..where((t) => t.id.isIn(artIds))).go();
      }
      await (db.delete(db.subscriptions)..where((t) => t.id.equals(id))).go();
    });
  }

  /// 并发抓取全部启用的订阅（v0.3：不再串行，首启/刷新更快）。
/// [onFeedDone] 每完成一个源回调一次（传入的是累计的 [outcome] 快照），供「边抓边出精选」使用。
  Future<RefreshOutcome> refreshAll({
    void Function(int done, int total, String title)? onProgress,
    void Function(RefreshOutcome outcome)? onFeedDone,
    int concurrency = 4,
  }) async {
    final subs = await listSubscriptions();
    final enabled = subs.where((s) => s.enabled).toList();
    final outcome = RefreshOutcome();
    if (enabled.isEmpty) return outcome;
    var next = 0;
    var done = 0;
    final workers = concurrency.clamp(1, enabled.length);
    Future<void> worker() async {
      while (true) {
        final idx = next++;
        if (idx >= enabled.length) return;
        final s = enabled[idx];
        outcome.feedsAttempted++;
        try {
          final n = await _fetchInto(s);
          outcome.feedsSucceeded++;
          outcome.newArticles += n;
        } catch (e) {
          outcome.errors.add(FeedError(s.title, s.url, _describeError(e)));
        }
        done++;
        onProgress?.call(done, enabled.length, s.title);
        onFeedDone?.call(outcome);
      }
    }

    await Future.wait([for (var i = 0; i < workers; i++) worker()]);
    return outcome;
  }

  Future<RefreshOutcome> refreshOne(int subscriptionId) async {
    final sub = await _get(subscriptionId);
    final outcome = RefreshOutcome()..feedsAttempted = 1;
    try {
      outcome.newArticles = await _fetchInto(sub);
      outcome.feedsSucceeded = 1;
    } catch (e) {
      outcome.errors.add(FeedError(sub.title, sub.url, _describeError(e)));
    }
    return outcome;
  }

  /// 抓取单个订阅并入库，返回新增文章数。失败时更新 errorCount / lastError 并抛出异常。
  Future<int> _fetchInto(Subscription sub) async {
    try {
      final newCount = await _doFetch(sub);
      final now = DateTime.now();
      await (db.update(db.subscriptions)..where((t) => t.id.equals(sub.id))).write(SubscriptionsCompanion(
        lastFetchAt: Value(now),
        errorCount: const Value(0),
        lastError: const Value(null),
      ));
      // v0.6 S2：记录「最近成功时间」（放在 app_states，不改表结构）
      await db.into(db.appStates).insertOnConflictUpdate(AppStatesCompanion.insert(
            key: StateKeys.feedLastSuccess(sub.id),
            value: now.toIso8601String(),
            updatedAt: Value(now),
          ));
      return newCount;
    } catch (e) {
      final msg = _describeError(e);
      await (db.update(db.subscriptions)..where((t) => t.id.equals(sub.id))).write(SubscriptionsCompanion(
        lastFetchAt: Value(DateTime.now()),
        errorCount: Value(sub.errorCount + 1),
        lastError: Value(msg),
      ));
      rethrow;
    }
  }

  Future<int> _doFetch(Subscription sub) async {
    final fresh = await _get(sub.id);
    final uri = Uri.parse(fresh.url);
    final headers = <String, String>{};
    if (fresh.etag != null && fresh.etag!.isNotEmpty) headers['If-None-Match'] = fresh.etag!;
    if (fresh.lastModified != null && fresh.lastModified!.isNotEmpty) headers['If-Modified-Since'] = fresh.lastModified!;

    final Response<String> res;
    try {
      res = await retryWithBackoff<Response<String>>(
        (attempt) => dio.getUri<String>(
          uri,
          options: Options(
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
            headers: headers,
            followRedirects: true,
            maxRedirects: 5,
          ),
        ),
        maxAttempts: 3,
        baseDelay: const Duration(milliseconds: 700),
        shouldRetry: (e) {
          if (e is DioException) {
            if (e.type == DioExceptionType.badResponse) {
              final code = e.response?.statusCode ?? 0;
              return code >= 500;
            }
            return e.type != DioExceptionType.badCertificate;
          }
          return true;
        },
      );
    } catch (e) {
      throw FeedServiceException(_describeError(e));
    }

    final status = res.statusCode ?? 0;
    if (status == 304) {
      // 未变更
      await (db.update(db.subscriptions)..where((t) => t.id.equals(fresh.id))).write(SubscriptionsCompanion(
        lastFetchAt: Value(DateTime.now()),
      ));
      return 0;
    }
    if (status < 200 || status >= 300) {
      throw FeedServiceException(_httpMessage(status));
    }
    final body = res.data ?? '';
    final trimmed = body.trimLeft();
    if (trimmed.toLowerCase().startsWith('<!doctype html') || trimmed.toLowerCase().startsWith('<html')) {
      throw const FeedServiceException('这个地址返回的是网页而不是订阅源');
    }
    final ParsedFeed feed;
    try {
      feed = parseFeed(body, contentType: res.headers.value('content-type'));
    } on FeedParseException catch (e) {
      throw FeedServiceException(e.message);
    }

    // 标题：仅在用户未自定义（为空或等于域名占位）时自动填
    final shouldFillTitle = fresh.title.trim().isEmpty || fresh.title == fallbackTitle(fresh.url);
    await (db.update(db.subscriptions)..where((t) => t.id.equals(fresh.id))).write(SubscriptionsCompanion(
      title: Value(shouldFillTitle && feed.title.isNotEmpty ? _clip(feed.title, 60) : fresh.title),
      type: Value(feed.type.wire),
      etag: Value(res.headers.value('etag')),
      lastModified: Value(res.headers.value('last-modified')),
    ));

    // v0.6.0 F7：识别「纯跳转摘要源」（条目只有「点击查看原文」链接，源本身不给正文），写入状态键
    final summaryOnly = looksLikeSummaryOnlyFeed(feed.items.map((e) => e.contentHtml));
    await db.into(db.appStates).insertOnConflictUpdate(AppStatesCompanion.insert(
          key: StateKeys.feedSummaryOnly(fresh.id),
          value: summaryOnly ? '1' : '0',
          updatedAt: Value(DateTime.now()),
        ));

    // 排序：新发布的在前，无日期的按原顺序靠后
    final indexed = feed.items.asMap().entries.toList();
    indexed.sort((a, b) {
      final da = a.value.publishedAt;
      final db_ = b.value.publishedAt;
      if (da == null && db_ == null) return a.key.compareTo(b.key);
      if (da == null) return 1;
      if (db_ == null) return -1;
      return db_.compareTo(da);
    });
    final items = indexed.map((e) => e.value).take(_maxItemsPerFetch).toList();

    var newCount = 0;
    final now = DateTime.now();
    for (final item in items) {
      final url = _normalizeArticleUrl(item.url);
      if (url.isEmpty) continue;
      final exists = await (db.select(db.articles)..where((t) => t.url.equals(url))..limit(1)).getSingleOrNull();
      if (exists != null) continue;
      final html = item.contentHtml;
      var plain = htmlToPlainText(html);
      if (plain.isEmpty) plain = item.title;
      final title = _clip(item.title.isEmpty ? url : htmlToPlainText(item.title).isEmpty ? item.title : htmlToPlainText(item.title), 300);
      final externalId = item.externalId.trim().isEmpty ? md5.convert(utf8.encode(url)).toString() : _clip(item.externalId.trim(), 512);
      await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: fresh.id,
            externalId: externalId,
            title: title,
            url: url,
            author: Value(item.author == null || item.author!.isEmpty ? null : _clip(item.author!, 120)),
            publishedAt: Value(item.publishedAt),
            fetchedAt: Value(now),
            contentHtmlCache: Value(html.length > 200000 ? html.substring(0, 200000) : html),
            plainTextCache: Value(plain.length > 80000 ? plain.substring(0, 80000) : plain),
            depthTag: Value(DepthTag.fromLength(plain.length)),
            status: const Value(ArticleStatus.fetched),
            createdAt: Value(now),
          ));
      newCount++;
    }
    return newCount;
  }

  /// v0.6 S2：计算所有订阅源的健康状态（最近成功时间、连续失败次数、近 30 天文章数、三态）。
  Future<Map<int, FeedHealth>> healthList({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final subs = await listSubscriptions();
    final rows = await db.customSelect(
      'SELECT subscription_id AS sid, COUNT(*) AS c FROM articles WHERE fetched_at >= ? GROUP BY subscription_id',
      variables: [Variable.withDateTime(n.subtract(const Duration(days: 30)))],
      readsFrom: {db.articles},
    ).get();
    final count30 = <int, int>{};
    for (final r in rows) {
      count30[r.read<int>('sid')] = r.read<int>('c');
    }
    final states = await (db.select(db.appStates)..where((t) => t.key.like('feed.%'))).get();
    final lastSuccess = <int, DateTime>{};
    final badCount = <int, int>{};
    final downweighted = <int>{};
    final summaryOnly = <int>{};
    for (final s in states) {
      if (s.key.startsWith('feed.last_success.')) {
        final id = int.tryParse(s.key.substring('feed.last_success.'.length));
        final at = DateTime.tryParse(s.value);
        if (id != null && at != null) lastSuccess[id] = at;
      } else if (s.key.startsWith('feed.source_bad_count.')) {
        final id = int.tryParse(s.key.substring('feed.source_bad_count.'.length));
        final c = int.tryParse(s.value);
        if (id != null && c != null) badCount[id] = c;
      } else if (s.key.startsWith('feed.source_downweighted.')) {
        final id = int.tryParse(s.key.substring('feed.source_downweighted.'.length));
        if (id != null && (s.value == '1' || s.value == 'true')) downweighted.add(id);
      } else if (s.key.startsWith('feed.summary_only.')) {
        final id = int.tryParse(s.key.substring('feed.summary_only.'.length));
        if (id != null && s.value == '1') summaryOnly.add(id);
      }
    }
    return {
      for (final s in subs)
        s.id: computeFeedHealth(
          subscriptionId: s.id,
          lastFetchAt: s.lastFetchAt,
          lastSuccessAt: lastSuccess[s.id],
          errorCount: s.errorCount,
          articles30d: count30[s.id] ?? 0,
          lastError: s.lastError,
          now: n,
          sourceBadCount: badCount[s.id] ?? 0,
          feedbackDownweighted: downweighted.contains(s.id),
          summaryOnly: summaryOnly.contains(s.id),
        ),
    };
  }

  static String _normalizeArticleUrl(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';
    if (s.startsWith('//')) s = 'https:$s';
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(s)) return '';
    final uri = Uri.tryParse(s);
    if (uri == null) return '';
    return uri.removeFragment().toString();
  }

  static String _clip(String s, int max) {
    final t = s.trim();
    if (t.length <= max) return t;
    return t.substring(0, max);
  }

  static String _httpMessage(int status) {
    if (status == 404) return '订阅地址不存在（404）';
    if (status == 401 || status == 403) return '订阅源拒绝访问（$status）';
    if (status == 429) return '订阅源限流（429），稍后再试';
    if (status >= 500) return '订阅源服务器错误（$status）';
    return '订阅源返回异常状态（$status）';
  }

  static String _describeError(Object e) {
    if (e is FeedServiceException) return e.message;
    if (e is DioException) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return '连接超时，请检查网络后重试';
        case DioExceptionType.connectionError:
          return '网络不可达，请检查网络连接';
        case DioExceptionType.badCertificate:
          return 'HTTPS 证书校验失败';
        case DioExceptionType.badResponse:
          return _httpMessage(e.response?.statusCode ?? 0);
        default:
          final err = e.error;
          if (err is SocketException) return '网络不可达，请检查网络连接';
          if (err is HandshakeException) return 'HTTPS 握手失败';
          return '网络请求失败';
      }
    }
    if (e is TimeoutException) return '连接超时，请检查网络后重试';
    if (e is SocketException) return '网络不可达，请检查网络连接';
    final s = e.toString();
    return s.length > 160 ? s.substring(0, 160) : s;
  }
}