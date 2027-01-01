import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:path/path.dart' as p;

import '../core/constants.dart';
import '../data/database.dart';
import 'growth_service.dart';
import 'key_value.dart';
import 'water_level_service.dart';

class ParsedChapter {
  final String title;
  final String body;
  const ParsedChapter({required this.title, required this.body});
}

class ParsedBook {
  final String title;
  final String author;
  final String format;
  final List<ParsedChapter> chapters;
  const ParsedBook({required this.title, required this.author, required this.format, required this.chapters});
}

class BookImportResult {
  final Book book;
  final List<BookChapter> chapters;
  const BookImportResult({required this.book, required this.chapters});
}

/// v0.7.0 U2：本地书架。只解析用户主动选择的 TXT / Markdown / EPUB，只存本机；
/// 不联网抓书、不内置版权不明内容、不新增任何第三方 Dart 依赖。
class BookService {
  /// v0.7.1 M5：章节难度是否在「当前水位 / 水位 +1」的守门范围内（far 绝不越级进入推荐）。
  static bool isChapterWithinZpd(int difficulty, int waterLevel) => difficulty <= waterLevel + 1;

  static ({int bookCount, int readableCount}) domainChapterStats(
    List<BookChapter> chapters,
    List<Book> books,
    String domainName,
    int waterLevel,
  ) {
    final availableBookIds = books.where((b) => !b.needsFile).map((b) => b.id).toSet();
    final rows = chapters.where((c) => c.domainName == domainName && c.body.trim().isNotEmpty && availableBookIds.contains(c.bookId)).toList();
    final bookIds = rows.map((c) => c.bookId).toSet();
    final readable = rows.where((c) => !c.readDone && isChapterWithinZpd(c.difficulty, waterLevel)).length;
    return (bookCount: bookIds.length, readableCount: readable);
  }

  static String chapterWaterComparison(BookChapter c, Map<String, int> domainWaterLevels) {
    if (c.readDone) return '已读完';
    final lv = domainWaterLevels[c.domainName];
    if (lv == null) return '难度与水位对照';
    if (c.difficulty <= lv) return '水位内（复习）';
    if (c.difficulty == lv + 1) return '够得着（水位 +1）';
    return '暂高于当前水位';
  }

  final AppDatabase db;
  final WaterLevelService water;
  final KeyValueStore kv;
  final GrowthService growth;

  BookService({required this.db, required this.water, required this.kv, required this.growth});

  static const MethodChannel channel = MethodChannel('dev.relevance.relevant_to_me/backup');
  static const int maxBookBytes = 32 * 1024 * 1024;
  static const Set<String> supportedExt = {'.txt', '.md', '.markdown', '.epub'};

  Future<List<Book>> listBooks() {
    return (db.select(db.books)..orderBy([(t) => OrderingTerm.desc(t.updatedAt), (t) => OrderingTerm.desc(t.id)])).get();
  }

