import 'dart:convert';

import '../core/constants.dart';

/// 内置离线内容包条目（v0.6 S4）。
///
/// 每条必须有：领域、难度水位 0–5、来源、许可、正文；许可与来源不允许为空。
class OfflinePackItem {
  final String id;
  final String title;
  final String domain;
  final int level; // 0–5
  final String type; // 书摘 / 长文 / 概念卡 / 自检题
  final String source;
  final String license;
  final String content;
  final String? takeaway;

  const OfflinePackItem({
    required this.id,
    required this.title,
    required this.domain,
    required this.level,
    required this.type,
    required this.source,
    required this.license,
    required this.content,
    this.takeaway,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'domain': domain,
        'level': level,
        'type': type,
        'source': source,
        'license': license,
        'content': content,
        if (takeaway != null) 'takeaway': takeaway,
      };

  static OfflinePackItem fromJson(Map<String, dynamic> m) {
    String req(String key) {
      final v = m[key];
      if (v is! String || v.trim().isEmpty) {
        throw FormatException('离线内容包条目不完整：缺少字段 $key（${m['id'] ?? '?'}）');
      }
      return v.trim();
    }

    final rawLevel = m['level'];
    if (rawLevel is! int || rawLevel < 0 || rawLevel > 5) {
      throw FormatException('离线内容包条目水位非法：${m['id'] ?? '?'} level=$rawLevel（必须为 0–5 整数）');
    }
    return OfflinePackItem(
      id: req('id'),
      title: req('title'),
      domain: req('domain'),
      level: rawLevel,
      type: req('type'),
      source: req('source'),
      license: req('license'),
      content: req('content'),
      takeaway: (m['takeaway'] is String && (m['takeaway'] as String).trim().isNotEmpty) ? (m['takeaway'] as String).trim() : null,
    );
  }
}

/// 解析并校验离线内容包 JSON（根可以是 {items:[...]} 或直接数组）。
List<OfflinePackItem> parseOfflinePackJson(String raw) {
  final decoded = jsonDecode(raw);
  final list = decoded is Map ? decoded['items'] : decoded;
  if (list is! List) {
    throw const FormatException('离线内容包格式错误：缺少 items 列表');
  }
  final items = <OfflinePackItem>[];
  final ids = <String>{};
  for (final e in list) {
    if (e is! Map) throw const FormatException('离线内容包条目必须是对象');
    final item = OfflinePackItem.fromJson(e.map((k, v) => MapEntry(k.toString(), v)));
    if (!ids.add(item.id)) {
      throw FormatException('离线内容包条目 id 重复：${item.id}');
    }
    items.add(item);
  }
  return items;
}

/// 该难度水位对应的文章深度标签（与 ZPD requiredLevelFor 对齐）
String offlineDepthTagForLevel(int level) {
  if (level <= 1) return DepthTag.news;
  if (level == 2) return DepthTag.analysis;
  return DepthTag.longform;
}

/// 该难度水位对应的领域相关度，使得 requiredLevelFor(depthTag, relevance) == level
double offlineRelevanceForLevel(int level) {
  if (level <= 2) return 0.5;
  if (level == 3) return 0.3; // longform 基数 4，<0.35 降一档 → 3
  if (level == 4) return 0.5;
  return 0.8; // longform 4 +1 → 5
}