import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/text_utils.dart';
import 'analytics_service.dart';
import 'article_service.dart';
import 'key_value.dart';
import 'recommendation_service.dart';

/// 「存一篇好文章」单条结果（v0.6 S3）
class UrlImportResult {
  final String url;
  final bool ok;
  final int? articleId;
  final String? title;
  final String? error;

  /// 失败时是否建议「用浏览器打开」兜底（需要登录 / 拒绝访问 / 解析不到正文等）
  final bool canOpenInBrowser;

  const UrlImportResult({
    required this.url,
    required this.ok,
    this.articleId,
    this.title,
    this.error,
    this.canOpenInBrowser = false,
  });
}

/// 内容供给第二层：用户主动粘贴网页链接 → 本地请求并解析正文 → 作为普通文章入 articles。
///
/// 边界（蓝图 §5.4 / §5.7）：
/// - 只解析**用户主动提供的单条 / 批量链接**，不批量爬站、不镜像网站；
/// - 不绕过登录、验证码、签名；遇到 401 / 403 立即停止并提示；
/// - 只接受 http(s)，拒绝 file:// / javascript: 等；
/// - 不新增依赖、不调用第三方解析服务；解析复用本地 html 包与 [htmlToPlainText]。
class UrlImportService {
  final AppDatabase db;
  final ArticleService articles;
  final KeyValueStore kv;
  final AnalyticsService analytics;
  final RecommendationService? recommend;
  final Dio dio;

