import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:xml/xml.dart';

import 'text_utils.dart';

/// 订阅格式（RSS 2.0 / RSS 1.0 RDF / Atom / JSON Feed 1.0+）
enum FeedType { rss, atom, jsonfeed }

extension FeedTypeWire on FeedType {
  String get wire {
    switch (this) {
      case FeedType.rss:
        return 'rss';
      case FeedType.atom:
        return 'atom';
      case FeedType.jsonfeed:
        return 'jsonfeed';
    }
  }
}

class ParsedFeedItem {
  final String externalId;
  final String title;
  final String url;
  final String? author;
  final DateTime? publishedAt;
  final String contentHtml;

  const ParsedFeedItem({
    required this.externalId,
    required this.title,
    required this.url,
    this.author,
    this.publishedAt,
    this.contentHtml = '',
  });
}

class ParsedFeed {
  final String title;
  final FeedType type;
  final List<ParsedFeedItem> items;

  const ParsedFeed({required this.title, required this.type, required this.items});
}

class FeedParseException implements Exception {
  final String message;
  const FeedParseException(this.message);

  @override
  String toString() => message;
}

/// 解析订阅正文，自动识别 RSS / Atom / JSON Feed。
ParsedFeed parseFeed(String body, {String? contentType}) {
  final text = body.replaceFirst('\uFEFF', '').trim();
  if (text.isEmpty) {
    throw const FeedParseException('订阅返回了空内容');
  }
  final ct = (contentType ?? '').toLowerCase();
  final looksJson = text.startsWith('{') || text.startsWith('[');
  if (looksJson || ct.contains('json')) {
    return _parseJsonFeed(text);
  }
  try {
    return _parseXmlFeed(text);
  } on FeedParseException {
    rethrow;
  } catch (e) {
    throw FeedParseException('订阅解析失败：$e');
  }
}

String _cleanTitle(String? raw) {
  final t = collapseWhitespace(stripHtmlTags(raw ?? ''));
  return t;
}

ParsedFeed _parseXmlFeed(String text) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(text);
  } catch (e) {
    throw const FeedParseException('不是有效的 RSS / Atom 订阅源');
  }
  final root = doc.rootElement;
  final rootName = root.name.local.toLowerCase();
  if (rootName == 'rss') {
    return _parseRss2(root);
  }
  if (rootName == 'feed') {
    return _parseAtom(root);
  }
  if (rootName == 'rdf') {
    return _parseRdf(root);
  }
  throw FeedParseException('暂不支持的订阅格式：<$rootName>');
}

String _childText(XmlElement parent, String localName) {
  for (final c in parent.childElements) {
    if (c.name.local.toLowerCase() == localName.toLowerCase()) {
      return c.innerText.trim();
    }
  }
  return '';
}

XmlElement? _child(XmlElement parent, String localName) {
  for (final c in parent.childElements) {
    if (c.name.local.toLowerCase() == localName.toLowerCase()) return c;
  }
  return null;
}

DateTime? parseFeedDate(String? raw) {
  if (raw == null) return null;
  final s = raw.trim();
  if (s.isEmpty) return null;
  try {
    return HttpDate.parse(s).toLocal();
  } catch (_) {}
  final dt = DateTime.tryParse(s);
  return dt?.toLocal();
}

ParsedFeed _parseRss2(XmlElement root) {
  final channel = _child(root, 'channel');
  if (channel == null) throw const FeedParseException('RSS 缺少 channel');
  final feedTitle = _cleanTitle(_childText(channel, 'title'));
  final items = <ParsedFeedItem>[];
  for (final item in channel.childElements.where((e) => e.name.local.toLowerCase() == 'item')) {
    final title = _cleanTitle(_childText(item, 'title'));
    var link = _childText(item, 'link');
    final guid = _childText(item, 'guid');
    if (link.isEmpty && (guid.startsWith('http://') || guid.startsWith('https://'))) {
      link = guid;
    }
    link = link.trim();
    if (link.isEmpty) continue;
    final encoded = _childText(item, 'encoded');
    final desc = _childText(item, 'description');
    final content = encoded.isNotEmpty ? encoded : desc;
    final author = _firstNonEmpty([
      _childText(item, 'creator'),
      _childText(item, 'author'),
    ]);
    final dateRaw = _firstNonEmpty([
      _childText(item, 'pubdate'),
      _childText(item, 'date'),
      _childText(item, 'published'),
    ]);
    items.add(ParsedFeedItem(
      externalId: guid.isNotEmpty ? guid : link,
      title: title.isEmpty ? link : title,
      url: link,
      author: author.isEmpty ? null : collapseWhitespace(stripHtmlTags(author)),
      publishedAt: parseFeedDate(dateRaw),
      contentHtml: content,
    ));
  }
  return ParsedFeed(title: feedTitle, type: FeedType.rss, items: items);
}

