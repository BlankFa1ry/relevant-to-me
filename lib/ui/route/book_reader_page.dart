import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/article_html.dart';
import '../../domain/reader_marks.dart';
import '../../domain/reading_evidence.dart';
import '../../providers.dart';
import '../../services/book_service.dart';
import '../widgets/common.dart';

/// v0.7.0 U2 / v0.7.1 M5：本地书架（TXT / Markdown / EPUB，只在本机保存，不上传、不联网抓书）。
/// v0.7.1 M5：支持按领域 / 按水位筛选；从知识地图锚点跳转时自动带入领域与当前水位。
class BookshelfPage extends ConsumerStatefulWidget {
  final String? initialDomain;
  final int? initialWaterLevel;
  const BookshelfPage({super.key, this.initialDomain, this.initialWaterLevel});

  @override
  ConsumerState<BookshelfPage> createState() => _BookshelfPageState();
}

class _BookshelfPageState extends ConsumerState<BookshelfPage> {
  bool _importing = false;
  String? _domainFilter;
  int? _levelFilter;

  @override
  void initState() {
    super.initState();
    _domainFilter = widget.initialDomain;
    _levelFilter = widget.initialWaterLevel;
  }

  Future<void> _import() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final r = await ref.read(appServicesProvider).books.importFromPicker();
      if (!mounted) return;
      if (r == null) return;
      ref.invalidate(booksProvider);
      ref.invalidate(learningRefreshProvider);
      ref.invalidate(pathProvider);
      showAppSnack(context, '已导入《${r.book.title}》（${r.chapters.length} 章，${r.book.format.toUpperCase()}）');
    } catch (e) {
      if (mounted) showAppSnack(context, '导入失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _openBook(Book b, {int? chapterId}) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookReaderPage(bookId: b.id, initialChapterId: chapterId)));
    if (mounted) {
      ref.invalidate(booksProvider);
      ref.invalidate(pathProvider);
      ref.invalidate(learningRefreshProvider);
    }
  }

  Future<void> _importForBook(Book b) async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final r = await ref.read(appServicesProvider).books.importFromPicker();
      if (!mounted) return;
      if (r == null) return;
      ref.invalidate(booksProvider);
      ref.invalidate(learningRefreshProvider);
      ref.invalidate(pathProvider);
      showAppSnack(context, '已重新选择本地文件，正文已补回《${r.book.title}》');
    } catch (e) {
      if (mounted) showAppSnack(context, '重新选择文件失败：$e', error: true);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(booksProvider);
    final chaptersAsync = ref.watch(bookChaptersProvider);
    final domainRows = ref.watch(domainsProvider).value ?? const <Domain>[];
    final domainLevels = {for (final d in domainRows) d.name: d.waterLevel};
    return Scaffold(
      appBar: AppBar(
        title: const Text('书架'),
        actions: [
          TextButton.icon(
            key: const ValueKey('bookshelf-import'),
            onPressed: _importing ? null : _import,
            icon: _importing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.add_rounded, size: 19),
            label: Text(_importing ? '导入中' : '导入书籍'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        error: (e, _) => Center(child: Text('书架加载失败：$e')),
        data: (books) {
          final allChapters = chaptersAsync.value ?? const <BookChapter>[];
          final availableBookIds = books.where((b) => !b.needsFile).map((b) => b.id).toSet();
          final domains = allChapters.map((c) => c.domainName.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
          if (_domainFilter != null && !domains.contains(_domainFilter)) domains.insert(0, _domainFilter!);

          bool matchDomain(BookChapter c) => _domainFilter == null || c.domainName == _domainFilter;
          bool matchLevel(BookChapter c) => _levelFilter == null || BookService.isChapterWithinZpd(c.difficulty, _levelFilter!);
          bool matchChapter(BookChapter c) => matchDomain(c) && matchLevel(c);
          final filtering = _domainFilter != null || _levelFilter != null;
          final matchedChapters = allChapters
              .where((c) => availableBookIds.contains(c.bookId) && c.body.trim().isNotEmpty && matchChapter(c))
              .toList();
          final shownBooks = filtering
              ? books.where((b) => !b.needsFile && allChapters.any((c) => c.bookId == b.id && c.body.trim().isNotEmpty && matchChapter(c))).toList()
              : books;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              NoticeBar.brand(
                '只导入你主动选择的本地 TXT / Markdown / EPUB；书只存在本机，备份只带元数据与进度。',
                icon: Icons.lock_outline_rounded,
              ),
              if (widget.initialDomain != null) ...[
                const SizedBox(height: 10),
                NoticeBar.gray(
                  '你从知识地图的「${widget.initialDomain}」过来：已按当前水位 Lv.${widget.initialWaterLevel ?? '-'} 筛出难度不越级的章节。你在这个领域停了一阵，读一章比再刷十条资讯更有用；不放宽难度，也不强制你读。',
                ),
              ],
              const SizedBox(height: 12),
              // v0.7.1 M5：按领域 / 按水位筛选
              if (domains.isNotEmpty) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        key: const ValueKey('bookshelf-domain-all'),
                        label: const Text('全部领域'),
                        selected: _domainFilter == null,
                        onSelected: (_) => setState(() => _domainFilter = null),
                      ),
                      for (final name in domains) ...[
                        const SizedBox(width: 6),
                        ChoiceChip(
                          key: ValueKey('bookshelf-domain-$name'),
                          label: Text(name),
                          selected: _domainFilter == name,
                          onSelected: (_) => setState(() => _domainFilter = name),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Text('按水位', style: TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                    ),
                    ChoiceChip(
                      key: const ValueKey('bookshelf-level-all'),
                      label: const Text('全部水位'),
                      selected: _levelFilter == null,
                      onSelected: (_) => setState(() => _levelFilter = null),
                    ),
                    for (var lv = 0; lv <= 5; lv++) ...[
                      const SizedBox(width: 6),
                      ChoiceChip(
                        key: ValueKey('bookshelf-level-$lv'),
                        label: Text('Lv.$lv'),
                        selected: _levelFilter == lv,
                        onSelected: (_) => setState(() => _levelFilter = lv),
                      ),
                    ],
                  ],
                ),
              ),
              if (filtering) ...[
                const SizedBox(height: 8),
                Text(
                  '筛选：${_domainFilter ?? '全部领域'} · ${_levelFilter == null ? '全部水位' : '水位 Lv.$_levelFilter（章节难度 ≤ Lv.${_levelFilter! + 1} 才可读）'} · 匹配 ${matchedChapters.length} 章',
                  key: const ValueKey('bookshelf-filter-summary'),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.brand, height: 1.5),
                ),
              ],
              const SizedBox(height: 12),
              if (books.isEmpty)
                EmptyState(
                  icon: Icons.auto_stories_outlined,
                  title: '书架还是空的',
                  message: '导入一本本地 TXT / Markdown / EPUB。没有书时，路线会自动用内置离线内容或文章补位，不会放宽水位。',
                  actionLabel: '选择本地文件导入',
                  onAction: _import,
                )
              else if (shownBooks.isEmpty)
                EmptyState(
                  icon: Icons.filter_alt_off_outlined,
                  title: '这个筛选下没有匹配章节',
                  message: '可以切换领域 / 水位，或导入一本这个领域的本地 TXT / Markdown / EPUB。',
                  actionLabel: '清除筛选',
                  onAction: () => setState(() {
                    _domainFilter = null;
                    _levelFilter = null;
                  }),
                )
              else
                for (final b in shownBooks) ...[
                  _bookCard(b, allChapters, domainLevels, filtering ? matchChapter : null),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }

  Widget _bookCard(Book b, List<BookChapter> allChapters, Map<String, int> domainLevels, bool Function(BookChapter)? chapterFilter) {
    final own = allChapters.where((c) => c.bookId == b.id).toList()
      ..sort((x, y) => x.idx.compareTo(y.idx));
    final matched = own.where((c) => c.body.trim().isNotEmpty && (chapterFilter == null || chapterFilter(c))).toList();
    final recent = own.where((c) => c.id == b.currentChapterId).firstOrNull ?? matched.firstOrNull ?? own.firstOrNull;
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BookCover(book: b),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _openBook(b),
                            child: Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.35)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Pill(text: b.format.toUpperCase(), fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${b.author.isEmpty ? '本机导入' : b.author} · ${b.totalChars} 字 · 阅读 ${(b.progressFraction * 100).round()}%',
                      style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recent == null
                          ? '最近阅读：尚未开始'
                          : '最近阅读：第 ${recent.idx} 章 ${recent.title} · ${recent.readDone ? '已读完' : '${(recent.progressFraction * 100).round()}%'}',
                      key: ValueKey('bookshelf-recent-${b.id}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: b.progressFraction.clamp(0.0, 1.0), minHeight: 6, backgroundColor: AppColors.line, color: AppColors.brand),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (b.needsFile) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text('备份未包含书原文，请重新选择本地文件补回正文（进度已保留）', style: TextStyle(fontSize: 12, color: Color(0xFF8A5300), height: 1.4)),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _importing ? null : () => _importForBook(b),
                  child: const Text('重新选择文件'),
                ),
              ],
            ),
          ],
          if (matched.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 6),
            const Text('章节难度 · 水位对照（点章节直达阅读）', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, fontWeight: FontWeight.w600)),
            for (final c in matched.take(8))
              InkWell(
                key: ValueKey('bookshelf-chapter-${c.id}'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => _openBook(b, chapterId: c.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(c.readDone ? Icons.check_circle_rounded : Icons.menu_book_outlined, size: 17, color: c.readDone ? AppColors.brand : AppColors.inkFaint),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('第 ${c.idx} 章 ${c.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            const SizedBox(height: 2),
                            Text(
                              '难度 Lv.${c.difficulty} · ${c.domainName} · ${BookService.chapterWaterComparison(c, domainLevels)}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.inkFaint),
                    ],
                  ),
                ),
              ),
            if (matched.length > 8)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('还有 ${matched.length - 8} 章，点开书后可在章节跳转里查看', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
              ),
          ],
        ],
      ),
    );
  }
}

