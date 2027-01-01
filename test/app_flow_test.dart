import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/data/database.dart';
import 'package:relevant_to_me/providers.dart';
import 'package:relevant_to_me/services/app_services.dart';
import 'package:relevant_to_me/services/keystore.dart';
import 'package:relevant_to_me/ui/app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('冷启动：问卷首页 → 跳过问卷 → 进入主页（内置默认源 + 离线规则）→ 可切到设置 / 地图', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    final svc = AppServices(db: db, keyStore: MemoryKeyStore());
    addTearDown(() {
      // 不等待 close：页面里的 stream 订阅还在，强等会挂住测试收尾
      db.close();
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [appServicesProvider.overrideWithValue(svc)],
      child: const RelevanceApp(),
    ));
    await tester.pumpAndSettle();

    // 1) 冷启动落在五问问卷第 1 题
    expect(find.text('问题 1 / 5'), findsOneWidget);
    expect(find.text('跳过问卷'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 2) 跳过问卷需要确认
    await tester.tap(find.text('跳过问卷'));
    await tester.pumpAndSettle();
    expect(find.text('跳过问卷？'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '跳过问卷'));
    await tester.pump();
    // v0.3：首启改为「边抓边出片」，后台抓取期间加载页有进度动画（pumpAndSettle 不会返回）。
    // 测试环境里网络被 mock 成立即失败，这里按固定步长推进，等后台抓取收尾即可。
    for (var i = 0; i < 60 && svc.boot.value.running; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // 3) 进入主框架：v0.2 跳过问卷也会自动写入默认信源并用离线规则挑选（测试环境网络被 mock，抓取失败但页面不崩）
    expect(find.text('今日流'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 4) 切到「设置」标签（v0.3：首启后台抓取/异步状态可能还在跑，用固定步长推进而不是 pumpAndSettle）
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.tap(find.text('设置'));
    await settle();
    expect(find.text('AI 配置'), findsOneWidget);
    expect(find.text('纯 RSS 模式'), findsOneWidget);
    expect(find.text('我的画像'), findsOneWidget);
    // v0.6.0 F6 / v0.6.1 G2：稍后再读 / 每周回顾 / 冷却池已从设置页移出；v0.6.1 G2 起「本地统计」入口也只在今日流顶部「成长回顾」里
    expect(find.text('稍后再读'), findsNothing);
    expect(find.text('每周回顾'), findsNothing);
    expect(find.text('冷却池'), findsNothing);
    expect(find.text('本地统计'), findsNothing);
    expect(tester.takeException(), isNull);

    // 5) 打开 AI 配置页（未配置状态）
    await tester.tap(find.text('AI 配置'));
    await settle();
    expect(find.text('保存并测试连接'), findsOneWidget);
    expect(find.textContaining('DeepSeek'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await settle();

    // 6) 切到「地图」标签：空态
    await tester.tap(find.text('地图'));
    await settle();
    expect(find.text('知识地图'), findsOneWidget);
    expect(find.text('你的知识水位'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 7) 切到「沉淀」标签：空态
    await tester.tap(find.text('沉淀'));
    await settle();
    expect(find.text('沉淀'), findsWidgets);
    expect(find.text('我的''沉淀'), findsNothing);
    // v0.6.1 G4：稍后再读已移出「沉淀」，改在今日流顶部独立入口
    expect(find.text('稍后再读'), findsNothing);
    expect(find.textContaining('笔记 0'), findsOneWidget);
    expect(find.textContaining('高亮 0'), findsOneWidget);
    expect(find.textContaining('收藏 0'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 收尾：卸载界面并让残留的 SnackBar / 动画计时器走完，避免 pending timer 断言
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}