import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';

/// v0.8.0：每日阅读签——让今天打开 App 时有一点不确定的小期待。
class DailyOracle {
  final String mark; // 宜 / 忌
  final String seal; // 签面短词
  final String line; // 签语
  final String tip; // 今日小建议

  const DailyOracle({required this.mark, required this.seal, required this.line, required this.tip});
}

const List<DailyOracle> kDailyOracles = [
  DailyOracle(mark: '宜', seal: '慢读一篇', line: '今天不用读遍世界，读懂一句就赚到了。', tip: '把「读完」改成「读进去」。'),
  DailyOracle(mark: '宜', seal: '串个门', line: '老地方待久了，去一个不熟的领域逛五分钟。', tip: '点开一个平时不常看的领域。'),
  DailyOracle(mark: '宜', seal: '回头看', line: '你标过的高亮，正在等一个更懂它的你。', tip: '去沉淀里翻一条旧句子。'),
  DailyOracle(mark: '宜', seal: '留一句', line: '读完能留下一句话，这篇文章就没有白读。', tip: '写在路线的一句话输出里。'),
  DailyOracle(mark: '忌', seal: '不贪多', line: '收藏夹不是待办清单，今天只挑一篇就好。', tip: '把「稍后再读」当作粮仓，不是压力。'),
  DailyOracle(mark: '忌', seal: '硬啃', line: '读不懂不是你不行，是它还没到你面前。', tip: '太远的内容，先放进冷却池。'),
  DailyOracle(mark: '宜', seal: '小步走', line: '水位是一厘米一厘米涨的，今天进步一格就够。', tip: '完成路线的一步就算赢。'),
  DailyOracle(mark: '宜', seal: '凭直觉', line: '先读你第一眼想点开的那篇，理由可以晚点找。', tip: '点开今日首读，不用先做计划。'),
  DailyOracle(mark: '宜', seal: '换口气', line: '读到卡住就抬头看看窗外，灵感常常在空白里。', tip: '离开屏幕两分钟也算阅读的一部分。'),
  DailyOracle(mark: '忌', seal: '装懂', line: '「我看懂了」要对自己诚实，不懂的明天再见。', tip: '不懂就点还不懂，系统会替你记着。'),
  DailyOracle(mark: '忌', seal: '只进不出', line: '只存不读会越攒越焦虑，今天消化一篇旧的吧。', tip: '打开书架或稍后再读。'),
  DailyOracle(mark: '宜', seal: '讲给人听', line: '把刚读到的东西讲给一个人听，它会真正变成你的。', tip: '生成一张观点卡发给自己。'),
];

/// 同一天基础签稳定；[shift] 为「换一签」次数，按顺序循环全部签。
DailyOracle dailyOracleFor(DateTime date, {int shift = 0}) {
  final base = date.year * 372 + date.month * 31 + date.day;
  final idx = ((base + shift) % kDailyOracles.length + kDailyOracles.length) % kDailyOracles.length;
  return kDailyOracles[idx];
}

/// v0.8.0：今日阅读签卡片。票根造型 + 印章 + 可换一签。
class DailyOracleCard extends StatefulWidget {
  final DateTime? date;
  const DailyOracleCard({super.key, this.date});

  @override
  State<DailyOracleCard> createState() => _DailyOracleCardState();
}

class _DailyOracleCardState extends State<DailyOracleCard> {
  int _shift = 0;

