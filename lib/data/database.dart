import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// §5.1 用户画像（单行，id 固定为 1）
class UserProfiles extends Table {
  IntColumn get id => integer()();
  TextColumn get stage => text().withDefault(const Constant(''))();
  TextColumn get goal => text().withDefault(const Constant(''))();
  TextColumn get dislikes => text().withDefault(const Constant('[]'))();
  TextColumn get depthPref => text().withDefault(const Constant('解读'))();
  TextColumn get knownDomains => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// §5.2 订阅
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get url => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get type => text().withDefault(const Constant('rss'))();
  TextColumn get groupName => text().withDefault(const Constant('未分组'))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastFetchAt => dateTime().nullable()();
  TextColumn get etag => text().nullable()();
  TextColumn get lastModified => text().nullable()();
  IntColumn get errorCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {url},
  ];
}

/// §5.3 文章
class Articles extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get subscriptionId => integer()();
  TextColumn get externalId => text()();
  TextColumn get title => text()();
  TextColumn get url => text()();
  TextColumn get author => text().nullable()();
  DateTimeColumn get publishedAt => dateTime().nullable()();
  DateTimeColumn get fetchedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get contentHtmlCache => text().nullable()();
  TextColumn get plainTextCache => text().nullable()();
  TextColumn get summary => text().nullable()();
  TextColumn get topics => text().withDefault(const Constant('{}'))();
  TextColumn get depthTag => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('fetched'))();
  RealColumn get aiScore => real().nullable()();
  TextColumn get reasonText => text().nullable()();
  DateTimeColumn get readAt => dateTime().nullable()();
  IntColumn get skipCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get favoritedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {url},
  ];
}

/// §5.4 知识领域
class Domains extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get parentId => integer().nullable()();
  TextColumn get source => text().withDefault(const Constant('用户自定义'))();
  IntColumn get waterLevel => integer().withDefault(const Constant(1))();
  DateTimeColumn get levelUpdatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {name},
  ];
}

/// §5.5 水位日志（一次证据一条：未升级时 old==new）
class WaterLevelLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get domainId => integer()();
  IntColumn get oldLevel => integer()();
  IntColumn get newLevel => integer()();
  TextColumn get triggerType => text()();
  TextColumn get evidenceRefs => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// §5.6 笔记 / 高亮
class UserNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get articleId => integer()();
  TextColumn get quoteText => text().withDefault(const Constant(''))();
  IntColumn get offsetStart => integer().withDefault(const Constant(0))();
  IntColumn get offsetEnd => integer().withDefault(const Constant(0))();
  TextColumn get selfRating => text().nullable()();
  TextColumn get noteText => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get surfacedCount => integer().withDefault(const Constant(0))();
}

/// §5.7 每日精选
class DailyPicks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get date => text()();
  IntColumn get articleId => integer()();
  IntColumn get position => integer()();
  TextColumn get reasonText => text()();
  TextColumn get waterMark => text()();
  TextColumn get status => text().withDefault(const Constant('待读'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {date, articleId},
  ];
}

/// §5.8 AI 任务
class AiTasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get payloadRef => text()();
  IntColumn get providerConfigId => integer().nullable()();
  TextColumn get state => text().withDefault(const Constant('queued'))();
  IntColumn get retries => integer().withDefault(const Constant(0))();
  TextColumn get errorCode => text().nullable()();
  IntColumn get tokensIn => integer().withDefault(const Constant(0))();
  IntColumn get tokensOut => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get doneAt => dateTime().nullable()();
}

/// §5.9 冷却池（levelAtEntry / domainId / createdAt 为工程实现补充字段）
class CooldownItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get articleId => integer()();
  TextColumn get zone => text()();
  DateTimeColumn get expireAt => dateTime()();
  BoolColumn get activated => boolean().withDefault(const Constant(false))();
  TextColumn get reason => text().withDefault(const Constant(''))();
  IntColumn get domainId => integer().nullable()();
  IntColumn get levelAtEntry => integer().withDefault(const Constant(0))();
  DateTimeColumn get activatedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// §5.10 AI 服务配置（apiKeyCipher 只存系统安全存储中的引用键名）