  UrlImportService({
    required this.db,
    required this.articles,
    required this.kv,
    required this.analytics,
    this.recommend,
    Dio? dio,
  }) : dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 25),
              followRedirects: true,
              maxRedirects: 5,
              headers: {
                'User-Agent': 'RelevantToMe/0.6 (private reader; user pasted link)',
                'Accept': 'text/html, application/xhtml+xml;q=0.9, */*;q=0.5',
              },
            ));

  /// 合法链接校验：只接受 http / https 且 host 非空
  static String? normalizeHttpUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final uri = Uri.tryParse(s);
    if (uri == null) return null;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    if (uri.host.isEmpty) return null;
    return uri.removeFragment().toString();
  }

  /// 从用户粘贴的文本中拆出多行链接（支持换行 / 空格分隔）
  static List<String> splitLinks(String raw) {
    return raw
        .split(RegExp(r'[\s，,；;]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<List<UrlImportResult>> importMany(String raw) async {
    final links = splitLinks(raw);
    final out = <UrlImportResult>[];
    for (final l in links) {
      out.add(await importUrl(l));
    }
    return out;
  }

  /// 导入单条链接。失败不会写文章、不会写 read_success 等任何水位证据。
  Future<UrlImportResult> importUrl(String raw, {DateTime? now}) async {
    final url = normalizeHttpUrl(raw);
    if (url == null) {
      return UrlImportResult(
        url: raw.trim(),
        ok: false,
        error: '只支持 http(s) 链接：已拒绝这个地址',
      );
    }

    // 重复链接不重复入库：返回已有文章
    final existing = await (db.select(db.articles)..where((t) => t.url.equals(url))).getSingleOrNull();
    if (existing != null) {
      return UrlImportResult(url: url, ok: true, articleId: existing.id, title: existing.title);
    }

    final Response<String> res;
    try {
      res = await dio.getUri<String>(
        Uri.parse(url),
        options: Options(
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
    } on DioException catch (e) {
      return UrlImportResult(url: url, ok: false, error: _describeDio(e), canOpenInBrowser: true);
    } catch (e) {
      return UrlImportResult(url: url, ok: false, error: '网络请求失败：$e', canOpenInBrowser: true);
    }

    final status = res.statusCode ?? 0;
    if (status == 401 || status == 403) {
      return UrlImportResult(
        url: url,
        ok: false,
        error: '该页面需要登录或拒绝访问（$status）。应用不绕过登录 / 验证码，请复制正文或直接用浏览器打开。',
        canOpenInBrowser: true,
      );
    }
    if (status == 404 || status == 410) {
      return UrlImportResult(url: url, ok: false, error: '页面不存在或已删除（$status）', canOpenInBrowser: true);
    }
    if (status == 429) {
      return UrlImportResult(url: url, ok: false, error: '该站点限流（429），请稍后再试', canOpenInBrowser: true);
    }
    if (status < 200 || status >= 300) {
      return UrlImportResult(url: url, ok: false, error: '页面返回异常状态（$status）', canOpenInBrowser: true);
    }

    final htmlText = res.data ?? '';
    if (htmlText.trim().isEmpty) {
      return UrlImportResult(url: url, ok: false, error: '页面内容为空，无法解析正文', canOpenInBrowser: true);
    }
    final contentType = res.headers.value('content-type') ?? '';
    if (contentType.contains('application/pdf') || contentType.contains('image/') || contentType.contains('video/')) {
      return UrlImportResult(url: url, ok: false, error: '链接不是网页正文（$contentType），请用浏览器打开', canOpenInBrowser: true);
    }

    final parsed = parseArticlePage(htmlText, url: url);
    if (parsed == null || parsed.plainText.trim().length < 60) {
      return UrlImportResult(
        url: url,
        ok: false,
        error: '没有识别到可读正文（可能是纯图片 / 需要脚本渲染的页面），请用浏览器打开后复制正文',
        canOpenInBrowser: true,
      );
    }

    final fetchedAt = now ?? DateTime.now();
    // 先确保本地领域已建立 / 词表最新，再按同一套规则标 topics，进入 ZPD 评估
    try {
      await articles.ensureLocalDomains();
    } catch (_) {}
    final domains = await db.select(db.domains).get();
    final probe = Article(
      id: 0,
      subscriptionId: kUserImportSubscriptionId,
      externalId: '',
      title: parsed.title,
      url: url,
      fetchedAt: fetchedAt,
      createdAt: fetchedAt,
      plainTextCache: parsed.plainText,
      depthTag: DepthTag.fromLength(parsed.plainText.length),
      topics: '{}',
      status: ArticleStatus.scored,
      skipCount: 0,
    );
    final topics = ArticleService.localTopicScores(probe, domains);
    final htmlToStore = parsed.contentHtml.length > 200000 ? parsed.contentHtml.substring(0, 200000) : parsed.contentHtml;
    final plainToStore = parsed.plainText.length > 80000 ? parsed.plainText.substring(0, 80000) : parsed.plainText;
    final id = await db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: kUserImportSubscriptionId,
          externalId: 'user:${md5.convert(utf8.encode(url))}',
          title: parsed.title.length > 300 ? parsed.title.substring(0, 300) : parsed.title,
          url: url,
          author: Value(parsed.author == null || parsed.author!.isEmpty ? null : parsed.author!.substring(0, parsed.author!.length > 120 ? 120 : parsed.author!.length)),
          publishedAt: Value(parsed.publishedAt),
          fetchedAt: Value(fetchedAt),
          contentHtmlCache: Value(htmlToStore),
          plainTextCache: Value(plainToStore),
          depthTag: Value(DepthTag.fromLength(plainToStore.length)),
          topics: Value(encodeTopics(topics)),
          status: const Value(ArticleStatus.scored),
          // v0.6.2 H2：存档定位——存入即进「沉淀 → 收藏」，不写 read_success / 阅读进度 / 水位证据
          favoritedAt: Value(fetchedAt),
          createdAt: Value(fetchedAt),
        ));

    await analytics.log('url_import', payload: {'articleId': id, 'url': url});
    // 若今天的精选还没被用户动过，按新内容重排一次（用户带入在同一水位内优先，但不放宽 ZPD）
    if (recommend != null) {
      try {
        await recommend!.regenerateTodayPicksForProfile(now: fetchedAt);
      } catch (_) {}
    }
    return UrlImportResult(url: url, ok: true, articleId: id, title: parsed.title);
  }

  /// v0.6.2 H2 兜底：解析失败（401/403/需登录/纯图片等）时只存链接 + 一句话备注。
  /// 保存标题或原始 URL、备注、来源=用户带入，进「沉淀 → 收藏」，可后续补正文；
  /// 不请求页面、不写读完与水位证据。
  Future<UrlImportResult> saveLinkOnly(String raw, {String? title, String? note, DateTime? now}) async {
    final url = normalizeHttpUrl(raw);
    if (url == null) {
      return UrlImportResult(url: raw.trim(), ok: false, error: '只支持 http(s) 链接：已拒绝这个地址');
    }
    final existing = await (db.select(db.articles)..where((t) => t.url.equals(url))).getSingleOrNull();
    if (existing != null) {
      return UrlImportResult(url: url, ok: true, articleId: existing.id, title: existing.title);
    }
    final at = now ?? DateTime.now();
    final host = Uri.tryParse(url)?.host ?? url;
    final t = (title ?? '').trim();
    final cleanTitle = t.isEmpty ? host : (t.length > 300 ? t.substring(0, 300) : t);
    final n = (note ?? '').trim();
    final cleanNote = n.length > 1000 ? n.substring(0, 1000) : n;
    try {
      await articles.ensureLocalDomains();
    } catch (_) {}
    final domains = await db.select(db.domains).get();
    final probe = Article(
      id: 0,
      subscriptionId: kUserImportSubscriptionId,
      externalId: '',
      title: cleanTitle,
      url: url,
      fetchedAt: at,
      createdAt: at,
      plainTextCache: cleanNote,
      summary: cleanNote.isEmpty ? null : cleanNote,
      depthTag: DepthTag.news,
      topics: '{}',
      status: ArticleStatus.scored,
      skipCount: 0,
    );
    final topics = ArticleService.localTopicScores(probe, domains);
    final id = await db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: kUserImportSubscriptionId,
          externalId: 'user:${md5.convert(utf8.encode(url))}',
          title: cleanTitle,
          url: url,
          fetchedAt: Value(at),
          plainTextCache: Value(cleanNote.isEmpty ? null : cleanNote),
          summary: Value(cleanNote.isEmpty ? null : cleanNote),
          depthTag: const Value(DepthTag.news),
          topics: Value(encodeTopics(topics)),
          status: const Value(ArticleStatus.scored),
          favoritedAt: Value(at),
          createdAt: Value(at),
        ));
    await analytics.log('url_import_link_only', payload: {'articleId': id, 'url': url});
    return UrlImportResult(url: url, ok: true, articleId: id, title: cleanTitle);
  }

  static String _describeDio(DioException e) {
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
        return '页面返回异常状态（${e.response?.statusCode ?? 0}）';
      default:
        return '网络请求失败';
    }
  }
}

