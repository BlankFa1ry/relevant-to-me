import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../data/database.dart';
import '../domain/goal_intent.dart';
import '../domain/recommendation.dart';
import '../domain/text_utils.dart';
import 'local_semantic_engine.dart';

/// 本地语义引擎的数据层（v0.3 起；v0.4 加入「目标语义锚点」）：
/// - 给文章生成并缓存 512 维语义向量（存本机 SQLite，随数据管理清空）；
/// - 锚点一：用户目标 —— 把「目标原句 + 扩展词」送进小模型算向量，冷启动（还没读过任何文章）也能按「意思像不像」匹配；
/// - 锚点二：你最近读过 / 收藏 / 高亮过的文章向量（权重 1.0 + 收藏 0.8 + 笔记 0.8，取最近 12 篇）；
/// - 阈值用真实模型校准过：目标相似度 ≥ 0.47 才算命中（无关文章实测仅 0.24–0.39，赚钱类 0.51–0.67）；
/// - 模型不可用（非 Android / 加载失败）时所有方法返回空结果，不影响任何现有功能。
class EmbeddingService {
  final AppDatabase db;
  final LocalSemanticEngine engine;

  bool _busy = false;

  /// 目标语义锚点阈值（由 build/calibrate_semantic.py 在 bge-small-zh-v1.5 量化版上实测校准）
  static const double goalSemanticThreshold = 0.47;
  static const double goalSemanticFloor = 0.44;
  static const double goalSemanticSpan = 0.22;

  /// 文章锚点阈值（v0.3 沿用）
  static const double articleSemanticThreshold = 0.5;

  EmbeddingService(this.db, this.engine);

  Future<bool> isAvailable() => engine.isAvailable();

  /// v0.5.1：不可用时的可见原因（供设置页展示）
  String get unavailableReason => engine.lastError;

  Future<int> countEmbeddings() async {
    final rows = await db.select(db.articleEmbeddings).get();
    return rows.length;
  }

  static String articleText(Article a) {
    final body = excerpt(a.plainTextCache, 220);
    return body.isEmpty ? a.title : '${a.title}\n$body';
  }

  /// 给还没有向量的文章补算向量，一次最多 [limit] 篇（后台顺序跑，避免卡 UI）。
  Future<int> ensureEmbeddings({int limit = 24}) async {
    if (_busy) return 0;
    if (!await engine.isAvailable()) return 0;
    _busy = true;
    try {
      final existingRows = await db.select(db.articleEmbeddings).get();
      final existing = existingRows.map((e) => e.articleId).toSet();
      final rows = await (db.select(db.articles)
            ..where((t) => t.status.isNotIn([ArticleStatus.skipped, ArticleStatus.cooldown]))
            ..orderBy([(t) => OrderingTerm.desc(t.id)]))
          .get();
      var done = 0;
      var failures = 0;
      for (final a in rows) {
        if (done >= limit) break;
        if (existing.contains(a.id)) continue;
        final vec = await engine.embed(articleText(a));
        if (vec == null) {
          failures++;
          if (failures >= 3) break; // 引擎异常时快速退出，不拖慢启动
          continue;
        }
        await db.into(db.articleEmbeddings).insertOnConflictUpdate(ArticleEmbeddingsCompanion.insert(
              articleId: Value(a.id),
              vector: LocalSemanticEngine.encodeVector(vec),
              model: const Value(LocalSemanticEngine.modelName),
              dim: Value(vec.length),
              updatedAt: Value(DateTime.now()),
            ));
        existing.add(a.id);
        done++;
      }
      return done;
    } catch (_) {
      return 0;
    } finally {
      _busy = false;
    }
  }

  /// 清理已经不存在的文章的向量（删除订阅 / 清空数据后）
  Future<void> pruneOrphans() async {
    final arts = await db.select(db.articles).get();
    final ids = arts.map((e) => e.id).toSet();
    final embs = await db.select(db.articleEmbeddings).get();
    final orphanIds = embs.map((e) => e.articleId).where((id) => !ids.contains(id)).toList();
    if (orphanIds.isEmpty) return;
    await (db.delete(db.articleEmbeddings)..where((t) => t.articleId.isIn(orphanIds))).go();
  }

  /// 把用户目标算成一个「目标语义向量」（原句 + 主题扩展词）；目标为空/过短或引擎不可用时返回 null。
  Future<Float32List?> goalVector(String goal) async {
    final gi = GoalIntent.of(goal);
    if (gi.goal.runes.length < 2) return null;
    try {
      return await engine.embed(gi.expansionText, maxTokens: 80);
    } catch (_) {
      return null;
    }
  }

