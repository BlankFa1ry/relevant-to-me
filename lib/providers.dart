import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants.dart';
import 'core/utils.dart';
import 'data/database.dart';
import 'domain/goal_intent.dart';
import 'domain/recommendation.dart';
import 'services/ai_task_service.dart';
import 'services/app_services.dart';
import 'services/article_service.dart';
import 'services/cooldown_service.dart';
import 'services/path_service.dart';
import 'services/recommendation_service.dart';
import 'services/weekly_service.dart';

/// 在 main() 中通过 ProviderScope.overrides 注入真实实现
final appServicesProvider = Provider<AppServices>((ref) {
  throw StateError('appServicesProvider 尚未注入');
});

Stream<T> _valueNotifierStream<T>(Ref ref, ValueNotifier<T> notifier) {
  final controller = StreamController<T>();
  controller.add(notifier.value);
  void listener() => controller.add(notifier.value);
  notifier.addListener(listener);
  ref.onDispose(() {
    notifier.removeListener(listener);
    controller.close();
  });
  return controller.stream;
}

/// 首启「边抓边出片」的后台进度（v0.3）
final bootProgressProvider = StreamProvider<BootState>((ref) {
  final svc = ref.watch(appServicesProvider);
  return _valueNotifierStream(ref, svc.boot);
});

/// 自动更新等外部数据变化的版本号（v0.3）
final dataVersionProvider = StreamProvider<int>((ref) {
  final svc = ref.watch(appServicesProvider);
  return _valueNotifierStream(ref, svc.dataVersion);
});

final appStateProvider = StreamProvider<Map<String, String>>((ref) {
  return ref.watch(appServicesProvider).kv.watchAll();
});

final subscriptionsProvider = StreamProvider<List<Subscription>>((ref) {
  final db = ref.watch(appServicesProvider).db;
  return (db.select(db.subscriptions)..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
});

final domainsProvider = StreamProvider<List<Domain>>((ref) {
  return ref.watch(appServicesProvider).water.watchDomains();
});

final waterLogsProvider = StreamProvider<List<WaterLevelLog>>((ref) {
  final db = ref.watch(appServicesProvider).db;
  return (db.select(db.waterLevelLogs)..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)])).watch();
});

final articlesProvider = StreamProvider<List<Article>>((ref) {
  final db = ref.watch(appServicesProvider).db;
  return (db.select(db.articles)..orderBy([(t) => OrderingTerm.desc(t.id)])).watch();
});

