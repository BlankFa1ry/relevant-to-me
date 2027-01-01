import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/core/utils.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/domain/reading_evidence.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';
import 'package:relevant_to_me/ui/route/book_reader_page.dart';
import 'package:relevant_to_me/ui/route/growth_page.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body, {this.status = 200});
  final Map<String, dynamic> body;
  final int status;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

// 构造一个仅 stored（不压缩）的最小 ZIP，足够覆写 EPUB 解析测试
Uint8List _zipStore(Map<String, List<int>> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  var offset = 0;
  for (final e in files.entries) {
    final name = utf8.encode(e.key);
    final data = e.value;
    final crc = _crc32(data);
    final local = BytesBuilder();
    local.add([0x50, 0x4b, 0x03, 0x04, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
    local.add(_le16(crc & 0xffff));
    local.add(_le16((crc >> 16) & 0xffff));
    local.add(_le32(data.length));
    local.add(_le32(data.length));
    local.add(_le16(name.length));
    local.add(_le16(0));
    local.add(name);
    local.add(data);
    final lbytes = local.toBytes();
    out.add(lbytes);
    central.add([0x50, 0x4b, 0x01, 0x02, 20, 0, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
    central.add(_le16(crc & 0xffff));
    central.add(_le16((crc >> 16) & 0xffff));
    central.add(_le32(data.length));
    central.add(_le32(data.length));
    central.add(_le16(name.length));
    central.add(_le16(0));
    central.add(_le16(0));
    central.add(_le16(0));
    central.add(_le16(0));
    central.add(_le32(0));
    central.add(_le32(offset));
    central.add(name);
    offset += lbytes.length;
  }
  final cbytes = central.toBytes();
  out.add(cbytes);
  out.add([0x50, 0x4b, 0x05, 0x06, 0, 0, 0, 0]);
  out.add(_le16(files.length));
  out.add(_le16(files.length));
  out.add(_le32(cbytes.length));
  out.add(_le32(offset));
  out.add(_le16(0));
  return out.toBytes();
}

List<int> _le16(int v) => [v & 0xff, (v >> 8) & 0xff];
List<int> _le32(int v) => [v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff];

int _crc32(List<int> data) {
  var crc = 0xffffffff;
  for (final b in data) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
  }
  return (~crc) & 0xffffffff;
}

Uint8List _epubBytes() {
  final container = '''<?xml version="1.0"?><container><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>''';
  final opf = '''<?xml version="1.0"?><package><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>EPUB 小书</dc:title><dc:creator>本地作者</dc:creator></metadata><manifest><item id="c1" href="ch1.xhtml" media-type="application/xhtml+xml"/><item id="c2" href="ch2.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="c1"/><itemref idref="c2"/></spine></package>''';
  final ch1 = '<html><body><h1>第一章 起点</h1><p>人工智能的基础概念与日常实践，先看清问题再动手。</p></body></html>';
  final ch2 = '<html><body><h1>第二章 进阶</h1><p>把复杂问题拆成小步骤，一步一步验证。</p></body></html>';
  return _zipStore({
    'mimetype': utf8.encode('application/epub+zip'),
    'META-INF/container.xml': utf8.encode(container),
    'OEBPS/content.opf': utf8.encode(opf),
    'OEBPS/ch1.xhtml': utf8.encode(ch1),
    'OEBPS/ch2.xhtml': utf8.encode(ch2),
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late String rawPack;
  setUpAll(() {
    rawPack = File('assets/offline_pack/pack.json').readAsStringSync();
  });

  Future<AppServices> makeSvc(AppDatabase db, {String? pack, Dio? dio}) async {
    return AppServices(db: db, keyStore: MemoryKeyStore(), offlinePackJson: pack ?? rawPack, dio: dio);
  }

  Future<int> insertArticle(
    AppDatabase db, {
    required String title,
    required int domainId,
    double rel = 1.0,
    String depth = DepthTag.news,
  }) {
    return db.into(db.articles).insert(ArticlesCompanion.insert(
          subscriptionId: 1,
          externalId: 'u-${title.hashCode}',
          title: title,
          url: 'https://example.com/u/${Uri.encodeComponent(title)}',
          plainTextCache: const Value('这是一段用于统一读完判定的正文。'),
          depthTag: Value(depth),
          topics: Value(encodeTopics({domainId: rel})),
          status: const Value(ArticleStatus.scored),
        ));
  }

  group('U1 路线真完成', () {
    test('未读完不能完成 article 步；真实读完同步后写进度与 readSuccess 证据', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      final aid = await insertArticle(db, title: 'U1 文章', domainId: d.id);
      final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      final steps = await svc.paths.stepsOf(path.id);
      final step = steps.firstWhere((s) => s.kind == 'article' && s.articleId == aid);

      final logs0 = await db.select(db.waterLevelLogs).get();
      expect(await svc.paths.completeStep(step.id), isNull, reason: '路线页不能点一下就算完成');
      expect(await svc.paths.syncArticleCompletion(aid), isNull, reason: '没有读完状态不得同步');
      expect((await db.select(db.waterLevelLogs).get()).length, logs0.length);
      expect(await svc.paths.progressOfStep(step.id), isNull);

      await svc.articles.recordFinishReading(aid, at: DateTime(2026, 12, 29, 10, 30));
      final r = await svc.paths.syncArticleCompletion(aid, at: DateTime(2026, 12, 29, 10, 30));
      expect(r, isNotNull);
      expect(r!.step.done, isTrue);
      expect((await svc.paths.progressOfStep(step.id))?.stepId, step.id);
      final logs = await db.select(db.waterLevelLogs).get();
      expect(logs.length, logs0.length + 1);
      expect(logs.last.triggerType, TriggerType.readSuccess);
      expect(jsonDecode(logs.last.evidenceRefs), contains('article:$aid'));
    });

    test('自检答对才写正向证据并标完成；答错写负向证据、给解析、不完成、次日复习', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      await insertArticle(db, title: 'U1 自检文章', domainId: d.id);
      final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      final checks = (await svc.paths.stepsOf(path.id)).where((s) => s.kind == 'check').toList();
      expect(checks, isNotEmpty);
      final check = checks.first;
      expect(check.answer, isNotNull);
      final t = DateTime(2026, 12, 29, 11);

      final logsBefore = (await db.select(db.waterLevelLogs).get()).length;
      // 答错
      final wrong = await svc.paths.completeStep(check.id, answer: '一定不是正确答案', at: t);
      expect(wrong, isNull);
      final stepAfterWrong = (await (db.select(db.pathSteps)..where((x) => x.id.equals(check.id))).getSingle());
      expect(stepAfterWrong.done, isFalse);
      final progWrong = await svc.paths.progressOfStep(check.id);
      expect(progWrong?.answerCorrect, isFalse);
      expect(progWrong?.feedback ?? '', contains('正确答案'));
      final logsWrong = await db.select(db.waterLevelLogs).get();
      expect(logsWrong.length, logsBefore + 1);
      expect(logsWrong.last.triggerType, TriggerType.highlightNotRead);
      final pending = await svc.reviews.allPending();
      expect(pending.any((r) => r.sourceStepId == check.id && r.dueAt.difference(t).inDays == 1), isTrue);

      // 答对
      final ok = await svc.paths.completeStep(check.id, answer: check.answer!, at: t.add(const Duration(minutes: 5)));
      expect(ok, isNotNull);
      expect(ok!.step.done, isTrue);
      expect(ok.progress.answerCorrect, isTrue);
      final logsOk = await db.select(db.waterLevelLogs).get();
      expect(logsOk.last.triggerType, TriggerType.highlightUnderstood);
      final arts = await db.select(db.growthArtifacts).get();
      expect(arts.where((a) => a.kind == 'check_card' && a.title.contains('答对')).isNotEmpty, isTrue);
      final reviews = await svc.reviews.allPending();
      expect(reviews.any((r) => r.sourceStepId == check.id && r.dueAt.difference(t).inDays >= 3), isTrue);
    });

    test('概念卡需展开停留 15 秒或点自评；还不懂写负向证据', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      final concepts = (await svc.paths.stepsOf(path.id)).where((s) => s.kind == 'concept').toList();
      expect(concepts.length, greaterThanOrEqualTo(2));
      final c1 = concepts[0];
      expect(await svc.paths.completeStep(c1.id, dwell: const Duration(seconds: 5)), isNull, reason: '停留不足不能完成');
      final r1 = await svc.paths.completeStep(c1.id, dwell: const Duration(seconds: 15));
      expect(r1, isNotNull);
      expect(r1!.step.done, isTrue);
      final logs = await db.select(db.waterLevelLogs).get();
      expect(logs.last.triggerType, TriggerType.highlightUnderstood);

      final c2 = concepts[1];
      final before = (await db.select(db.waterLevelLogs).get()).length;
      final r2 = await svc.paths.completeStep(c2.id, conceptFeedback: '还不懂');
      expect(r2, isNotNull);
      final logs2 = await db.select(db.waterLevelLogs).get();
      expect(logs2.length, before + 1);
      expect(logs2.last.triggerType, TriggerType.highlightNotRead);
    });

    test('快速连点不重复写证据、不重复写进度', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      final check = (await svc.paths.stepsOf(path.id)).firstWhere((s) => s.kind == 'check');
      final before = (await db.select(db.waterLevelLogs).get()).length;
      final results = await Future.wait([
        svc.paths.completeStep(check.id, answer: check.answer, at: DateTime(2026, 12, 29, 11)),
        svc.paths.completeStep(check.id, answer: check.answer, at: DateTime(2026, 12, 29, 11)),
        svc.paths.completeStep(check.id, answer: check.answer, at: DateTime(2026, 12, 29, 11)),
      ]);
      expect(results.where((r) => r != null).length, 1);
      final logs = await db.select(db.waterLevelLogs).get();
      expect(logs.length, before + 1, reason: '连点只能写一条证据');
      final progs = await (db.select(db.pathProgress)..where((p) => p.stepId.equals(check.id))).get();
      expect(progs, hasLength(1));
    });
  });

  group('U2 书架与阶段章节', () {
    test('TXT / Markdown / EPUB 三种格式解析；本地难度 0–5 且不联网', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));

      final txt = '第一章 开始\n${'人工智能的日常应用。' * 40}\n第二章 继续\n${'把问题拆成小步骤。' * 40}';
      final rTxt = await svc.books.importBookBytes(fileName: '我的书.txt', bytes: Uint8List.fromList(utf8.encode(txt)), now: DateTime(2026, 12, 29, 10));
      expect(rTxt.book.format, 'txt');
      expect(rTxt.chapters.length, 2);
      expect(rTxt.chapters.first.title, contains('第一章'));

      const md = '# 一个主题\n\n正文段落一。\n\n## 小节 A\n\n内容 A。\n\n## 小节 B\n\n内容 B。';
      final rMd = await svc.books.importBookBytes(fileName: 'notes.md', bytes: Uint8List.fromList(utf8.encode(md)), now: DateTime(2026, 12, 29, 10));
      expect(rMd.book.format, 'md');
      expect(rMd.chapters.length, greaterThanOrEqualTo(2));
      expect(rMd.book.title, '一个主题');

      final rEpub = await svc.books.importBookBytes(fileName: 'epub小书.epub', bytes: _epubBytes(), now: DateTime(2026, 12, 29, 10));
      expect(rEpub.book.format, 'epub');
      expect(rEpub.book.title, 'EPUB 小书');
      expect(rEpub.book.author, '本地作者');
      expect(rEpub.chapters.length, 2);
      expect(rEpub.chapters.first.body, contains('人工智能的基础概念'));

      for (final c in [...rTxt.chapters, ...rMd.chapters, ...rEpub.chapters]) {
        expect(c.difficulty, inInclusiveRange(0, 5));
        expect(c.domainName, isNotEmpty);
      }
      expect(await svc.books.listBooks(), hasLength(3));
    });

    test('far 不足→书籍章节补位且不放宽 ZPD；章节读完按真实证据口径记水位', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = AppServices(db: db, keyStore: MemoryKeyStore()); // 无离线包
      final domId = await db.into(db.domains).insert(DomainsCompanion.insert(name: '测试书域', source: const Value('测试'), waterLevel: const Value(1)));
      final farId = await insertArticle(db, title: '太远长文', domainId: domId, depth: DepthTag.longform);
      final bookId = await db.into(db.books).insert(BooksCompanion.insert(title: '阶段书', format: const Value('txt'), needsFile: const Value(false)));
      final lowId = await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
            bookId: bookId,
            idx: 0,
            title: '够得着的一章',
            body: const Value('测试书域章节正文，难度正好在当前水位加一以内。'),
            charCount: const Value(20),
            difficulty: const Value(2),
            domainName: const Value('测试书域'),
          ));
      final farChapterId = await db.into(db.bookChapters).insert(BookChaptersCompanion.insert(
            bookId: bookId,
            idx: 1,
            title: '越级章节',
            body: const Value('太难的章节'),
            charCount: const Value(6),
            difficulty: const Value(5),
            domainName: const Value('测试书域'),
          ));
      final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: '测试书域');
      final steps = await svc.paths.stepsOf(path.id);
      expect(steps.any((s) => s.kind == 'article' && s.articleId == farId), isFalse);
      expect(steps.any((s) => s.kind == 'chapter' && s.chapterRef == farChapterId), isFalse, reason: '难度越级章节不能补位');
      final chapStep = steps.firstWhere((s) => s.kind == 'chapter' && s.chapterRef == lowId);
      expect(chapStep.waterZone, isNot(CooldownZone.far));
      // 章节未真读完不能写证据
      expect(await svc.books.hasFinishedChapter(lowId), isFalse);
      expect(await svc.paths.syncChapterCompletion(lowId), isNull);
      await svc.books.recordChapterFinished(lowId, at: DateTime(2026, 12, 29, 11));
      expect(await svc.books.hasFinishedChapter(lowId), isTrue);
      final r = await svc.paths.syncChapterCompletion(lowId, at: DateTime(2026, 12, 29, 11));
      expect(r, isNotNull);
      expect(r!.step.done, isTrue);
      final logs = await db.select(db.waterLevelLogs).get();
      expect(logs.last.triggerType, TriggerType.readSuccess);
      expect(jsonDecode(logs.last.evidenceRefs), contains('book_chapter:$lowId'));
    });

    test('书籍备份只含元数据与进度、不含原文，导出体积受限，导入后提示重新选文件', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final marker = 'BOOK_BODY_SECRET_${'长正文内容。' * 20000}';
      final r = await svc.books.importBookBytes(fileName: '大书.txt', bytes: Uint8List.fromList(utf8.encode('第一章 超大章\n$marker')), now: DateTime(2026, 12, 29, 10));
      await svc.books.recordProgress(r.chapters.first.id, 0.6, at: DateTime(2026, 12, 29, 10, 30));
      await svc.books.recordChapterFinished(r.chapters.first.id, at: DateTime(2026, 12, 29, 11));
      final exp = await svc.export.buildExport(now: DateTime(2026, 12, 29, 12));
      final text = jsonEncode(exp);
      expect(text, isNot(contains('BOOK_BODY_SECRET')));
      final tables = exp['tables'] as Map<String, dynamic>;
      expect((tables['books'] as List), hasLength(1));
      final b = (tables['books'] as List).first as Map<String, dynamic>;
      expect(b.containsKey('title'), isTrue);
      expect((tables['book_chapters'] as List).first, isA<Map<String, dynamic>>());
      expect(((tables['book_chapters'] as List).first as Map<String, dynamic>)['body'] ?? '', isEmpty);
      expect(utf8.encode(text).length, lessThan(256 * 1024 * 1024));
      final rawBodyBytes = utf8.encode(marker).length;
      // ignore: avoid_print
      print('U2_BOOK_BACKUP_SIZE 原文=$rawBodyBytes 字节 备份=${utf8.encode(text).length} 字节');

      await svc.export.clearAll();
      await svc.export.importJson(text);
      final books = await db.select(db.books).get();
      expect(books, hasLength(1));
      expect(books.first.needsFile, isTrue, reason: '导入后需重新选择本地文件');
      final chapters = await db.select(db.bookChapters).get();
      expect(chapters.first.body, isEmpty);
      expect(chapters.first.readDone, isTrue);
      expect(chapters.first.progressFraction, closeTo(1.0, 0.001));
      expect(await svc.books.hasFinishedChapter(chapters.first.id), isTrue);
    });

    testWidgets('书架页与章节阅读页 smoke', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await tester.runAsync(() async {
        await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
        await svc.books.importBookBytes(
          fileName: '书架样书.md',
          bytes: Uint8List.fromList(utf8.encode('# 书架样书\n\n## 第一章 开篇\n\n这是书架样书的正文内容。\n\n## 第二章 续篇\n\n第二章正文。')),
          now: DateTime(2026, 12, 29, 10),
        );
      });
      tester.view.physicalSize = const Size(500, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const BookshelfPage()),
      ));
      for (var i = 0; i < 30 && find.text('书架样书').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('书架样书'), findsOneWidget);
      expect(find.byKey(const ValueKey('bookshelf-import')), findsOneWidget);
      final books = await tester.runAsync(() => svc.books.listBooks());
      final bookId = books!.first.id;
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: BookReaderPage(bookId: bookId)),
      ));
      for (var i = 0; i < 30 && find.textContaining('这是书架样书的正文内容').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      try {
        expect(find.textContaining('这是书架样书的正文内容'), findsWidgets);
        expect(find.textContaining('章节 1/'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      }
    });
  });

  group('U3 成长证据册', () {
    test('v3→v4 迁移：路线新列 + 四张新表就位', () async {
      final dir = await Directory.systemTemp.createTemp('rtm_mig_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/old.db');
      final exec = NativeDatabase(file, setup: (raw) {
        raw.execute('CREATE TABLE learning_paths (id INTEGER PRIMARY KEY AUTOINCREMENT, goal TEXT NOT NULL DEFAULT \'\', title TEXT NOT NULL DEFAULT \'\', focus_domain TEXT NULL, days INTEGER NOT NULL DEFAULT 7, status TEXT NOT NULL DEFAULT \'active\', created_at INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL DEFAULT 0)');
        raw.execute('CREATE TABLE path_steps (id INTEGER PRIMARY KEY AUTOINCREMENT, path_id INTEGER NOT NULL, day_index INTEGER NOT NULL, position INTEGER NOT NULL, kind TEXT NOT NULL, article_id INTEGER NULL, offline_item_id TEXT NULL, title TEXT NOT NULL, domain TEXT NOT NULL DEFAULT \'\', water_zone TEXT NOT NULL DEFAULT \'\', body TEXT NOT NULL DEFAULT \'\', done INTEGER NOT NULL DEFAULT 0, done_at INTEGER NULL, evidence_written INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL DEFAULT 0)');
        raw.execute('CREATE TABLE path_progress (id INTEGER PRIMARY KEY AUTOINCREMENT, path_id INTEGER NOT NULL, step_id INTEGER NOT NULL, day_index INTEGER NOT NULL, kind TEXT NOT NULL, domain_id INTEGER NULL, article_id INTEGER NULL, water_old INTEGER NOT NULL DEFAULT 0, water_new INTEGER NOT NULL DEFAULT 0, completed_at INTEGER NOT NULL DEFAULT 0)');
        raw.execute('PRAGMA user_version = 3');
      });
      final db = AppDatabase.withExecutor(exec);
      addTearDown(db.close);
      expect(db.schemaVersion, 4);
      final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type='table'").get();
      final names = tables.map((r) => r.read<String>('name')).toSet();
      expect(names, containsAll(['books', 'book_chapters', 'growth_artifacts', 'review_items']));
      final cols = await db.customSelect('PRAGMA table_info(path_steps)').get();
      final colNames = cols.map((r) => r.read<String>('name')).toSet();
      expect(colNames, containsAll(['options_json', 'answer', 'explanation', 'chapter_ref']));
      final pcols = await db.customSelect('PRAGMA table_info(path_progress)').get();
      expect(pcols.map((r) => r.read<String>('name')).toSet(), containsAll(['answer_text', 'answer_correct', 'feedback']));
      await db.into(db.growthArtifacts).insert(GrowthArtifactsCompanion.insert(title: '迁移后可用'));
      expect(await db.select(db.growthArtifacts).get(), hasLength(1));
    });

    test('周回顾纳入证据册摘要；成长报告本地导出且不含文章原文与 API Key', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      final key = 'sk-U3_SECRET_KEY_DO_NOT_EXPORT';
      await svc.keyStore.write('ai.api_key', key);
      final now = DateTime(2026, 12, 29, 10);
      await svc.growth.addArtifact(kind: 'output_card', title: '一句话输出：我理解了证据闭环', content: {'text': '秘密原文不应出现：ARTICLE_SECRET_BODY'}, at: now);
      final weekly = await svc.weekly.build(now: now);
      expect(weekly.growthArtifactCount, greaterThanOrEqualTo(1));
      expect(weekly.recentGrowthTitles.join('|'), contains('一句话输出'));
      final md = await svc.growth.exportReportMarkdown(now: now);
      expect(md, contains('成长'));
      expect(md, contains('一句话输出：我理解了证据闭环'));
      expect(md, isNot(contains(key)));
      expect(md, isNot(contains('ARTICLE_SECRET_BODY')));
    });

    testWidgets('成长页 smoke：连续阅读卡、导出按钮与证据册时间轴', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await tester.runAsync(() async {
        await svc.growth.addArtifact(kind: 'check_card', title: '自检卡：成长的证据', at: DateTime(2026, 12, 29, 10));
      });
      tester.view.physicalSize = const Size(500, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [appServicesProvider.overrideWithValue(svc)],
        child: MaterialApp(theme: buildAppTheme(), home: const GrowthPage()),
      ));
      for (var i = 0; i < 30 && find.text('成长证据册时间轴').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('成长证据册时间轴'), findsOneWidget);
      expect(find.byKey(const ValueKey('growth-export-report')), findsOneWidget);
      expect(find.textContaining('自检卡：成长的证据'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('U4 AI 陪读', () {
    test('离线 / 熔断降级 / 正常 AI 三态；失败不绕过熔断', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = _FakeAdapter({
        'choices': [
          {
            'message': {'content': '你卡在“知道概念但没用起来”这一层；下一步读 3 天后的复习卡；因为连续两次答错说明还差一次主动复述。'}
          }
        ],
      });
      final svc = AppServices(
        db: db,
        keyStore: MemoryKeyStore(),
        offlinePackJson: rawPack,
        dio: Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter,
      );
      // 未配置 → 离线版
      final off = await svc.ai.pathCompanion(context: '上下文', offlineText: '离线建议：先读今天 3 条');
      expect(off.mode, 'offline');
      expect(off.text, contains('离线建议'));
      expect(adapter.requests, isEmpty);

      await svc.ai.saveConfig(baseUrl: 'https://example.com/v1', apiKey: 'sk-test', model: 'mock-model');
      // 熔断 → 降级为离线，不发请求、不自行恢复
      await svc.kv.setBool(StateKeys.breakerOpen, true);
      await svc.kv.set(StateKeys.breakerCause, 'http_401');
      final deg = await svc.ai.pathCompanion(context: '上下文', offlineText: '离线建议：先读今天 3 条');
      expect(deg.mode, 'degraded');
      expect(deg.text, contains('熔断'));
      expect(deg.text, contains('离线建议'));
      expect(adapter.requests, isEmpty);
      expect(await svc.kv.getBool(StateKeys.breakerOpen), isTrue, reason: '陪读失败/降级不能绕过熔断');

      // 连接测试成功才恢复
      await svc.ai.closeBreaker();
      final ai = await svc.ai.pathCompanion(context: '当前阶梯 Lv.1；最近证据册：自检答错一次', offlineText: '离线建议：先读今天 3 条');
      expect(ai.mode, 'ai');
      expect(ai.text, contains('下一步读'));
      expect(adapter.requests, hasLength(1));

      // 调用失败 → 降级为离线，绝不空白
      final failSvc = AppServices(
        db: db,
        keyStore: MemoryKeyStore(),
        offlinePackJson: rawPack,
        dio: Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = _FakeAdapter({'error': 'boom'}, status: 500),
      );
      await failSvc.ai.saveConfig(baseUrl: 'https://example.com/v1', apiKey: 'sk-test', model: 'mock-model');
      final fail = await failSvc.ai.pathCompanion(context: 'x', offlineText: '离线兜底建议');
      expect(fail.mode, 'degraded');
      expect(fail.text, contains('离线兜底建议'));
    });
  });

  group('U5 间隔重复复习', () {
    test('3 天后回测；答错次日重现且写负向证据；连续答对 2 次内化退出队列', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      await insertArticle(db, title: 'U5 文章', domainId: d.id);
      final t0 = DateTime(2026, 12, 29, 11);
      final path = await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      final checks = (await svc.paths.stepsOf(path.id)).where((s) => s.kind == 'check').toList();
      expect(checks.length, greaterThanOrEqualTo(2));
      final c1 = checks[0];
      final c2 = checks[1];
      await svc.paths.completeStep(c1.id, answer: c1.answer, at: t0);
      await svc.paths.completeStep(c2.id, answer: c2.answer, at: t0);
      final items = await svc.reviews.allPending();
      final r1 = items.firstWhere((r) => r.sourceStepId == c1.id);
      final r2 = items.firstWhere((r) => r.sourceStepId == c2.id);
      expect(r1.dueAt.difference(t0).inDays, 3);
      expect(await svc.reviews.dueCount(now: t0.add(const Duration(days: 2))), 0);
      expect(await svc.reviews.dueCount(now: t0.add(const Duration(days: 3))), greaterThanOrEqualTo(2));

      // r2 答错 → 次日重现 + 负向证据
      final due2 = t0.add(const Duration(days: 3));
      final logsBefore = (await db.select(db.waterLevelLogs).get()).length;
      final wrong = await svc.reviews.answer(r2.id, answer: '错误答案', at: due2);
      expect(wrong.correct, isFalse);
      expect(wrong.item.dueAt.difference(due2).inDays, 1);
      final logs = await db.select(db.waterLevelLogs).get();
      expect(logs.length, logsBefore + 1);
      expect(logs.last.triggerType, TriggerType.highlightNotRead);
      expect((await svc.reviews.dueItems(now: due2.add(const Duration(days: 1)))).any((r) => r.id == r2.id), isTrue);

      // 答错后允许重新进入路线（追加到未完成路线）
      final addedDay = await svc.reviews.reenterPath(r2.id, at: due2);
      expect(addedDay, isNotNull);

      // r1 连续答对 2 次才内化退出
      final first = await svc.reviews.answer(r1.id, answer: c1.answer, at: due2);
      expect(first.correct, isTrue);
      expect(first.item.streak, 1);
      expect(first.item.mastered, isFalse);
      expect(first.item.dueAt.difference(due2).inDays, 3);
      expect(await svc.reviews.dueItems(now: first.item.dueAt).then((l) => l.any((r) => r.id == r1.id)), isTrue);
      final second = await svc.reviews.answer(r1.id, answer: c1.answer, at: first.item.dueAt);
      expect(second.correct, isTrue);
      expect(second.item.streak, 2);
      expect(second.item.mastered, isTrue);
      expect(await svc.reviews.allPending().then((l) => l.any((r) => r.id == r1.id)), isFalse);
    });
  });

  group('U6 牵引与情感化反馈', () {
    test('连续阅读天数、断签不惩罚、明日预告与里程碑写入', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final today = DateTime(2026, 12, 29, 10);
      await svc.growth.recordReadingDay(at: today.subtract(const Duration(days: 2)));
      await svc.growth.recordReadingDay(at: today.subtract(const Duration(days: 1)));
      await svc.growth.recordReadingDay(at: today);
      final s = await svc.growth.streakInfo(now: today.add(const Duration(hours: 2)));
      expect(s.days, 3);
      expect(s.todayDone, isTrue);
      expect(s.label, contains('连续阅读 3 天'));

      // 断签：上次阅读是 2 天前，今天没读 → 0 天且温和提示，不惩罚
      final db2 = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db2.close);
      final svc2 = await makeSvc(db2);
      await svc2.growth.recordReadingDay(at: today.subtract(const Duration(days: 2)));
      final broken = await svc2.growth.streakInfo(now: today);
      expect(broken.days, 0);
      expect(broken.broken, isTrue);
      expect(broken.label, contains('从今天重新开始'));

      // 明日预告
      final d = (await db.select(db.domains).get()).first;
      await insertArticle(db, title: 'U6 预告文章', domainId: d.id);
      final path = await svc.paths.generatePath(now: today, focusDomain: d.name);
      final view = (await svc.paths.activePathView())!;
      final preview = svc.paths.nextDayPreview(view);
      expect(preview, contains('明天'));
      expect(preview, contains('第'));

      // 里程碑：首个完成路线 / 首个领域 Lv.2 / 10 张输出卡 / 累计读完 50 篇
      await db.into(db.learningPaths).insert(LearningPathsCompanion.insert(goal: const Value('已完成路线'), status: const Value('completed')));
      await (db.update(db.domains)..where((t) => t.id.equals(d.id))).write(const DomainsCompanion(waterLevel: Value(2)));
      for (var i = 0; i < 10; i++) {
        await svc.growth.addArtifact(kind: 'output_card', title: '输出卡 $i', at: today);
      }
      for (var i = 0; i < 50; i++) {
        await svc.kv.set(StateKeys.readDone(i), '1');
      }
      await svc.growth.checkMilestones(now: today);
      final all = await svc.growth.listArtifacts();
      final milestones = all.where((a) => a.kind == 'milestone').toList();
      expect(milestones, isNotEmpty);
      expect(milestones.length, greaterThanOrEqualTo(4));
      final titles = milestones.map((m) => m.title).join('|');
      expect(titles, contains('第一条'));
      expect(titles, contains('Lv.2'));
      expect(titles, contains('10 张'));
      expect(titles, contains('50 篇'));
      expect(path.id, greaterThan(0));
    });
  });

  group('U7 首屏减负与路线自由度', () {
    test('今天先跳过：不改水位、不写证据、不写冷却池、不扣分', () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
      final d = (await db.select(db.domains).get()).first;
      await insertArticle(db, title: 'U7 跳过文章', domainId: d.id);
      final today = DateTime(2026, 12, 29, 10);
      final path = await svc.paths.generatePath(now: today, focusDomain: d.name);
      final domainsBefore = jsonEncode((await db.select(db.domains).get()).map((x) => [x.id, x.waterLevel]).toList());
      final logsBefore = (await db.select(db.waterLevelLogs).get()).length;
      final cooldownBefore = (await db.select(db.cooldownItems).get()).length;
      final progressBefore = (await db.select(db.pathProgress).get()).length;
      await svc.paths.skipToday(now: today);
      expect(await svc.paths.isDaySkipped(path.id, 1), isTrue);
      final domainsAfter = jsonEncode((await db.select(db.domains).get()).map((x) => [x.id, x.waterLevel]).toList());
      expect(domainsAfter, domainsBefore);
      expect((await db.select(db.waterLevelLogs).get()).length, logsBefore);
      expect((await db.select(db.cooldownItems).get()).length, cooldownBefore);
      expect((await db.select(db.pathProgress).get()).length, progressBefore);
      // 换一条目标路线：旧 active 归档，新路线仍守 ZPD
      final path2 = await svc.paths.generatePath(now: today.add(const Duration(minutes: 1)), focusDomain: d.name);
      final old = await (db.select(db.learningPaths)..where((t) => t.id.equals(path.id))).getSingle();
      expect(old.status, isNot('active'));
      expect(path2.id, isNot(path.id));
    });

    testWidgets('今日流首屏结构 smoke：路线进度卡 + 复习入口，已有路线时不再占位 3 步上手', (tester) async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final svc = await makeSvc(db);
      await tester.runAsync(() async {
        await svc.kv.setBool(StateKeys.migrationV4, true);
        await svc.kv.setBool(StateKeys.migrationV52, true);
        await svc.kv.setBool(StateKeys.defaultsSeeded, true);
        await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
        await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
        await svc.offlinePack.ensureSeeded(now: DateTime(2026, 12, 29, 9));
        final d = (await db.select(db.domains).get()).first;
        await insertArticle(db, title: 'U7 今日精选文章', domainId: d.id);
        await svc.paths.generatePath(now: DateTime(2026, 12, 29, 10), focusDomain: d.name);
      });
      tester.view.physicalSize = const Size(500, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appServicesProvider.overrideWithValue(svc),
          bootProgressProvider.overrideWith((ref) => Stream<BootState>.value(const BootState())),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const TodayPage()),
      ));
      try {
        for (var i = 0; i < 40 && find.byKey(const ValueKey('today-path-progress')).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 80));
        }
        // v0.8.1：路线信息常驻在「今日安排」一行里，但默认收起详情卡
        expect(find.byKey(const ValueKey('today-agenda-bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('today-path-progress')), findsOneWidget);
        expect(find.byKey(const ValueKey('today-review-entry')), findsNothing, reason: '无到期复习时不在那一行硬凑数字');
        expect(find.byKey(const ValueKey('today-review-entry-detail')), findsNothing);
        expect(find.text('3 步上手'), findsNothing, reason: '已有路线时不展开 3 步上手');
        await tester.tap(find.byKey(const ValueKey('today-agenda-toggle')));
        await tester.pump();
        expect(find.byKey(const ValueKey('today-review-entry-detail')), findsOneWidget);
        expect(find.textContaining('今日复习'), findsWidgets);
        expect(find.textContaining('我的路线'), findsWidgets);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 3));
      }
    });
  });

  group('U8 全链路口径统一与回归', () {
    test('版本 0.8.1 / schema 4 / 21 张表 / 统一读完阈值与防抖口径存在', () async {
      expect(kAppVersion, '0.8.1');
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      expect(db.schemaVersion, 4);
      expect(kTableNames.length, 21);
      expect(kTableNames, containsAll(['books', 'book_chapters', 'growth_artifacts', 'review_items']));
      expect(ReadingEvidenceRule.finishScrollFraction, 0.97);
      expect(ReadingEvidenceRule.dwellSeconds, 45);
      expect(ReadingEvidenceRule.conceptDwellSeconds, 15);
      expect(ReadingEvidenceRule.shouldFinishByScroll(0.97), isTrue);
      expect(ReadingEvidenceRule.shouldFinishByScroll(0.96), isFalse);
      expect(ReadingEvidenceRule.shouldFinishByDwell(readFraction: 0.5, dwell: const Duration(seconds: 45)), isTrue);
      expect(ReadingEvidenceRule.shouldFinishByDwell(readFraction: 0.3, dwell: const Duration(seconds: 90)), isFalse);
      expect(ReadingEvidenceRule.conceptReadEnough(dwell: const Duration(seconds: 15), feedback: null), isTrue);
      expect(ReadingEvidenceRule.conceptReadEnough(dwell: const Duration(seconds: 3), feedback: '还不懂'), isTrue);
      expect(ReadingEvidenceRule.conceptReadEnough(dwell: const Duration(seconds: 3), feedback: null), isFalse);
    });
  });
}