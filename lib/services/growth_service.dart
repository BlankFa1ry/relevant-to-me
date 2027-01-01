import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import 'key_value.dart';
import 'water_level_service.dart';

class StreakInfo {
  final int days;
  final bool todayDone;
  final bool broken;
  const StreakInfo({required this.days, required this.todayDone, required this.broken});
  String get label {
    if (days <= 0) return broken ? '断签不惩罚，从今天重新开始' : '今天读一点，就算开始';
    if (todayDone) return '已连续阅读 $days 天';
    return '已连续阅读 $days 天 · 今天还没留下证据';
  }
}

/// v0.7.0 U3/U4/U6：成长证据册、连续阅读、里程碑、离线陪读建议和本地报告。
/// 所有数据只在本机；不读取 KeyStore，不把文章原文 / API Key 写进报告。
class GrowthService {
  final AppDatabase db;
  final KeyValueStore kv;
  final WaterLevelService water;

  GrowthService({required this.db, required this.kv, required this.water});

  Future<GrowthArtifact> addArtifact({
    required String kind,
    required String title,
    Map<String, dynamic> content = const {},
    String domainName = '',
    List<String> evidenceRefs = const [],
    DateTime? at,
  }) async {
    final now = at ?? DateTime.now();
    final id = await db.into(db.growthArtifacts).insert(GrowthArtifactsCompanion.insert(
          kind: Value(kind),
          title: title.length > 180 ? '${title.substring(0, 178)}…' : title,
          contentJson: Value(jsonEncode(content)),
          domainName: Value(domainName),
          evidenceRefs: Value(jsonEncode(evidenceRefs)),
          createdAt: Value(now),
        ));
    return (await (db.select(db.growthArtifacts)..where((t) => t.id.equals(id))).getSingle());
  }

  Future<List<GrowthArtifact>> listArtifacts({int? limit}) {
    final q = db.select(db.growthArtifacts)..orderBy([(t) => OrderingTerm.desc(t.createdAt), (t) => OrderingTerm.desc(t.id)]);
    if (limit != null) q.limit(limit);
    return q.get();
  }

  /// 只要留下真实阅读/完成证据就记当天状态；不推送、不排行、不惩罚断签。
  Future<void> recordReadingDay({DateTime? at}) async {
    final n = at ?? DateTime.now();
    await kv.set(StateKeys.readingDay(dateKey(n)), '1');
  }

