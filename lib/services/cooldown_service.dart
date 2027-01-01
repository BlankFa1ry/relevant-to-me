import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../data/database.dart';

class CooldownView {
  final CooldownItem item;
  final Article? article;
  final String? domainName;
  final int? currentLevel;

  const CooldownView({required this.item, this.article, this.domainName, this.currentLevel});

  /// 针对「太远」区：还差多少级才能回到流里
  int get needLevel => item.levelAtEntry + 1;

  bool get readyByLevel => item.zone != CooldownZone.far || item.domainId == null || (currentLevel ?? 0) >= needLevel;

  bool get expired => !DateTime.now().isBefore(item.expireAt);

  String get stateLabel {
    if (item.activated) return '已激活 · 待精选';
    if (item.zone == CooldownZone.far && item.domainId != null && !readyByLevel) {
      return '等待「$domainName」水位升到 Lv.$needLevel';
    }
    if (!expired) return '冷却观察中';
    return '待激活';
  }
}

/// 冷却池（§5.9 / §6.2）
class CooldownService {
  final AppDatabase db;

  CooldownService(this.db);

  Future<void> addOrUpdate({
    required int articleId,
    required String zone,
    required DateTime expireAt,
    required String reason,
    int? domainId,
    int levelAtEntry = 0,
  }) async {
    await db.transaction(() async {
      await (db.delete(db.cooldownItems)..where((t) => t.articleId.equals(articleId) & t.activated.equals(false))).go();
      await db.into(db.cooldownItems).insert(CooldownItemsCompanion.insert(
            articleId: articleId,
            zone: zone,
            expireAt: expireAt,
            reason: Value(reason),
            domainId: Value(domainId),
            levelAtEntry: Value(levelAtEntry),
            createdAt: Value(DateTime.now()),
          ));
    });
  }

  /// 扫描冷却池：到期且满足激活条件的条目激活。
  /// - 「太远」区：要求对应领域水位 ≥ 入池时 + 1（§6.2）；
  /// - 「重复 / 信源待观察」区（无领域依赖）：到期即解除观察。
  Future<int> processActivations({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final items = await (db.select(db.cooldownItems)..where((t) => t.activated.equals(false))).get();
    var activatedCount = 0;
    for (final item in items) {
      if (n.isBefore(item.expireAt)) continue;
      if (item.zone == CooldownZone.far && item.domainId != null) {
        final d = await (db.select(db.domains)..where((t) => t.id.equals(item.domainId!))).getSingleOrNull();
        if (d == null || d.waterLevel < item.levelAtEntry + 1) continue;
      }
      await db.transaction(() async {
        await (db.update(db.cooldownItems)..where((t) => t.id.equals(item.id))).write(CooldownItemsCompanion(
          activated: const Value(true),
          activatedAt: Value(n),
        ));
        final a = await (db.select(db.articles)..where((t) => t.id.equals(item.articleId))).getSingleOrNull();
        if (a != null && a.readAt == null && a.status == ArticleStatus.cooldown) {
          await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(const ArticlesCompanion(status: Value(ArticleStatus.activated)));
        }
      });
      activatedCount++;
    }
    return activatedCount;
  }

  Future<List<CooldownView>> listAll() async {
    final items = await (db.select(db.cooldownItems)..orderBy([(t) => OrderingTerm.desc(t.id)])).get();
    final arts = await db.select(db.articles).get();
    final domains = await db.select(db.domains).get();
    final artById = {for (final a in arts) a.id: a};
    final domById = {for (final d in domains) d.id: d};
    return items.map((i) {
      final d = i.domainId == null ? null : domById[i.domainId];
      return CooldownView(
        item: i,
        article: artById[i.articleId],
        domainName: d?.name,
        currentLevel: d?.waterLevel,
      );
    }).toList();
  }

  /// 把文章从冷却池移除，并回到可打分的普通状态
  Future<void> removeItem(int cooldownId) async {
    await db.transaction(() async {
      final item = await (db.select(db.cooldownItems)..where((t) => t.id.equals(cooldownId))).getSingleOrNull();
      if (item == null) return;
      await (db.delete(db.cooldownItems)..where((t) => t.id.equals(cooldownId))).go();
      final a = await (db.select(db.articles)..where((t) => t.id.equals(item.articleId))).getSingleOrNull();
      if (a != null && a.readAt == null && a.status != ArticleStatus.read) {
        await (db.update(db.articles)..where((t) => t.id.equals(a.id))).write(const ArticlesCompanion(status: Value(ArticleStatus.scored)));
      }
    });
  }

  Future<int> countWaiting() async {
    final items = await (db.select(db.cooldownItems)..where((t) => t.activated.equals(false))).get();
    return items.length;
  }
}