class ProviderConfigs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get baseUrl => text()();
  TextColumn get apiKeyCipher => text().withDefault(const Constant(''))();
  TextColumn get model => text()();
  RealColumn get temperature => real().withDefault(const Constant(0.3))();
  IntColumn get timeoutMs => integer().withDefault(const Constant(15000))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastTestAt => dateTime().nullable()();
  TextColumn get lastTestResult => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 扩展表：AI 产物缓存（桥接卡 / 前置概念卡 / 周度成长时刻）
@DataClassName('AiArtifact')
class AiArtifacts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  TextColumn get entityKey => text()();
  TextColumn get contentJson => text()();
  TextColumn get model => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {kind, entityKey},
  ];
}

/// §9 本地埋点（零上传）
@DataClassName('AnalyticsRecord')
class AnalyticsLocal extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get event => text()();
  TextColumn get payload => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 扩展表：应用级键值状态（冷启动断点、熔断器、设置开关等）
@DataClassName('AppStateRow')
class AppStates extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {key};
}

/// 扩展表（v0.3）：文章语义向量（端侧 bge-small-zh-v1.5 生成，仅存本机）
@DataClassName('ArticleEmbedding')
class ArticleEmbeddings extends Table {
  IntColumn get articleId => integer()();
  BlobColumn get vector => blob()();
  TextColumn get model => text().withDefault(const Constant('bge-small-zh-v1.5'))();
  IntColumn get dim => integer().withDefault(const Constant(512))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {articleId};
}

/// v0.6.2 H4：7 天主题路线主表
@DataClassName('LearningPath')
class LearningPaths extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get goal => text().withDefault(const Constant(''))();
  TextColumn get title => text().withDefault(const Constant('7 天主题路线'))();
  TextColumn get focusDomain => text().nullable()();
  IntColumn get days => integer().withDefault(const Constant(7))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// v0.6.2 H4：路线步骤（文章 / 离线概念卡 / 自检题）
@DataClassName('PathStep')
class PathSteps extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get pathId => integer()();
  IntColumn get dayIndex => integer()();
  IntColumn get position => integer()();
  TextColumn get kind => text()();
  IntColumn get articleId => integer().nullable()();
  TextColumn get offlineItemId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get domain => text().withDefault(const Constant(''))();
  TextColumn get waterZone => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  DateTimeColumn get doneAt => dateTime().nullable()();
  BoolColumn get evidenceWritten => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  // v0.7.0 U1/U2：自检三选一/解析、概念卡与章节引用
  TextColumn get optionsJson => text().nullable()();
  TextColumn get answer => text().nullable()();
  TextColumn get explanation => text().nullable()();
  IntColumn get chapterRef => integer().nullable()();
}

/// v0.6.2 H4：路线完成进度 + 对应水位证据结果
@DataClassName('PathProgressRow')
class PathProgress extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get pathId => integer()();
  IntColumn get stepId => integer()();
  IntColumn get dayIndex => integer()();
  TextColumn get kind => text()();
  IntColumn get domainId => integer().nullable()();
  IntColumn get articleId => integer().nullable()();
  IntColumn get waterOld => integer().withDefault(const Constant(0))();
  IntColumn get waterNew => integer().withDefault(const Constant(0))();
  DateTimeColumn get completedAt => dateTime().withDefault(currentDateAndTime)();
  // v0.7.0 U1：自检作答与反馈（同一路径步骤保留一条，错答后重答会更新）
  TextColumn get answerText => text().nullable()();
  BoolColumn get answerCorrect => boolean().nullable()();
  TextColumn get feedback => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {pathId, stepId},
  ];
}

/// v0.7.0 U2：用户自导入书籍的元数据（书原文只放本机，不进入备份）
@DataClassName('Book')
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get author => text().withDefault(const Constant(''))();
  TextColumn get format => text().withDefault(const Constant('txt'))();
  TextColumn get fileName => text().withDefault(const Constant(''))();
  IntColumn get totalChars => integer().withDefault(const Constant(0))();
  IntColumn get currentChapterId => integer().nullable()();
  RealColumn get progressFraction => real().withDefault(const Constant(0))();
  BoolColumn get needsFile => boolean().withDefault(const Constant(false))();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// v0.7.0 U2：书籍章节（章节正文只在本机，导出时剥离正文）
