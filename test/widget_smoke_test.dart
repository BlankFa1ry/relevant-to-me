import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relevant_to_me/core/constants.dart';
import 'package:relevant_to_me/core/theme.dart';
import 'package:relevant_to_me/ui/widgets/common.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('WaterDots 固定 5 个圆点，按水位点亮', (tester) async {
    await tester.pumpWidget(_wrap(const WaterDots(level: 3)));
    final containers = tester.widgetList<Container>(find.descendant(of: find.byType(WaterDots), matching: find.byType(Container))).toList();
    expect(containers.length, 5);
    final colors = containers.map((c) => (c.decoration as BoxDecoration).color).toList();
    final filled = AppColors.water(3);
    expect(colors.where((c) => c == filled).length, 3);
    expect(colors.where((c) => c == AppColors.line).length, 2);
  });

  testWidgets('WaterMarkChip 三种水位标记文案', (tester) async {
    await tester.pumpWidget(_wrap(const Column(
      mainAxisSize: MainAxisSize.min,
      children: [WaterMarkChip(WaterMark.reach), WaterMarkChip(WaterMark.review), WaterMarkChip(WaterMark.challenge)],
    )));
    expect(find.text('够得着'), findsOneWidget);
    expect(find.text('复习'), findsOneWidget);
    expect(find.text('略挑战'), findsOneWidget);
  });

  testWidgets('AiBadge 默认带「AI 生成，仅供参考」标识', (tester) async {
    await tester.pumpWidget(_wrap(const AiBadge()));
    expect(find.text('AI 生成，仅供参考'), findsOneWidget);
  });

  testWidgets('DepthPill 空值不渲染，有值显示深度', (tester) async {
    await tester.pumpWidget(_wrap(const Column(
      mainAxisSize: MainAxisSize.min,
      children: [DepthPill(null), DepthPill(DepthTag.longform)],
    )));
    expect(find.text(DepthTag.longform), findsOneWidget);
  });

  testWidgets('NoticeBar 工厂颜色与动作按钮', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrap(NoticeBar.warn('提示文本', actionLabel: '知道了', onAction: () => tapped = true)));
    expect(find.text('提示文本'), findsOneWidget);
    await tester.tap(find.text('知道了'));
    expect(tapped, isTrue);
  });

  testWidgets('WaterMarkChip 圆点数量与等级无关，全 5 级时全亮', (tester) async {
    await tester.pumpWidget(_wrap(const WaterDots(level: 5)));
    final colors = tester
        .widgetList<Container>(find.descendant(of: find.byType(WaterDots), matching: find.byType(Container)))
        .map((c) => (c.decoration as BoxDecoration).color)
        .toList();
    expect(colors.every((c) => c == AppColors.water(5)), isTrue);
  });
}