/// v0.8.0：每本书自动生成一张「书封」——按书名换一套纸感配色，书架不再只是同样的白卡片。
class _BookCover extends StatelessWidget {
  final Book book;
  const _BookCover({required this.book});

  static const _palettes = <List<Color>>[
    [Color(0xFF2E6B5E), Color(0xFF5A9686)],
    [Color(0xFFB26A2C), Color(0xFFD99B5C)],
    [Color(0xFF3F5D7A), Color(0xFF6B8AA6)],
    [Color(0xFF7A4B53), Color(0xFFA56C74)],
    [Color(0xFF6B5B3E), Color(0xFF9B8760)],
    [Color(0xFF456B55), Color(0xFF739B80)],
  ];

  @override
  Widget build(BuildContext context) {
    final title = book.title.trim().isEmpty ? '书' : book.title.trim();
    final seed = title.codeUnits.fold<int>(0, (a, b) => a + b) + book.format.length;
    final colors = _palettes[seed % _palettes.length];
    final pct = book.progressFraction.clamp(0.0, 1.0);
    final tag = book.needsFile ? '待补' : (pct >= 0.999 ? '读完' : (pct > 0.01 ? '在读' : book.format.toUpperCase()));
    final initial = title.substring(0, title.length > 1 ? 2 : 1);
    return Container(
      width: 58,
      height: 84,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), bottomLeft: Radius.circular(4), topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
        boxShadow: [BoxShadow(color: colors[0].withValues(alpha: 0.28), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 6, color: Colors.black.withValues(alpha: 0.15)),
          ),
          Positioned(right: -14, bottom: -16, child: Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle))),
          Positioned(
            left: 12,
            top: 9,
            right: 5,
            child: Text(initial, maxLines: 2, overflow: TextOverflow.clip, style: const TextStyle(fontSize: 17, color: Colors.white, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: 0.5)),
          ),
          Positioned(
            left: 11,
            right: 6,
            bottom: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 2, width: 16, color: Colors.white.withValues(alpha: 0.4)),
                const SizedBox(height: 4),
                Text(tag, style: const TextStyle(fontSize: 8.5, color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// v0.7.0 U2：章节阅读页——复用 article_html 富文本块 + reader_marks 划词高亮，
/// 支持字号、进度、章节跳转；与文章共用同一套真实读完判定（≥97% 或有效停留 45s 且读一半）。
class BookReaderPage extends ConsumerStatefulWidget {
  final int bookId;
  final int? initialChapterId;
  const BookReaderPage({super.key, required this.bookId, this.initialChapterId});

  @override
  ConsumerState<BookReaderPage> createState() => _BookReaderPageState();
}

class _BookReaderPageState extends ConsumerState<BookReaderPage> {
  final ScrollController _scroll = ScrollController();
  Book? _book;
  List<BookChapter> _chapters = const [];
  BookChapter? _chapter;
  List<ReaderMark> _marks = const [];
  List<HtmlBlock> _blocks = const [];
  double _savedFraction = 0;
  double _fontSize = 17;
  bool _finishRecorded = false;
  bool _finishing = false;
  Timer? _dwellTimer;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _dwellTimer?.cancel();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final svc = ref.read(appServicesProvider);
    try {
      final b = await svc.books.getBook(widget.bookId);
      if (b == null) throw '书籍不存在';
      final list = await svc.books.chaptersOf(b.id);
      if (list.isEmpty) throw '这本书没有章节（备份恢复后请回书架重新选择本地文件）';
      final target = list.where((c) => c.id == (widget.initialChapterId ?? b.currentChapterId)).firstOrNull ?? list.first;
      if (!mounted) return;
      setState(() {
        _book = b;
        _chapters = list;
        _loading = false;
      });
      await _openChapter(target, pushState: false);
    } catch (e) {
      if (mounted) setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _openChapter(BookChapter c, {bool pushState = true}) async {
    _dwellTimer?.cancel();
    final svc = ref.read(appServicesProvider);
    final done = await svc.books.hasFinishedChapter(c.id);
    final saved = double.tryParse((await svc.kv.get(StateKeys.chapterProgress(c.id))) ?? '') ?? c.progressFraction;
    final marksRaw = await svc.kv.get('book.marks.${c.id}');
    final marks = <ReaderMark>[];
    if (marksRaw != null && marksRaw.isNotEmpty) {
      try {
        for (final e in (jsonDecode(marksRaw) as List)) {
          final m = e as Map;
          marks.add(ReaderMark(start: (m['start'] as num).toInt(), end: (m['end'] as num).toInt(), quote: (m['quote'] ?? '').toString()));
        }
      } catch (_) {}
    }
    final html = c.body
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .map((p) => '<p>${const HtmlEscape().convert(p).replaceAll('\n', '<br/>')}</p>')
        .join('\n');
    final parsed = parseArticleHtml(html, fallbackPlain: c.body);
    if (!mounted) return;
    setState(() {
      _chapter = c;
      _savedFraction = done ? 1.0 : saved.clamp(0.0, 1.0);
      _finishRecorded = done;
      _marks = marks;
      _blocks = parsed.blocks.isNotEmpty ? parsed.blocks : [ParagraphBlock([HtmlInline(c.body)])];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await svc.books.recordProgress(c.id, _savedFraction);
      } catch (_) {}
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
    _dwellTimer = Timer(const Duration(seconds: ReadingEvidenceRule.dwellSeconds), () {
      if (!mounted || _finishRecorded || _chapter?.id != c.id) return;
      final shortChapter = _scroll.hasClients && _scroll.position.maxScrollExtent <= 0;
      if (ReadingEvidenceRule.shouldFinishByDwell(readFraction: _savedFraction, dwell: const Duration(seconds: ReadingEvidenceRule.dwellSeconds), shortArticle: shortChapter)) {
        _finishChapter();
      }
    });
    if (pushState && mounted) setState(() {});
  }

  void _onScroll() {
    if (!_scroll.hasClients || _chapter == null) return;
    final max = _scroll.position.maxScrollExtent;
    final f = max <= 0 ? 1.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    if (f >= ReadingEvidenceRule.finishScrollFraction) {
      _savedFraction = 1.0;
      unawaited(ref.read(appServicesProvider).books.recordProgress(_chapter!.id, 1.0));
      _finishChapter();
      return;
    }
    if ((f - _savedFraction).abs() >= 0.049 && f > 0.02) {
      _savedFraction = f;
      unawaited(ref.read(appServicesProvider).books.recordProgress(_chapter!.id, f));
      if (mounted) setState(() {});
    }
  }

  void _finishChapter() {
    final c = _chapter;
    if (c == null || _finishRecorded || _finishing) return;
    _finishing = true;
    _dwellTimer?.cancel();
    final svc = ref.read(appServicesProvider);
    unawaited(() async {
      try {
        final change = await svc.books.recordChapterFinished(c.id);
        await svc.paths.syncChapterCompletion(c.id);
        if (!mounted) return;
        setState(() => _finishRecorded = true);
        ref.invalidate(booksProvider);
        ref.invalidate(pathProvider);
        ref.invalidate(waterLogsProvider);
        ref.invalidate(domainsProvider);
        ref.invalidate(weeklyProvider);
        ref.invalidate(growthArtifactsProvider);
        ref.invalidate(learningRefreshProvider);
        if (change != null && change.leveledUp) {
          showAppSnack(context, '读完这一章，水位升到 Lv.${change.newLevel}（${change.domainName}）');
        } else {
          showAppSnack(context, '读完这一章（真实阅读证据已记录）');
        }
      } catch (e) {
        if (mounted) showAppSnack(context, '记录失败：$e', error: true);
      } finally {
        _finishing = false;
      }
    }());
  }

  Future<void> _toggleMark(HtmlBlock b) async {
    final c = _chapter;
    if (c == null || b.plainText.trim().isEmpty) return;
    final start = b.plainStart;
    final end = start + b.plainText.length;
    final exists = _marks.any((m) => m.start == start && m.end == end);
    final next = exists
        ? _marks.where((m) => !(m.start == start && m.end == end)).toList()
        : [..._marks, ReaderMark(start: start, end: end, quote: b.plainText.trim())];
    setState(() => _marks = next);
    await ref.read(appServicesProvider).kv.set(
          'book.marks.${c.id}',
          jsonEncode(next.map((m) => {'start': m.start, 'end': m.end, 'quote': m.quote}).toList()),
        );
    if (mounted) showAppSnack(context, exists ? '已取消这段高亮' : '已高亮这一段（长按可切换）');
  }

  Future<void> _openChapters() async {
    final c = _chapter;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 14, 8),
                child: Row(
                  children: [
                    const Text('章节跳转', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text('共 ${_chapters.length} 章', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _chapters.length,
                  itemBuilder: (_, i) {
                    final ch = _chapters[i];
                    final active = ch.id == c?.id;
                    return ListTile(
                      dense: true,
                      leading: Icon(ch.readDone ? Icons.check_circle_rounded : Icons.menu_book_outlined, size: 19, color: ch.readDone ? AppColors.brand : AppColors.inkFaint),
                      title: Text(ch.title, style: TextStyle(fontSize: 13.5, fontWeight: active ? FontWeight.w800 : FontWeight.w500)),
                      subtitle: Text('难度 Lv.${ch.difficulty} · ${ch.domainName}${ch.readDone ? ' · 已读完' : ''}', style: const TextStyle(fontSize: 11.5)),
                      trailing: active ? const Pill(text: '当前', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11) : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        _openChapter(ch);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(strokeWidth: 2.4)));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('阅读')),
        body: EmptyState(icon: Icons.error_outline_rounded, title: '无法打开这本书', message: _error!),
      );
    }
    final c = _chapter!;
    final idx = _chapters.indexWhere((e) => e.id == c.id);
    final prev = idx > 0 ? _chapters[idx - 1] : null;
    final next = idx >= 0 && idx + 1 < _chapters.length ? _chapters[idx + 1] : null;
    final overall = _book?.progressFraction ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${_book?.title ?? ''} · 全书 ${(overall * 100).round()}%', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400, color: AppColors.inkFaint)),
          ],
        ),
        actions: [
          IconButton(tooltip: '缩小字号', onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(13, 26).toDouble()), icon: const Icon(Icons.text_decrease_rounded)),
          IconButton(tooltip: '放大字号', onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(13, 26).toDouble()), icon: const Icon(Icons.text_increase_rounded)),
          IconButton(tooltip: '章节跳转', onPressed: _openChapters, icon: const Icon(Icons.list_rounded)),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: _savedFraction.clamp(0.0, 1.0), minHeight: 3, backgroundColor: AppColors.line, color: AppColors.brand),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Pill(text: '章节 ${idx + 1}/${_chapters.length}', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                    Pill(text: '难度 Lv.${c.difficulty}', fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
                    if (c.domainName.isNotEmpty) Pill(text: c.domainName, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
                    if (_finishRecorded) const Pill(text: '已读完', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('长按任意段落可高亮 / 取消高亮；滑到底或有效停留 45 秒且读到一半才算读完这一章。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5)),
                const SizedBox(height: 14),
                for (final b in _blocks) _blockWidget(b),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (prev != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openChapter(prev),
                          icon: const Icon(Icons.chevron_left_rounded, size: 18),
                          label: const Text('上一章'),
                        ),
                      ),
                    if (prev != null && next != null) const SizedBox(width: 10),
                    if (next != null)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _openChapter(next),
                          icon: const Icon(Icons.chevron_right_rounded, size: 18),
                          label: const Text('下一章'),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    _finishRecorded ? '这一章已留下真实阅读证据' : '读完进度 ${(_savedFraction * 100).round()}%（滑到底 ≥97% 或有效停留 45 秒）',
                    style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _blockWidget(HtmlBlock b) {
    final text = b.plainText;
    if (text.trim().isEmpty) return const SizedBox.shrink();
    final segments = segmentMarkedText(text: text, baseOffset: b.plainStart, marks: _marks);
    final isHeading = b is HeadingBlock;
    return GestureDetector(
      onLongPress: () => _toggleMark(b),
      child: Padding(
        padding: EdgeInsets.only(bottom: isHeading ? 10 : 12),
        child: Text.rich(
          TextSpan(
            children: [
              for (final s in segments)
                TextSpan(
                  text: s.text,
                  style: TextStyle(
                    fontSize: isHeading ? _fontSize + 3 : _fontSize,
                    fontWeight: isHeading ? FontWeight.w800 : FontWeight.w400,
                    height: 1.8,
                    color: AppColors.ink,
                    backgroundColor: s.highlighted ? const Color(0xFFFFE8A3) : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}