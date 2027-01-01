import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// HTML → 纯文本：去除脚本/样式，块级元素换行，压缩空白。
String htmlToPlainText(String? input) {
  if (input == null) return '';
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';
  // 纯文本直接返回
  if (!trimmed.contains('<')) return collapseWhitespace(trimmed);

  dom.DocumentFragment fragment;
  try {
    fragment = html_parser.parseFragment(trimmed);
  } catch (_) {
    return collapseWhitespace(stripHtmlTags(trimmed));
  }
  for (final tag in ['script', 'style', 'noscript', 'iframe', 'svg']) {
    for (final el in fragment.querySelectorAll(tag)) {
      el.remove();
    }
  }
  final buf = StringBuffer();
  void walk(dom.Node node) {
    if (node is dom.Text) {
      buf.write(node.text);
      return;
    }
    if (node is dom.Element) {
      final tag = node.localName ?? '';
      final isBlock = const {
        'p', 'div', 'br', 'li', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
        'blockquote', 'pre', 'section', 'article', 'tr', 'figure', 'figcaption',
      }.contains(tag);
      if (tag == 'br') {
        buf.write('\n');
        return;
      }
      if (isBlock) buf.write('\n');
      for (final child in node.nodes) {
        walk(child);
      }
      if (isBlock) buf.write('\n');
    }
  }

  for (final n in fragment.nodes) {
    walk(n);
  }
  return collapseWhitespace(buf.toString());
}

String collapseWhitespace(String s) {
  final lines = s
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\u00a0', ' ')
      .replaceAll('\u200b', '')
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .where((l) => l.isNotEmpty)
      .toList();
  return lines.join('\n').trim();
}

String stripHtmlTags(String input) {
  return input.replaceAll(RegExp(r'<[^>]*>'), ' ');
}

/// 截断到前 n 个字符（按 rune 安全截断），用于发送给 AI 的正文节选。
String excerpt(String? text, int maxChars) {
  if (text == null) return '';
  final runes = text.runes;
  if (runes.length <= maxChars) return text;
  return String.fromCharCodes(runes.take(maxChars));
}

String normalizeForMatch(String s) => s.toLowerCase();

const Set<String> _stopTokens = {
  '的', '了', '和', '是', '在', '我', '你', '他', '她', '它', '们', '这', '那', '有', '就', '不', '也',
  '都', '而', '及', '与', '着', '或', '一个', '没有', '我们', '什么', '怎么', '如何', '为什么', '可以',
  'the', 'and', 'for', 'with', 'that', 'this', 'from', 'are', 'was', 'you', 'your', 'have', 'has',
};

/// 中英混合分词（CJK 取 2-gram，拉丁取长度≥3 的词），用于本地关键词重合与理由引用。
Set<String> tokenize(String text) {
  final out = <String>{};
  final lower = text.toLowerCase();
  // 拉丁词/数字
  for (final m in RegExp(r'[a-z][a-z0-9_\-\.]{2,}').allMatches(lower)) {
    final w = m.group(0)!;
    if (!_stopTokens.contains(w) && w.length >= 3) out.add(w);
  }
  // 连续中文片段 → 2-gram
  for (final m in RegExp(r'[\u4e00-\u9fff]+').allMatches(lower)) {
    final seg = m.group(0)!;
    final runes = seg.runes.toList();
    if (runes.length == 1) continue;
    for (var i = 0; i + 1 < runes.length; i++) {
      final bg = String.fromCharCodes([runes[i], runes[i + 1]]);
      if (!_stopTokens.contains(bg)) out.add(bg);
    }
  }
  return out;
}

/// goal（目标）在文本中的命中程度 0..1
double goalRelevance(String goal, Set<String> textTokens) {
  if (goal.trim().isEmpty || textTokens.isEmpty) return 0;
  final goalTokens = tokenize(goal);
  if (goalTokens.isEmpty) return 0;
  var hit = 0;
  for (final t in goalTokens) {
    if (textTokens.contains(t)) hit++;
  }
  final denom = goalTokens.length < 12 ? goalTokens.length : 12;
  return (hit / denom).clamp(0.0, 1.0).toDouble();
}

/// 返回文本中命中的关键词（保持传入顺序）
List<String> matchedKeywords(String text, List<String> keywords) {
  final lower = text.toLowerCase();
  final hits = <String>[];
  for (final k in keywords) {
    if (k.isEmpty) continue;
    if (lower.contains(k.toLowerCase())) hits.add(k);
  }
  return hits;
}