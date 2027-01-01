import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// 正文 HTML 的轻量块级模型（v0.5.1）。
///
/// 抓取订阅源时 `content_html_cache` 存了文章正文 HTML（≤200KB），v0.5 之前详情页只渲染
/// `plain_text_cache` 的纯文本。这里把 HTML 解析成标题 / 段落（带行内加粗、斜体、行内代码、链接）/
/// 图片 / 代码块 / 引用 / 列表 / 表格，交给详情页做富文本渲染。
/// 不依赖 WebView、不执行脚本、不自动加载任何外部图片（图片由用户点按后才加载，见详情页）。
class HtmlInline {
  final String text;
  final bool bold;
  final bool italic;
  final bool code;
  final String? href;

  const HtmlInline(this.text, {this.bold = false, this.italic = false, this.code = false, this.href});
}

sealed class HtmlBlock {
  /// 该块在整篇「规范化纯文本」里的起始偏移（各块文本用 `\n\n` 连接，与旧版 paragraphs.join('\n\n') 一致）。
  int plainStart = 0;

  String get plainText;

  HtmlBlock();
}

class HeadingBlock extends HtmlBlock {
  final int level; // 1..6
  final List<HtmlInline> inlines;
  HeadingBlock(this.level, this.inlines);

  @override
  String get plainText => inlines.map((e) => e.text).join();
}

class ParagraphBlock extends HtmlBlock {
  final List<HtmlInline> inlines;
  ParagraphBlock(this.inlines);

  @override
  String get plainText => inlines.map((e) => e.text).join();
}

class ImageBlock extends HtmlBlock {
  final String src;
  final String alt;
  ImageBlock(this.src, this.alt);

  @override
  String get plainText => '';
}

class CodeBlock extends HtmlBlock {
  final String code;
  CodeBlock(this.code);

  @override
  String get plainText => code;
}

class QuoteBlock extends HtmlBlock {
  final List<HtmlInline> inlines;
  QuoteBlock(this.inlines);

  @override
  String get plainText => inlines.map((e) => e.text).join();
}

class ListBlock extends HtmlBlock {
  final bool ordered;
  final List<String> items;
  ListBlock(this.ordered, this.items);

  @override
  String get plainText => items.join('\n');
}

class TableBlock extends HtmlBlock {
  final List<List<String>> rows;
  TableBlock(this.rows);

  @override
  String get plainText => rows.map((r) => r.join(' | ')).join('\n');
}

class ParsedArticleHtml {
  final List<HtmlBlock> blocks;

  /// 规范化纯文本（块之间用 `\n\n` 连接）；偏移都相对它计算。
  final String plainText;

  const ParsedArticleHtml(this.blocks, this.plainText);

  bool get isEmpty => blocks.isEmpty;

  /// 是否含至少一个可渲染的文本块（只有图片 / 空内容时退回纯文本展示）
  bool get hasTextBlocks => blocks.any((b) => b.plainText.trim().isNotEmpty);
}

const _skipTags = {'script', 'style', 'noscript', 'iframe', 'form', 'button', 'svg', 'canvas', 'template', 'select', 'textarea'};

String _cleanText(String s) {
  // 折叠空白（换行 / 连续空格 → 单个空格），去掉零宽字符与 BOM
  final noZero = s.replaceAll(RegExp(r'[\u200B\u200C\u200D\uFEFF]'), '');
  return noZero.replaceAll(RegExp(r'[ \t\r\n]+'), ' ');
}

/// 把 HTML 解析为块列表；任何异常都返回空结果（调用方退回 plain_text_cache）。
ParsedArticleHtml parseArticleHtml(String? html, {String fallbackPlain = ''}) {
  if (html == null || html.trim().isEmpty) return ParsedArticleHtml(const [], '');
  try {
    final frag = html_parser.parseFragment(html);
    final blocks = <HtmlBlock>[];
    _collectBlocks(frag, blocks);
    if (blocks.isEmpty) return ParsedArticleHtml(const [], '');

    // 计算每块的 plainStart，并拼出规范化纯文本
    final buf = StringBuffer();
    for (final b in blocks) {
      b.plainStart = buf.length;
      buf.write(b.plainText);
      buf.write('\n\n');
    }
    final plain = buf.length >= 2 ? buf.toString().substring(0, buf.length - 2) : buf.toString();
    return ParsedArticleHtml(blocks, plain);
  } catch (_) {
    return ParsedArticleHtml(const [], '');
  }
}

