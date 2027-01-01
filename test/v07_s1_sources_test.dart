import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';

/// v0.6 内容供给 S1：首启源重排
void main() {
  group('S1 首启源治理', () {
    test('首启源中同一域名不超过 3 个', () {
      final byHost = <String, int>{};
      for (final p in kBuiltinFeeds) {
        final host = Uri.parse(p.url).host;
        byHost[host] = (byHost[host] ?? 0) + 1;
      }
      expect(byHost.values.every((n) => n <= 3), isTrue, reason: '同域名数量：$byHost');
      expect(byHost['www.chinanews.com.cn'], lessThanOrEqualTo(3));
      expect(byHost['www.chinanews.com.cn'], greaterThanOrEqualTo(2));
    });

    test('首启源中英文源不超过 2 个', () {
      final hosts = kBuiltinFeeds.map((p) => Uri.parse(p.url).host).toSet();
      final knownEnglishDomains = {
        'www.technologyreview.com',
        'www.quantamagazine.org',
        'aeon.co',
        'psyche.co',
        'fs.blog',
        'feeds.npr.org',
        'lifehacker.com',
        'www.apartmenttherapy.com',
      };
      final english = kBuiltinFeeds.where((p) => knownEnglishDomains.contains(Uri.parse(p.url).host) || p.note.contains('英文')).toList();
      expect(english.length, lessThanOrEqualTo(2), reason: '英文源：${english.map((e) => e.title)}');
      expect(english.length, greaterThanOrEqualTo(1));
      expect(hosts.contains('aeon.co'), isFalse);
    });

    test('首启源中中文深度源不少于 6 个', () {
      const deep = ['界面新闻', '虎嗅', '钛媒体', '量子位', '少数派', '阮一峰的网络日志', 'InfoQ 中文', '华尔街见闻'];
      final titles = kBuiltinFeeds.map((p) => p.title).toSet();
      final hit = deep.where(titles.contains).length;
      expect(hit, greaterThanOrEqualTo(6), reason: '命中的中文深度源：${deep.where(titles.contains)}');
    });

    test('被降级的源仍保留在可选推荐源里，不删除', () {
      expect(kFeedPresets.length, 78);
      expect(kBuiltinFeeds.length, 11);
      final optionalTitles = kFeedPresets.where((p) => !p.builtin).map((p) => p.title).toSet();
      for (final t in ['中新网国际', '中新网国内', '中新网社会', '中新网体育', 'IT之家', '爱范儿', 'NPR News', 'Aeon', '雪球·今日话题']) {
        expect(optionalTitles.contains(t), isTrue, reason: '$t 不应被删除');
      }
    });
  });
}