ParsedFeed _parseAtom(XmlElement root) {
  final feedTitle = _cleanTitle(_childText(root, 'title'));
  final items = <ParsedFeedItem>[];
  for (final entry in root.childElements.where((e) => e.name.local.toLowerCase() == 'entry')) {
    final title = _cleanTitle(_childText(entry, 'title'));
    String link = '';
    for (final l in entry.childElements.where((e) => e.name.local.toLowerCase() == 'link')) {
      final rel = l.getAttribute('rel') ?? 'alternate';
      final href = (l.getAttribute('href') ?? '').trim();
      if (href.isEmpty) continue;
      if (rel == 'alternate') {
        link = href;
        break;
      }
      if (link.isEmpty && rel != 'self' && rel != 'enclosure') link = href;
    }
    if (link.isEmpty) continue;
    final id = _childText(entry, 'id');
    String author = '';
    final authorEl = _child(entry, 'author');
    if (authorEl != null) author = _childText(authorEl, 'name');
    final dateRaw = _firstNonEmpty([
      _childText(entry, 'published'),
      _childText(entry, 'updated'),
    ]);
    final contentEl = _child(entry, 'content') ?? _child(entry, 'summary');
    final content = contentEl?.innerText ?? '';
    items.add(ParsedFeedItem(
      externalId: id.isNotEmpty ? id : link,
      title: title.isEmpty ? link : title,
      url: link,
      author: author.isEmpty ? null : author,
      publishedAt: parseFeedDate(dateRaw),
      contentHtml: content,
    ));
  }
  return ParsedFeed(title: feedTitle, type: FeedType.atom, items: items);
}

ParsedFeed _parseRdf(XmlElement root) {
  final channel = _child(root, 'channel');
  final feedTitle = channel == null ? '' : _cleanTitle(_childText(channel, 'title'));
  final items = <ParsedFeedItem>[];
  for (final item in root.childElements.where((e) => e.name.local.toLowerCase() == 'item')) {
    final title = _cleanTitle(_childText(item, 'title'));
    final link = _childText(item, 'link').trim();
    if (link.isEmpty) continue;
    final desc = _childText(item, 'description');
    final author = _childText(item, 'creator');
    final dateRaw = _firstNonEmpty([_childText(item, 'date'), _childText(item, 'pubdate')]);
    final about = item.getAttribute('about') ?? '';
    items.add(ParsedFeedItem(
      externalId: about.isNotEmpty ? about : link,
      title: title.isEmpty ? link : title,
      url: link,
      author: author.isEmpty ? null : author,
      publishedAt: parseFeedDate(dateRaw),
      contentHtml: desc,
    ));
  }
  return ParsedFeed(title: feedTitle, type: FeedType.rss, items: items);
}

ParsedFeed _parseJsonFeed(String text) {
  final dynamic decoded;
  try {
    decoded = jsonDecode(text);
  } catch (_) {
    throw const FeedParseException('JSON Feed 格式错误');
  }
  if (decoded is! Map) throw const FeedParseException('不是有效的 JSON Feed');
  final version = (decoded['version'] ?? '').toString();
  final itemsRaw = decoded['items'];
  if (itemsRaw is! List) throw const FeedParseException('不是有效的 JSON Feed');
  final items = <ParsedFeedItem>[];
  for (final raw in itemsRaw) {
    if (raw is! Map) continue;
    final link = (raw['url'] ?? raw['external_url'] ?? '').toString().trim();
    if (link.isEmpty) continue;
    String author = '';
    final authors = raw['authors'];
    if (authors is List && authors.isNotEmpty && authors.first is Map) {
      author = (authors.first['name'] ?? '').toString();
    } else if (raw['author'] is Map) {
      author = ((raw['author'] as Map)['name'] ?? '').toString();
    }
    final content = (raw['content_html'] ?? raw['content_text'] ?? raw['summary'] ?? '').toString();
    items.add(ParsedFeedItem(
      externalId: (raw['id'] ?? link).toString(),
      title: _cleanTitle((raw['title'] ?? link).toString()),
      url: link,
      author: author.isEmpty ? null : author,
      publishedAt: parseFeedDate((raw['date_published'] ?? raw['date_modified'] ?? '').toString()),
      contentHtml: content,
    ));
  }
  final title = _cleanTitle((decoded['title'] ?? '').toString());
  final isJsonFeed = version.contains('jsonfeed.org');
  return ParsedFeed(
    title: title,
    type: isJsonFeed ? FeedType.jsonfeed : FeedType.jsonfeed,
    items: items,
  );
}

String _firstNonEmpty(List<String> values) {
  for (final v in values) {
    if (v.trim().isNotEmpty) return v.trim();
  }
  return '';
}