@DataClassName('BookChapter')
class BookChapters extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer()();
  IntColumn get idx => integer()();
  TextColumn get title => text()();
  TextColumn get body => text().withDefault(const Constant(''))();
  IntColumn get charCount => integer().withDefault(const Constant(0))();
  IntColumn get difficulty => integer().withDefault(const Constant(1))();
  TextColumn get domainName => text().withDefault(const Constant(''))();
  BoolColumn get readDone => boolean().withDefault(const Constant(false))();
  DateTimeColumn get readDoneAt => dateTime().nullable()();
  RealColumn get progressFraction => real().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// v0.7.0 U3：成长证据册（自检卡 / 输出卡 / 里程碑）
@DataClassName('GrowthArtifact')
class GrowthArtifacts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text().withDefault(const Constant('check_card'))();
  TextColumn get title => text()();
  TextColumn get contentJson => text().withDefault(const Constant('{}'))();
  TextColumn get domainName => text().withDefault(const Constant(''))();
  TextColumn get evidenceRefs => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// v0.7.0 U5：间隔重复队列（答对的自检题 / 概念卡回测）
@DataClassName('ReviewItem')
class ReviewItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text().withDefault(const Constant('check'))();
  IntColumn get sourceStepId => integer().nullable()();
  IntColumn get pathId => integer().nullable()();
  TextColumn get title => text()();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get answer => text().nullable()();
  TextColumn get optionsJson => text().nullable()();
  TextColumn get explanation => text().nullable()();
  TextColumn get domainName => text().withDefault(const Constant(''))();
  DateTimeColumn get dueAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get streak => integer().withDefault(const Constant(0))();
  BoolColumn get mastered => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastAnsweredAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

const kTableNames = <String>[
  'user_profiles',
  'subscriptions',
  'articles',
  'domains',
  'water_level_logs',
  'user_notes',
  'daily_picks',
  'ai_tasks',
  'cooldown_items',
  'provider_configs',
  'ai_artifacts',
  'analytics_local',
  'app_states',
  'article_embeddings',
  'learning_paths',
  'path_steps',
  'path_progress',
  'books',
  'book_chapters',
  'growth_artifacts',
  'review_items',
];

@DriftDatabase(
  tables: [
    UserProfiles,
    Subscriptions,
    Articles,
    Domains,
    WaterLevelLogs,
    UserNotes,
    DailyPicks,
    AiTasks,
    CooldownItems,
    ProviderConfigs,
    AiArtifacts,
    AnalyticsLocal,
    AppStates,
    ArticleEmbeddings,
    LearningPaths,
    PathSteps,
    PathProgress,
    Books,
    BookChapters,
    GrowthArtifacts,
    ReviewItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'relevant_to_me'));

  AppDatabase.withExecutor(super.e);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(articleEmbeddings);
          }
          if (from < 3) {
            await m.createTable(learningPaths);
            await m.createTable(pathSteps);
            await m.createTable(pathProgress);
          }
          if (from == 3) {
            await m.addColumn(pathSteps, pathSteps.optionsJson);
            await m.addColumn(pathSteps, pathSteps.answer);
            await m.addColumn(pathSteps, pathSteps.explanation);
            await m.addColumn(pathSteps, pathSteps.chapterRef);
            await m.addColumn(pathProgress, pathProgress.answerText);
            await m.addColumn(pathProgress, pathProgress.answerCorrect);
            await m.addColumn(pathProgress, pathProgress.feedback);
          }
          if (from < 4) {
            await m.createTable(books);
            await m.createTable(bookChapters);
            await m.createTable(growthArtifacts);
            await m.createTable(reviewItems);
          }
        },
      );

  Future<void> clearAllData() async {
    await transaction(() async {
      for (final name in kTableNames) {
        await customStatement('DELETE FROM $name');
      }
    });
  }
}