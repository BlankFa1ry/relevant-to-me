import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/water_rules.dart';
import 'ai_task_service.dart';
import 'water_level_service.dart';

class WeeklyDomainSeries {
  final Domain domain;
  final List<WaterLogView> weekLogs;
  final List<int> levels; // 近 7 天每天结束时的水位
  final int leveledUp;

  const WeeklyDomainSeries({
    required this.domain,
    required this.weekLogs,
    required this.levels,
    required this.leveledUp,
  });
}

class WeeklyReviewData {
  final DateTime rangeStart;
  final DateTime rangeEnd;
  final List<DateTime> days;
  final List<WeeklyDomainSeries> series;
  final int picksTotal;
  final int picksRead;
  final int picksSkipped;
  final int readCount;
  final int noteCount;
  final int evidenceCount;
  final String? growthText;
  final String fallbackGrowthText;
  final String weekKeyValue;

  /// v0.7.0 U3：证据册摘要（周回顾展示用，不重复造数据）
  final int growthArtifactCount;
  final List<String> recentGrowthTitles;

  const WeeklyReviewData({
    required this.rangeStart,
    required this.rangeEnd,
    required this.days,
    required this.series,
    required this.picksTotal,
    required this.picksRead,
    required this.picksSkipped,
    required this.readCount,
    required this.noteCount,
    required this.evidenceCount,
    required this.growthText,
    required this.fallbackGrowthText,
    required this.weekKeyValue,
    this.growthArtifactCount = 0,
    this.recentGrowthTitles = const [],
  });

  /// 相关理由命中率（卡片点开率）：已读精选 / 全部精选
  double? get hitRate => picksTotal == 0 ? null : (picksRead / picksTotal).clamp(0.0, 1.0);

  List<WeeklyDomainSeries> get activeSeries => series.where((s) => s.weekLogs.isNotEmpty || s.levels.any((l) => l > 0)).toList();
}

/// 周度回顾（§4.5）：近 7 天水位移动、相关理由命中率、成长时刻 Top1。
class WeeklyService {
  final AppDatabase db;
  final WaterLevelService water;
  final AiTaskService ai;

  WeeklyService({required this.db, required this.water, required this.ai});

