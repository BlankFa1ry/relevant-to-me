import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/home/today_page.dart';
import 'package:relevant_to_me/ui/route/path_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('关闭上手卡且无路线时仍能进入路线页', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final svc = AppServices(db: db, keyStore: MemoryKeyStore());
    await tester.runAsync(() async {
      await svc.kv.setBool(StateKeys.migrationV4, true);
      await svc.kv.setBool(StateKeys.migrationV52, true);
      await svc.kv.setBool(StateKeys.defaultsSeeded, true);
      await svc.kv.setBool(StateKeys.defaultsSeededV4, true);
      await svc.kv.setBool(StateKeys.defaultsSeededV5, true);
      await svc.kv.setBool(StateKeys.booksImportHintSeen, true);
    });
    tester.view.physicalSize = const Size(500, 2000);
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
      // 等首屏数据与无路线入口都渲染出来（此时还没有任何路线）。
      for (var i = 0; i < 60 && (find.text('3 步上手').evaluate().isEmpty || find.byKey(const ValueKey('today-path-entry')).evaluate().isEmpty); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('3 步上手'), findsOneWidget);
      expect(find.byKey(const ValueKey('today-path-entry')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home-guide-close')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('3 步上手'), findsNothing);
      expect(await tester.runAsync(() => svc.kv.get(StateKeys.onboardingHomeGuideDone)), '1');

      // 无路线 + 上手卡已关闭：首页仍保留常驻入口。
      expect(find.byKey(const ValueKey('today-path-entry')), findsOneWidget);
      expect(find.text('生成我的 7 天路线'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('today-path-entry')));
      await tester.pump();
      for (var i = 0; i < 30 && find.byType(PathPage).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      for (var i = 0; i < 30 && find.text('7 天主题路线').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byType(PathPage), findsOneWidget);
      expect(find.text('7 天主题路线'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    }
  });
}
