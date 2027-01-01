/// 纯 Dart 的 BERT WordPiece 分词器（bge-small-zh-v1.5 使用 bert-base-chinese 词表）。
///
/// 规则：
/// - 英文转小写；空白、标点、控制符作为分隔；
/// - 中文（CJK）按「单字」切分；
/// - 再对每个词做贪心最长匹配的 WordPiece（子词前缀 `##`）；
/// - 首尾加 [CLS]=101 / [SEP]=102，超长截断。
class WordPieceTokenizer {
  static const int clsId = 101;
  static const int sepId = 102;
  static const int unkId = 100;

  final Map<String, int> vocab;
  final int maxCharsPerWord;

  WordPieceTokenizer(this.vocab, {this.maxCharsPerWord = 100});

  factory WordPieceTokenizer.fromVocabText(String text) {
    final map = <String, int>{};
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final tok = lines[i].replaceAll('\r', '');
      if (tok.isEmpty && i == lines.length - 1) continue;
      map[tok] = i;
    }
    return WordPieceTokenizer(map);
  }

  static bool isWhitespace(int r) => r == 0x20 || r == 0x09 || r == 0x0A || r == 0x0D || r == 0x3000 || r == 0xA0;

  static bool isControl(int r) =>
      r == 0 || r == 0x7F || (r < 0x20) || (r >= 0x80 && r <= 0x9F) || (r >= 0x200B && r <= 0x200F) || r == 0xFEFF;

  static bool isCjk(int r) =>
      (r >= 0x4E00 && r <= 0x9FFF) ||
      (r >= 0x3400 && r <= 0x4DBF) ||
      (r >= 0x20000 && r <= 0x2A6DF) ||
      (r >= 0x2A700 && r <= 0x2B73F) ||
      (r >= 0x2B740 && r <= 0x2B81F) ||
      (r >= 0x2B820 && r <= 0x2CEAF) ||
      (r >= 0xF900 && r <= 0xFAFF) ||
      (r >= 0x2F800 && r <= 0x2FA1F);

  /// 判断是否为标点 / 符号（BERT 的 _is_punctuation 近似：ASCII 非字母数字 + Unicode 常见标点区间）
  static bool isPunctuation(int r) {
    if ((r >= 33 && r <= 47) || (r >= 58 && r <= 64) || (r >= 91 && r <= 96) || (r >= 123 && r <= 126)) return true;
    if ((r >= 0x2000 && r <= 0x206F) || (r >= 0x3000 && r <= 0x303F) || (r >= 0xFF00 && r <= 0xFF65) || (r >= 0xFE30 && r <= 0xFE4F)) return true;
    return false;
  }

  /// 基础切分：中文逐字、标点独立、其余按空白分词。
  List<String> basicTokenize(String text) {
    final out = <String>[];
    final buf = StringBuffer();
    void flush() {
      if (buf.isNotEmpty) {
        out.add(buf.toString());
        buf.clear();
      }
    }

    final lower = text.toLowerCase();
    for (final r in lower.runes) {
      if (isWhitespace(r) || isControl(r)) {
        flush();
      } else if (isCjk(r)) {
        flush();
        out.add(String.fromCharCode(r));
      } else if (isPunctuation(r)) {
        flush();
        out.add(String.fromCharCode(r));
      } else {
        buf.writeCharCode(r);
      }
    }
    flush();
    return out;
  }

  List<int> _wordPiece(String word) {
    if (word.length > maxCharsPerWord) return [unkId];
    final chars = word.runes.map(String.fromCharCode).toList();
    final ids = <int>[];
    var start = 0;
    while (start < chars.length) {
      var end = chars.length;
      int? found;
      while (start < end) {
        final sub = chars.sublist(start, end).join();
        final piece = start > 0 ? '##$sub' : sub;
        final id = vocab[piece];
        if (id != null) {
          found = id;
          break;
        }
        end--;
      }
      if (found == null) return [unkId];
      ids.add(found);
      start = end;
    }
    return ids;
  }

  /// 编码为模型输入 ids：[CLS] + tokens + [SEP]，最多 [maxLen] 个 token。
  List<int> encode(String text, {int maxLen = 160}) {
    final ids = <int>[clsId];
    final words = basicTokenize(text);
    var stopped = false;
    for (final w in words) {
      if (stopped) break;
      for (final id in _wordPiece(w)) {
        if (ids.length >= maxLen - 1) {
          stopped = true;
          break;
        }
        ids.add(id);
      }
    }
    ids.add(sepId);
    return ids;
  }
}