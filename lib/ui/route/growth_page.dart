import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../share/share_cards.dart';
import '../widgets/common.dart';

/// v0.7.0 U3/U6：成长证据册时间轴、水位曲线、连续阅读与下一步建议。
class GrowthPage extends ConsumerWidget {
  final bool embedded;
  const GrowthPage({super.key, this.embedded = false});

  static String kindLabel(String kind) => switch (kind) {
        'check_card' => '自检 / 三选卡',
        'output_card' => '输出卡',
        'route_card' => '路线成果卡',
        'milestone' => '里程碑',
        _ => kind,
      };

  static IconData kindIcon(String kind) => switch (kind) {
        'check_card' => Icons.fact_check_outlined,
        'output_card' => Icons.edit_note_rounded,
        'route_card' => Icons.route_rounded,
        'milestone' => Icons.emoji_events_outlined,
        _ => Icons.auto_awesome_outlined,
      };

  /// v0.7.2 N3：把自动生成的路线成果卡变成可保存 / 可分享的传播卡片。
  Future<void> _openRouteShare(BuildContext context, WidgetRef ref, GrowthArtifact a) async {
    var day = 7;
    var total = 7;
    var quotes = const <String>[];
    try {
      final m = jsonDecode(a.contentJson);
      if (m is Map) {
        day = (m['dayNumber'] is num) ? (m['dayNumber'] as num).toInt() : day;
        total = (m['totalDays'] is num) ? (m['totalDays'] as num).toInt() : total;
        if (m['quotes'] is List) {
          quotes = (m['quotes'] as List).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
        }
      }
    } catch (_) {}
    final data = RouteCardData(dayNumber: day, totalDays: total, quotes: quotes);
    await showShareCardPreview(
      context,
      title: '路线成果卡',
      subtitle: '只包含第几天、脱敏摘句与品牌署名；不含你的路线目标、文章链接、订阅源或任何个人身份信息。',
      fileNamePrefix: 'relevant-to-me-route',
      gallery: ref.read(appServicesProvider).gallery,
      shareSubject: '与我有关 · 路线成果卡',
      shareText: '第 $day 天 / 共 $total 天 · 我在这条路上往前走了一格',
      cardBuilder: (ratio) => RouteResultShareCard(data: data, ratio: ratio),
    );
  }

