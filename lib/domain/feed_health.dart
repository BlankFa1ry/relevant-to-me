/// 订阅源健康度（v0.6 内容供给 S2）：三态 + 降权系数 + 文案。
///
/// 纯函数，便于单测；FeedService 负责把 lastSuccessAt / 近 30 天文章数喂进来。
enum FeedHealthState { normal, degraded, stale }

class FeedHealth {
  final int subscriptionId;
  final FeedHealthState state;
  final DateTime? lastSuccessAt;
  final int consecutiveFailures;
  final int articles30d;
  final String? lastError;

  /// v0.6.0 F4：被标记「信源差」的累计次数与是否已自动降权
  final int sourceBadCount;
  final bool feedbackDownweighted;

  /// v0.6.0 F7：纯跳转摘要源（源本身只给「点击查看原文」链接，不提供正文；不算抓取失败）
  final bool summaryOnly;

  const FeedHealth({
    required this.subscriptionId,
    required this.state,
    this.lastSuccessAt,
    this.consecutiveFailures = 0,
    this.articles30d = 0,
    this.lastError,
    this.sourceBadCount = 0,
    this.feedbackDownweighted = false,
    this.summaryOnly = false,
  });

  String get label {
    switch (state) {
      case FeedHealthState.normal:
        return '正常';
      case FeedHealthState.degraded:
        return '降级';
      case FeedHealthState.stale:
        return '长期无更新';
    }
  }

  /// 源健康看板上显示的状态标签：正常之外额外标出「已降权」与「摘要源」。
  String get boardLabel {
    if (state == FeedHealthState.normal && feedbackDownweighted) return '已降权';
    if (state == FeedHealthState.normal && summaryOnly) return '摘要源';
    return label;
  }

  /// 推荐打分里的来源权重：正常 1.0，降级 0.5，长期无更新 0.25；被用户连续 2 次标「信源差」再 ×0.5。
  double get weight {
    double base;
    switch (state) {
      case FeedHealthState.normal:
        base = 1.0;
        break;
      case FeedHealthState.degraded:
        base = 0.5;
        break;
      case FeedHealthState.stale:
        base = 0.25;
        break;
    }
    return feedbackDownweighted ? base * 0.5 : base;
  }

  /// 是否需要警示 + 一键替换 / 关闭：断流降级、长期无更新、或信源差自动降权。
  /// 摘要源只是「源本身不给正文」，不算失败，因此不进入 needsAttention。
  bool get needsAttention => state != FeedHealthState.normal || feedbackDownweighted;

  /// 给用户看的断流 / 降级提示；正常且未降权时为空串。
  String get userHint {
    switch (state) {
      case FeedHealthState.normal:
        if (feedbackDownweighted) {
          return '因连续 $sourceBadCount 次被标记「信源差」，已自动降低该来源权重（推荐排序靠后，不再占首启推荐位）；可继续观察或替换 / 关闭';
        }
        return '';
      case FeedHealthState.degraded:
        return '连续失败 $consecutiveFailures 次${lastError == null || lastError!.isEmpty ? '' : '：$lastError'}';
      case FeedHealthState.stale:
        return '该源可能已停更（超过 $staleThresholdDays 天没有成功更新）';
    }
  }

  /// v0.6.0 F7：摘要源说明（不是抓取失败）。
  String get summaryHint => summaryOnly ? '该源只提供摘要（跳转原文链接），不是抓取失败；可在文章详情页点「存一篇好文章」补全正文。' : '';
}

/// 超过多少天没有成功更新判定为「长期无更新」
const int staleThresholdDays = 14;

/// 连续失败达到多少次判定为「降级」（成功一次即清零）
const int degradedFailureThreshold = 1;

FeedHealth computeFeedHealth({
  required int subscriptionId,
  required DateTime? lastFetchAt,
  required DateTime? lastSuccessAt,
  required int errorCount,
  required int articles30d,
  String? lastError,
  DateTime? now,
  int sourceBadCount = 0,
  bool feedbackDownweighted = false,
  bool summaryOnly = false,
}) {
  final n = now ?? DateTime.now();
  final ref = lastSuccessAt ?? (errorCount == 0 ? lastFetchAt : null);
  final stale = ref != null && n.difference(ref).inDays >= staleThresholdDays;
  final down = feedbackDownweighted || sourceBadCount >= 2;
  final FeedHealthState state;
  if (stale) {
    state = FeedHealthState.stale;
  } else if (errorCount >= degradedFailureThreshold) {
    state = FeedHealthState.degraded;
  } else {
    state = FeedHealthState.normal;
  }
  return FeedHealth(
    subscriptionId: subscriptionId,
    state: state,
    lastSuccessAt: ref,
    consecutiveFailures: errorCount,
    articles30d: articles30d,
    lastError: lastError,
    sourceBadCount: sourceBadCount,
    feedbackDownweighted: down,
    summaryOnly: summaryOnly,
  );
}

// ---------------------------------------------------------------------------
// v0.6.0 F7：纯跳转摘要源识别（例如 InfoQ 的 RSS：description 里只有「点击查看原文」链接）
// ---------------------------------------------------------------------------

/// 判定单个条目的正文 HTML 是否只是「点此跳转原文」的外壳（没有实质内容）。
///
/// 条件：存在链接（`<a href>` 或裸 URL）；去标签后的可见文字很短（含跳转提示语），
/// 且去掉「点击查看原文 / 查看原文 / 阅读原文 …」等提示词后不剩实质文字。
bool isJumpOnlySummaryHtml(String? html) {
  final raw = (html ?? '').trim();
  if (raw.isEmpty) return false;
  final hasLink = RegExp(r'<a\b[^>]*href\s*=', caseSensitive: false).hasMatch(raw) || RegExp(r'https?://\S+', caseSensitive: false).hasMatch(raw);
  if (!hasLink) return false;
  final plain = raw
      .replaceAll(RegExp(r'<(script|style)[^>]*>.*?</\1>', caseSensitive: false, dotAll: true), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (plain.isEmpty || plain.length > summaryJumpPlainMaxChars) return false;
  var rest = plain.toLowerCase();
  for (final w in _jumpWords) {
    rest = rest.replaceAll(w, '');
  }
  rest = rest.replaceAll(RegExp(r'[\s·•\-—_:：,，。.!！?？>»「」『』\[\]()（）/\\|]+'), '');
  return rest.isEmpty;
}

/// 可见文字最大长度：超过则说明摘要里还有实质内容，不当作纯跳转源。
const int summaryJumpPlainMaxChars = 40;

const List<String> _jumpWords = [
  '点击查看原文链接',
  '点击查看原文',
  '点击阅读原文',
  '点此查看原文',
  '查看原文链接',
  'read more',
  'readmore',
  'view original',
  '查看原文',
  '阅读原文',
  '点击查看',
  '点击阅读',
  '查看全文',
  '阅读全文',
  '查看详情',
  '阅读更多',
  '原文链接',
  '点此查看',
  '继续阅读',
  '详见原文',
  '查看',
  '详情',
  '原文',
  'here',
  '→',
  '>>',
];

/// 判定整个订阅源是否为「纯跳转摘要源」：有内容的条目中 ≥60% 都是纯跳转提示。
bool looksLikeSummaryOnlyFeed(Iterable<String?> itemHtmls) {
  var total = 0;
  var jump = 0;
  for (final h in itemHtmls) {
    if (h == null || h.trim().isEmpty) continue;
    total++;
    if (isJumpOnlySummaryHtml(h)) jump++;
  }
  if (total == 0) return false;
  return jump / total >= 0.6;
}