  void _shuffle() {
    HapticFeedback.selectionClick();
    setState(() => _shift++);
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.date ?? DateTime.now();
    final o = dailyOracleFor(date, shift: _shift);
    final isGood = o.mark == '宜';
    final stampColor = isGood ? AppColors.accent : AppColors.reviewBlue;
    return Container(
      key: const ValueKey('daily-oracle-card'),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFF8EC), Color(0xFFF6F0E2)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9DAC3), width: 0.9),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -28,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: stampColor.withValues(alpha: 0.07), shape: BoxShape.circle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 7, 4, 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero).animate(anim), child: child),
                    ),
                    child: Row(
                      key: ValueKey('daily-oracle-$_shift'),
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Transform.rotate(
                          angle: -0.045,
                          child: Container(
                            width: 38,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: stampColor,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [BoxShadow(color: stampColor.withValues(alpha: 0.22), blurRadius: 8, offset: const Offset(0, 3))],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('今日', style: TextStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.w600, height: 1.05)),
                                Text(o.mark, style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w900, height: 1.05)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(o.seal, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.2)),
                                  const SizedBox(width: 6),
                                  Container(width: 12, height: 1, color: AppColors.inkFaint.withValues(alpha: 0.4)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(o.tip, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.8, color: AppColors.inkFaint, height: 1.25)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(o.line, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.8, color: AppColors.inkSoft, height: 1.35, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  key: const ValueKey('daily-oracle-shuffle'),
                  tooltip: '换一签',
                  onPressed: _shuffle,
                  icon: const Icon(Icons.casino_outlined, size: 18, color: AppColors.inkFaint),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// v0.8.0：统一完成仪式弹层（一次性入场动画，不循环、不耗电）。
Future<bool> showCelebrationDialog(
  BuildContext context, {
  required String seal,
  required String title,
  required String message,
  Color accent = AppColors.accent,
  String actionLabel = '继续往前',
  String? secondaryLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => _CelebrationDialog(
      seal: seal,
      title: title,
      message: message,
      accent: accent,
      actionLabel: actionLabel,
      secondaryLabel: secondaryLabel,
    ),
  );
  return result ?? false;
}

class _CelebrationDialog extends StatelessWidget {
  final String seal;
  final String title;
  final String message;
  final Color accent;
  final String actionLabel;
  final String? secondaryLabel;

  const _CelebrationDialog({
    required this.seal,
    required this.title,
    required this.message,
    required this.accent,
    required this.actionLabel,
    this.secondaryLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 34),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.86, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: Opacity(opacity: scale.clamp(0.0, 1.0), child: child)),
        child: Container(
          key: const ValueKey('celebration-dialog'),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: accent.withValues(alpha: 0.28), width: 1),
            boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.14), blurRadius: 28, offset: const Offset(0, 12))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 112,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(size: const Size(112, 92), painter: _SparkBurstPainter(color: accent)),
                    Transform.rotate(
                      angle: -0.05,
                      child: Container(
                        width: 68,
                        height: 68,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.78)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
                        ),
                        child: Text(
                          seal,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.35)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.2, color: AppColors.inkSoft, height: 1.62)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('celebration-primary'),
                  onPressed: () => Navigator.pop(context, false),
                  style: FilledButton.styleFrom(backgroundColor: accent, minimumSize: const Size(0, 46)),
                  child: Text(actionLabel),
                ),
              ),
              if (secondaryLabel != null) ...[
                const SizedBox(height: 4),
                TextButton(
                  key: const ValueKey('celebration-secondary'),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(secondaryLabel!, style: TextStyle(color: accent, fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SparkBurstPainter extends CustomPainter {
  final Color color;
  const _SparkBurstPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (final angle in [-1.2, -0.55, 0.05, 0.7, 1.45, 2.5, 3.6, 4.7]) {
      final inner = Offset(center.dx + math.cos(angle) * 42, center.dy + math.sin(angle) * 35);
      final outer = Offset(center.dx + math.cos(angle) * 51, center.dy + math.sin(angle) * 42);
      canvas.drawLine(inner, outer, paint);
    }
    final dot = Paint()..color = color.withValues(alpha: 0.28);
    canvas.drawCircle(Offset(18, 62), 2.3, dot);
    canvas.drawCircle(Offset(96, 24), 2.0, dot);
    canvas.drawCircle(Offset(90, 76), 1.7, dot);
  }

  @override
  bool shouldRepaint(covariant _SparkBurstPainter oldDelegate) => oldDelegate.color != color;
}