void _collectBlocks(dom.Node parent, List<HtmlBlock> out) {
  final pendingInlines = <HtmlInline>[];

  void flushInlines() {
    final cleaned = _trimInlines(pendingInlines);
    pendingInlines.clear();
    if (cleaned.isNotEmpty && cleaned.any((e) => e.text.trim().isNotEmpty)) {
      out.add(ParagraphBlock(cleaned));
    }
  }

  for (final node in parent.nodes) {
    if (node is dom.Text) {
      final t = _cleanText(node.text);
      if (t.trim().isNotEmpty) pendingInlines.add(HtmlInline(t));
      continue;
    }
    if (node is! dom.Element) continue;
    final tag = node.localName?.toLowerCase() ?? '';
    if (_skipTags.contains(tag)) continue;

    switch (tag) {
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        flushInlines();
        final lvl = int.tryParse(tag.substring(1)) ?? 2;
        final ins = _trimInlines(_inlinesOf(node));
        if (ins.isNotEmpty) out.add(HeadingBlock(lvl.clamp(1, 6), ins));
        break;
      case 'p':
        flushInlines();
        final ins = _trimInlines(_inlinesOf(node));
        if (ins.isNotEmpty) out.add(ParagraphBlock(ins));
        _collectImages(node, out);
        break;
      case 'img':
        flushInlines();
        _addImage(node, out);
        break;
      case 'figure':
        flushInlines();
        _collectImages(node, out);
        for (final cap in node.querySelectorAll('figcaption')) {
          final ins = _trimInlines(_inlinesOf(cap));
          if (ins.isNotEmpty) out.add(ParagraphBlock(ins));
        }
        break;
      case 'pre':
        flushInlines();
        final code = _codeText(node).trimRight();
        if (code.trim().isNotEmpty) out.add(CodeBlock(code));
        break;
      case 'blockquote':
        flushInlines();
        final ins = _trimInlines(_inlinesOf(node));
        if (ins.isNotEmpty) out.add(QuoteBlock(ins));
        break;
      case 'ul':
      case 'ol':
        flushInlines();
        final items = <String>[];
        for (final li in node.children.where((e) => e.localName?.toLowerCase() == 'li')) {
          final t = _inlinesOf(li).map((e) => e.text).join().replaceAll(RegExp(r'\s+'), ' ').trim();
          if (t.isNotEmpty) items.add(t);
        }
        if (items.isNotEmpty) out.add(ListBlock(tag == 'ol', items));
        break;
      case 'table':
        flushInlines();
        final rows = <List<String>>[];
        for (final tr in node.querySelectorAll('tr')) {
          final cells = <String>[];
          for (final td in tr.children.where((e) {
            final n = e.localName?.toLowerCase();
            return n == 'td' || n == 'th';
          })) {
            cells.add(_inlinesOf(td).map((e) => e.text).join().replaceAll(RegExp(r'\s+'), ' ').trim());
          }
          if (cells.isNotEmpty) rows.add(cells);
        }
        if (rows.isNotEmpty) out.add(TableBlock(rows));
        break;
      case 'hr':
        flushInlines();
        break;
      case 'br':
        pendingInlines.add(const HtmlInline('\n'));
        break;
      case 'div':
      case 'section':
      case 'article':
      case 'main':
      case 'header':
      case 'footer':
      case 'aside':
      case 'center':
        flushInlines();
        final hasBlockChild = node.children.any((c) => _isBlockTag(c.localName?.toLowerCase() ?? ''));
        if (hasBlockChild) {
          _collectBlocks(node, out);
        } else {
          final t = _trimInlines(_inlinesOf(node));
          if (t.isNotEmpty) out.add(ParagraphBlock(t));
        }
        break;
      default:
        // 行内标签（a / strong / em / span / code …）累积到当前段落
        pendingInlines.addAll(_inlinesOf(node));
    }
  }
  flushInlines();
}

bool _isBlockTag(String tag) {
  const blocks = {
    'p', 'div', 'section', 'article', 'main', 'header', 'footer', 'aside', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
    'ul', 'ol', 'table', 'pre', 'blockquote', 'figure', 'hr', 'img', 'center',
  };
  return blocks.contains(tag);
}

void _collectImages(dom.Element el, List<HtmlBlock> out) {
  for (final img in el.querySelectorAll('img')) {
    _addImage(img, out);
  }
}

void _addImage(dom.Element img, List<HtmlBlock> out) {
  var src = (img.attributes['src'] ?? '').trim();
  if (src.isEmpty) {
    // 懒加载站点常用 data-src / data-original
    src = (img.attributes['data-src'] ?? img.attributes['data-original'] ?? '').trim();
  }
  if (src.startsWith('//')) src = 'https:$src';
  final lower = src.toLowerCase();
  if (!(lower.startsWith('http://') || lower.startsWith('https://'))) return; // 不处理 data: / 相对地址
  final alt = _cleanText(img.attributes['alt'] ?? '').trim();
  out.add(ImageBlock(src, alt.length > 80 ? alt.substring(0, 80) : alt));
}

String _codeText(dom.Element pre) {
  // pre 里常嵌套 code / span 高亮；取纯文本并保留换行
  final raw = pre.text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  return raw.replaceAll(RegExp(r'[\u200B\uFEFF]'), '');
}

List<HtmlInline> _inlinesOf(dom.Node node, {bool bold = false, bool italic = false, bool code = false, String? href}) {
  final out = <HtmlInline>[];
  for (final n in node.nodes) {
    if (n is dom.Text) {
      final t = _cleanText(n.text);
      if (t.isNotEmpty) out.add(HtmlInline(t, bold: bold, italic: italic, code: code, href: href));
      continue;
    }
    if (n is! dom.Element) continue;
    final tag = n.localName?.toLowerCase() ?? '';
    if (_skipTags.contains(tag) || tag == 'img') continue;
    if (tag == 'br') {
      out.add(const HtmlInline('\n'));
      continue;
    }
    var nextHref = href;
    if (tag == 'a') {
      final h = (n.attributes['href'] ?? '').trim();
      if (h.startsWith('http://') || h.startsWith('https://')) nextHref = h;
    }
    out.addAll(_inlinesOf(
      n,
      bold: bold || tag == 'strong' || tag == 'b',
      italic: italic || tag == 'em' || tag == 'i',
      code: code || tag == 'code' || tag == 'kbd' || tag == 'samp',
      href: nextHref,
    ));
  }
  return out;
}

List<HtmlInline> _trimInlines(List<HtmlInline> src) {
  final out = <HtmlInline>[];
  for (final s in src) {
    if (s.text.isEmpty) continue;
    out.add(s);
  }
  // 去掉首尾空白
  while (out.isNotEmpty && out.first.text.trim().isEmpty && out.first.href == null && out.first.code == false) {
    out.removeAt(0);
  }
  while (out.isNotEmpty && out.last.text.trim().isEmpty && out.last.href == null && out.last.code == false) {
    out.removeLast();
  }
  return out;
}