  /// 给候选文章算语义命中。
  /// [goal]（v0.4）非空时，额外与「目标语义向量」比较：冷启动没有阅读记录也能生效，
  /// 命中时 [SemanticHit.goalAnchor] = true、[SemanticHit.relatedTitle] 为目标文本。
  Future<Map<int, SemanticHit>> buildSemanticMatches({required List<Article> candidates, String goal = ''}) async {
    if (candidates.isEmpty) return const {};
    if (!await engine.isAvailable()) return const {};
    try {
      final embRows = await db.select(db.articleEmbeddings).get();
      if (embRows.isEmpty) return const {};
      final vecById = <int, Float32List>{};
      for (final e in embRows) {
        vecById[e.articleId] = LocalSemanticEngine.decodeVector(e.vector);
      }
      final goalVec = await goalVector(goal);

      final all = await db.select(db.articles).get();
      final byId = {for (final a in all) a.id: a};
      final notes = await db.select(db.userNotes).get();
      final notedIds = notes.where((n) => n.quoteText.trim().isNotEmpty || n.noteText.trim().isNotEmpty).map((n) => n.articleId).toSet();

      // 你的「正向偏好锚点」：读过 / 收藏 / 高亮过的文章，越近权重越高
      final liked = <_Liked>[];
      for (final a in all) {
        final vec = vecById[a.id];
        if (vec == null) continue;
        final noted = notedIds.contains(a.id);
        if (a.readAt == null && a.favoritedAt == null && !noted) continue;
        final weight = 1.0 + (a.favoritedAt != null ? 0.8 : 0.0) + (noted ? 0.8 : 0.0);
        final at = _latest(a.readAt, _latest(a.favoritedAt, noted ? _latestNote(notes, a.id) : null));
        liked.add(_Liked(articleId: a.id, vec: vec, weight: weight, at: at ?? a.fetchedAt));
      }
      liked.sort((x, y) => y.at.compareTo(x.at));
      final anchors = liked.take(12).toList();
      if (anchors.isEmpty && goalVec == null) return const {};

      final goalLabel = _clip(goal.trim(), 16);
      final out = <int, SemanticHit>{};
      for (final c in candidates) {
        final cvec = vecById[c.id];
        if (cvec == null) continue;

        // 目标语义锚点（v0.4）
        var goalScore = 0.0;
        if (goalVec != null) {
          final gs = LocalSemanticEngine.cosine(cvec, goalVec);
          if (gs >= goalSemanticThreshold) {
            goalScore = ((gs - goalSemanticFloor) / goalSemanticSpan).clamp(0.0, 1.0).toDouble();
          }
        }

        // 已读文章锚点（v0.3）
        var articleScore = 0.0;
        String? bestTitle;
        if (anchors.isNotEmpty) {
          var best = -1.0;
          var weightedSum = 0.0;
          var totalWeight = 0.0;
          for (final l in anchors) {
            if (l.articleId == c.id) continue;
            final sim = LocalSemanticEngine.cosine(cvec, l.vec);
            weightedSum += sim * l.weight;
            totalWeight += l.weight;
            if (sim > best) {
              best = sim;
              bestTitle = byId[l.articleId]?.title;
            }
          }
          if (bestTitle != null) {
            final mean = totalWeight <= 0 ? 0.0 : weightedSum / totalWeight;
            // 用「最像的锚点」和「整体平均」取高者，既灵敏又不会被单篇偶然带偏
            final signal = best >= mean ? best : (best * 0.6 + mean * 0.4);
            if (signal >= articleSemanticThreshold) {
              articleScore = ((signal - 0.45) / 0.35).clamp(0.0, 1.0).toDouble();
            }
          }
        }

        if (goalScore <= 0 && articleScore <= 0) continue;
        if (goalScore >= articleScore) {
          out[c.id] = SemanticHit(score: goalScore, relatedTitle: goalLabel, goalAnchor: true);
        } else if (bestTitle != null) {
          out[c.id] = SemanticHit(score: articleScore, relatedTitle: _clip(bestTitle, 16));
        }
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  static DateTime? _latest(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  static DateTime? _latestNote(List<UserNote> notes, int articleId) {
    DateTime? at;
    for (final n in notes) {
      if (n.articleId != articleId) continue;
      if (at == null || n.createdAt.isAfter(at)) at = n.createdAt;
    }
    return at;
  }

  static String _clip(String s, int max) {
    final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.length <= max) return t;
    return '${t.substring(0, max)}…';
  }
}

class _Liked {
  final int articleId;
  final Float32List vec;
  final double weight;
  final DateTime at;
  const _Liked({required this.articleId, required this.vec, required this.weight, required this.at});
}