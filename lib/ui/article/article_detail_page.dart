import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../domain/article_html.dart';
import '../../domain/offline_cards.dart';
import '../../domain/reading_evidence.dart';
import '../../domain/reader_marks.dart';
import '../share/share_cards.dart';
import '../../providers.dart';
import '../../services/ai_task_service.dart';
import '../../services/tts_service.dart';
import '../../services/water_level_service.dart';
import '../widgets/common.dart';
import 'in_app_browser_page.dart';
import 'url_import_sheet.dart';

final articleStreamProvider = StreamProvider.autoDispose.family<Article?, int>((ref, id) {
  return ref.watch(appServicesProvider).articles.watchArticle(id);
});

/// 08 文章详情：桥接卡 / 正文 / 高亮·笔记·收藏 / 阅读原文 / 前置概念解释卡
class ArticleDetailPage extends ConsumerStatefulWidget {
  final int articleId;
  final String? waterMark;

  const ArticleDetailPage({super.key, required this.articleId, this.waterMark});

  @override
  ConsumerState<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends ConsumerState<ArticleDetailPage> {
  bool _aiActive = false;
  bool _dense = false;
  String _goal = '';
  List<String> _knownConcepts = const [];
  BridgeCardData? _bridge;
  List<ConceptCard>? _concepts;
  bool _loadingBridge = false;
  bool _loadingConcepts = false;

  // v0.3：阅读进度 / 朗读 / 三句话速览
  final ScrollController _scroll = ScrollController();
  double _savedFraction = 0;
  bool _restoring = false;
  bool _progressRestored = false;
  bool _speaking = false;
  Timer? _ttsWatch;
  TtsService? _speaker;
  String? _tldr;
  bool _loadingTldr = false;

  // v0.5.1：读完证据（滚到底 / 有效停留）、真实高亮偏移、离线规则卡、富文本渲染与朗读进度
  static const TextStyle _bodyStyle = TextStyle(fontSize: 16.5, height: 1.85, color: AppColors.ink, letterSpacing: 0.2);
  List<ReaderMark> _marks = const [];
  bool _finishRecorded = false;
  String? _readFeedback; // v0.6.2 H6：懂了 / 半懂 / 没懂
  Timer? _dwellTimer;
  BridgeCardData? _offlineBridge;
  List<ConceptCard>? _offlineConcepts;
  final Set<String> _loadedImages = {};
  final Map<int, GlobalKey> _blockKeys = {};
  final List<TapGestureRecognizer> _recognizers = [];
  String? _parsedHtmlKey;
  ParsedArticleHtml? _parsedCache;
  // 朗读进度与当前句高亮
  List<String> _ttsSentences = const [];
  List<Duration> _ttsDurations = const [];
  int _ttsIndex = -1;
  Duration _ttsElapsed = Duration.zero;
  Timer? _ttsTick;
  int _activeStart = -1;
  int _activeEnd = -1;
  String _bodyPlain = '';
  // v0.6.0 F3：高亮回跳后的短暂闪烁区间（1.2 秒后恢复）
  int? _flashStart;
  int? _flashEnd;
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _ttsWatch?.cancel();
    _ttsTick?.cancel();
    _dwellTimer?.cancel();
    _flashTimer?.cancel();
    for (final r in _recognizers) {
      try {
        r.dispose();
      } catch (_) {}
    }
    for (final r in _tapPool.values) {
      try {
        r.dispose();
      } catch (_) {}
    }
    try {
      _speaker?.stop();
    } catch (_) {}
    if (!_restoring && _scroll.hasClients && _scroll.position.maxScrollExtent > 0) {
      final f = (_scroll.offset / _scroll.position.maxScrollExtent).clamp(0.0, 1.0);
      if (f > 0.02) {
        // 离开页面时保存最后一次进度（fire-and-forget）
        try {
          unawaited(ref.read(appServicesProvider).articles.saveReadProgress(widget.articleId, f));
        } catch (_) {}
      }
    }
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  /// v0.5.1 / v0.7.0 U1+U8：真实阅读证据——读到底（≥97%）或有效停留（≥45 秒且读到一半）才记一次 read_success，
  /// 并与路线步骤共用同一套判定；正文读完会自动回写路线 article 步骤与 readSuccess 证据。
  void _finishReading() {
    if (_finishRecorded) return;
    _finishRecorded = true;
    _dwellTimer?.cancel();
    if (mounted) setState(() {});
    final svc = ref.read(appServicesProvider);
    unawaited(svc.articles.recordFinishReading(widget.articleId).then((c) async {
      await svc.paths.syncArticleCompletion(widget.articleId);
      if (!mounted) return;
      if (c != null && c.leveledUp) _showWaterSnack(c);
      ref.invalidate(weeklyProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(pathProvider);
    }));
  }

  void _onScroll() {
    if (_restoring || !_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    if (max <= 0) return;
    final f = (_scroll.offset / max).clamp(0.0, 1.0);
    if (f >= ReadingEvidenceRule.finishScrollFraction) {
      // 读到底：记满，之后卡片会显示“已读”，并留下「读完」证据
      if (_savedFraction < 1.0) {
        _savedFraction = 1.0;
        unawaited(ref.read(appServicesProvider).articles.saveReadProgress(widget.articleId, 1.0));
      }
      _finishReading();
      return;
    }
    if ((f - _savedFraction).abs() >= 0.049 && f > 0.02) {
      _savedFraction = f;
      unawaited(ref.read(appServicesProvider).articles.saveReadProgress(widget.articleId, f));
    }
  }

  Future<void> _reloadMarks() async {
    final svc = ref.read(appServicesProvider);
    final notes = await svc.db.select(svc.db.userNotes).get();
    final mine = notes.where((n) => n.articleId == widget.articleId && n.quoteText.trim().isNotEmpty).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    final marks = <ReaderMark>[];
    for (final n in mine) {
      if (n.offsetEnd > n.offsetStart) {
        marks.add(ReaderMark(start: n.offsetStart, end: n.offsetEnd, quote: n.quoteText, noteId: n.id));
      }
    }
    if (!mounted) return;
    setState(() => _marks = marks);
  }

  Future<void> _init() async {
    final svc = ref.read(appServicesProvider);
    _speaker = svc.speaker;
    final a = await svc.articles.getArticle(widget.articleId);
    if (a == null) return;
    await svc.articles.markOpened(a.id);
    _finishRecorded = await svc.articles.hasFinishedReading(a.id);
    _readFeedback = await svc.kv.get(StateKeys.readFeedback(a.id));
    _dwellTimer?.cancel();
    _dwellTimer = Timer(const Duration(seconds: ReadingEvidenceRule.dwellSeconds), () {
      if (!mounted || _finishRecorded) return;
      final shortArticle = _scroll.hasClients && _scroll.position.maxScrollExtent <= 0;
      if (ReadingEvidenceRule.shouldFinishByDwell(readFraction: _savedFraction, dwell: Duration(seconds: ReadingEvidenceRule.dwellSeconds), shortArticle: shortArticle)) {
        _finishReading();
      }
    });
    final status = await svc.ai.runtimeStatus();
    final dense = await svc.kv.getBool(StateKeys.bridgeDense(a.id));
    final profile = await svc.profile.getProfileView();
    final bridge = await svc.ai.cachedBridge(a.id);
    final concepts = await svc.ai.cachedConcepts(a.id);
    final tldr = await svc.ai.cachedTldr(a.id);
    final savedProgress = await svc.articles.readProgress(a.id);
    final primary = await svc.articles.primaryDomain(a);
    // v0.5.1：knownConcepts 只取「当前文章 + 当前主领域内文章」的高亮，不再混用全库任意文章的旧句子
    final relatedIds = <int>{a.id};
    if (primary != null) {
      final all = await svc.db.select(svc.db.articles).get();
      for (final x in all) {
        if (x.id != a.id && decodeTopics(x.topics).containsKey(primary.id)) relatedIds.add(x.id);
      }
    }
    final notes = await svc.db.select(svc.db.userNotes).get();
    final quotes = notes
        .where((n) => relatedIds.contains(n.articleId) && n.quoteText.trim().isNotEmpty)
        .map((n) => n.quoteText.replaceAll('\n', ' ').trim())
        .map((q) => q.length > 26 ? '${q.substring(0, 26)}…' : q)
        .toSet()
        .take(8)
        .toList();
    final known = <String>[
      ...profile.knownDomains,
      if (primary != null) primary.name,
      ...quotes,
    ];
    if (!mounted) return;
    setState(() {
      _aiActive = status.aiActive;
      _dense = dense;
      _goal = profile.goal;
      _knownConcepts = known;
      _bridge = bridge;
      _concepts = concepts;
      _tldr = tldr;
      _savedFraction = savedProgress;
      // v0.5.1：未配置 AI / AI 不可用时，桥接卡与概念卡走离线规则模板，核心卖点不打折
      _offlineBridge = bridge == null ? buildOfflineBridge(title: a.title, known: known, goal: profile.goal, dense: dense) : null;
      _offlineConcepts = (concepts == null || concepts.isEmpty)
          ? buildOfflineConcepts(title: a.title, plainText: a.plainTextCache)
          : null;
    });
    await _reloadMarks();
    // 回到上次读到的位置（只恢复一次；读到最后 95% 就不再跳）
    if (!_progressRestored && savedProgress > 0.03 && savedProgress < 0.95) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _progressRestored || !_scroll.hasClients) return;
        _progressRestored = true;
        final max = _scroll.position.maxScrollExtent;
        if (max <= 0) return;
        _restoring = true;
        _scroll.jumpTo(max * savedProgress);
        _restoring = false;
        final pct = (savedProgress * 100).round();
        showAppSnack(context, '已回到上次读到的位置（$pct%）');
      });
    }
  }

  Future<void> _generateTldr(Article a) async {
    if (_loadingTldr) return;
    setState(() => _loadingTldr = true);
    final svc = ref.read(appServicesProvider);
    final text = await svc.ai.generateTldr(article: a);
    if (!mounted) return;
    setState(() {
      _loadingTldr = false;
      if (text != null) _tldr = text;
    });
    if (text == null) {
      ref.invalidate(aiStatusProvider);
      if (mounted) showAppSnack(context, '速览暂时生成失败（不影响阅读）', error: true);
    }
  }

  Future<void> _stopTts() async {
    _ttsWatch?.cancel();
    _ttsTick?.cancel();
    try {
      await _speaker?.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _speaking = false;
        _ttsIndex = -1;
        _ttsElapsed = Duration.zero;
        _activeStart = -1;
        _activeEnd = -1;
      });
    }
  }

  void _updateTtsProgress() {
    if (!_speaking || _ttsSentences.isEmpty) return;
    var total = Duration.zero;
    for (final d in _ttsDurations) {
      total += d;
    }
    var elapsed = _ttsElapsed + _ttsTickStep;
    var idx = 0;
    var acc = Duration.zero;
    for (var i = 0; i < _ttsDurations.length; i++) {
      acc += _ttsDurations[i];
      if (elapsed <= acc) {
        idx = i;
        break;
      }
      idx = i;
    }
    var changed = false;
    if (idx != _ttsIndex) {
      _ttsIndex = idx;
      final located = _locateSentence(_ttsSentences[idx]);
      _activeStart = located?.$1 ?? -1;
      _activeEnd = located?.$2 ?? -1;
      changed = true;
    }
    if (elapsed >= total) elapsed = total;
    _ttsElapsed = elapsed;
    if (changed && mounted) {
      setState(() {});
      _scrollToActiveSentence();
    }
  }

  static const Duration _ttsTickStep = Duration(milliseconds: 200);

  /// 在正文里找当前朗读句的偏移（用于高亮）；找不到（例如标题句）返回 null。
  (int, int)? _locateSentence(String sentence) {
    if (_bodyPlain.isEmpty) return null;
    final candidates = <String>[
      sentence,
      sentence.replaceFirst(RegExp(r'[。！？!?；;，,、\s]+$'), ''),
    ];
    for (final c in candidates) {
      if (c.trim().length < 2) continue;
      final i = _bodyPlain.indexOf(c);
      if (i >= 0) return (i, i + c.length);
    }
    return null;
  }

  void _scrollToActiveSentence() {
    if (_activeStart < 0 || _bodyPlain.isEmpty || !_scroll.hasClients) return;
    final parsed = _parsedCache;
    if (parsed == null || !parsed.hasTextBlocks) return;
    final blocks = [for (final b in parsed.blocks) (start: b.plainStart, length: b.plainText.length)];
    final idx = blockIndexAtOffset(blocks, _activeStart);
    if (idx < 0) return;
    final b = parsed.blocks[idx];
    final frac = b.plainText.isEmpty ? 0.0 : ((_activeStart - b.plainStart) / b.plainText.length).clamp(0.0, 1.0).toDouble();
    unawaited(_scrollToBlockChar(idx, frac));
  }

  /// v0.6.0 F3：先把目标块滚入视野，再按块内字符偏移比例估算块内位置，细滚到那一句/那一字附近。
  Future<void> _scrollToBlockChar(int blockIndex, double fraction) async {
    final ctx = _blockKeys[blockIndex]?.currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 280), alignment: 0.2);
    if (!mounted || !_scroll.hasClients) return;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;
    final h = ro.size.height;
    if (h <= 0) return;
    final delta = h * fraction.clamp(0.0, 1.0);
    if (delta < 1) return;
    final target = (_scroll.offset + delta).clamp(_scroll.position.minScrollExtent, _scroll.position.maxScrollExtent).toDouble();
    await _scroll.animateTo(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
  }

  Future<void> _toggleTts(Article a) async {
    final svc = ref.read(appServicesProvider);
    _speaker = svc.speaker;
    if (_speaking) {
      await _stopTts();
      return;
    }
    final text = TtsService.articleSpeechText(a.title, a.plainTextCache);
    final ok = await svc.speaker.speak(text);
    if (!mounted) return;
    if (ok) {
      final sentences = TtsService.splitSentences(text);
      setState(() {
        _speaking = true;
        _ttsSentences = sentences;
        _ttsDurations = [for (final s in sentences) TtsService.estimateSentenceDuration(s)];
        _ttsIndex = -1;
        _ttsElapsed = Duration.zero;
        _activeStart = -1;
        _activeEnd = -1;
      });
      _ttsTick?.cancel();
      _ttsTick = Timer.periodic(_ttsTickStep, (_) => _updateTtsProgress());
      _ttsWatch?.cancel();
      _ttsWatch = Timer.periodic(const Duration(seconds: 3), (t) async {
        final still = await svc.speaker.isSpeaking();
        if (!still && mounted && _speaking) {
          t.cancel();
          _ttsTick?.cancel();
          setState(() {
            _speaking = false;
            _ttsIndex = -1;
            _ttsElapsed = Duration.zero;
            _activeStart = -1;
            _activeEnd = -1;
          });
        }
      });
      showAppSnack(context, '开始朗读，当前句会高亮跟随；点右上角可随时停止');
    } else {
      showAppSnack(context, '这台设备暂时无法调用系统朗读（可在系统设置里启用「文字转语音」）', error: true);
    }
  }

  Future<void> _generateBridge() async {
    final svc = ref.read(appServicesProvider);
    final a = await svc.articles.getArticle(widget.articleId);
    if (a == null) return;
    setState(() => _loadingBridge = true);
    final card = await svc.ai.generateBridgeCard(
      article: a,
      knownConcepts: _knownConcepts,
      goal: _goal,
      dense: _dense,
    );
    if (!mounted) return;
    setState(() {
      _loadingBridge = false;
      if (card != null) _bridge = card;
    });
    if (card == null) {
      ref.invalidate(aiStatusProvider);
      if (mounted) showAppSnack(context, '桥接卡暂时生成失败，已自动隐藏（不影响阅读）', error: true);
    }
  }

  Future<void> _generateConcepts() async {
    final svc = ref.read(appServicesProvider);
    final a = await svc.articles.getArticle(widget.articleId);
    if (a == null) return;
    setState(() => _loadingConcepts = true);
    final cards = await svc.ai.generateConceptCards(article: a);
    if (!mounted) return;
    setState(() {
      _loadingConcepts = false;
      if (cards != null) _concepts = cards;
    });
    if (cards == null) {
      ref.invalidate(aiStatusProvider);
      if (mounted) showAppSnack(context, '前置概念卡暂时生成失败，已自动隐藏', error: true);
    }
  }

  Future<void> _toggleFavorite() async {
    final svc = ref.read(appServicesProvider);
    final on = await svc.articles.toggleFavorite(widget.articleId);
    if (!mounted) return;
    showAppSnack(context, on ? '已收藏，可在「沉淀 → 收藏」里找到' : '已取消收藏');
  }

  Future<void> _openOriginal(Article a) async {
    final svc = ref.read(appServicesProvider);
    // v0.5.1：先校验 URL，再记录「打开过原文」；「打开」不再直接写 read_success 水位证据（读完证据见 _finishReading）
    final uri = Uri.tryParse(a.url.trim());
    if (uri == null || !uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
      showAppSnack(context, '原文链接无效', error: true);
      return;
    }
    await svc.articles.recordOriginalOpen(a.id);
    if (!mounted) return;
    // v0.5：阅读原文在应用内 WebView 打开（页面里仍可手动「在浏览器打开」兜底）
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => InAppBrowserPage(url: uri.toString(), title: uri.host),
    ));
    if (mounted) {
      ref.invalidate(weeklyProvider);
      ref.invalidate(domainsProvider);
    }
  }

  Future<void> _openLink(String href) async {
    final uri = Uri.tryParse(href.trim());
    if (uri == null || !uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
      showAppSnack(context, '链接无效，已忽略', error: true);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => InAppBrowserPage(url: uri.toString(), title: uri.host),
    ));
  }

  Future<void> _jumpToMark(ReaderMark m) async {
    final parsed = _parsedCache;
    if (parsed == null || !parsed.hasTextBlocks) {
      showAppSnack(context, '高亮：${m.quote.length > 24 ? '${m.quote.substring(0, 24)}…' : m.quote}');
      return;
    }
    // v0.6.0 F3：块级定位 + 块内字符比例估算；偏移失配时按引文模糊查找并说明原因
    final loc = locateMarkInBlocks(parsed, m);
    if (loc == null) {
      showAppSnack(context, '没找到这条高亮对应的原文位置（文章可能已更新或文字有改动），按引文模糊查找也未命中');
      return;
    }
    setState(() {
      _flashStart = loc.absStart;
      _flashEnd = loc.absEnd;
    });
    _flashTimer?.cancel();
    _flashTimer = Timer(markFlashDuration, () {
      if (!mounted) return;
      setState(() {
        _flashStart = null;
        _flashEnd = null;
      });
    });
    await _scrollToBlockChar(loc.blockIndex, loc.fraction);
    if (!mounted) return;
    if (loc.fuzzy) {
      final clip = m.quote.length > 20 ? '${m.quote.substring(0, 20)}…' : m.quote;
      showAppSnack(context, '${loc.reason}：$clip');
    } else {
      showAppSnack(context, '已定位到高亮所在句子');
    }
  }

  void _showWaterSnack(WaterChange c) {
    if (c.leveledUp) {
      showAppSnack(context, '水位上升！「${c.domainName}」Lv.${c.oldLevel} → Lv.${c.newLevel}');
    }
  }

  /// v0.7.2 N3：高亮生成洞察卡（高亮句 + 本人备注 + 文章标题；不含全文 / URL / 订阅源）。
  Future<void> _openInsightCard(Article article, ReaderMark m) async {
    var noteText = '';
    if (m.noteId != null) {
      final svc = ref.read(appServicesProvider);
      final row = await (svc.db.select(svc.db.userNotes)..where((t) => t.id.equals(m.noteId!))).getSingleOrNull();
      noteText = row?.noteText ?? '';
    }
    if (!mounted) return;
    final data = InsightCardData(quote: m.quote, note: noteText, articleTitle: article.title);
    await showShareCardPreview(
      context,
      title: '洞察卡',
      subtitle: '只包含高亮句、你的备注与文章标题；不含正文全文、文章链接、订阅源或任何个人身份信息。',
      fileNamePrefix: 'relevant-to-me-insight-${article.id}',
      gallery: ref.read(appServicesProvider).gallery,
      shareSubject: '与我有关 · 洞察卡',
      shareText: '与我有关 · 洞察卡',
      cardBuilder: (ratio) => InsightShareCard(data: data, ratio: ratio),
    );
  }

  Future<void> _saveHighlight(String quote, String rating, {int offsetStart = 0, int offsetEnd = 0}) async {
    final svc = ref.read(appServicesProvider);
    final change = await svc.articles.addHighlight(
      articleId: widget.articleId,
      quote: quote,
      offsetStart: offsetStart,
      offsetEnd: offsetEnd,
      rating: rating,
    );
    if (!mounted) return;
    if (change == null) {
      showAppSnack(context, '已高亮。这篇还没归入领域，暂不计入水位证据');
    } else if (change.leveledUp) {
      _showWaterSnack(change);
    } else {
      final trigger = SelfRating.toTrigger(rating);
      var streakText = '';
      if (TriggerType.strong.contains(trigger)) {
        final streak = await svc.water.strongStreak(change.domainId);
        streakText = ' · 连续「懂」$streak/${RuleConstants.strongEvidenceNeeded}';
      }
      if (!mounted) return;
      showAppSnack(context, '已记录：${TriggerType.label(trigger)}$streakText');
    }
    if (rating == SelfRating.notRead) {
      final dense = await svc.kv.getBool(StateKeys.bridgeDense(widget.articleId));
      if (mounted) setState(() => _dense = dense);
    }
    await _reloadMarks();
    ref.invalidate(weeklyProvider);
  }

  Future<void> _openHighlightSheet({String initialQuote = '', int offsetStart = 0, int offsetEnd = 0}) async {
    final quoteCtrl = TextEditingController(text: initialQuote);
    String? rating;
    final result = await showModalBottomSheet<({String quote, String rating})>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheet) {
          final canSave = quoteCtrl.text.trim().isNotEmpty && rating != null;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('高亮这一句', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 19)),
                const SizedBox(height: 4),
                const Text('这块你本来懂吗？选一个，帮我们更新你的知识水位。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                const SizedBox(height: 12),
                TextField(
                  controller: quoteCtrl,
                  maxLines: 3,
                  minLines: 1,
                  onChanged: (_) => setSheet(() {}),
                  decoration: const InputDecoration(labelText: '高亮内容', hintText: '在正文里划选后再点高亮，或直接粘贴/输入句子'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _RatingOption(
                      label: SelfRating.understood,
                      hint: '读懂了，这句有用',
                      icon: Icons.check_circle_outline_rounded,
                      selected: rating == SelfRating.understood,
                      color: AppColors.brand,
                      onTap: () => setSheet(() => rating = SelfRating.understood),
                    ),
                    const SizedBox(width: 8),
                    _RatingOption(
                      label: SelfRating.blurry,
                      hint: '有点绕，半懂不懂',
                      icon: Icons.help_outline_rounded,
                      selected: rating == SelfRating.blurry,
                      color: AppColors.reviewBlue,
                      onTap: () => setSheet(() => rating = SelfRating.blurry),
                    ),
                    const SizedBox(width: 8),
                    _RatingOption(
                      label: SelfRating.notRead,
                      hint: '其实是第一次见',
                      icon: Icons.fiber_new_outlined,
                      selected: rating == SelfRating.notRead,
                      color: AppColors.amber,
                      onTap: () => setSheet(() => rating = SelfRating.notRead),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: canSave ? () => Navigator.pop(ctx, (quote: quoteCtrl.text.trim(), rating: rating!)) : null,
                    child: const Text('保存高亮'),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
    quoteCtrl.dispose();
    if (result == null || !mounted) return;
    // 记录真实偏移：只输入/改动了文本时，偏移按 0 处理（不假装知道位置）
    final trimmed = result.quote.trim();
    final sameAsInitial = trimmed.isNotEmpty && trimmed == initialQuote.trim() && offsetEnd > offsetStart;
    await _saveHighlight(
      result.quote,
      result.rating,
      offsetStart: sameAsInitial ? offsetStart : 0,
      offsetEnd: sameAsInitial ? offsetEnd : 0,
    );
  }

  Future<void> _openChat(Article article) async {
    if (!_aiActive) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _ArticleChatSheet(article: article),
    );
    ref.invalidate(aiStatusProvider);
  }

  /// 划词「AI 解释」：选中一句 → 弹层里用人话解释（v0.2）
  Future<void> _explainSelection(Article article, String selected) async {
    final svc = ref.read(appServicesProvider);
    final future = svc.ai.explainSelection(article: article, selectedText: selected);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 18 + MediaQuery.of(ctx).viewInsets.bottom),
        child: FutureBuilder<String?>(
          future: future,
          builder: (ctx, snap) {
            final Widget body;
            if (snap.connectionState != ConnectionState.done) {
              body = const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Row(children: [
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
                  SizedBox(width: 12),
                  Text('AI 正在读这句话…', style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft)),
                ]),
              );
            } else if (snap.data == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) => ref.invalidate(aiStatusProvider));
              body = const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('AI 解释暂时不可用（可能超时、额度用尽或已熔断）。已自动隐藏，不影响阅读；可到「AI 配置」里测试连接。', style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.6)),
              );
            } else {
              body = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AiBadge(text: 'AI 解释 · 仅供参考'),
                  const SizedBox(height: 8),
                  Text(snap.data!, style: const TextStyle(fontSize: 15, color: AppColors.ink, height: 1.7)),
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 17, color: AppColors.brand),
                    const SizedBox(width: 6),
                    Text('这句话什么意思', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 18)),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
                  child: Text('“${selected.trim()}”', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.55)),
                ),
                const SizedBox(height: 12),
                body,
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openNoteSheet({String initialQuote = ''}) async {
    final svc = ref.read(appServicesProvider);
    final article = await svc.articles.getArticle(widget.articleId);
    final quoteCtrl = TextEditingController(text: initialQuote);
    final noteCtrl = TextEditingController();
    var aiLoading = false;
    String? aiError;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheet) {
          Future<void> generateWithAi() async {
            if (article == null || aiLoading) return;
            setSheet(() {
              aiLoading = true;
              aiError = null;
            });
            final text = await svc.ai.generateReadingNote(article: article);
            if (!ctx.mounted) return;
            setSheet(() {
              aiLoading = false;
              if (text == null) {
                aiError = 'AI 暂时没写成（可能超时或已熔断），你可以自己写几句，或稍后再试。';
              } else {
                noteCtrl.text = text;
                noteCtrl.selection = TextSelection.collapsed(offset: text.length);
              }
            });
            if (text == null) ref.invalidate(aiStatusProvider);
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('写一条笔记', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 19)),
                const SizedBox(height: 4),
                const Text('只保存在本机；可用于之后的推荐理由与桥接卡。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                const SizedBox(height: 12),
                TextField(controller: quoteCtrl, maxLines: 2, minLines: 1, decoration: const InputDecoration(labelText: '引用（可选）')),
                const SizedBox(height: 10),
                TextField(controller: noteCtrl, maxLines: 6, minLines: 3, autofocus: !_aiActive, decoration: const InputDecoration(labelText: '我的想法', hintText: '写下你的理解、疑问或联想…')),
                if (_aiActive) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: aiLoading ? null : generateWithAi,
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        icon: aiLoading
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.auto_awesome, size: 16, color: AppColors.brand),
                        label: Text(aiLoading ? 'AI 正在写…' : '没思路？让 AI 先写一版（可改）'),
                      ),
                      const SizedBox(width: 8),
                      const AiBadge(),
                    ],
                  ),
                  if (aiError != null) ...[
                    const SizedBox(height: 6),
                    Text(aiError!, style: const TextStyle(fontSize: 12.5, color: AppColors.danger, height: 1.45)),
                  ],
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('保存笔记'),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
    final quote = quoteCtrl.text.trim();
    final text = noteCtrl.text.trim();
    quoteCtrl.dispose();
    noteCtrl.dispose();
    if (saved != true || !mounted) return;
    if (quote.isEmpty && text.isEmpty) {
      showAppSnack(context, '笔记是空的，没有保存');
      return;
    }
    await svc.articles.addNote(articleId: widget.articleId, quote: quote, noteText: text);
    if (mounted) showAppSnack(context, '笔记已保存，可在「沉淀」查看');
    ref.invalidate(weeklyProvider);
  }

  @override
  Widget build(BuildContext context) {
    final articleAsync = ref.watch(articleStreamProvider(widget.articleId));
    final article = articleAsync.value;
    if (article == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('文章')),
        body: Center(
          child: articleAsync.isLoading ? const CircularProgressIndicator(strokeWidth: 2.4) : const Text('文章不存在或已被删除'),
        ),
      );
    }
    final source = ref.watch(subscriptionsProvider).value?.where((s) => s.id == article.subscriptionId).firstOrNull;
    final sourceTitle = source?.title ?? displaySourceTitle(article.subscriptionId, const {});
    final isOfflinePack = article.subscriptionId == kOfflinePackSubscriptionId;
    // v0.6.0 F7：该源最近一次抓取被标为「纯跳转摘要源」时，在正文前引导用「存一篇好文章」补全内容
    final appState = ref.watch(appStateProvider).value ?? const <String, String>{};
    final isSummaryOnly = source != null && appState[StateKeys.feedSummaryOnly(source.id)] == '1';
    final paragraphs = (article.plainTextCache ?? '').split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    // v0.5.1：优先用抓取时缓存的正文 HTML 做富文本渲染；没有 HTML / 解析不出文本时退回纯文本
    final html = article.contentHtmlCache;
    ParsedArticleHtml parsed;
    if (_parsedHtmlKey == html && _parsedCache != null) {
      parsed = _parsedCache!;
    } else {
      parsed = parseArticleHtml(html);
      _parsedCache = parsed;
      _parsedHtmlKey = html;
    }
    final useRich = parsed.hasTextBlocks;
    final bodyPlain = useRich ? parsed.plainText : paragraphs.join('\n\n');
    _bodyPlain = bodyPlain;
    final isFavorite = article.favoritedAt != null;
    _articleForMenu = article;

    return Scaffold(
      appBar: AppBar(
        title: Text(sourceTitle, style: const TextStyle(fontSize: 16)),
        actions: [
          if (_aiActive)
            IconButton(
              tooltip: '和这篇聊聊',
              icon: const Icon(Icons.forum_outlined),
              onPressed: () => _openChat(article),
            ),
          IconButton(
            tooltip: _speaking ? '停止朗读' : '朗读文章',
            icon: Icon(_speaking ? Icons.stop_circle_rounded : Icons.headphones_rounded, color: _speaking ? AppColors.brand : null),
            onPressed: () => _toggleTts(article),
          ),
          // v0.6.0 F1：顶栏收藏按钮已删除，收藏只保留在底部操作栏（与高亮 / 笔记 / 阅读原文并列）
        ],
      ),
      body: Column(
        children: [
          if (_speaking) _buildTtsBar(),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Row(
                  children: [
                    if (widget.waterMark != null) ...[WaterMarkChip(widget.waterMark!), const SizedBox(width: 6)],
                    DepthPill(article.depthTag),
                    const SizedBox(width: 6),
                    if (article.status == ArticleStatus.read || article.readAt != null) const Pill(text: '已读', fg: AppColors.inkSoft, bg: Color(0xFFEFEBE1)),
                  ],
                ),
                const SizedBox(height: 12),
                SelectableText(article.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 24, height: 1.38)),
                const SizedBox(height: 12),
                Text(
                  [
                    if (source != null) source.title else if (article.subscriptionId != kOfflinePackSubscriptionId && article.subscriptionId != kUserImportSubscriptionId) '未知来源',
                    if (article.author != null && article.author!.trim().isNotEmpty) article.author!,
                    fullTime(article.publishedAt ?? article.fetchedAt),
                    '约 ${readingMinutes(article.plainTextCache)} 分钟',
                    '抓取于 ${humanTime(article.fetchedAt)}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.6),
                ),
                if (isSummaryOnly) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showUrlImportSheet(context, ref, initialText: article.url),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F0F8),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFC8DBEE)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.link_rounded, size: 17, color: Color(0xFF2F5D8A)),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '该源只提供摘要，点此存一篇好文章',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF2F5D8A), height: 1.4),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF2F5D8A)),
                        ],
                      ),
                    ),
                  ),
                ],
                if (article.summary != null && article.summary!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AiPanelCard(
                    title: 'AI 摘要',
                    icon: Icons.auto_awesome_rounded,
                    trailing: const AiBadge(text: '仅供参考'),
                    child: Text(article.summary!, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft, height: 1.65)),
                  ),
                ],
                // ---------------- 本篇高亮（v0.5.1：点击回跳到原文位置） ----------------
                if (_marks.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.highlight_alt_rounded, size: 15, color: AppColors.inkSoft),
                      const SizedBox(width: 5),
                      Text('本篇高亮 ${_marks.length} 处 · 点按回跳', style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final m in _marks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Flexible(
                                child: ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: const Color(0xFFFFF6D6),
                                  side: const BorderSide(color: Color(0xFFE8D48A), width: 0.8),
                                  label: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 210),
                                    child: Text(
                                      m.quote.replaceAll('\n', ' ').trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12, color: AppColors.ink),
                                    ),
                                  ),
                                  onPressed: () => _jumpToMark(m),
                                ),
                              ),
                              const SizedBox(width: 4),
                              TextButton.icon(
                                key: ValueKey('insight-card-${m.noteId ?? m.start}'),
                                onPressed: () => _openInsightCard(article, m),
                                style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
                                icon: const Icon(Icons.style_rounded, size: 14),
                                label: const Text('生成洞察卡', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
                // ---------------- AI 三句话速览（v0.3） ----------------
                if (_aiActive) ...[
                  const SizedBox(height: 12),
                  _buildTldrSection(article),
                ],
                // ---------------- 和这篇聊聊（v0.2；v0.6.0 F2 统一卡片排版） ----------------
                if (_aiActive) ...[
                  const SizedBox(height: 12),
                  AiPanelCard(
                    title: '和这篇聊聊',
                    icon: Icons.forum_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('有没看懂的地方？只依据原文回答；文章没写到的会直说。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6)),
                        const SizedBox(height: 10),
                        AiPanelActionButton(
                          label: '就这篇提问',
                          icon: Icons.forum_outlined,
                          onPressed: () => _openChat(article),
                        ),
                      ],
                    ),
                  ),
                ],
                // ---------------- 桥接卡（v0.5.1：未配 AI 时显示离线规则卡） ----------------
                const SizedBox(height: 12),
                _buildBridgeSection(),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 14),
                // ---------------- 正文 ----------------
                if (bodyPlain.trim().isEmpty)
                  Text('未能抓取到正文内容，请点击下方「阅读原文」查看。', style: Theme.of(context).textTheme.bodySmall)
                else if (!useRich)
                  _selectableBlock(bodyPlain, 0, _bodyStyle)
                else
                  ..._buildRichBlocks(parsed),
                const SizedBox(height: 16),
                Text(isOfflinePack ? '这篇内容来自「$kOfflinePackSourceTitle」离线内容包，无需联网；来源与许可见文末。' : '内容抓取自「$sourceTitle」，版权归原作者所有，请以原文为准。', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5)),
                // ---------------- 前置概念解释卡（v0.5.1：未配 AI 时显示离线规则卡） ----------------
                const SizedBox(height: 14),
                _buildConceptsSection(),
                if (_finishRecorded) ...[
                  const SizedBox(height: 12),
                  _buildReadFeedbackCard(),
                ],
                const SizedBox(height: 10),
              ],
            ),
          ),
          _buildBottomBar(article, isFavorite),
        ],
      ),
    );
  }

  final Map<String, TapGestureRecognizer> _tapPool = {};
  Article? _articleForMenu;

  TapGestureRecognizer _tap(String key, VoidCallback onTap) {
    final r = _tapPool[key] ??= TapGestureRecognizer();
    r.onTap = onTap;
    return r;
  }

  List<InlineSpan> _segmentsSpans(String text, int baseOffset, {TextStyle? baseStyle, String? href}) {
    final segs = segmentMarkedText(
      text: text,
      baseOffset: baseOffset,
      marks: _marks,
      activeStart: _activeStart >= 0 ? _activeStart : null,
      activeEnd: _activeEnd >= 0 ? _activeEnd : null,
      flashStart: _flashStart,
      flashEnd: _flashEnd,
    );
    final out = <InlineSpan>[];
    for (final s in segs) {
      var st = baseStyle;
      if (s.active) {
        st = (st ?? const TextStyle()).merge(const TextStyle(backgroundColor: Color(0xFFCDE9DE)));
      } else if (s.flash) {
        // v0.6.0 F3：回跳命中后短暂闪烁（1.2 秒）
        st = (st ?? const TextStyle()).merge(const TextStyle(backgroundColor: Color(0xFFFFCF4D)));
      } else if (s.highlighted) {
        st = (st ?? const TextStyle()).merge(const TextStyle(backgroundColor: Color(0xFFFFF0B3)));
      }
      TapGestureRecognizer? rec;
      if (s.highlighted && s.mark != null) {
        final m = s.mark!;
        rec = _tap('mark:${m.noteId ?? ''}:${m.start}:${m.end}', () => _jumpToMark(m));
      } else if (href != null) {
        final h = href;
        rec = _tap('link:$h', () => _openLink(h));
      }
      out.add(TextSpan(text: s.text, style: st, recognizer: rec));
    }
    return out;
  }

  List<InlineSpan> _spansFor(String text, int baseOffset, {List<HtmlInline>? inlines, TextStyle? baseStyle}) {
    if (inlines == null || inlines.isEmpty) return _segmentsSpans(text, baseOffset, baseStyle: baseStyle);
    final out = <InlineSpan>[];
    var off = baseOffset;
    for (final inl in inlines) {
      var st = baseStyle ?? const TextStyle();
      if (inl.bold) st = st.merge(const TextStyle(fontWeight: FontWeight.w700));
      if (inl.italic) st = st.merge(const TextStyle(fontStyle: FontStyle.italic));
      if (inl.code) {
        st = st.merge(const TextStyle(fontFamily: 'monospace', fontSize: 14.5, backgroundColor: Color(0xFFF0EDE4)));
      }
      if (inl.href != null) {
        st = st.merge(const TextStyle(color: AppColors.brand, decoration: TextDecoration.underline, decorationColor: AppColors.brand));
      }
      out.addAll(_segmentsSpans(inl.text, off, baseStyle: st, href: inl.href));
      off += inl.text.length;
    }
    return out;
  }

  /// 块级可选正文：真实偏移 = 块起始偏移 + 块内选区起止。
  Widget _selectableBlock(String text, int baseOffset, TextStyle style, {List<HtmlInline>? inlines, TextAlign? textAlign}) {
    return SelectableText.rich(
      TextSpan(style: style, children: _spansFor(text, baseOffset, inlines: inlines, baseStyle: style)),
      textAlign: textAlign ?? TextAlign.start,
      contextMenuBuilder: (ctx, state) {
        final items = [...state.contextMenuButtonItems];
        final sel = state.textEditingValue.selection;
        if (sel.isValid && !sel.isCollapsed) {
          final selected = sel.textInside(state.textEditingValue.text);
          final absStart = baseOffset + sel.start;
          final absEnd = baseOffset + sel.end;
          items.insert(
            0,
            ContextMenuButtonItem(
              label: '高亮',
              onPressed: () {
                state.hideToolbar();
                _openHighlightSheet(initialQuote: selected, offsetStart: absStart, offsetEnd: absEnd);
              },
            ),
          );
          if (_aiActive) {
            items.insert(
              1,
              ContextMenuButtonItem(
                label: 'AI 解释',
                onPressed: () {
                  state.hideToolbar();
                  final art = _articleForMenu;
                  if (art != null) _explainSelection(art, selected);
                },
              ),
            );
          }
        } else {
          items.insert(
            0,
            ContextMenuButtonItem(
              label: '高亮…',
              onPressed: () {
                state.hideToolbar();
                _openHighlightSheet();
              },
            ),
          );
        }
        return AdaptiveTextSelectionToolbar.buttonItems(anchors: state.contextMenuAnchors, buttonItems: items);
      },
    );
  }

  Widget _imageBlock(int i, ImageBlock b) {
    final host = Uri.tryParse(b.src)?.host ?? '';
    if (!_loadedImages.contains(b.src)) {
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _loadedImages.add(b.src)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              const Icon(Icons.image_outlined, size: 26, color: AppColors.inkFaint),
              const SizedBox(height: 6),
              Text(
                b.alt.trim().isNotEmpty ? '图片：${b.alt.trim()}' : '文章配图',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                '来自 $host · 点按后加载（本应用不自动加载外部图片）',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.inkFaint, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        b.src,
        fit: BoxFit.contain,
        loadingBuilder: (ctx, child, p) => p == null
            ? child
            : const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
              ),
        errorBuilder: (ctx, e, st) => Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
          child: Text('图片加载失败（$host）${b.alt.trim().isNotEmpty ? ' · ${b.alt.trim()}' : ''}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
        ),
      ),
    );
  }

  Widget _tableBlock(TableBlock t) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        border: TableBorder.all(color: AppColors.line, width: 0.8),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          for (var r = 0; r < t.rows.length; r++)
            TableRow(
              decoration: r == 0 ? const BoxDecoration(color: Color(0xFFF3F6F4)) : null,
              children: [
                for (final cell in t.rows[r])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        cell,
                        style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink, fontWeight: r == 0 ? FontWeight.w700 : FontWeight.w400),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<Widget> _buildRichBlocks(ParsedArticleHtml parsed) {
    final out = <Widget>[];
    for (var i = 0; i < parsed.blocks.length; i++) {
      final b = parsed.blocks[i];
      final key = _blockKeys.putIfAbsent(i, () => GlobalKey());
      final Widget child;
      double bottom = 12;
      if (b is HeadingBlock) {
        final fs = switch (b.level) {
          1 => 23.0,
          2 => 20.5,
          3 => 18.5,
          _ => 17.0,
        };
        bottom = 10;
        child = _selectableBlock(
          b.plainText,
          b.plainStart,
          TextStyle(fontSize: fs, height: 1.45, fontWeight: FontWeight.w800, color: AppColors.ink),
          inlines: b.inlines,
        );
      } else if (b is ParagraphBlock) {
        child = _selectableBlock(b.plainText, b.plainStart, _bodyStyle, inlines: b.inlines);
      } else if (b is QuoteBlock) {
        child = Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: AppColors.brand, width: 3)),
            color: Color(0xFFF6F8F6),
          ),
          child: _selectableBlock(
            b.plainText,
            b.plainStart,
            const TextStyle(fontSize: 15.5, height: 1.75, color: AppColors.inkSoft),
            inlines: b.inlines,
          ),
        );
      } else if (b is CodeBlock) {
        child = Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFF2B2F2E), borderRadius: BorderRadius.circular(12)),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              b.code,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.6, color: Color(0xFFE9EFEC)),
            ),
          ),
        );
      } else if (b is ListBlock) {
        final rows = <Widget>[];
        var off = b.plainStart;
        for (var k = 0; k < b.items.length; k++) {
          final item = b.items[k];
          rows.add(Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(b.ordered ? '${k + 1}.' : '•', style: const TextStyle(fontSize: 15, color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
                  ),
                ),
                Expanded(child: _selectableBlock(item, off, _bodyStyle)),
              ],
            ),
          ));
          off += item.length + 1;
        }
        child = Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
        bottom = 6;
      } else if (b is TableBlock) {
        child = _tableBlock(b);
        bottom = 16;
      } else if (b is ImageBlock) {
        child = _imageBlock(i, b);
        bottom = 14;
      } else {
        child = const SizedBox.shrink();
      }
      out.add(Padding(key: key, padding: EdgeInsets.only(bottom: bottom), child: child));
    }
    return out;
  }

  Widget _buildTtsBar() {
    var total = Duration.zero;
    for (final d in _ttsDurations) {
      total += d;
    }
    final frac = total.inMilliseconds <= 0 ? 0.0 : (_ttsElapsed.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final cur = (_ttsIndex >= 0 && _ttsIndex < _ttsSentences.length) ? _ttsSentences[_ttsIndex] : '';
    final clip = cur.length > 26 ? '${cur.substring(0, 26)}…' : cur;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
      color: const Color(0xFFF0F6F3),
      child: Row(
        children: [
          const Icon(Icons.headphones_rounded, size: 17, color: AppColors.brand),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _ttsSentences.isEmpty
                      ? '正在准备朗读…'
                      : '正在朗读 ${(_ttsIndex < 0 ? 0 : _ttsIndex + 1)}/${_ttsSentences.length} · 当前句：$clip',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.ink, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(value: frac, minHeight: 4, backgroundColor: const Color(0xFFDCE8E2), color: AppColors.brand),
                ),
              ],
            ),
          ),
          TextButton(onPressed: _stopTts, style: TextButton.styleFrom(visualDensity: VisualDensity.compact), child: const Text('停止')),
        ],
      ),
    );
  }

  Widget _buildTldrSection(Article article) {
    final text = _tldr;
    if (text == null || text.trim().isEmpty) {
      return AiPanelActionButton(
        label: _loadingTldr ? '正在提炼三句话…' : 'AI 三句话速览：这篇到底说了啥',
        icon: Icons.bolt_outlined,
        loading: _loadingTldr,
        onPressed: () => _generateTldr(article),
      );
    }
    return AiPanelCard(
      title: 'AI 三句话速览',
      icon: Icons.bolt_rounded,
      trailing: const AiBadge(),
      child: Text(text, style: const TextStyle(fontSize: 14, color: AppColors.ink, height: 1.7)),
    );
  }

  Widget _buildBridgeSection() {
    final bridge = _bridge;
    if (bridge != null) return _bridgeCard(bridge, offline: false);
    if (!_aiActive) {
      final offline = _offlineBridge;
      if (offline == null) return const SizedBox.shrink();
      return _bridgeCard(offline, offline: true);
    }
    return AiPanelActionButton(
      label: _loadingBridge ? '正在搭脚手架…' : '生成桥接卡：这篇挂在你已知的哪个概念上？',
      icon: Icons.account_tree_outlined,
      loading: _loadingBridge,
      onPressed: _generateBridge,
    );
  }

  Widget _bridgeCard(BridgeCardData bridge, {required bool offline}) {
    return AiPanelCard(
      title: '桥接卡',
      icon: Icons.account_tree_rounded,
      trailing: offline
          ? const Pill(text: '离线规则卡', fg: AppColors.inkSoft, bg: Color(0xFFE9EEE9), fontSize: 11)
          : const AiBadge(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_dense)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Pill(text: '加密度', fg: AppColors.amber, bg: AppColors.amberSoft, fontSize: 11),
            ),
          if (bridge.known.isNotEmpty)
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 14.5, height: 1.6, color: AppColors.ink),
                children: [
                  const TextSpan(text: '这篇需要你已知  ', style: TextStyle(color: AppColors.inkSoft)),
                  TextSpan(text: bridge.known.join('、'), style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          if (bridge.known.isNotEmpty) const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.subdirectory_arrow_right_rounded, size: 18, color: AppColors.brand)),
              const SizedBox(width: 5),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(fontSize: 14.5, height: 1.6, color: AppColors.ink),
                    children: [
                      const TextSpan(text: '会带你到  ', style: TextStyle(color: AppColors.inkSoft)),
                      TextSpan(text: bridge.reach, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (offline) ...[
            const SizedBox(height: 8),
            const Text('依据：你的画像领域 + 这篇文章的标题，本地拼装；未联网、未调用 AI。配置 AI 后可生成更贴合的版本。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5)),
          ],
        ],
      ),
    );
  }

  Widget _buildConceptsSection() {
    final cards = _concepts;
    if (cards != null && cards.isNotEmpty) return _conceptList(cards, offline: false);
    if (!_aiActive) {
      final off = _offlineConcepts ?? const <ConceptCard>[];
      if (off.isEmpty) return const SizedBox.shrink();
      return _conceptList(off, offline: true);
    }
    return AiPanelActionButton(
      label: _loadingConcepts ? '正在梳理前置概念…' : '生成前置概念解释卡（最多 3 张）',
      icon: Icons.layers_outlined,
      loading: _loadingConcepts,
      onPressed: _generateConcepts,
    );
  }

  Widget _conceptList(List<ConceptCard> cards, {required bool offline}) {
    return AiPanelCard(
      title: '前置概念解释卡',
      icon: Icons.layers_outlined,
      trailing: offline
          ? const Pill(text: '离线规则卡', fg: AppColors.inkSoft, bg: Color(0xFFE9EEE9), fontSize: 11)
          : const AiBadge(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (offline) ...[
            const Text('未配置 AI：以下从文中命中的常见术语与原句拼装，未联网、未生成新内容。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5)),
            const SizedBox(height: 8),
          ],
          for (var k = 0; k < cards.length; k++)
            Padding(
              padding: EdgeInsets.only(bottom: k == cards.length - 1 ? 0 : 8),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: Container(
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    leading: const Icon(Icons.school_outlined, size: 19, color: AppColors.brand),
                    title: Text(cards[k].term, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    children: [Align(alignment: Alignment.centerLeft, child: Text(cards[k].explanation, style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.65)))],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// v0.6.2 H6：读完证据之后的三选反馈（轻量、可改选；不替代真实读完判定）
  Widget _buildReadFeedbackCard() {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.tips_and_updates_outlined, size: 17, color: AppColors.brand),
              SizedBox(width: 6),
              Expanded(child: Text('读完这一篇，你现在的感觉是？', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink))),
            ],
          ),
          const SizedBox(height: 6),
          const Text('这一步在你真的读到底 / 有效停留之后才出现；点选会按水位双向校准规则记一条领域证据，放心按真实感觉选。', style: TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.5)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final f in ReadFeedback.all)
                ChoiceChip(
                  label: Text(f),
                  selected: _readFeedback == f,
                  onSelected: (_) => _recordReadFeedback(f),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _recordReadFeedback(String feedback) async {
    setState(() => _readFeedback = feedback);
    final svc = ref.read(appServicesProvider);
    final c = await svc.articles.recordReadFeedback(widget.articleId, feedback);
    if (!mounted) return;
    ref.invalidate(weeklyProvider);
    ref.invalidate(domainsProvider);
    ref.invalidate(waterLogsProvider);
    if (c != null && c.leveledUp) {
      _showWaterSnack(c);
    } else if (c != null && c.newLevel < c.oldLevel) {
      showAppSnack(context, '已记录「$feedback」：水位按双向校准规则降了 1 级（${c.domainName}）');
    } else {
      showAppSnack(context, '已记录「$feedback」，会作为「${c?.domainName ?? '对应领域'}」的水位证据');
    }
  }

  Widget _buildBottomBar(Article article, bool isFavorite) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.line, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 10),
          child: Row(
            children: [
              _ToolButton(icon: Icons.highlight_alt_rounded, label: '高亮', onTap: () => _openHighlightSheet()),
              _ToolButton(icon: Icons.edit_note_rounded, label: '笔记', onTap: () => _openNoteSheet()),
              _ToolButton(
                icon: isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                label: isFavorite ? '已收藏' : '收藏',
                active: isFavorite,
                onTap: _toggleFavorite,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: article.subscriptionId == kOfflinePackSubscriptionId
                    ? Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: const Color(0xFFF5EAD0), borderRadius: BorderRadius.circular(12)),
                        child: const Text('内置内容 · 离线可用，无需联网', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF5C4A1E))),
                      )
                    : FilledButton.icon(
                        onPressed: () => _openOriginal(article),
                        icon: const Icon(Icons.open_in_new_rounded, size: 19),
                        label: const Text('阅读原文'),
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  const _ToolButton({required this.icon, required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.brand : AppColors.inkSoft;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 23, color: color),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _RatingOption extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _RatingOption({required this.label, required this.hint, required this.icon, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.12) : AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : AppColors.line, width: selected ? 1.5 : 0.9),
          ),
          child: Column(
            children: [
              Icon(icon, size: 22, color: selected ? color : AppColors.inkSoft),
              const SizedBox(height: 5),
              Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: selected ? color : AppColors.ink)),
              const SizedBox(height: 2),
              Text(hint, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint, height: 1.3)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 「和这篇聊聊」：带文章上下文的多轮 AI 问答弹层（v0.2）。
/// 只把当前文章的正文节选 + 本次会话的对话发给用户自己配置的 AI 端点。
/// v0.5.1：对话历史保存在本机数据库（ai_artifacts, kind=chat），关闭再打开仍可回看，最多保留 40 轮。
class _ArticleChatSheet extends ConsumerStatefulWidget {
  final Article article;
  const _ArticleChatSheet({required this.article});

  @override
  ConsumerState<_ArticleChatSheet> createState() => _ArticleChatSheetState();
}

class _ArticleChatSheetState extends ConsumerState<_ArticleChatSheet> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<AiChatTurn> _turns = [];
  bool _busy = false;
  String? _error;

  static const _suggestions = [
    '这篇文章最核心的观点是什么？',
    '用大白话解释一下它的关键概念',
    '读完这篇，我最该记住哪 3 点？',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHistory());
  }

  Future<void> _loadHistory() async {
    final svc = ref.read(appServicesProvider);
    final saved = await svc.ai.loadChatTurns(widget.article.id);
    if (!mounted) return;
    setState(() {
      if (_turns.isEmpty && saved.isNotEmpty) _turns.addAll(saved);
    });
    if (saved.isNotEmpty) _scrollDown();
  }

  Future<void> _persist() async {
    try {
      await ref.read(appServicesProvider).ai.saveChatTurns(widget.article.id, _turns);
    } catch (_) {
      // 历史保存失败不影响本次问答
    }
  }

  Future<void> _clearHistory() async {
    final svc = ref.read(appServicesProvider);
    await svc.ai.clearChatTurns(widget.article.id);
    if (!mounted) return;
    setState(() {
      _turns.clear();
      _error = null;
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 120, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    });
  }

  Future<void> _send([String? preset]) async {
    final q = (preset ?? _ctrl.text).trim();
    if (q.isEmpty || _busy) return;
    _ctrl.clear();
    final history = List<AiChatTurn>.from(_turns);
    setState(() {
      _turns.add(AiChatTurn(AiChatTurn.user, q));
      _busy = true;
      _error = null;
    });
    _scrollDown();
    final svc = ref.read(appServicesProvider);
    unawaited(_persist());
    final answer = await svc.ai.askAboutArticle(article: widget.article, history: history, question: q);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (answer == null) {
        _error = 'AI 这次没回答上来（可能超时、额度用尽或已熔断）。稍后再试，或到「AI 配置」里测一下连接。';
      } else {
        _turns.add(AiChatTurn(AiChatTurn.assistant, answer));
      }
    });
    if (answer != null) unawaited(_persist());
    if (answer == null) ref.invalidate(aiStatusProvider);
    _scrollDown();
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: screenH * 0.74,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 18, color: AppColors.brand),
                  const SizedBox(width: 6),
                  const Text('和这篇聊聊', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(width: 8),
                  const AiBadge(),
                  const Spacer(),
                  if (_turns.isNotEmpty)
                    IconButton(
                      tooltip: '清空历史对话',
                      onPressed: _busy ? null : _clearHistory,
                      icon: const Icon(Icons.delete_sweep_outlined, size: 20, color: AppColors.inkFaint),
                    ),
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded, color: AppColors.inkFaint)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.article_outlined, size: 14, color: AppColors.inkFaint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(widget.article.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                children: [
                  if (_turns.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                      child: const Text(
                        '只依据这篇文章的正文节选回答：先给结论，再给原文依据；文章没写到的会直说「文章没提到」。每次提问才发送一次请求，不消耗流量后台。',
                        style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('可以这样问', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                    const SizedBox(height: 6),
                    for (final s in _suggestions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _send(s),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(color: AppColors.brandSoft, borderRadius: BorderRadius.circular(12)),
                              child: Text(s, style: const TextStyle(fontSize: 13.5, color: AppColors.brand, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ),
                  ],
                  for (final t in _turns) _ChatBubble(turn: t),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 10),
                          Text('AI 正在读原文、组织回答…', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                        ],
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: NoticeBar.warn(_error!),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 10, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(hintText: '问点具体的，比如：这里的「智能体」指什么？', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      onPressed: _busy ? null : () => _send(),
                      icon: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.arrow_upward_rounded, size: 20),
                      tooltip: '发送',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final AiChatTurn turn;
  const _ChatBubble({required this.turn});

  @override
  Widget build(BuildContext context) {
    final isUser = turn.role == AiChatTurn.user;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: isUser ? AppColors.brand : AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: isUser ? null : Border.all(color: AppColors.line),
            ),
            child: Text(
              turn.content,
              style: TextStyle(fontSize: 14.5, height: 1.65, color: isUser ? Colors.white : AppColors.ink),
            ),
          ),
        ),
      ),
    );
  }
}