  Future<void> _exportReport(BuildContext context, WidgetRef ref) async {
    final svc = ref.read(appServicesProvider);
    final md = await svc.growth.exportReportMarkdown();
    String? savedPath;
    try {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'relevant-to-me-growth-${dateKey(DateTime.now()).replaceAll('-', '')}.md'));
      await file.writeAsString(md, flush: true);
      savedPath = file.path;
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'text/markdown')], text: '与我有关 · 个人成长报告'));
    } catch (_) {}
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('个人成长报告已生成'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('本地 Markdown，不含文章原文与 API Key。', style: TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                if (savedPath != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('文件：$savedPath', style: const TextStyle(fontSize: 11, color: AppColors.inkFaint))),
                const SizedBox(height: 8),
                SelectableText(md.length > 3500 ? '${md.substring(0, 3500)}…' : md, style: const TextStyle(fontSize: 12.5, height: 1.55)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: md));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) showAppSnack(context, '成长报告 Markdown 已复制');
            },
            child: const Text('复制 Markdown'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appStateProvider);
    final artsAsync = ref.watch(growthArtifactsProvider);
    final domainsAsync = ref.watch(domainsProvider);
    final logsAsync = ref.watch(waterLogsProvider);
    final svc = ref.watch(appServicesProvider);

    final body = artsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      error: (e, _) => Center(child: Text('成长证据册加载失败：$e')),
      data: (arts) {
        final domains = domainsAsync.value ?? const <Domain>[];
        final logs = logsAsync.value ?? const <WaterLevelLog>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            FutureBuilder(
              future: svc.growth.streakInfo(),
              builder: (_, snap) {
                final s = snap.data;
                return SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department_outlined, size: 22, color: AppColors.brand),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s?.label ?? '本机记录连续阅读天数', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink))),
                          FilledButton.tonalIcon(
                            key: const ValueKey('growth-export-report'),
                            onPressed: () => _exportReport(context, ref),
                            icon: const Icon(Icons.ios_share_rounded, size: 16),
                            label: const Text('导出成长报告'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('只在本机记录，不推送、不排行、不制造焦虑；断签不惩罚，任何时候都可以从今天重新开始。', style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.55)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            const SectionTitle('水位升降曲线', subtitle: '来自真实阅读 / 答对 / 读完三选证据；每个点是一次变化后的水位'),
            const SizedBox(height: 8),
            if (domains.isEmpty)
              const Padding(padding: EdgeInsets.all(12), child: Text('还没有领域水位。读一篇或完成一条路线后会出现在这里。', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint)))
            else
              for (final d in domains.take(4)) ...[
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(d.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
                          Pill(text: 'Lv.${d.waterLevel}', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 58,
                        width: double.infinity,
                        child: CustomPaint(painter: _WaterCurvePainter(levels: _levelsFor(d, logs), color: AppColors.water(d.waterLevel))),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 6),
            const SectionTitle('下一步建议', subtitle: '未配置 AI 也始终可用；配置后由 AI 进一步陪读'),
            const SizedBox(height: 8),
            FutureBuilder<String>(
              future: svc.growth.offlineCompanion(),
              builder: (_, snap) => SoftCard(
                padding: const EdgeInsets.all(14),
                child: Text(snap.data ?? '正在整理建议…', style: const TextStyle(fontSize: 13, color: AppColors.ink, height: 1.65)),
              ),
            ),
            const SizedBox(height: 14),
            SectionTitle('成长证据册时间轴', subtitle: '自检卡 · 读完三选 · 一句话输出 · 路线成果卡 · 里程碑'),
            const SizedBox(height: 8),
            if (arts.isEmpty)
              const SoftCard(
                padding: EdgeInsets.all(14),
                child: Text('还没有证据卡。完成路线里的自检 / 概念卡，或在文章读完三选里留下真实判断，这里就会按时间轴出现。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.6)),
              )
            else
              for (final a in arts) ...[
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(kindIcon(a.kind), size: 20, color: a.kind == 'milestone' ? AppColors.amber : AppColors.brand),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Pill(text: kindLabel(a.kind), fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 10.5),
                                const SizedBox(width: 6),
                                Text(dateKey(a.createdAt), style: const TextStyle(fontSize: 11, color: AppColors.inkFaint)),
                                if (a.domainName.isNotEmpty) ...[const SizedBox(width: 6), Text(a.domainName, style: const TextStyle(fontSize: 11, color: AppColors.inkFaint))],
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(a.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.45)),
                            if (_preview(a).isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(_preview(a), style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.45)),
                            ],
                            if (a.kind == 'route_card') ...[
                              const SizedBox(height: 4),
                              TextButton.icon(
                                key: ValueKey('growth-route-card-${a.id}'),
                                onPressed: () => _openRouteShare(context, ref, a),
                                style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                                icon: const Icon(Icons.style_rounded, size: 15),
                                label: const Text('生成路线成果卡', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        );
      },
    );
    if (embedded) return body;
    return Scaffold(appBar: AppBar(title: const Text('成长证据册')), body: body);
  }

  static List<int> _levelsFor(Domain d, List<WaterLevelLog> logs) {
    final mine = logs.where((l) => l.domainId == d.id).toList();
    if (mine.isEmpty) return [d.waterLevel, d.waterLevel];
    final out = <int>[mine.first.oldLevel];
    for (final l in mine) {
      out.add(l.newLevel);
    }
    return out.length > 16 ? out.sublist(out.length - 16) : out;
  }

  static String _preview(GrowthArtifact a) {
    try {
      final m = jsonDecode(a.contentJson);
      if (m is Map) {
        if (m['output'] is String) return (m['output'] as String).trim();
        if (m['feedback'] is String && m['feedback'].toString().isNotEmpty) return '反馈：${m['feedback']}';
        if (m['desc'] is String) return m['desc'].toString();
        if (m['correctAnswer'] is String) return '正确答案：${m['correctAnswer']}';
        if (m['quotes'] is List && (m['quotes'] as List).isNotEmpty) return '摘句：${(m['quotes'] as List).take(2).join(' / ')}';
        if (m['doneSteps'] != null) return '完成 ${m['doneSteps']} 步 · 已生成成果卡';
      }
    } catch (_) {}
    return '';
  }
}

class _WaterCurvePainter extends CustomPainter {
  final List<int> levels;
  final Color color;
  const _WaterCurvePainter({required this.levels, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFFE4DFD3)
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      final y = size.height - (size.height * i / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (levels.isEmpty) return;
    final pts = <Offset>[];
    final n = levels.length;
    for (var i = 0; i < n; i++) {
      final x = n == 1 ? size.width / 2 : size.width * i / (n - 1);
      final y = size.height - (size.height * levels[i].clamp(0, 5) / 5);
      pts.add(Offset(x, y));
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
    final dot = Paint()..color = color;
    for (final pt in pts) {
      canvas.drawCircle(pt, 3.2, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _WaterCurvePainter old) => old.levels.join(',') != levels.join(',') || old.color != color;
}