  Future<WeeklyReviewData> build({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final today = dayStart(n);
    final start = today.subtract(const Duration(days: 6));
    final days = List.generate(7, (i) => start.add(Duration(days: i)));
    final since = start;

    final domains = await water.listDomains();
    final grouped = await water.logsGroupedByDomain();

    final series = <WeeklyDomainSeries>[];
    for (final d in domains) {
      final all = (grouped[d.id] ?? []).map(WaterLevelService.toView).toList();
      final weekLogs = all.where((l) => !l.createdAt.isBefore(since)).toList();
      final levels = waterLevelSeries(currentLevel: d.waterLevel, logs: all, now: n, days: 7);
      var up = 0;
      for (final l in weekLogs) {
        if (l.newLevel > l.oldLevel && l.triggerType != TriggerType.manual) up++;
      }
      series.add(WeeklyDomainSeries(domain: d, weekLogs: weekLogs, levels: levels, leveledUp: up));
    }
    // 本周有变化或有水位的领域排在前面
    series.sort((a, b) {
      final c = b.leveledUp.compareTo(a.leveledUp);
      if (c != 0) return c;
      final w = b.weekLogs.length.compareTo(a.weekLogs.length);
      if (w != 0) return w;
      return b.domain.waterLevel.compareTo(a.domain.waterLevel);
    });

    final picks = await db.select(db.dailyPicks).get();
    final dateKeys = days.map(dateKey).toSet();
    final weekPicks = picks.where((p) => dateKeys.contains(p.date)).toList();
    final picksRead = weekPicks.where((p) => p.status == PickStatus.read).length;
    final picksSkipped = weekPicks.where((p) => p.status == PickStatus.skipped).length;

    final arts = await db.select(db.articles).get();
    final readCount = arts.where((a) => a.readAt != null && !a.readAt!.isBefore(since)).length;

    final notes = await db.select(db.userNotes).get();
    final noteCount = notes.where((x) => !x.createdAt.isBefore(since)).length;

    final allLogs = (await db.select(db.waterLevelLogs).get()).where((l) => !l.createdAt.isBefore(since)).length;

    final wk = weekKey(n);
    final growth = await ai.cachedWeeklyGrowth(wk);
    final weekArtifacts = (await db.select(db.growthArtifacts).get())
        .where((a) => !a.createdAt.isBefore(since))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // 本地统计版「成长时刻」兜底（只出统计，不编故事）
    String fallback = '本周还没有留下水位证据，读完一篇或标一条高亮试试。';
    final upDomains = series.where((s) => s.leveledUp > 0).toList();
    if (upDomains.isNotEmpty) {
      final s = upDomains.first;
      fallback = '本周「${s.domain.name}」的水位升到了 Lv.${s.domain.waterLevel}——连续「懂」的证据开始积累。';
    } else {
      final withLogs = series.where((s) => s.weekLogs.isNotEmpty).toList();
      if (withLogs.isNotEmpty) {
        final s = withLogs.first;
        fallback = '本周你在「${s.domain.name}」留下 ${s.weekLogs.length} 条证据，水位稳在 Lv.${s.domain.waterLevel}。';
      } else if (readCount > 0) {
        fallback = '本周你读了 $readCount 篇，还没有留下高亮或阅读原文的证据。';
      }
    }

    return WeeklyReviewData(
      rangeStart: start,
      rangeEnd: today,
      days: days,
      series: series,
      picksTotal: weekPicks.length,
      picksRead: picksRead,
      picksSkipped: picksSkipped,
      readCount: readCount,
      noteCount: noteCount,
      evidenceCount: allLogs,
      growthText: growth,
      fallbackGrowthText: fallback,
      weekKeyValue: wk,
      growthArtifactCount: weekArtifacts.length,
      recentGrowthTitles: weekArtifacts.take(5).map((a) => a.title).toList(),
    );
  }

  /// 调 AI 生成本周成长时刻（失败返回 null，UI 继续用本地统计版）
  Future<String?> generateGrowth({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final since = dayStart(n).subtract(const Duration(days: 6));
    final domains = {for (final d in await db.select(db.domains).get()) d.id: d.name};
    final lines = <String>[];

    final logs = await db.select(db.waterLevelLogs).get();
    for (final l in logs.where((x) => !x.createdAt.isBefore(since)).toList()) {
      final dn = domains[l.domainId] ?? '未知领域';
      if (l.newLevel > l.oldLevel) {
        lines.add('${dateKey(l.createdAt)}：在「$dn」水位从 Lv.${l.oldLevel} 升到 Lv.${l.newLevel}（${TriggerType.label(l.triggerType)}）');
      } else {
        lines.add('${dateKey(l.createdAt)}：在「$dn」${TriggerType.label(l.triggerType)}');
      }
    }
    final notes = await db.select(db.userNotes).get();
    for (final nt in notes.reversed.where((x) => !x.createdAt.isBefore(since)).take(8)) {
      if (nt.quoteText.trim().isNotEmpty) {
        lines.add('高亮：「${nt.quoteText.length > 40 ? '${nt.quoteText.substring(0, 40)}…' : nt.quoteText}」${nt.selfRating == null ? '' : '（自评：${nt.selfRating}）'}');
      } else if (nt.noteText.trim().isNotEmpty) {
        lines.add('笔记：「${nt.noteText.length > 40 ? '${nt.noteText.substring(0, 40)}…' : nt.noteText}」');
      }
    }
    final arts = await db.select(db.articles).get();
    for (final a in arts.where((x) => x.readAt != null && !x.readAt!.isBefore(since)).take(10)) {
      lines.add('读过：《${a.title.length > 30 ? '${a.title.substring(0, 30)}…' : a.title}》');
    }
    return ai.generateWeeklyGrowth(weekKey: weekKey(n), context: lines.join('\n'));
  }
}