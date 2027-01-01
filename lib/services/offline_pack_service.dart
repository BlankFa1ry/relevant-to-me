import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/offline_pack_item.dart';
import 'article_service.dart';

/// 内置离线内容包服务（v0.6 S4）：完全自有兜底。
///
/// - 资源：`assets/offline_pack/pack.json`，随 App 打包，体积小于 2MB；
/// - 来源与许可逐条登记在 docs/内置内容来源与许可.md；
/// - 只在「外部内容不足 10 条」时由推荐引擎调用 [ensureSeeded] 把内容落成 articles 行，
///   之后与普通文章一样走 ZPD 评估（不放宽守门）、高亮、笔记、导出；
/// - 不联网抓书、不内置盗版 / 未授权内容。
class OfflinePackService {
  final AppDatabase db;
  final ArticleService articles;
  final AssetBundle? bundle;

  /// 测试可注入原始 JSON，避免依赖 assets 加载
  final String? rawJson;

  OfflinePackService({required this.db, required this.articles, this.bundle, this.rawJson});

  static const String assetPath = 'assets/offline_pack/pack.json';

  Future<List<OfflinePackItem>> loadItems() async {
    final raw = rawJson ?? await (bundle ?? rootBundle).loadString(assetPath);
    return parseOfflinePackJson(raw);
  }

  /// 幂等落库：返回本次新增的文章条数（已存在的 offline:<id> 会跳过）。
  Future<int> ensureSeeded({DateTime? now}) async {
    final items = await loadItems();
    if (items.isEmpty) return 0;
    final n = now ?? DateTime.now();
    final existing = await db.select(db.articles).get();
    final haveExternalIds = existing.map((e) => e.externalId).toSet();
    final domains = await db.select(db.domains).get();
    final domainByName = {for (final d in domains) d.name: d};
    var added = 0;

    for (final item in items) {
      final extId = 'offline:${item.id}';
      if (haveExternalIds.contains(extId)) continue;
      final url = 'offline://pack/${item.id}';
      final dupUrl = await (db.select(db.articles)..where((t) => t.url.equals(url))).getSingleOrNull();
      if (dupUrl != null) continue;

      Domain? d = domainByName[item.domain];
      if (d == null) {
        // 新领域：按条目水位反推一个保守起步水位（Lv.1–3），仅对「内置内容」新建的领域
        final start = item.level <= 2 ? 1 : (item.level - 1).clamp(1, 3);
        final id = await db.into(db.domains).insert(DomainsCompanion.insert(
              name: item.domain,
              source: const Value('内置内容'),
              waterLevel: Value(start),
              levelUpdatedAt: Value(n),
              createdAt: Value(n),
            ));
        d = await (db.select(db.domains)..where((t) => t.id.equals(id))).getSingle();
        domainByName[item.domain] = d;
      }

      final rel = offlineRelevanceForLevel(item.level);
      final depth = offlineDepthTagForLevel(item.level);
      final paragraphs = item.content
          .split(RegExp(r'\n\s*\n'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .map((p) => '<p>${const HtmlEscape().convert(p)}</p>')
          .join('\n');
      final summary = item.takeaway ?? (item.content.length > 90 ? '${item.content.substring(0, 90)}…' : item.content);
      await db.into(db.articles).insert(ArticlesCompanion.insert(
            subscriptionId: kOfflinePackSubscriptionId,
            externalId: extId,
            title: item.title,
            url: url,
            author: Value('${item.source} · ${item.license}'),
            fetchedAt: Value(n),
            contentHtmlCache: Value(paragraphs),
            plainTextCache: Value(item.content),
            summary: Value(summary),
            depthTag: Value(depth),
            topics: Value(encodeTopics({d.id: rel})),
            status: const Value(ArticleStatus.scored),
            createdAt: Value(n),
          ));
      added++;
    }
    return added;
  }
}