  Future<Book?> getBook(int id) {
    return (db.select(db.books)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<BookChapter?> chapterById(int id) {
    return (db.select(db.bookChapters)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<BookChapter>> chaptersOf(int bookId) {
    return (db.select(db.bookChapters)
          ..where((t) => t.bookId.equals(bookId))
          ..orderBy([(t) => OrderingTerm.asc(t.idx), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// 调起系统文件选择器导入 TXT / MD / EPUB。上传网络？没有——字节只在本机解析入库。
  Future<BookImportResult?> importFromPicker({DateTime? now}) async {
    Map<Object?, Object?>? res;
    try {
      res = await channel.invokeMapMethod<Object?, Object?>('pickBookFile');
    } on MissingPluginException {
      throw const FormatException('当前平台不支持系统文件选择，请在安卓设备上导入本地书籍');
    }
    if (res == null) return null;
    final name = (res['name'] ?? '未命名.txt').toString();
    final chaptersRaw = res['chapters'];
    if (chaptersRaw is List && chaptersRaw.isNotEmpty) {
      final list = <ParsedChapter>[];
      for (final c in chaptersRaw) {
        if (c is Map) {
          list.add(ParsedChapter(title: (c['title'] ?? '章节').toString(), body: (c['body'] ?? '').toString()));
        }
      }
      final parsed = ParsedBook(
        title: (res['title'] ?? _titleFromName(name)).toString().trim().isEmpty ? _titleFromName(name) : (res['title'] ?? _titleFromName(name)).toString(),
        author: (res['author'] ?? '').toString(),
        format: 'epub',
        chapters: list,
      );
      return _store(parsed, fileName: name, now: now);
    }
    final Object? rawBytes = res['bytes'];
    Uint8List bytes;
    if (rawBytes is Uint8List) {
      bytes = rawBytes;
    } else if (rawBytes is List) {
      bytes = Uint8List.fromList(rawBytes.map((e) => (e as num).toInt()).toList());
    } else if (res['text'] is String) {
      bytes = Uint8List.fromList(utf8.encode(res['text'] as String));
    } else {
      throw const FormatException('所选文件为空或无法读取');
    }
    if (bytes.isEmpty) throw const FormatException('所选文件为空');
    if (bytes.length > maxBookBytes) throw const FormatException('书籍文件过大（上限 32MB），请先精简后再导入');
    return _store(parseBytes(name, bytes), fileName: name, now: now);
  }

  /// 直接解析用户选择的文件字节并入库（系统选择器、测试、后续扩展共用）。
  Future<BookImportResult> importBookBytes({required String fileName, required Uint8List bytes, DateTime? now}) async {
    if (bytes.isEmpty) throw const FormatException('所选文件为空');
    if (bytes.length > maxBookBytes) throw const FormatException('书籍文件过大（上限 32MB），请先精简后再导入');
    return _store(parseBytes(fileName, bytes), fileName: fileName, now: now);
  }

  /// 纯函数解析入口（测试与本地文件共用）。
  static ParsedBook parseBytes(String fileName, Uint8List bytes) {
    final lower = fileName.toLowerCase();
    final ext = supportedExt.where(lower.endsWith).firstOrNull ?? '.txt';
    if (ext == '.epub') return parseEpub(fileName, bytes);
    final text = utf8.decode(bytes, allowMalformed: true).replaceFirst('\uFEFF', '').replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (text.isEmpty) throw const FormatException('文件没有可读文字');
    if (ext == '.md' || ext == '.markdown') return _parseMarkdown(fileName, text);
    return _parseTxt(fileName, text);
  }

  static String _titleFromName(String name) {
    final base = p.basenameWithoutExtension(name).trim();
    return base.isEmpty ? '未命名书籍' : base;
  }

  static ParsedBook _parseTxt(String fileName, String text) {
    final heading = RegExp(r'^\s*(第[一二三四五六七八九十百千0-9]{1,8}[章节回卷部][^\n]{0,30})\s*$', multiLine: true);
    final matches = heading.allMatches(text).toList();
    if (matches.length >= 2) {
      final chapters = <ParsedChapter>[];
      for (var i = 0; i < matches.length; i++) {
        final m = matches[i];
        final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
        final title = m.group(1)!.trim();
        final body = text.substring(m.end, end).trim();
        if (body.isNotEmpty) chapters.add(ParsedChapter(title: title, body: body));
      }
      if (chapters.isNotEmpty) {
        return ParsedBook(title: _titleFromName(fileName), author: '', format: 'txt', chapters: chapters);
      }
    }
    // 没有明确章节标题：按 2200 字左右、优先在换行处切块
    final chunks = <ParsedChapter>[];
    var start = 0;
    var idx = 1;
    while (start < text.length) {
      var end = (start + 2200).clamp(0, text.length);
      if (end < text.length) {
        final nl = text.lastIndexOf('\n', end);
        if (nl > start + 900) end = nl;
      }
      final body = text.substring(start, end).trim();
      if (body.isNotEmpty) chunks.add(ParsedChapter(title: '第 $idx 章', body: body));
      idx++;
      start = end;
    }
    if (chunks.isEmpty) chunks.add(ParsedChapter(title: '第 1 章', body: text));
    return ParsedBook(title: _titleFromName(fileName), author: '', format: 'txt', chapters: chunks);
  }

  static ParsedBook _parseMarkdown(String fileName, String text) {
    final lines = text.split('\n');
    final chapters = <ParsedChapter>[];
    String? currentTitle;
    final body = <String>[];
    String? bookTitle;
    void flush() {
      final content = body.join('\n').trim();
      if (currentTitle != null && content.isNotEmpty) {
        chapters.add(ParsedChapter(title: currentTitle, body: content));
      } else if (currentTitle == null && content.isNotEmpty && chapters.isEmpty) {
        chapters.add(ParsedChapter(title: '开篇', body: content));
      }
      body.clear();
    }

    for (final line in lines) {
      final h = RegExp(r'^(#{1,3})\s+(.+?)\s*#*\s*$').firstMatch(line);
      if (h != null) {
        final level = h.group(1)!.length;
        final title = h.group(2)!.trim();
        if (level == 1 && bookTitle == null && chapters.isEmpty && currentTitle == null && body.every((l) => l.trim().isEmpty)) {
          bookTitle = title;
          continue;
        }
        flush();
        currentTitle = title;
      } else {
        body.add(line);
      }
    }
    flush();
    if (chapters.isEmpty) {
      final t = _parseTxt(fileName, text);
      return ParsedBook(title: bookTitle ?? t.title, author: '', format: 'md', chapters: t.chapters);
    }
    // 如果只有一个 H1 且后面没有分章，按长度再切块，保证章节可读
    if (chapters.length == 1 && chapters.first.body.length > 3600) {
      final sub = _parseTxt(fileName, chapters.first.body);
      return ParsedBook(title: bookTitle ?? chapters.first.title, author: '', format: 'md', chapters: sub.chapters);
    }
    return ParsedBook(title: bookTitle ?? _titleFromName(fileName), author: '', format: 'md', chapters: chapters);
  }

  /// 原生 ZIP 解析的纯 Dart 兼容实现：支持 stored / deflate，不引入 archive 等第三方包。
  static Map<String, Uint8List> unzip(Uint8List bytes) {
    final out = <String, Uint8List>{};
    final bd = ByteData.sublistView(bytes);
    var eocd = -1;
    final minPos = bytes.length > 65557 ? bytes.length - 65557 : 0;
    for (var i = bytes.length - 22; i >= minPos; i--) {
      if (bd.getUint32(i, Endian.little) == 0x06054b50) {
        eocd = i;
        break;
      }
    }
    if (eocd >= 0) {
      final total = bd.getUint16(eocd + 10, Endian.little);
      final cdOffset = bd.getUint32(eocd + 16, Endian.little);
      var p0 = cdOffset;
      for (var i = 0; i < total && p0 + 46 <= bytes.length; i++) {
        if (bd.getUint32(p0, Endian.little) != 0x02014b50) break;
        final method = bd.getUint16(p0 + 10, Endian.little);
        final compSize = bd.getUint32(p0 + 20, Endian.little);
        final nameLen = bd.getUint16(p0 + 28, Endian.little);
        final extraLen = bd.getUint16(p0 + 30, Endian.little);
        final commentLen = bd.getUint16(p0 + 32, Endian.little);
        final lho = bd.getUint32(p0 + 42, Endian.little);
        final name = utf8.decode(bytes.sublist(p0 + 46, p0 + 46 + nameLen), allowMalformed: true);
        final ln = bd.getUint16(lho + 26, Endian.little);
        final le = bd.getUint16(lho + 28, Endian.little);
        final dataStart = lho + 30 + ln + le;
        final dataEnd = (dataStart + compSize).clamp(0, bytes.length);
        if (dataEnd > dataStart) {
          final compressed = bytes.sublist(dataStart, dataEnd);
          Uint8List data;
          if (method == 0) {
            data = Uint8List.fromList(compressed);
          } else if (method == 8) {
            data = Uint8List.fromList(ZLibDecoder(raw: true).convert(compressed));
          } else {
            p0 += 46 + nameLen + extraLen + commentLen;
            continue;
          }
          out[name] = data;
        }
        p0 += 46 + nameLen + extraLen + commentLen;
      }
      if (out.isNotEmpty) return out;
    }
    // 兜底：顺序扫描本地文件头
    var p0 = 0;
    while (p0 + 30 <= bytes.length) {
      final sig = bd.getUint32(p0, Endian.little);
      if (sig != 0x04034b50) {
        p0++;
        continue;
      }
      final flags = bd.getUint16(p0 + 6, Endian.little);
      final method = bd.getUint16(p0 + 8, Endian.little);
      var compSize = bd.getUint32(p0 + 18, Endian.little);
      final nameLen = bd.getUint16(p0 + 26, Endian.little);
      final extraLen = bd.getUint16(p0 + 28, Endian.little);
      final name = utf8.decode(bytes.sublist(p0 + 30, p0 + 30 + nameLen), allowMalformed: true);
      var dataStart = p0 + 30 + nameLen + extraLen;
      if (compSize == 0 && (flags & 8) != 0) {
        // data descriptor: scan next local header / central dir
        var q = dataStart;
        while (q + 4 <= bytes.length && bd.getUint32(q, Endian.little) != 0x08074b50) {
          q++;
        }
        compSize = q > dataStart ? q - dataStart : 0;
      }
      final dataEnd = (dataStart + compSize).clamp(0, bytes.length);
      if (dataEnd > dataStart) {
        final compressed = bytes.sublist(dataStart, dataEnd);
        if (method == 0) {
          out[name] = Uint8List.fromList(compressed);
        } else if (method == 8) {
          try {
            out[name] = Uint8List.fromList(ZLibDecoder(raw: true).convert(compressed));
          } catch (_) {}
        }
      }
      p0 = dataEnd > p0 ? dataEnd : p0 + 4;
    }
    return out;
  }

  static ParsedBook parseEpub(String fileName, Uint8List bytes) {
    final files = unzip(bytes);
    if (files.isEmpty) throw const FormatException('EPUB 无法解压或文件已损坏');
    String read(String path) => utf8.decode(files[path] ?? const [], allowMalformed: true);
    var opfPath = '';
    final container = read('META-INF/container.xml');
    final rootRe = RegExp(r'full-path\s*=\s*"([^"]+)"');
    opfPath = rootRe.firstMatch(container)?.group(1) ?? '';
    if (opfPath.isEmpty) {
      opfPath = files.keys.firstWhere((k) => k.toLowerCase().endsWith('.opf'), orElse: () => '');
    }
    if (opfPath.isEmpty) throw const FormatException('EPUB 缺少 OPF 文件');
    final opf = read(opfPath);
    final opfDir = p.posix.dirname(opfPath);
    String clean(String s) => s.replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').trim();
    final title = clean(RegExp(r'<dc:title[^>]*>([\s\S]*?)</dc:title>', caseSensitive: false).firstMatch(opf)?.group(1) ?? '');
    final author = clean(RegExp(r'<dc:creator[^>]*>([\s\S]*?)</dc:creator>', caseSensitive: false).firstMatch(opf)?.group(1) ?? '');
    final manifest = <String, String>{};
    for (final m in RegExp(r'<item\b[^>]*>', caseSensitive: false).allMatches(opf)) {
      final tag = m.group(0)!;
      final id = RegExp(r'id\s*=\s*"([^"]+)"').firstMatch(tag)?.group(1);
      final href = RegExp(r'href\s*=\s*"([^"]+)"').firstMatch(tag)?.group(1);
      if (id != null && href != null) manifest[id] = Uri.decodeComponent(href);
    }
    final spine = <String>[];
    for (final m in RegExp(r'<itemref\b[^>]*>', caseSensitive: false).allMatches(opf)) {
      final idref = RegExp(r'idref\s*=\s*"([^"]+)"').firstMatch(m.group(0)!)?.group(1);
      if (idref != null && manifest.containsKey(idref)) spine.add(manifest[idref]!);
    }
    final candidates = spine.isNotEmpty
        ? spine
        : files.keys.where((k) => k.toLowerCase().endsWith('.xhtml') || k.toLowerCase().endsWith('.html') || k.toLowerCase().endsWith('.htm')).toList()..sort();
    final chapters = <ParsedChapter>[];
    for (final href in candidates) {
      final full = p.posix.normalize(opfDir == '.' ? href : p.posix.join(opfDir, href));
      final raw = read(full);
      if (raw.trim().isEmpty) continue;
      final doc = html_parser.parse(raw);
      final text = (doc.body?.text ?? doc.documentElement?.text ?? raw).replaceAll(RegExp(r'[ \t]+\n'), '\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
      if (text.isEmpty) continue;
      final heading = doc.querySelector('h1, h2, h3')?.text.trim();
      chapters.add(ParsedChapter(title: heading?.isNotEmpty == true ? heading! : '第 ${chapters.length + 1} 章', body: text));
    }
    if (chapters.isEmpty) throw const FormatException('EPUB 中没有可读章节');
    return ParsedBook(
      title: title.isEmpty ? _titleFromName(fileName) : title,
      author: author,
      format: 'epub',
      chapters: chapters,
    );
  }

  /// 本地轻量语义难度评估：句长、信息密度、抽象词与篇幅综合成 0–5。
  static int estimateDifficulty(String body) {
    final text = body.trim();
    if (text.isEmpty) return 0;
    final chars = text.replaceAll(RegExp(r'\s+'), '').length;
    final sentences = text.split(RegExp(r'[。！？!?；;]')).where((s) => s.trim().isNotEmpty).toList();
    final avg = sentences.isEmpty ? chars.toDouble() : chars / sentences.length;
    final abstractHits = RegExp(r'机制|范式|悖论|模型|框架|抽象|推演|假设|论证|熵|博弈|递归|认知|结构|演化|系统').allMatches(text).length;
    var score = 1;
    if (chars > 1800) score++;
    if (avg > 30) score++;
    if (avg > 46) score++;
    if (abstractHits >= 4) score++;
    if (abstractHits >= 10) score++;
    return score.clamp(0, 5);
  }

  static const Map<String, List<String>> _domainHints = {
    '人工智能': ['人工智能', '机器学习', '模型', '算法', '神经网络', 'AI', '智能'],
    '商业财经': ['商业', '财经', '市场', '投资', '经济', '公司', '成本', '机会成本', '复利'],
    '科学科普': ['科学', '物理', '生物', '宇宙', '实验', '论证', '逻辑', '因果'],
    '心理': ['心理', '情绪', '认知', '习惯', '注意力', '焦虑', '关系'],
    '历史': ['历史', '朝代', '帝国', '战争', '文明', '古代'],
    '文学': ['文学', '小说', '诗', '叙事', '人物', '故事'],
    '职场': ['职场', '管理', '沟通', '团队', '工作', '效率'],
    '健康': ['健康', '睡眠', '运动', '饮食', '身体', '医学'],
  };

  static String inferDomainName(String title, String body, List<Domain> domains) {
    if (domains.isEmpty) return '';
    final sample = '$title\n$body';
    var best = '';
    var bestScore = 0;
    for (final d in domains) {
      var score = 0;
      if (sample.contains(d.name)) score += 6;
      for (final hint in _domainHints[d.name] ?? const <String>[]) {
        if (sample.contains(hint)) score += 1;
      }
      if (score > bestScore) {
        bestScore = score;
        best = d.name;
      }
    }
    for (final e in _domainHints.entries) {
      final d = domains.where((x) => x.name == e.key).firstOrNull;
      if (d == null) continue;
      var s = 0;
      for (final hint in e.value) {
        if (sample.contains(hint)) s += 1;
      }
      if (s > bestScore) {
        bestScore = s;
        best = d.name;
      }
    }
    return best.isEmpty ? domains.first.name : best;
  }

  Future<BookImportResult> _store(ParsedBook parsed, {required String fileName, DateTime? now}) async {
    final n = now ?? DateTime.now();
    if (parsed.chapters.isEmpty) throw const FormatException('书籍没有可读章节');
    final domains = await db.select(db.domains).get();
    final existing = await (db.select(db.books)..where((t) => t.title.equals(parsed.title))).getSingleOrNull();
    final totalChars = parsed.chapters.fold<int>(0, (a, c) => a + c.body.replaceAll(RegExp(r'\s+'), '').length);
    final int bookId;
    if (existing != null) {
      await (db.delete(db.bookChapters)..where((t) => t.bookId.equals(existing.id))).go();
      await (db.update(db.books)..where((t) => t.id.equals(existing.id))).write(BooksCompanion(
        author: Value(parsed.author),
        format: Value(parsed.format),
        fileName: Value(p.basename(fileName)),
        totalChars: Value(totalChars),
        needsFile: const Value(false),
        updatedAt: Value(n),
      ));
      bookId = existing.id;
    } else {
      bookId = await db.into(db.books).insert(BooksCompanion.insert(
            title: parsed.title,
            author: Value(parsed.author),
            format: Value(parsed.format),
            fileName: Value(p.basename(fileName)),
            totalChars: Value(totalChars),
            importedAt: Value(n),
            updatedAt: Value(n),
          ));
    }
    for (var i = 0; i < parsed.chapters.length; i++) {
      final c = parsed.chapters[i];
      final domain = inferDomainName(c.title, c.body, domains);
      await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
            bookId: bookId,
            idx: i + 1,
            title: c.title,
            body: Value(c.body),
            charCount: Value(c.body.replaceAll(RegExp(r'\s+'), '').length),
            difficulty: Value(estimateDifficulty(c.body)),
            domainName: Value(domain),
            createdAt: Value(n),
          ));
    }
    final book = (await (db.select(db.books)..where((t) => t.id.equals(bookId))).getSingle());
    return BookImportResult(book: book, chapters: await chaptersOf(bookId));
  }

  Future<void> recordProgress(int chapterId, double fraction, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    final ch = await chapterById(chapterId);
    if (ch == null || ch.readDone) return;
    final f = fraction.clamp(0.0, 1.0).toDouble();
    await (db.update(db.bookChapters)..where((t) => t.id.equals(chapterId))).write(BookChaptersCompanion(progressFraction: Value(f)));
    await kv.set(StateKeys.chapterProgress(chapterId), f.toStringAsFixed(3));
    final all = await chaptersOf(ch.bookId);
    final overall = all.isEmpty ? 0.0 : all.fold<double>(0, (a, c) => a + (c.id == chapterId ? f : (c.readDone ? 1.0 : c.progressFraction))) / all.length;
    await (db.update(db.books)..where((t) => t.id.equals(ch.bookId))).write(BooksCompanion(
      currentChapterId: Value(chapterId),
      progressFraction: Value(overall.clamp(0.0, 1.0)),
      updatedAt: Value(now),
    ));
  }

  Future<bool> hasFinishedChapter(int chapterId) async {
    final ch = await chapterById(chapterId);
    if (ch != null && ch.readDone) return true;
    return (await kv.get(StateKeys.chapterDone(chapterId))) != null;
  }

  /// 与文章完全一致的真实读完口径：只有调用方在滚动 >=97% 或有效停留 >=45 秒后才会触发。
  Future<WaterChange?> recordChapterFinished(int chapterId, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    final ch = await chapterById(chapterId);
    if (ch == null) return null;
    final book = await getBook(ch.bookId);
    if (book == null) return null;
    final dName = ch.domainName.trim().isEmpty ? '' : ch.domainName.trim();
    if (dName.isEmpty) return null;
    final d = await water.ensureDomain(dName, source: '导入书籍');
    final change = await water.recordEvidence(
      domainId: d.id,
      triggerType: TriggerType.readSuccess,
      refs: ['book_chapter:$chapterId'],
      at: now,
      dedupe: true,
    );
    if (change == null) {
      // 可能已在上一轮记过证据：仍补全本地阅读完成状态
      final done = await hasFinishedChapter(chapterId);
      if (!done) return null;
    } else {
      await kv.set(StateKeys.chapterDone(chapterId), now.toIso8601String());
    }
    await (db.update(db.bookChapters)..where((t) => t.id.equals(chapterId))).write(BookChaptersCompanion(
      readDone: const Value(true),
      readDoneAt: Value(now),
      progressFraction: const Value(1),
    ));
    final all = await chaptersOf(ch.bookId);
    final doneCount = all.where((c) => c.id == chapterId || c.readDone).length;
    await (db.update(db.books)..where((t) => t.id.equals(ch.bookId))).write(BooksCompanion(
      currentChapterId: Value(chapterId),
      progressFraction: Value(all.isEmpty ? 1 : doneCount / all.length),
      updatedAt: Value(now),
    ));
    await growth.recordReadingDay(at: now);
    await growth.addArtifact(
      kind: 'output_card',
      title: '读完一章：${book.title} · ${ch.title}',
      content: {'chapterId': chapterId, 'book': book.title, 'difficulty': ch.difficulty},
      domainName: dName,
      evidenceRefs: ['book_chapter:$chapterId'],
      at: now,
    );
    await growth.checkMilestones(now: now);
    return change;
  }
}