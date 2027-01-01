import '../core/constants.dart';

/// v0.7.1 M3 / v0.7.2 N1：AI 输出防提示词回显 / 防内部规则泄漏。
///
/// 模型偶尔会把 system / user 提示词原样吐回来（含「请写」「要求：」「JSON」
/// 「文章标题：」「摘要：」「最相关证据」「只输出」以及真机截图里的
/// 「需要引用给定证据某一条，不超过40字。推荐理由克制。可用"你正在搞懂…"」等），
/// 这些内容绝不能写进数据库或展示给用户。判定为泄漏时由调用方回退到本地规则文案。
const List<String> kPromptLeakMarkers = [
  '请写',
  '请生成',
  '请为以上',
  '请为这',
  '要求：',
  '要求:',
  '输出',
  'JSON',
  'json',
  '文章标题：',
  '文章标题:',
  '摘要：',
  '摘要:',
  '最相关证据',
  '只输出',
  '只输出理由',
  '不要前缀',
  '不要输出',
  '不要用 Markdown',
  '不要引号',
  '水位标记：',
  '用户已知概念',
  '文章内容节选',
  '文章正文节选',
  '规则同上',
  '以下是今天为你挑出',
  '只依据给定',
  '只依据原文',
  // v0.7.2 N1：真机截图复发的规则片段 + 同族特征
  '需要引用',
  '证据某一条',
  '给定证据',
  '不超过40字',
  '推荐理由克制',
  '克制',
  '可用"',
  '可用“',
  '可用「',
  '可用『',
  '语气',
  '必须明确引用',
  '不得编造',
  '不要编造',
  '可引用',
  '某一条',
  '证据 top-k',
  '证据top-k',
  '证据里的某一条',
];

/// 指令式句式：同时出现命令词（需要 / 必须 / 不得 / 请 / 只）与约束词
/// （不超过 N 字 / 某一条 / 同上 / 引用证据）也判为提示词泄漏。
final RegExp _kLeakWordLimit = RegExp(r'不超过\s*\d+\s*字');
final RegExp _kLeakQuotedTemplate = RegExp(r'可用\s*[「"“『]');
final RegExp _kLeakCommandAndConstraint = RegExp(
  r'(需要|必须|不得|请|只)[^。\n]{0,24}(不超过\s*\d+\s*字|某一条|同上|引用证据|给定证据|证据里)',
);
final RegExp _kLeakRoleLine = RegExp(r'(^|\n)\s*(system|user|assistant|系统提示|提示词)\s*[:：]', caseSensitive: false);
final RegExp _kLeakColonInstruction = RegExp(r'[:：]\s*(需要|必须|不得|请|只|不要)');
final RegExp _kLeakQuoteTemplate = RegExp(r'[「"“『][^」"”』\n]{0,12}(你正在|你读过|请写|需要|不超过)');

/// 是否疑似模型回显提示词 / 暴露内部规则。
/// [allowMultiline] 为 false 时，连续多行（如整段 prompt 或 thinking）也判为泄漏。
bool looksLikePromptLeak(String text, {bool allowMultiline = false}) {
  final t = text.trim();
  if (t.isEmpty) return false;
  for (final m in kPromptLeakMarkers) {
    if (t.contains(m)) return true;
  }
  if (_kLeakWordLimit.hasMatch(t)) return true;
  if (_kLeakQuotedTemplate.hasMatch(t)) return true;
  if (_kLeakCommandAndConstraint.hasMatch(t)) return true;
  if (_kLeakRoleLine.hasMatch(t)) return true;
  if (!allowMultiline) {
    final lines = t.split('\n').where((l) => l.trim().isNotEmpty).length;
    if (lines >= 2) return true;
  }
  return false;
}

/// v0.7.2 N1：推荐理由专用的更严格结构防线。
/// 理由里不得出现冒号后接指令、引号模板、规则元描述词（推荐理由 / 证据 / 字数），
/// 命中即回退本地人话理由并拒绝写入缓存。
bool looksLikeReasonPromptLeak(String text) {
  final t = text.trim();
  if (t.isEmpty) return false;
  if (looksLikePromptLeak(t)) return true;
  if (t.length > 80) return true;
  if (_kLeakColonInstruction.hasMatch(t)) return true;
  if (_kLeakQuoteTemplate.hasMatch(t)) return true;
  for (final meta in const ['推荐理由', '证据', '字数', '理由本身', '前缀', '引号']) {
    if (t.contains(meta)) return true;
  }
  return false;
}

/// 本地规则兜底理由（人话，不含任何内部术语或参数）。
String localRuleReason(String waterMark) {
  switch (waterMark) {
    case WaterMark.reach:
      return '这篇难度跟你现在的水平刚好差一格，稍微垫垫脚就能读懂';
    case WaterMark.review:
      return '这篇难度跟你现在的水平差不多，适合今天巩固一下';
    default:
      return '这篇跟你最近读的内容有关，适合今天读';
  }
}

/// 展示端防线：旧缓存 / 旧数据库里可能残留提示词回显或异常超长文案，
/// 命中时回退本地规则理由；卡片与「为什么是这篇」弹窗都走这里。
String safeReasonForDisplay(String? raw, {required String waterMark}) {
  final t = (raw ?? '').trim();
  if (t.isEmpty) return localRuleReason(waterMark);
  if (looksLikeReasonPromptLeak(t)) return localRuleReason(waterMark);
  return t;
}

/// v0.7.2 N1：数据清洗时判断任意一段 AI 缓存文本是否含泄漏。
bool looksLikeAnyPromptLeak(String text) => looksLikePromptLeak(text, allowMultiline: true) || looksLikeReasonPromptLeak(text);
