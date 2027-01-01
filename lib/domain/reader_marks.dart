import 'article_html.dart';

/// 正文高亮 / 当前朗读句的文本分段（v0.5.1）。
///
/// 纯函数：把一段正文按「已保存高亮区间」与「当前朗读句」切成若干段，交给渲染层着色。
/// 偏移以整篇规范化纯文本为基准，块内偏移需加上该块的 plainStart。
class ReaderMark {
  final int start;
  final int end;
  final String quote;
  final int? noteId;

  const ReaderMark({required this.start, required this.end, required this.quote, this.noteId});
}

class MarkSegment {
  final String text;
  final bool highlighted;
  final bool active;

  /// v0.6.0 F3：高亮回跳后的短暂闪烁区间
  final bool flash;
  final ReaderMark? mark;

  const MarkSegment(this.text, {this.highlighted = false, this.active = false, this.flash = false, this.mark});
}

/// 把 [text]（位于整篇偏移 [baseOffset]）按 [marks] 与可选当前朗读区间 [activeStart, activeEnd] 切段。
/// 越界的区间会被裁剪；重叠的高亮区间按并集着色；相邻同类段会合并。
List<MarkSegment> segmentMarkedText({
  required String text,
  required int baseOffset,
  List<ReaderMark> marks = const [],
  int? activeStart,
  int? activeEnd,
  int? flashStart,
  int? flashEnd,
}) {
  if (text.isEmpty) return const [];
  final base = baseOffset;
  final end = base + text.length;
  bool inRange(int s, int e) => e > base && s < end;

  final boundaries = <int>{0, text.length};
  final clippedMarks = <ReaderMark>[];
  for (final m in marks) {
    if (!inRange(m.start, m.end)) continue;
    final s = (m.start - base).clamp(0, text.length);
    final e = (m.end - base).clamp(0, text.length);
    if (e > s) {
      clippedMarks.add(ReaderMark(start: s, end: e, quote: m.quote, noteId: m.noteId));
      boundaries.add(s);
      boundaries.add(e);
    }
  }
  int? aS;
  int? aE;
  if (activeStart != null && activeEnd != null && inRange(activeStart, activeEnd)) {
    aS = (activeStart - base).clamp(0, text.length);
    aE = (activeEnd - base).clamp(0, text.length);
    if (aE > aS) {
      boundaries.add(aS);
      boundaries.add(aE);
    } else {
      aS = null;
      aE = null;
    }
  }
  int? fS;
  int? fE;
  if (flashStart != null && flashEnd != null && inRange(flashStart, flashEnd)) {
    fS = (flashStart - base).clamp(0, text.length);
    fE = (flashEnd - base).clamp(0, text.length);
    if (fE > fS) {
      boundaries.add(fS);
      boundaries.add(fE);
    } else {
      fS = null;
      fE = null;
    }
  }
  final points = boundaries.toList()..sort();
  final out = <MarkSegment>[];
  for (var i = 0; i < points.length - 1; i++) {
    final s = points[i];
    final e = points[i + 1];
    if (e <= s) continue;
    ReaderMark? mark;
    for (final m in clippedMarks) {
      if (m.start <= s && m.end >= e) {
        mark = m;
        break;
      }
    }
    final active = aS != null && aE != null && s >= aS && e <= aE;
    final flash = fS != null && fE != null && s >= fS && e <= fE;
    final seg = MarkSegment(text.substring(s, e), highlighted: mark != null, active: active, flash: flash, mark: mark);
    if (out.isNotEmpty &&
        out.last.highlighted == seg.highlighted &&
        out.last.active == seg.active &&
        out.last.flash == seg.flash &&
        out.last.mark?.noteId == seg.mark?.noteId) {
      final prev = out.removeLast();
      out.add(MarkSegment('${prev.text}${seg.text}', highlighted: seg.highlighted, active: seg.active, flash: seg.flash, mark: seg.mark));
    } else {
      out.add(seg);
    }
  }
  return out;
}

/// 找出包含整篇偏移 [offset] 的块下标（块区间为 [blockStart, blockStart + blockLen]）；找不到返回 -1。
int blockIndexAtOffset(List<({int start, int length})> blocks, int offset) {
  for (var i = 0; i < blocks.length; i++) {
    final b = blocks[i];
    if (b.length <= 0) continue;
    if (offset >= b.start && offset < b.start + b.length) return i;
  }
  return -1;
}

/// v0.6.0 F3：高亮回跳的定位结果（块级 + 块内字符比例）。
class MarkLocation {
  /// 命中的块下标
  final int blockIndex;

  /// 在整篇规范化纯文本中的绝对起止偏移
  final int absStart;
  final int absEnd;

  /// 在块内文本中的相对起止偏移
  final int relStart;
  final int relEnd;

  /// 块内字符偏移比例（0–1），用于块内滚动定位
  final double fraction;

  /// 是否走了按引文的模糊查找
  final bool fuzzy;

  /// 说明原因（精确命中为空串）
  final String reason;

  const MarkLocation({
    required this.blockIndex,
    required this.absStart,
    required this.absEnd,
    required this.relStart,
    required this.relEnd,
    required this.fraction,
    this.fuzzy = false,
    this.reason = '',
  });
}