/// 解析后的网页文章
class ParsedWebArticle {
  final String title;
  final String contentHtml;
  final String plainText;
  final String? author;
  final DateTime? publishedAt;

  const ParsedWebArticle({
    required this.title,
    required this.contentHtml,
    required this.plainText,
    this.author,
    this.publishedAt,
  });
}

/// 本地网页正文抽取（纯 Dart，无第三方服务）：
/// 优先 article / main / 常见正文容器，清掉脚本样式导航表单等噪声，其余退回 body。
ParsedWebArticle? parseArticlePage(String htmlText, {required String url}) {
  dom.Document doc;
  try {
    doc = html_parser.parse(htmlText);
  } catch (_) {
    return null;
  }
  String meta(String key) {
    for (final m in doc.querySelectorAll('meta')) {
      final k = (m.attributes['property'] ?? m.attributes['name'] ?? '').toLowerCase();
      if (k == key) return (m.attributes['content'] ?? '').trim();
    }
    return '';
  }

  String title = meta('og:title');
  if (title.isEmpty) title = meta('twitter:title');
  if (title.isEmpty) {
    final h1 = doc.querySelector('h1');
    title = h1?.text.trim() ?? '';
  }
  if (title.isEmpty) title = doc.querySelector('title')?.text.trim() ?? '';
  title = title.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (title.isEmpty) {
    final u = Uri.tryParse(url);
    title = u?.host ?? url;
  }

  const noise = 'script, style, noscript, iframe, form, button, nav, header, footer, aside, svg, canvas, template, select, textarea, .ad, .ads, .advert, .comment, .comments, .share, .related, .recommend, .sidebar, .breadcrumb';
  final selectors = ['article', 'main', '[role=main]', '.article-content', '.post-content', '.entry-content', '.rich_media_content', '.content', '#content', 'body'];
  dom.Element? best;
  var bestLen = 0;
  for (final sel in selectors) {
    dom.Element? el;
    try {
      el = doc.querySelector(sel);
    } catch (_) {
      el = null;
    }
    if (el == null) continue;
    final clone = el.clone(true);
    for (final n in clone.querySelectorAll(noise)) {
      n.remove();
    }
    final len = htmlToPlainText(clone.innerHtml).trim().length;
    if (len > bestLen) {
      best = clone;
      bestLen = len;
    }
    if (sel == 'article' && len >= 200) break;
  }
  if (best == null || bestLen < 60) return null;
  // 去掉空属性 / 内联事件处理器（渲染时也不执行脚本）
  for (final el in best.querySelectorAll('*')) {
    el.attributes.removeWhere((k, v) {
      final key = k.toString().toLowerCase();
      return key.startsWith('on') || key == 'srcdoc';
    });
  }
  final contentHtml = best.innerHtml.trim();
  final plain = htmlToPlainText(contentHtml).trim();
  if (plain.isEmpty) return null;

  String? author = meta('author');
  if (author.isEmpty) author = meta('article:author');
  if (author.isEmpty) author = null;

  DateTime? published;
  final pub = meta('article:published_time');
  if (pub.isNotEmpty) published = DateTime.tryParse(pub)?.toLocal();
  published ??= DateTime.tryParse(doc.querySelector('time')?.attributes['datetime'] ?? '')?.toLocal();

  return ParsedWebArticle(
    title: title,
    contentHtml: contentHtml,
    plainText: plain,
    author: author,
    publishedAt: published,
  );
}