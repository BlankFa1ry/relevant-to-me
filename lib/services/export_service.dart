import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';

class ExportFormatException implements Exception {
  final String message;
  const ExportFormatException(this.message);

  @override
  String toString() => message;
}

class ExportPreview {
  final String exportedAt;
  final String appVersion;
  final Map<String, int> counts;
  const ExportPreview({required this.exportedAt, required this.appVersion, required this.counts});
}

/// §4.7 / AC-08 数据主权：导出 JSON / 导入 JSON / 一键清空
class ExportService {
  final AppDatabase db;

  ExportService(this.db);

  static String _dt(DateTime? d) => d?.toUtc().toIso8601String() ?? '';
  static DateTime? _pdt(dynamic v) {
    if (v == null || v.toString().isEmpty) return null;
    return DateTime.tryParse(v.toString())?.toLocal();
  }

  static List<String> _strList(String? raw) => decodeStringList(raw);
  static Map<String, dynamic> _topicsToJson(String? raw) => decodeTopics(raw).map((k, v) => MapEntry('$k', v));

  Future<Map<String, dynamic>> buildExport({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final profiles = await db.select(db.userProfiles).get();
    final subs = await db.select(db.subscriptions).get();
    final arts = await db.select(db.articles).get();
    final domains = await db.select(db.domains).get();
    final logs = await db.select(db.waterLevelLogs).get();
    final notes = await db.select(db.userNotes).get();
    final picks = await db.select(db.dailyPicks).get();
    final tasks = await db.select(db.aiTasks).get();
    final cooldowns = await db.select(db.cooldownItems).get();
    final configs = await db.select(db.providerConfigs).get();
    final artifacts = await db.select(db.aiArtifacts).get();
    final analytics = await db.select(db.analyticsLocal).get();
    final states = await db.select(db.appStates).get();
    final embeddings = await db.select(db.articleEmbeddings).get();
    final paths = await db.select(db.learningPaths).get();
    final pathSteps = await db.select(db.pathSteps).get();
    final pathProgress = await db.select(db.pathProgress).get();
    final bookRows = await db.select(db.books).get();
    final chapterRows = await db.select(db.bookChapters).get();
    final growthRows = await db.select(db.growthArtifacts).get();
    final reviewRows = await db.select(db.reviewItems).get();

    final firstProfile = profiles.isEmpty ? null : profiles.first;
    return {
      'app': 'relevant-to-me',
      'appName': kAppName,
      'appVersion': kAppVersion,
      'schemaVersion': db.schemaVersion,
      // v0.7.0 U2：备份格式版本仍为 2（表结构扩展：书籍只带元数据与阅读进度，不带书原文；文章仍剥离 HTML）
      'exportFormatVersion': 2,
      'contentHtmlStripped': true,
      'bookOriginalIncluded': false,
      'exportedAt': n.toUtc().toIso8601String(),
      'note': '本文件由「与我有关」在本机生成（v3 备份：剥离 HTML 缓存；只备份书籍元数据/章节进度，不含书原文；API Key 不在备份中）。',
      // 附录 A：与心光「情绪话题」字段对齐（topic / weight / updated_at），V2 导入零转换
      'profile_snapshot': {
        'stage': firstProfile?.stage ?? '',
        'goal': firstProfile?.goal ?? '',
        'depth_pref': firstProfile?.depthPref ?? DepthTag.analysis,
        'topics': domains
            .map((d) => {
                  'topic': d.name,
                  'weight': d.waterLevel,
                  'updated_at': _dt(d.levelUpdatedAt),
                })
            .toList(),
      },
      'tables': {
        'user_profiles': profiles
            .map((r) => {
                  'id': r.id,
                  'stage': r.stage,
                  'goal': r.goal,
                  'dislikes': decodeStringList(r.dislikes),
                  'depth_pref': r.depthPref,
                  'known_domains': decodeStringList(r.knownDomains),
                  'created_at': _dt(r.createdAt),
                  'updated_at': _dt(r.updatedAt),
                })
            .toList(),
        'subscriptions': subs
            .map((r) => {
                  'id': r.id,
                  'url': r.url,
                  'title': r.title,
                  'type': r.type,
                  'group_name': r.groupName,
                  'enabled': r.enabled,
                  'last_fetch_at': _dt(r.lastFetchAt),
                  'etag': r.etag,
                  'last_modified': r.lastModified,
                  'error_count': r.errorCount,
                  'last_error': r.lastError,
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'articles': arts
            .map((r) => {
                  'id': r.id,
                  'subscription_id': r.subscriptionId,
                  'external_id': r.externalId,
                  'title': r.title,
                  'url': r.url,
                  'author': r.author,
                  'published_at': _dt(r.publishedAt),
                  'fetched_at': _dt(r.fetchedAt),
                  // v0.6.2 H5：content_html_cache 不写入备份（导入时按 null 处理），只保留 plain_text_cache 等必要字段
                  'content_html_cache': null,
                  'plain_text_cache': r.plainTextCache,
                  'summary': r.summary,
                  'topics': _topicsToJson(r.topics),
                  'depth_tag': r.depthTag,
                  'status': r.status,
                  'ai_score': r.aiScore,
                  'reason_text': r.reasonText,
                  'read_at': _dt(r.readAt),
                  'skip_count': r.skipCount,
                  'favorited_at': _dt(r.favoritedAt),
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'domains': domains
            .map((r) => {
                  'id': r.id,
                  'name': r.name,
                  'parent_id': r.parentId,
                  'source': r.source,
                  'water_level': r.waterLevel,
                  'level_updated_at': _dt(r.levelUpdatedAt),
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'water_level_logs': logs
            .map((r) => {
                  'id': r.id,
                  'domain_id': r.domainId,
                  'old_level': r.oldLevel,
                  'new_level': r.newLevel,
                  'trigger_type': r.triggerType,
                  'evidence_refs': _strList(r.evidenceRefs),
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'user_notes': notes
            .map((r) => {
                  'id': r.id,
                  'article_id': r.articleId,
                  'quote_text': r.quoteText,
                  'offset_start': r.offsetStart,
                  'offset_end': r.offsetEnd,
                  'self_rating': r.selfRating,
                  'note_text': r.noteText,
                  'created_at': _dt(r.createdAt),
                  'surfaced_count': r.surfacedCount,
                })
            .toList(),
        'daily_picks': picks
            .map((r) => {
                  'id': r.id,
                  'date': r.date,
                  'article_id': r.articleId,
                  'position': r.position,
                  'reason_text': r.reasonText,
                  'water_mark': r.waterMark,
                  'status': r.status,
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'ai_tasks': tasks
            .map((r) => {
                  'id': r.id,
                  'type': r.type,
                  'payload_ref': r.payloadRef,
                  'provider_config_id': r.providerConfigId,
                  'state': r.state,
                  'retries': r.retries,
                  'error_code': r.errorCode,
                  'tokens_in': r.tokensIn,
                  'tokens_out': r.tokensOut,
                  'next_retry_at': _dt(r.nextRetryAt),
                  'created_at': _dt(r.createdAt),
                  'done_at': _dt(r.doneAt),
                })
            .toList(),
        'cooldown_items': cooldowns
            .map((r) => {
                  'id': r.id,
                  'article_id': r.articleId,
                  'zone': r.zone,
                  'expire_at': _dt(r.expireAt),
                  'activated': r.activated,
                  'reason': r.reason,
                  'domain_id': r.domainId,
                  'level_at_entry': r.levelAtEntry,
                  'activated_at': _dt(r.activatedAt),
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'provider_configs': configs
            .map((r) => {
                  'id': r.id,
                  'base_url': r.baseUrl,
                  'api_key_cipher': r.apiKeyCipher,
                  'model': r.model,
                  'temperature': r.temperature,
                  'timeout_ms': r.timeoutMs,
                  'enabled': r.enabled,
                  'last_test_at': _dt(r.lastTestAt),
                  'last_test_result': r.lastTestResult,
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'ai_artifacts': artifacts
            .map((r) => {
                  'id': r.id,
                  'kind': r.kind,
                  'entity_key': r.entityKey,
                  'content_json': _tryDecode(r.contentJson),
                  'model': r.model,
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'analytics_local': analytics
            .map((r) => {
                  'id': r.id,
                  'event': r.event,
                  'payload': r.payload,
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'app_states': states
            .map((r) => {
                  'key': r.key,
                  'value': r.value,
                  'updated_at': _dt(r.updatedAt),
                })
            .toList(),
        // v0.5.1：备份补齐端侧语义向量（否则「清空后导入」会丢向量，要等很久重算）。
        // 向量是 float32 小端字节，用 base64 存；单条 512 维约 2.7KB。
        'article_embeddings': embeddings
            .map((r) => {
                  'article_id': r.articleId,
                  'model': r.model,
                  'dim': r.dim,
                  'vector_b64': base64Encode(r.vector),
                  'updated_at': _dt(r.updatedAt),
                })
            .toList(),
        'learning_paths': paths
            .map((r) => {
                  'id': r.id,
                  'goal': r.goal,
                  'title': r.title,
                  'focus_domain': r.focusDomain,
                  'days': r.days,
                  'status': r.status,
                  'created_at': _dt(r.createdAt),
                  'updated_at': _dt(r.updatedAt),
                })
            .toList(),
        'path_steps': pathSteps
            .map((r) => {
                  'id': r.id,
                  'path_id': r.pathId,
                  'day_index': r.dayIndex,
                  'position': r.position,
                  'kind': r.kind,
                  'article_id': r.articleId,
                  'offline_item_id': r.offlineItemId,
                  'title': r.title,
                  'domain': r.domain,
                  'water_zone': r.waterZone,
                  'body': r.body,
                  'done': r.done,
                  'done_at': _dt(r.doneAt),
                  'evidence_written': r.evidenceWritten,
                  'created_at': _dt(r.createdAt),
                  'options_json': r.optionsJson,
                  'answer': r.answer,
                  'explanation': r.explanation,
                  'chapter_ref': r.chapterRef,
                })
            .toList(),
        'path_progress': pathProgress
            .map((r) => {
                  'id': r.id,
                  'path_id': r.pathId,
                  'step_id': r.stepId,
                  'day_index': r.dayIndex,
                  'kind': r.kind,
                  'domain_id': r.domainId,
                  'article_id': r.articleId,
                  'water_old': r.waterOld,
                  'water_new': r.waterNew,
                  'completed_at': _dt(r.completedAt),
                  'answer_text': r.answerText,
                  'answer_correct': r.answerCorrect,
                  'feedback': r.feedback,
                })
            .toList(),
        'books': bookRows
            .map((r) => {
                  'id': r.id,
                  'title': r.title,
                  'author': r.author,
                  'format': r.format,
                  'file_name': r.fileName,
                  'total_chars': r.totalChars,
                  'current_chapter_id': r.currentChapterId,
                  'progress_fraction': r.progressFraction,
                  'needs_file': r.needsFile,
                  'imported_at': _dt(r.importedAt),
                  'updated_at': _dt(r.updatedAt),
                })
            .toList(),
        // U2：只导出章节元数据与阅读进度，绝不导出正文
        'book_chapters': chapterRows
            .map((r) => {
                  'id': r.id,
                  'book_id': r.bookId,
                  'idx': r.idx,
                  'title': r.title,
                  'char_count': r.charCount,
                  'difficulty': r.difficulty,
                  'domain_name': r.domainName,
                  'read_done': r.readDone,
                  'read_done_at': _dt(r.readDoneAt),
                  'progress_fraction': r.progressFraction,
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'growth_artifacts': growthRows
            .map((r) => {
                  'id': r.id,
                  'kind': r.kind,
                  'title': r.title,
                  'content_json': _tryDecode(r.contentJson),
                  'domain_name': r.domainName,
                  'evidence_refs': _tryDecode(r.evidenceRefs),
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
        'review_items': reviewRows
            .map((r) => {
                  'id': r.id,
                  'kind': r.kind,
                  'source_step_id': r.sourceStepId,
                  'path_id': r.pathId,
                  'title': r.title,
                  'body': r.body,
                  'answer': r.answer,
                  'options_json': r.optionsJson,
                  'explanation': r.explanation,
                  'domain_name': r.domainName,
                  'due_at': _dt(r.dueAt),
                  'streak': r.streak,
                  'mastered': r.mastered,
                  'last_answered_at': _dt(r.lastAnsweredAt),
                  'created_at': _dt(r.createdAt),
                })
            .toList(),
      },
    };
  }

  static dynamic _tryDecode(String s) {
    try {
      return jsonDecode(s);
    } catch (_) {
      return s;
    }
  }

  static String _enc(dynamic v) => v is String ? v : jsonEncode(v);

  Future<String> exportToJson({DateTime? now}) async {
    final data = await buildExport(now: now);
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// 导出到应用外部文件目录（Android: `Android/data/<pkg>/files`），返回文件
  Future<File> writeExportFile({DateTime? now}) async {
    final n = now ?? DateTime.now();
    final json = await exportToJson(now: n);
    Directory? dir;
    try {
      dir = await getExternalStorageDirectory();
    } catch (_) {}
    dir ??= await getApplicationDocumentsDirectory();
    String two(int x) => x.toString().padLeft(2, '0');
    final stamp = '${dateKey(n).replaceAll('-', '')}-${two(n.hour)}${two(n.minute)}${two(n.second)}';
    final file = File(p.join(dir.path, 'relevant-to-me-backup-$stamp.json'));
    await file.writeAsString(json, flush: true);
    return file;
  }

  /// 校验导入文本并返回预览（不落库）
  ExportPreview previewImport(String jsonText) {
    final data = parseExport(jsonText);
    final tables = data['tables'] as Map<String, dynamic>;
    final counts = <String, int>{};
    for (final e in tables.entries) {
      if (e.value is List) counts[e.key] = (e.value as List).length;
    }
    return ExportPreview(
      exportedAt: (data['exportedAt'] ?? '').toString(),
      appVersion: (data['appVersion'] ?? '').toString(),
      counts: counts,
    );
  }

  Map<String, dynamic> parseExport(String jsonText) {
    dynamic decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      throw const ExportFormatException('不是有效的 JSON 文件');
    }
    if (decoded is! Map) throw const ExportFormatException('文件内容不是备份对象');
    final map = Map<String, dynamic>.from(decoded);
    if (map['app'] != 'relevant-to-me') {
      throw const ExportFormatException('这不是「与我有关」的备份文件');
    }
    final version = int.tryParse('${map['schemaVersion'] ?? ''}');
    if (version == null || version > db.schemaVersion) {
      throw ExportFormatException('备份版本（${map['schemaVersion']}）高于当前应用支持的版本，无法导入');
    }
    if (map['tables'] is! Map) throw const ExportFormatException('备份文件缺少数据表');
    return map;
  }

  /// 覆盖式导入：清空本地后按备份恢复（同一事务，失败自动回滚）。
  Future<void> importJson(String jsonText) async {
    final data = parseExport(jsonText);
    final tables = Map<String, dynamic>.from(data['tables'] as Map);
    List<Map<String, dynamic>> rows(String name) {
      final v = tables[name];
      if (v is! List) return [];
      return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }

    await db.transaction(() async {
      for (final name in kTableNames) {
        await db.customStatement('DELETE FROM $name');
      }

      for (final r in rows('user_profiles')) {
        await db.into(db.userProfiles).insert(UserProfilesCompanion.insert(
              id: Value(_int(r['id'], 1)),
              stage: Value(_str(r['stage'])),
              goal: Value(_str(r['goal'])),
              dislikes: Value(jsonEncode(r['dislikes'] ?? [])),
              depthPref: Value(_str(r['depth_pref'], DepthTag.analysis)),
              knownDomains: Value(jsonEncode(r['known_domains'] ?? [])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
              updatedAt: Value(_pdt(r['updated_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('subscriptions')) {
        await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              url: _str(r['url']),
              title: Value(_str(r['title'])),
              type: Value(_str(r['type'], 'rss')),
              groupName: Value(_str(r['group_name'], '未分组')),
              enabled: Value(_bool(r['enabled'], true)),
              lastFetchAt: Value(_pdt(r['last_fetch_at'])),
              etag: Value(_strOrNull(r['etag'])),
              lastModified: Value(_strOrNull(r['last_modified'])),
              errorCount: Value(_int(r['error_count'], 0)),
              lastError: Value(_strOrNull(r['last_error'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('articles')) {
        await db.into(db.articles).insert(ArticlesCompanion.insert(
              id: Value(_int(r['id'], 0)),
              subscriptionId: _int(r['subscription_id'], 0),
              externalId: _str(r['external_id']),
              title: _str(r['title']),
              url: _str(r['url']),
              author: Value(_strOrNull(r['author'])),
              publishedAt: Value(_pdt(r['published_at'])),
              fetchedAt: Value(_pdt(r['fetched_at']) ?? DateTime.now()),
              contentHtmlCache: Value(_strOrNull(r['content_html_cache'])),
              plainTextCache: Value(_strOrNull(r['plain_text_cache'])),
              summary: Value(_strOrNull(r['summary'])),
              topics: Value(_topicsFromJson(r['topics'])),
              depthTag: Value(_strOrNull(r['depth_tag'])),
              status: Value(_str(r['status'], ArticleStatus.fetched)),
              aiScore: Value(r['ai_score'] == null ? null : double.tryParse('${r['ai_score']}')),
              reasonText: Value(_strOrNull(r['reason_text'])),
              readAt: Value(_pdt(r['read_at'])),
              skipCount: Value(_int(r['skip_count'], 0)),
              favoritedAt: Value(_pdt(r['favorited_at'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('domains')) {
        await db.into(db.domains).insert(DomainsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              name: _str(r['name']),
              parentId: Value(r['parent_id'] == null ? null : _int(r['parent_id'], 0)),
              source: Value(_str(r['source'], '用户自定义')),
              waterLevel: Value(_int(r['water_level'], 1)),
              levelUpdatedAt: Value(_pdt(r['level_updated_at']) ?? DateTime.now()),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('water_level_logs')) {
        await db.into(db.waterLevelLogs).insert(WaterLevelLogsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              domainId: _int(r['domain_id'], 0),
              oldLevel: _int(r['old_level'], 1),
              newLevel: _int(r['new_level'], 1),
              triggerType: _str(r['trigger_type']),
              evidenceRefs: Value(jsonEncode(r['evidence_refs'] ?? [])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('user_notes')) {
        await db.into(db.userNotes).insert(UserNotesCompanion.insert(
              id: Value(_int(r['id'], 0)),
              articleId: _int(r['article_id'], 0),
              quoteText: Value(_str(r['quote_text'])),
              offsetStart: Value(_int(r['offset_start'], 0)),
              offsetEnd: Value(_int(r['offset_end'], 0)),
              selfRating: Value(_strOrNull(r['self_rating'])),
              noteText: Value(_str(r['note_text'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
              surfacedCount: Value(_int(r['surfaced_count'], 0)),
            ));
      }
      for (final r in rows('daily_picks')) {
        await db.into(db.dailyPicks).insert(DailyPicksCompanion.insert(
              id: Value(_int(r['id'], 0)),
              date: _str(r['date']),
              articleId: _int(r['article_id'], 0),
              position: _int(r['position'], 1),
              reasonText: _str(r['reason_text']),
              waterMark: _str(r['water_mark'], WaterMark.reach),
              status: Value(_str(r['status'], PickStatus.pending)),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('ai_tasks')) {
        await db.into(db.aiTasks).insert(AiTasksCompanion.insert(
              id: Value(_int(r['id'], 0)),
              type: _str(r['type']),
              payloadRef: _str(r['payload_ref']),
              providerConfigId: Value(r['provider_config_id'] == null ? null : _int(r['provider_config_id'], 0)),
              state: Value(_str(r['state'], 'queued')),
              retries: Value(_int(r['retries'], 0)),
              errorCode: Value(_strOrNull(r['error_code'])),
              tokensIn: Value(_int(r['tokens_in'], 0)),
              tokensOut: Value(_int(r['tokens_out'], 0)),
              nextRetryAt: Value(_pdt(r['next_retry_at'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
              doneAt: Value(_pdt(r['done_at'])),
            ));
      }
      for (final r in rows('cooldown_items')) {
        await db.into(db.cooldownItems).insert(CooldownItemsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              articleId: _int(r['article_id'], 0),
              zone: _str(r['zone'], CooldownZone.far),
              expireAt: _pdt(r['expire_at']) ?? DateTime.now(),
              activated: Value(_bool(r['activated'], false)),
              reason: Value(_str(r['reason'])),
              domainId: Value(r['domain_id'] == null ? null : _int(r['domain_id'], 0)),
              levelAtEntry: Value(_int(r['level_at_entry'], 0)),
              activatedAt: Value(_pdt(r['activated_at'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('provider_configs')) {
        await db.into(db.providerConfigs).insert(ProviderConfigsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              baseUrl: _str(r['base_url']),
              apiKeyCipher: Value(_str(r['api_key_cipher'])),
              model: _str(r['model']),
              temperature: Value(_double(r['temperature'], RuleConstants.defaultTemperature)),
              timeoutMs: Value(_int(r['timeout_ms'], RuleConstants.defaultTimeoutMs)),
              enabled: Value(_bool(r['enabled'], true)),
              lastTestAt: Value(_pdt(r['last_test_at'])),
              lastTestResult: Value(_strOrNull(r['last_test_result'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('ai_artifacts')) {
        await db.into(db.aiArtifacts).insert(AiArtifactsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              kind: _str(r['kind']),
              entityKey: _str(r['entity_key']),
              contentJson: _enc(r['content_json'] ?? ''),
              model: Value(_strOrNull(r['model'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('analytics_local')) {
        await db.into(db.analyticsLocal).insert(AnalyticsLocalCompanion.insert(
              id: Value(_int(r['id'], 0)),
              event: _str(r['event']),
              payload: Value(_strOrNull(r['payload'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('app_states')) {
        await db.into(db.appStates).insert(AppStatesCompanion.insert(
              key: _str(r['key']),
              value: _str(r['value']),
              updatedAt: Value(_pdt(r['updated_at']) ?? DateTime.now()),
            ));
      }
      // v0.5.1：恢复语义向量。旧备份（v0.5 及以前）没有这张表 → 自动重算由 EmbeddingService 兜底；
      // 新备份原样恢复，无需重算。损坏的 base64 行跳过，不影响其余数据导入。
      for (final r in rows('article_embeddings')) {
        final raw = _strOrNull(r['vector_b64']);
        if (raw == null) continue;
        List<int> bytes;
        try {
          bytes = base64Decode(raw);
        } catch (_) {
          continue;
        }
        final dim = _int(r['dim'], 512);
        if (dim <= 0 || bytes.length != dim * 4) continue;
        await db.into(db.articleEmbeddings).insert(ArticleEmbeddingsCompanion.insert(
              articleId: Value(_int(r['article_id'], 0)),
              vector: Uint8List.fromList(bytes),
              model: Value(_str(r['model'], 'bge-small-zh-v1.5')),
              dim: Value(dim),
              updatedAt: Value(_pdt(r['updated_at']) ?? DateTime.now()),
            ));
      }
      // v0.6.2 H4：恢复 7 天路线三张表（旧备份没有这些表时为空，不影响导入）
      for (final r in rows('learning_paths')) {
        await db.into(db.learningPaths).insert(LearningPathsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              goal: Value(_str(r['goal'])),
              title: Value(_str(r['title'], '7 天主题路线')),
              focusDomain: Value(_strOrNull(r['focus_domain'])),
              days: Value(_int(r['days'], 7)),
              status: Value(_str(r['status'], 'active')),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
              updatedAt: Value(_pdt(r['updated_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('path_steps')) {
        await db.into(db.pathSteps).insert(PathStepsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              pathId: _int(r['path_id'], 0),
              dayIndex: _int(r['day_index'], 1),
              position: _int(r['position'], 1),
              kind: _str(r['kind'], 'article'),
              articleId: Value(r['article_id'] == null ? null : _int(r['article_id'], 0)),
              offlineItemId: Value(_strOrNull(r['offline_item_id'])),
              title: _str(r['title']),
              domain: Value(_str(r['domain'])),
              waterZone: Value(_str(r['water_zone'])),
              body: Value(_str(r['body'])),
              done: Value(_bool(r['done'], false)),
              doneAt: Value(_pdt(r['done_at'])),
              evidenceWritten: Value(_bool(r['evidence_written'], false)),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
              optionsJson: Value(_strOrNull(r['options_json'])),
              answer: Value(_strOrNull(r['answer'])),
              explanation: Value(_strOrNull(r['explanation'])),
              chapterRef: Value(r['chapter_ref'] == null ? null : _int(r['chapter_ref'], 0)),
            ));
      }
      for (final r in rows('path_progress')) {
        await db.into(db.pathProgress).insert(PathProgressCompanion.insert(
              id: Value(_int(r['id'], 0)),
              pathId: _int(r['path_id'], 0),
              stepId: _int(r['step_id'], 0),
              dayIndex: _int(r['day_index'], 1),
              kind: _str(r['kind'], 'article'),
              domainId: Value(r['domain_id'] == null ? null : _int(r['domain_id'], 0)),
              articleId: Value(r['article_id'] == null ? null : _int(r['article_id'], 0)),
              waterOld: Value(_int(r['water_old'], 0)),
              waterNew: Value(_int(r['water_new'], 0)),
              completedAt: Value(_pdt(r['completed_at']) ?? DateTime.now()),
              answerText: Value(_strOrNull(r['answer_text'])),
              answerCorrect: Value(r['answer_correct'] == null ? null : _bool(r['answer_correct'], false)),
              feedback: Value(_strOrNull(r['feedback'])),
            ));
      }
      // v0.7.0 U2：恢复书籍元数据与进度；不恢复正文，标记 needsFile 让用户重新选择本地文件
      for (final r in rows('books')) {
        await db.into(db.books).insert(BooksCompanion.insert(
              id: Value(_int(r['id'], 0)),
              title: _str(r['title'], '未命名书籍'),
              author: Value(_str(r['author'])),
              format: Value(_str(r['format'], 'txt')),
              fileName: Value(_str(r['file_name'])),
              totalChars: Value(_int(r['total_chars'], 0)),
              currentChapterId: Value(r['current_chapter_id'] == null ? null : _int(r['current_chapter_id'], 0)),
              progressFraction: Value(_double(r['progress_fraction'], 0)),
              needsFile: const Value(true),
              importedAt: Value(_pdt(r['imported_at']) ?? DateTime.now()),
              updatedAt: Value(_pdt(r['updated_at']) ?? DateTime.now()),
            ));
      }
      for (final r in rows('book_chapters')) {
        await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
              id: Value(_int(r['id'], 0)),
              bookId: _int(r['book_id'], 0),
              idx: _int(r['idx'], 1),
              title: _str(r['title'], '章节'),
              body: const Value(''),
              charCount: Value(_int(r['char_count'], 0)),
              difficulty: Value(_int(r['difficulty'], 1)),
              domainName: Value(_str(r['domain_name'])),
              readDone: Value(_bool(r['read_done'], false)),
              readDoneAt: Value(_pdt(r['read_done_at'])),
              progressFraction: Value(_double(r['progress_fraction'], 0)),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      // v0.7.0 U3：成长证据册
      for (final r in rows('growth_artifacts')) {
        await db.into(db.growthArtifacts).insert(GrowthArtifactsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              kind: Value(_str(r['kind'], 'check_card')),
              title: _str(r['title']),
              contentJson: Value(_enc(r['content_json'] ?? '{}')),
              domainName: Value(_str(r['domain_name'])),
              evidenceRefs: Value(_enc(r['evidence_refs'] ?? '[]')),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
      // v0.7.0 U5：间隔复习队列
      for (final r in rows('review_items')) {
        await db.into(db.reviewItems).insert(ReviewItemsCompanion.insert(
              id: Value(_int(r['id'], 0)),
              kind: Value(_str(r['kind'], 'check')),
              sourceStepId: Value(r['source_step_id'] == null ? null : _int(r['source_step_id'], 0)),
              pathId: Value(r['path_id'] == null ? null : _int(r['path_id'], 0)),
              title: _str(r['title']),
              body: Value(_str(r['body'])),
              answer: Value(_strOrNull(r['answer'])),
              optionsJson: Value(_strOrNull(r['options_json'])),
              explanation: Value(_strOrNull(r['explanation'])),
              domainName: Value(_str(r['domain_name'])),
              dueAt: Value(_pdt(r['due_at']) ?? DateTime.now()),
              streak: Value(_int(r['streak'], 0)),
              mastered: Value(_bool(r['mastered'], false)),
              lastAnsweredAt: Value(_pdt(r['last_answered_at'])),
              createdAt: Value(_pdt(r['created_at']) ?? DateTime.now()),
            ));
      }
    });
  }

  /// 一键清空全部本地数据
  Future<void> clearAll() async {
    await db.clearAllData();
  }

  static int _int(dynamic v, int fallback) {
    if (v is int) return v;
    return int.tryParse('${v ?? ''}') ?? fallback;
  }

  static double _double(dynamic v, double fallback) {
    if (v is num) return v.toDouble();
    return double.tryParse('${v ?? ''}') ?? fallback;
  }

  static bool _bool(dynamic v, bool fallback) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = '${v ?? ''}'.toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return fallback;
  }

  static String _str(dynamic v, [String fallback = '']) => v == null ? fallback : v.toString();

  static String? _strOrNull(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  static String _topicsFromJson(dynamic v) {
    if (v is Map) {
      final out = <String, String>{};
      v.forEach((k, val) {
        out[k.toString()] = '${double.tryParse('$val') ?? 0}';
      });
      return jsonEncode(out);
    }
    if (v is String) return v;
    return '{}';
  }
}