/// 高亮命中后的闪烁时长（v0.6.0 F3）
const Duration markFlashDuration = Duration(milliseconds: 1200);

/// v0.6.0 F3：在解析后的正文块里定位一条高亮。
///
/// 1. 优先使用保存的真实 offsets：命中所在块且块内文字与引文一致（忽略空白差异）→ 精确命中；
/// 2. 偏移失配（文章被更新 / 旧数据偏移不准则按引文模糊查找：先全篇精确子串，再做空白归一化、
///    去尾部标点、长引文取前 16 字兜底）；命中时 [MarkLocation.fuzzy] 为 true 并给出原因；
/// 3. 全篇都找不到返回 null。
MarkLocation? locateMarkInBlocks(ParsedArticleHtml parsed, ReaderMark mark) {
  final blocks = parsed.blocks;
  if (blocks.isEmpty) return null;
  final nq = _normalizeWithMap(mark.quote.trim()).text;
  if (mark.start >= 0 && mark.end > mark.start) {
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      final len = b.plainText.length;
      if (len <= 0) continue;
      final bStart = b.plainStart;
      final bEnd = bStart + len;
      if (mark.start >= bStart && mark.start < bEnd) {
        final relStart = mark.start - bStart;
        final relEnd = (mark.end - bStart).clamp(relStart + 1, len);
        final expected = b.plainText.substring(relStart, relEnd);
        if (nq.isEmpty || _normalizeWithMap(expected).text == nq) {
          final absEnd = bStart + relEnd;
          return MarkLocation(
            blockIndex: i,
            absStart: mark.start,
            absEnd: absEnd,
            relStart: relStart,
            relEnd: relEnd,
            fraction: (relStart / len).clamp(0.0, 1.0).toDouble(),
          );
        }
        break; // 偏移落在块内但文字对不上：走引文模糊兜底
      }
    }
  }
  if (nq.isEmpty) return null;
  final candidates = <String>[nq];
  final stripped = nq.replaceAll(RegExp(r'[\s。！？!?；;，,、\.]+$'), '').trim();
  if (stripped.isNotEmpty && stripped != nq) candidates.add(stripped);
  if (nq.length > 16) candidates.add(nq.substring(0, 16).trim());
  for (final cand in candidates) {
    if (cand.isEmpty) continue;
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      final len = b.plainText.length;
      if (len <= 0) continue;
      final nm = _normalizeWithMap(b.plainText);
      var pos = nm.text.indexOf(cand);
      if (pos < 0) {
        // 再忽略全部空白差异（例如排版换行 / 多空格）
        final cm = _compactWithMap(nm);
        final compactCand = cand.replaceAll(' ', '');
        pos = cm.text.indexOf(compactCand);
        if (pos >= 0) {
          final relStart = cm.map[pos].clamp(0, len - 1);
          final endMapIdx = (pos + compactCand.length - 1).clamp(pos, cm.map.length - 1);
          final relEnd = (cm.map[endMapIdx] + 1).clamp(relStart + 1, len);
          return MarkLocation(
            blockIndex: i,
            absStart: b.plainStart + relStart,
            absEnd: b.plainStart + relEnd,
            relStart: relStart,
            relEnd: relEnd,
            fraction: (relStart / len).clamp(0.0, 1.0).toDouble(),
            fuzzy: true,
            reason: '原高亮偏移与当前正文不一致，已按引文模糊定位',
          );
        }
        continue;
      }
      final relStart = nm.map[pos].clamp(0, len - 1);
      final endMapIdx = (pos + cand.length - 1).clamp(pos, nm.map.length - 1);
      final relEnd = (nm.map[endMapIdx] + 1).clamp(relStart + 1, len);
      return MarkLocation(
        blockIndex: i,
        absStart: b.plainStart + relStart,
        absEnd: b.plainStart + relEnd,
        relStart: relStart,
        relEnd: relEnd,
        fraction: (relStart / len).clamp(0.0, 1.0).toDouble(),
        fuzzy: true,
        reason: '原高亮偏移与当前正文不一致，已按引文模糊定位',
      );
    }
  }
  return null;
}

/// 在归一化结果上再去掉全部空格，用于忽略排版空白的模糊匹配。
({String text, List<int> map}) _compactWithMap(({String text, List<int> map}) nm) {
  final chars = <String>[];
  final map = <int>[];
  for (var i = 0; i < nm.text.length; i++) {
    final ch = nm.text[i];
    if (ch == ' ') continue;
    chars.add(ch);
    map.add(nm.map[i]);
  }
  return (text: chars.join(), map: map);
}

/// 把字符串按「折叠空白 + 小写」归一化，并保留每个归一化字符对应的原下标，便于反查块内偏移。
({String text, List<int> map}) _normalizeWithMap(String s) {
  final chars = <String>[];
  final map = <int>[];
  var pendingSpace = false;
  var pendingIdx = 0;
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (RegExp(r'\s').hasMatch(ch)) {
      if (chars.isNotEmpty && !pendingSpace) {
        pendingSpace = true;
        pendingIdx = i;
      }
      continue;
    }
    if (pendingSpace) {
      chars.add(' ');
      map.add(pendingIdx);
      pendingSpace = false;
    }
    chars.add(ch.toLowerCase());
    map.add(i);
  }
  return (text: chars.join(), map: map);
}