final providerConfigsProvider = StreamProvider<List<ProviderConfig>>((ref) {
  final db = ref.watch(appServicesProvider).db;
  return (db.select(db.providerConfigs)..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
});

/// AI 运行态：依赖 app_state 与 provider_configs 的流，任何一项变化都会重算
final aiStatusProvider = FutureProvider<AiRuntimeStatus>((ref) async {
  ref.watch(appStateProvider);
  ref.watch(providerConfigsProvider);
  return ref.watch(appServicesProvider).ai.runtimeStatus();
});

/// 今日流卡片视图（daily_pick + article + subscription）
class PickView {
  final DailyPick pick;
  final Article article;
  final Subscription? subscription;

  const PickView({required this.pick, required this.article, this.subscription});
}

final dailyPicksProvider = StreamProvider.family<List<PickView>, String>((ref, date) {
  final db = ref.watch(appServicesProvider).db;
  final query = db.select(db.dailyPicks).join([
    innerJoin(db.articles, db.articles.id.equalsExp(db.dailyPicks.articleId)),
    leftOuterJoin(db.subscriptions, db.subscriptions.id.equalsExp(db.articles.subscriptionId)),
  ])
    ..where(db.dailyPicks.date.equals(date))
    ..orderBy([OrderingTerm.asc(db.dailyPicks.position)]);
  return query.watch().map((rows) => rows
      .map((r) => PickView(
            pick: r.readTable(db.dailyPicks),
            article: r.readTable(db.articles),
            subscription: r.readTableOrNull(db.subscriptions),
          ))
      .toList());
});

/// 笔记视图（user_note + article）
class NoteView {
  final UserNote note;
  final Article? article;
  const NoteView({required this.note, this.article});
}

final notesProvider = StreamProvider<List<NoteView>>((ref) {
  final db = ref.watch(appServicesProvider).db;
  final query = db.select(db.userNotes).join([
    leftOuterJoin(db.articles, db.articles.id.equalsExp(db.userNotes.articleId)),
  ])
    ..orderBy([OrderingTerm.desc(db.userNotes.createdAt), OrderingTerm.desc(db.userNotes.id)]);
  return query.watch().map((rows) => rows
      .map((r) => NoteView(note: r.readTable(db.userNotes), article: r.readTableOrNull(db.articles)))
      .toList());
});

class TodayInfo {
  final String date;
  final bool skippedOnboarding;
  final int behaviorCount;
  final int generated;
  const TodayInfo({required this.date, required this.skippedOnboarding, required this.behaviorCount, required this.generated});

  int get behaviorThreshold => RuleConstants.skippedOnboardingBehaviorThreshold;

  // v0.5.1：删除死代码 timeFlowOnly（恒为 false）与对应的纯时间流页面；
  // 跳过问卷也直接由离线个性化引擎生成今日精选，行为门槛只保留给「AI 理由增强」。
}

/// 进入今日流时执行一次：首次默认源 → 过期清理 → 冷却激活 → 生成/读取今日精选 → 推进 delivered
final todayInfoProvider = FutureProvider.autoDispose<TodayInfo>((ref) async {
  final svc = ref.watch(appServicesProvider);
  final now = DateTime.now();
  final date = dateKey(now);
  // v0.2：首次启动自动写入内置默认订阅源并抓取（已有订阅则什么都不做）
  try {
    await svc.ensureSubscriptionsSeeded();
  } catch (_) {}
  final skipped = await svc.profile.wasOnboardingSkipped();
  final behaviors = await svc.recommend.behaviorCount();
  final generated = await svc.recommend.ensureTodayPicks(now: now);
  await svc.recommend.markDelivered(date);
  return TodayInfo(date: date, skippedOnboarding: skipped, behaviorCount: behaviors, generated: generated);
});

final resurfaceProvider = FutureProvider.autoDispose<List<NoteResurface>>((ref) async {
  final svc = ref.watch(appServicesProvider);
  return svc.recommend.resurfaceNotes(limit: 3);
});

final weeklyProvider = FutureProvider.autoDispose<WeeklyReviewData>((ref) async {
  ref.watch(appStateProvider);
  ref.watch(domainsProvider);
  ref.watch(waterLogsProvider);
  ref.watch(articlesProvider);
  return ref.watch(appServicesProvider).weekly.build();
});

/// 各篇文章的阅读进度（0–1，v0.3）
final readProgressProvider = FutureProvider.autoDispose<Map<int, double>>((ref) async {
  ref.watch(appStateProvider);
  return ref.watch(appServicesProvider).articles.allReadProgress();
});

/// 「稍后再读」清单（v0.3）
final deferredProvider = FutureProvider.autoDispose<List<DeferredArticle>>((ref) async {
  ref.watch(appStateProvider);
  ref.watch(articlesProvider);
  return ref.watch(appServicesProvider).articles.listDeferred();
});

/// v0.6.2 H4：当前 7 天路线与进度（无路线时为 null）
final pathProvider = FutureProvider.autoDispose<PathView?>((ref) async {
  ref.watch(appStateProvider);
  ref.watch(learningRefreshProvider);
  ref.watch(waterLogsProvider);
  ref.watch(articlesProvider);
  return ref.watch(appServicesProvider).paths.activePathView();
});

/// v0.7.0 U2：本机书架、U3 成长证据册、U5 今日复习队列
final booksProvider = FutureProvider.autoDispose<List<Book>>((ref) async {
  ref.watch(appStateProvider);
  return ref.watch(appServicesProvider).books.listBooks();
});

/// v0.7.1 M5：全量章节流（书架筛选与知识地图锚点统计共用，导入/读完自动刷新）
final bookChaptersProvider = StreamProvider.autoDispose<List<BookChapter>>((ref) {
  final db = ref.watch(appServicesProvider).db;
  return (db.select(db.bookChapters)
        ..orderBy([(t) => OrderingTerm.asc(t.bookId), (t) => OrderingTerm.asc(t.idx), (t) => OrderingTerm.asc(t.id)]))
      .watch();
});

final growthArtifactsProvider = FutureProvider.autoDispose<List<GrowthArtifact>>((ref) async {
  ref.watch(appStateProvider);
  return ref.watch(appServicesProvider).growth.listArtifacts();
});

final dueReviewsProvider = FutureProvider.autoDispose<List<ReviewItem>>((ref) async {
  ref.watch(appStateProvider);
  return ref.watch(appServicesProvider).reviews.dueItems();
});

/// v0.7.0 U4：路线陪读建议（AI / 离线 / 熔断降级三态由 AiTaskService 统一返回）
final pathCompanionProvider = FutureProvider.autoDispose<CompanionAdvice>((ref) async {
  ref.watch(appStateProvider);
  ref.watch(waterLogsProvider);
  final svc = ref.watch(appServicesProvider);
  final view = await ref.watch(pathProvider.future);
  final offline = await svc.growth.offlineCompanion();
  final arts = await svc.growth.listArtifacts(limit: 5);
  final logs = (await svc.db.select(svc.db.waterLevelLogs).get());
  final domains = await svc.water.listDomains();
  final dName = {for (final d in domains) d.id: d.name};
  final lines = <String>[];
  if (view != null) {
    lines.add('路线：${view.path.title}，第 ${view.currentDay} 天 / 共 ${view.totalDays} 天，已完成 ${view.doneCount}/${view.totalCount} 步');
    final undone = view.steps.where((s) => !s.done).take(3);
    for (final s in undone) {
      lines.add('待完成：第 ${s.dayIndex} 天 ${s.kind}《${s.title}》（${s.domain} / ${s.waterZone}）');
    }
  } else {
    lines.add('当前还没有 7 天路线');
  }
  for (final a in arts) {
    lines.add('证据册：${a.kind}《${a.title}》${a.domainName.isEmpty ? '' : '（${a.domainName}）'}');
  }
  for (final l in logs.reversed.take(5)) {
    lines.add('水位变化：${dName[l.domainId] ?? '领域'} Lv.${l.oldLevel}→Lv.${l.newLevel}（${TriggerType.label(l.triggerType)}）');
  }
  return svc.ai.pathCompanion(context: lines.join('\n'), offlineText: offline);
});

/// v0.7.0 U5：间隔复习/路线/成长快速刷新版本（invalidate 即重新计算）
final learningRefreshProvider = FutureProvider.autoDispose<int>((ref) async => DateTime.now().millisecondsSinceEpoch);

/// 本地语义引擎运行状态（设置页展示用，v0.3；v0.4 增加「目标锚点」信息）
class SemanticStatus {
  final bool available;
  final int embedded;

  /// v0.4：用户填的目标、本地引擎把它理解成了哪些主题组、给了哪些扩展关键词
  final String goal;
  final List<String> goalGroups;
  final List<String> goalKeywords;

  /// v0.5.1：不可用原因（原生模型加载/推理探测失败时非空）
  final String error;
  const SemanticStatus({required this.available, required this.embedded, this.goal = '', this.goalGroups = const [], this.goalKeywords = const [], this.error = ''});
}

final semanticStatusProvider = FutureProvider.autoDispose<SemanticStatus>((ref) async {
  ref.watch(articlesProvider);
  ref.watch(appStateProvider);
  final svc = ref.watch(appServicesProvider);
  final ok = await svc.embeddings.isAvailable();
  final err = ok ? '' : svc.embeddings.unavailableReason;
  final n = await svc.embeddings.countEmbeddings();
  String goal = '';
  List<String> groups = const [];
  List<String> kws = const [];
  try {
    final p = await svc.profile.getProfileView();
    // v0.5：目标 + 职位 / 现状 / 期望 / 项目 一起参与目标理解
    final gi = GoalIntent.of(p.intentText);
    goal = p.goal.trim().isNotEmpty ? p.goal : p.goalLabel;
    groups = gi.groups;
    kws = gi.keywords.take(10).toList();
  } catch (_) {}
  return SemanticStatus(available: ok, embedded: n, goal: goal, goalGroups: groups, goalKeywords: kws, error: err);
});

final cooldownProvider = FutureProvider.autoDispose<List<CooldownView>>((ref) async {
  ref.watch(appStateProvider);
  ref.watch(domainsProvider);
  ref.watch(waterLogsProvider);
  ref.watch(articlesProvider);
  final svc = ref.watch(appServicesProvider);
  await svc.cooldown.processActivations();
  return svc.cooldown.listAll();
});

class DomainSuggestion {
  final Article article;
  final String waterMark;
  final int requiredLevel;
  final int currentLevel;
  const DomainSuggestion({required this.article, required this.waterMark, required this.requiredLevel, required this.currentLevel});
}

/// 领域详情「下一步建议读」：同领域内、未读、仍在水位够得着范围内的最多 3 篇
final domainSuggestionsProvider = FutureProvider.autoDispose.family<List<DomainSuggestion>, int>((ref, domainId) async {
  ref.watch(domainsProvider);
  ref.watch(articlesProvider);
  ref.watch(appStateProvider);
  final svc = ref.watch(appServicesProvider);
  final domains = await svc.water.listDomains();
  final domain = domains.where((d) => d.id == domainId).firstOrNull;
  if (domain == null) return [];
  final profile = await svc.profile.getProfileView();
  final domainViews = domains.map((d) => DomainView(id: d.id, name: d.name, waterLevel: d.waterLevel, createdAt: d.createdAt)).toList();
  final subs = await svc.db.select(svc.db.subscriptions).get();
  final subTitle = {for (final s in subs) s.id: s.title};
  final arts = await svc.recommend.db.select(svc.recommend.db.articles).get();
  final out = <DomainSuggestion>[];
  for (final a in arts) {
    if (a.readAt != null) continue;
    if (!const {ArticleStatus.scored, ArticleStatus.fetched, ArticleStatus.activated}.contains(a.status)) continue;
    final topics = decodeTopics(a.topics);
    if (!topics.containsKey(domainId) || (topics[domainId] ?? 0) < 0.3) continue;
    final view = ArticleView(
      id: a.id,
      subscriptionId: a.subscriptionId,
      sourceTitle: subTitle[a.subscriptionId] ?? '',
      title: a.title,
      summary: a.summary,
      plainText: a.plainTextCache,
      topics: topics,
      depthTag: a.depthTag,
      publishedAt: a.publishedAt,
      fetchedAt: a.fetchedAt,
      readAt: a.readAt,
      status: a.status,
      skipCount: a.skipCount,
    );
    final as = assessArticle(view, profile, domainViews);
    if (as.isFiltered || as.zone == CooldownZone.far) continue;
    if (as.domainId != domainId) continue;
    out.add(DomainSuggestion(article: a, waterMark: as.zone, requiredLevel: as.requiredLevel, currentLevel: domain.waterLevel));
  }
  int order(String m) => m == WaterMark.reach ? 0 : (m == WaterMark.review ? 1 : 2);
  out.sort((x, y) {
    final c = order(x.waterMark).compareTo(order(y.waterMark));
    if (c != 0) return c;
    return (y.article.aiScore ?? 0).compareTo(x.article.aiScore ?? 0);
  });
  return out.take(3).toList();
});