  Future<StreakInfo> streakInfo({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    Future<bool> has(DateTime d) async => (await kv.get(StateKeys.readingDay(dateKey(d)))) == '1';
    final todayDone = await has(today);
    var cursor = todayDone ? today : today.subtract(const Duration(days: 1));
    var days = 0;
    while (await has(cursor)) {
      days++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    // 曾经有阅读记录但最近两天都断掉 = 断签；只提示重新开始，不扣任何东西。
    var anyBefore = false;
    if (!todayDone && days == 0) {
      for (var i = 2; i <= 14; i++) {
        if (await has(today.subtract(Duration(days: i)))) {
          anyBefore = true;
          break;
        }
      }
    }
    return StreakInfo(days: days, todayDone: todayDone, broken: anyBefore);
  }

  Future<int> _countCompletedPaths() async {
    final rows = await (db.select(db.learningPaths)..where((t) => t.status.equals('completed'))).get();
    return rows.length;
  }

  Future<int> _countReadDone() async {
    final rows = await db.select(db.appStates).get();
    return rows.where((r) => r.key.startsWith('read.done.')).length;
  }

  /// 仅在达到里程碑时写一条 growth_artifacts(milestone)，重复调用幂等。
  Future<List<GrowthArtifact>> checkMilestones({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final added = <GrowthArtifact>[];
    Future<void> maybe(String key, String title, String desc) async {
      if (await kv.getBool(StateKeys.milestone(key))) return;
      final exists = await (db.select(db.growthArtifacts)
            ..where((t) => t.kind.equals('milestone') & t.evidenceRefs.equals(jsonEncode(['milestone:$key']))))
          .getSingleOrNull();
      if (exists != null) {
        await kv.setBool(StateKeys.milestone(key), true);
        return;
      }
      await kv.setBool(StateKeys.milestone(key), true);
      added.add(await addArtifact(
        kind: 'milestone',
        title: title,
        content: {'desc': desc, 'key': key},
        evidenceRefs: ['milestone:$key'],
        at: n,
      ));
    }

    if (await _countCompletedPaths() >= 1) {
      await maybe('first_path', '完成第一条 7 天路线', '你按自己的水位走完了一条 7 天路线。');
    }
    final domains = await db.select(db.domains).get();
    if (domains.any((d) => d.waterLevel >= 2)) {
      await maybe('first_lv2', '首个领域升到 Lv.2', '真实阅读与「懂」的证据开始推动水位上升。');
    }
    final cards = await (db.select(db.growthArtifacts)..where((t) => t.kind.equals('output_card'))).get();
    if (cards.length >= 10) {
      await maybe('ten_output_cards', '累计写完 10 张输出卡', '不是收藏，而是留下了 10 次自己的表达。');
    }
    if (await _countReadDone() >= 50) {
      await maybe('read_50', '累计真正读完 50 篇', '只计算滑到底或有效停留后的真实阅读。');
    }
    return added;
  }

  /// U4 离线兜底陪读建议：始终有内容、不空白、不报错。
  Future<String> offlineCompanion({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final pathRows = await (db.select(db.learningPaths)
          ..where((t) => t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .get();
    if (pathRows.isNotEmpty) {
      final p = pathRows.first;
      final steps = await (db.select(db.pathSteps)
            ..where((t) => t.pathId.equals(p.id))
            ..orderBy([(t) => OrderingTerm.asc(t.dayIndex), (t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.id)]))
          .get();
      final undone = steps.where((s) => !s.done).toList();
      if (undone.isEmpty) return '这条路线已经走完了。可以换一条目标路线，或去成长证据册看看自己留下了什么。';
      final s = undone.first;
      final layer = switch (s.kind) {
        'article' => '读透一层',
        'chapter' => '读一章书',
        'concept' => '弄懂一个概念',
        _ => '自检一下是否真懂',
      };
      final how = switch (s.kind) {
        'article' => '读完这篇才算完成：滑到底或有效停留 45 秒。',
        'chapter' => '读这一章，同样按真实读完口径记录。',
        'concept' => '展开停留 15 秒，再点「我看懂了 / 还不懂」。',
        _ => '认真选出答案；答错会给出解析并记负向证据。',
      };
      return '你现在卡在「$layer」这一层：第 ${s.dayIndex} 天的《${s.title}》。下一步就读它——$how';
    }
    final due = await (db.select(db.reviewItems)..where((t) => t.mastered.equals(false) & t.dueAt.isSmallerOrEqualValue(n))).get();
    if (due.isNotEmpty) {
      return '今天有 ${due.length} 张卡片到复习时间了。先花 3 分钟回测，连续答对 2 次才算真正内化。';
    }
    final arts = await (db.select(db.articles)..orderBy([(t) => OrderingTerm.desc(t.id)])..limit(1)).get();
    if (arts.isNotEmpty) {
      return '还没有路线时，先读完一篇今日流里够得着的文章，再生成一条 7 天路线；或者导入一本 TXT / MD / EPUB 书，按章节慢慢读。';
    }
    return '下一步：点首页右上角「存文章」存下最近读过的好文章，或到书架导入一本本地 TXT / MD / EPUB；随后生成 7 天路线。';
  }

  /// U3 本地 Markdown 成长报告：不含文章原文、API Key、笔记全文。
  Future<String> exportReportMarkdown({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final artifacts = await listArtifacts();
    final domains = await water.listDomains();
    final logs = await db.select(db.waterLevelLogs).get();
    final paths = await db.select(db.learningPaths).get();
    final streak = await streakInfo(now: n);
    final buf = StringBuffer()
      ..writeln('# 与我有关 · 个人成长报告')
      ..writeln()
      ..writeln('- 生成日期：${dateKey(n)}')
      ..writeln('- 连续阅读：${streak.days} 天（断签不惩罚）')
      ..writeln('- 证据册条目：${artifacts.length} 条')
      ..writeln('- 学习路线：${paths.where((p) => p.status == 'completed').length}/${paths.length} 条完成')
      ..writeln()
      ..writeln('## 领域水位')
      ..writeln();
    for (final d in domains) {
      buf.writeln('- ${d.name}：Lv.${d.waterLevel}（${d.source}）');
    }
    buf
      ..writeln()
      ..writeln('## 水位变化（真实证据触发）')
      ..writeln();
    for (final l in logs.reversed.take(40)) {
      final dn = domains.where((d) => d.id == l.domainId).map((d) => d.name).firstOrNull ?? '领域#${l.domainId}';
      buf.writeln('- ${dateKey(l.createdAt)} · $dn · ${TriggerType.label(l.triggerType)} · Lv.${l.oldLevel}→Lv.${l.newLevel}');
    }
    buf
      ..writeln()
      ..writeln('## 成长证据册时间轴')
      ..writeln();
    for (final a in artifacts) {
      buf.writeln('- ${dateKey(a.createdAt)} · [${a.kind}] ${a.title}${a.domainName.isEmpty ? '' : '（${a.domainName}）'}');
    }
    buf
      ..writeln()
      ..writeln('## 下一步建议')
      ..writeln()
      ..writeln(await offlineCompanion(now: n))
      ..writeln()
      ..writeln('> 本报告由本机生成，不含文章原文、API Key 或外部账号信息。');
    return buf.toString();
  }
}