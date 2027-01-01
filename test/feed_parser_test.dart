import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/domain/feed_parser.dart';

void main() {
  group('parseFeed 自动识别订阅格式', () {
    test('RSS 2.0', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/">
  <channel>
    <title>示例博客</title>
    <link>https://example.com</link>
    <description>一个示例源</description>
    <item>
      <title>第一篇 &amp; 标题</title>
      <link>https://example.com/posts/1?utm_source=rss</link>
      <guid isPermaLink="false">post-1</guid>
      <pubDate>Fri, 25 Dec 2026 08:00:00 GMT</pubDate>
      <author>alice@example.com (Alice)</author>
      <description><![CDATA[<p>摘要 <b>加粗</b></p>]]></description>
      <content:encoded><![CDATA[<p>正文第一段</p><p>第二段</p>]]></content:encoded>
    </item>
    <item>
      <title>第二篇</title>
      <link>https://example.com/posts/2</link>
    </item>
  </channel>
</rss>''';
      final feed = parseFeed(xml);
      expect(feed.type, FeedType.rss);
      expect(feed.title, '示例博客');
      expect(feed.items.length, 2);
      final first = feed.items.first;
      expect(first.title, '第一篇 & 标题');
      expect(first.url, startsWith('https://example.com/posts/1'));
      expect(first.externalId, 'post-1');
      expect(first.publishedAt, isNotNull);
      expect(first.publishedAt!.toUtc(), DateTime.utc(2026, 12, 25, 8));
      expect(first.contentHtml, contains('正文第一段'));
      expect(feed.items[1].title, '第二篇');
    });

    test('Atom', () {
      const xml = '''<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Atom 示例</title>
  <id>urn:uuid:feed-1</id>
  <updated>2026-12-25T10:00:00Z</updated>
  <entry>
    <title>Atom 条目</title>
    <id>urn:uuid:entry-1</id>
    <link rel="alternate" href="https://example.org/entry-1"/>
    <updated>2026-12-24T10:00:00Z</updated>
    <author><name>Bob</name></author>
    <summary>摘要文本</summary>
    <content type="html">&lt;p&gt;Atom 正文&lt;/p&gt;</content>
  </entry>
</feed>''';
      final feed = parseFeed(xml);
      expect(feed.type, FeedType.atom);
      expect(feed.title, 'Atom 示例');
      expect(feed.items.length, 1);
      final item = feed.items.first;
      expect(item.title, 'Atom 条目');
      expect(item.url, 'https://example.org/entry-1');
      expect(item.externalId, 'urn:uuid:entry-1');
      expect(item.author, 'Bob');
      expect(item.contentHtml, contains('Atom 正文'));
    });

    test('JSON Feed', () {
      const body = '''{
  "version": "https://jsonfeed.org/version/1.1",
  "title": "JSON 示例",
  "items": [
    {
      "id": "j-1",
      "url": "https://example.net/j1",
      "title": "JSON 条目",
      "content_text": "纯文本正文",
      "date_published": "2026-12-23T09:00:00Z",
      "authors": [{"name": "Carol"}]
    }
  ]
}''';
      final feed = parseFeed(body);
      expect(feed.type, FeedType.jsonfeed);
      expect(feed.title, 'JSON 示例');
      expect(feed.items.length, 1);
      expect(feed.items.first.title, 'JSON 条目');
      expect(feed.items.first.url, 'https://example.net/j1');
      expect(feed.items.first.author, 'Carol');
      expect(feed.items.first.contentHtml, contains('纯文本正文'));
      expect(feed.items.first.publishedAt!.toUtc(), DateTime.utc(2026, 12, 23, 9));
    });

    test('空内容或无法识别时抛出 FeedParseException', () {
      expect(() => parseFeed('   '), throwsA(isA<FeedParseException>()));
      expect(() => parseFeed('<html><body>不是订阅</body></html>', contentType: 'text/html'), throwsA(isA<FeedParseException>()));
      expect(() => parseFeed('{ "hello": "world" }'), throwsA(isA<FeedParseException>()));
    });
  });
}