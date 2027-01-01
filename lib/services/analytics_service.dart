import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/database.dart';

/// §9 本地埋点：只写本机 analytics_local 表，永不外发。
class AnalyticsService {
  final AppDatabase db;

  AnalyticsService(this.db);

  Future<void> log(String event, {Map<String, dynamic>? payload}) async {
    try {
      await db.into(db.analyticsLocal).insert(
            AnalyticsLocalCompanion.insert(
              event: event,
              payload: Value(payload == null ? null : jsonEncode(payload)),
            ),
          );
    } catch (_) {
      // 埋点失败不影响主流程
    }
  }

  Future<List<AnalyticsRecord>> recent({int limit = 200}) {
    return (db.select(db.analyticsLocal)..orderBy([(t) => OrderingTerm.desc(t.id)])..limit(limit)).get();
  }

  /// v0.5.1：把本机埋点汇总成可读统计（今日流顶部「成长回顾 → 本地统计」页签使用；v0.6.1 G2 起设置页不再重复放入口）。全部在本机计算，不外发。
  /// 一次性把 analytics_local 读入内存按本机时区聚合；该表只存事件名与短 JSON，数据量在本地可接受。
  Future<AnalyticsSummary> summary({DateTime? now, int recentLimit = 40}) async {
    final n = (now ?? DateTime.now()).toLocal();
    final dayStart = DateTime(n.year, n.month, n.day);
    final weekStart = dayStart.subtract(Duration(days: (n.weekday - 1) % 7)); // 周一为一周开始
    final rows = await db.select(db.analyticsLocal).get();
    var today = 0;
    var week = 0;
    final byEvent = <String, int>{};
    for (final r in rows) {
      final t = r.createdAt.toLocal();
      if (!t.isBefore(dayStart)) today++;
      if (!t.isBefore(weekStart)) week++;
      byEvent[r.event] = (byEvent[r.event] ?? 0) + 1;
    }
    rows.sort((a, b) => b.id.compareTo(a.id));
    return AnalyticsSummary(total: rows.length, today: today, week: week, byEvent: byEvent, recent: rows.take(recentLimit).toList());
  }
}

/// 本地统计汇总（v0.5.1）
class AnalyticsSummary {
  final int total;
  final int today;
  final int week;
  final Map<String, int> byEvent;
  final List<AnalyticsRecord> recent;

  const AnalyticsSummary({required this.total, required this.today, required this.week, required this.byEvent, required this.recent});

  /// 事件名 → 大白话标签
  static const Map<String, String> eventLabels = {
    'app_open': '打开应用',
    'today_open': '进入今日流',
    'card_open': '点开文章卡片',
    'why_me_tap': '点「为什么是这篇」',
    'note_highlight': '高亮并自评',
    'note_created': '写笔记',
    'favorite': '收藏 / 取消收藏',
    'weekly_view': '查看每周回顾',
    'breaker_open': 'AI 熔断开启',
    'boot_refresh_done': '首启后台刷新完成',
    'read_finish': '读完一篇（真实阅读证据）',
    'original_open': '打开原文',
  };

  static String labelOf(String event) => eventLabels[event] ?? event;
}

/// 埋点事件名（与规格 §9 对齐）
class AnalyticsEvents {
  static const todayOpen = 'today_open';
  static const cardOpen = 'card_open';
  static const whyMeTap = 'why_me_tap';
  static const highlight = 'note_highlight';
  static const noteCreated = 'note_created';
  static const favorite = 'favorite';
  static const weeklyView = 'weekly_view';
  static const breakerOpen = 'breaker_open';
  static const appOpen = 'app_open';
}