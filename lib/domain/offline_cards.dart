import '../services/ai_task_service.dart';
import 'offline_pack_item.dart';

/// 离线规则卡（v0.5.1）：未配置 AI / AI 不可用时，桥接卡与前置概念卡的「最小降级」。
///
/// 不联网、不调模型，只用文章标题、正文与已有的领域 / 关键词字典拼装；
/// 所有输出都明确标为「离线规则卡」，不冒充 AI 生成。

const List<String> _glossary = [
  '人工智能', '大模型', '机器学习', '深度学习', '神经网络', '算力', '算法', '智能体', '芯片', '半导体',
  '量子计算', '数据要素', '数字经济', '区块链', '云计算', '开源', '新能源', '碳中和', '光伏', '储能',
  '供应链', '通胀', '利率', '货币政策', '财政政策', 'GDP', '外贸', '关税', '股市', '基金',
  '基因', '细胞', '免疫', '疫苗', '临床', '蛋白质', '航天', '气候', '教育', '职场',
];

String _clip(String s, int max) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length > max ? '${t.substring(0, max)}…' : t;
}

String _firstSentenceWith(String text, String term) {
  final parts = text.split(RegExp(r'[。！？!?；;\n]'));
  for (final p in parts) {
    final s = p.trim();
    if (s.contains(term) && s.length >= term.length + 4) return s;
  }
  return '';
}

/// 离线桥接卡：用「你已有基础的领域 + 这篇标题」给出「需知 → 会带你到」。
/// 至少需要有一个已知项或标题非空；没有已知项时 known 为空，只给出 reach。
BridgeCardData buildOfflineBridge({
  required String title,
  required List<String> known,
  String goal = '',
  bool dense = false,
}) {
  final t = _clip(title, 18);
  final cleaned = known.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().take(2).toList();
  final g = goal.trim();
  final String reach;
  if (dense) {
    reach = cleaned.isEmpty ? '这篇会先把前提讲慢一点，再带你读懂「${t.isEmpty ? '这篇文章' : t}」' : '先补齐「${cleaned.first}」的前提，再读懂「${t.isEmpty ? '这篇文章' : t}」';
  } else if (g.isNotEmpty) {
    reach = '读完你会离「${_clip(g, 14)}」更近一步：看懂「${t.isEmpty ? '这篇文章' : t}」的主线';
  } else {
    reach = '读完你会更清楚「${t.isEmpty ? '这篇文章' : t}」的来龙去脉';
  }
  return BridgeCardData(known: cleaned, reach: reach);
}

/// 离线前置概念卡：从标题 / 正文里命中内置关键词字典，按「标题命中优先 + 出现次数」排序，
/// 每张卡的说明只引用文中原句（原文有据），不编造定义。
List<ConceptCard> buildOfflineConcepts({
  required String title,
  required String? plainText,
  int max = 3,
}) {
  final body = plainText ?? '';
  final all = '${title}\n$body';
  if (all.trim().isEmpty) return const [];
  final hits = <({String term, int score, String sentence})>[];
  for (final term in _glossary) {
    final first = all.indexOf(term);
    if (first < 0) continue;
    final sentence = _firstSentenceWith(all, term);
    if (sentence.isEmpty) continue;
    final count = RegExp(RegExp.escape(term)).allMatches(all).length;
    final inTitle = title.contains(term);
    // 标题里已作为领域名的词（如标题就是「人工智能」）仍可有解释卡，但分数稍低，避免刷屏
    final titleIsExactlyTerm = title.trim() == term;
    if (titleIsExactlyTerm) continue;
    hits.add((term: term, score: count + (inTitle ? 3 : 0), sentence: sentence));
  }
  hits.sort((a, b) => b.score.compareTo(a.score));
  return hits.take(max).map((h) {
    final clip = _clip(h.sentence, 56);
    return ConceptCard(
      term: h.term,
      explanation: '离线规则卡：文中原句——「$clip」。先读懂这句话里「${h.term}」在说什么，再往下读会更顺。',
    );
  }).toList();
}

// ---------------------------------------------------------------------------
// v0.6 S4：内置离线内容包 → 桥接卡 / 前置概念卡（无需联网、无 AI 也能出卡）
// ---------------------------------------------------------------------------

/// 用离线内容包条目生成离线桥接卡（known 引用来源与领域，reach 用一句话 takeaway）
BridgeCardData buildOfflinePackBridge(OfflinePackItem item, {String goal = ''}) {
  final g = goal.trim();
  final reach = item.takeaway != null && item.takeaway!.trim().isNotEmpty
      ? '${_clip(item.takeaway!, 38)}（${item.type} · ${item.domain} Lv.${item.level}）'
      : (g.isNotEmpty ? '读完你会离「${_clip(g, 14)}」更近一步' : '读完你会更清楚「${_clip(item.title, 18)}」的主线');
  return BridgeCardData(
    known: [item.source, item.domain].map(_clip2).toList(),
    reach: reach,
  );
}

String _clip2(String s) => s.length > 12 ? '${s.substring(0, 12)}…' : s;

/// 用离线内容包中同领域 / 同水位的条目生成前置概念卡（最多 [max] 张）
List<ConceptCard> buildOfflinePackConcepts(List<OfflinePackItem> items, {String? domain, int max = 3}) {
  final pool = domain == null || domain.isEmpty ? items : items.where((e) => e.domain == domain).toList();
  final picked = pool.where((e) => e.type == '概念卡' || e.takeaway != null).toList();
  final use = picked.isNotEmpty ? picked : pool;
  return use.take(max).map((e) {
    final exp = e.takeaway ?? _clip(e.content, 60);
    return ConceptCard(
      term: e.title.replaceFirst(RegExp(r'^概念卡：'), ''),
      explanation: '内置内容（${e.type}）：${_clip(exp, 72)}。来源：${e.source}；许可：${e.license}',
    );
  }).toList();
}

/// 离线自检题（卡片 → 可勾选自测）
List<({String title, String question, String source, String license})> buildOfflinePackSelfChecks(List<OfflinePackItem> items, {String? domain}) {
  return items
      .where((e) => e.type == '自检题' && (domain == null || domain.isEmpty || e.domain == domain))
      .map((e) => (title: e.title, question: e.content, source: e.source, license: e.license))
      .toList();
}