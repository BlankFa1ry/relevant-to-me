import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../../services/ai_task_service.dart';
import '../../services/export_service.dart';
import '../widgets/common.dart';

/// 10c 数据管理：导出 JSON / 导入 JSON / 清空
class DataPage extends ConsumerStatefulWidget {
  const DataPage({super.key});

  @override
  ConsumerState<DataPage> createState() => _DataPageState();
}

class _DataPageState extends ConsumerState<DataPage> {
  static const _channel = MethodChannel('dev.relevance.relevant_to_me/backup');
  bool _exporting = false;
  bool _importing = false;
  String? _lastExportPath;

  static const _tableLabels = <String, String>{
    'user_profiles': '用户画像',
    'subscriptions': '订阅',
    'articles': '文章',
    'domains': '知识领域',
    'water_level_logs': '水位日志',
    'user_notes': '笔记与高亮',
    'daily_picks': '每日精选',
    'ai_tasks': 'AI 任务',
    'cooldown_items': '冷却池',
    'provider_configs': 'AI 配置（不含 Key）',
    'ai_artifacts': 'AI 缓存',
    'analytics_local': '本地埋点',
    'app_states': '应用状态',
    'article_embeddings': '语义向量',
    'learning_paths': '学习路线',
    'path_steps': '路线步骤',
    'path_progress': '路线进度',
    'books': '书架元数据（不含原文）',
    'book_chapters': '章节进度（不含正文）',
    'growth_artifacts': '成长证据册',
    'review_items': '间隔复习队列',
  };

  Future<void> _export() async {
    if (_exporting || _importing) return;
    setState(() => _exporting = true);
    final svc = ref.read(appServicesProvider);
    File? file;
    try {
      file = await svc.export.writeExportFile();
      if (!mounted) return;
      setState(() => _lastExportPath = file!.path);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        text: '与我有关 · 数据备份（${dateKey(DateTime.now())}）',
        title: '与我有关 · 数据备份',
      ));
      if (mounted) showAppSnack(context, '备份已导出：${file.uri.pathSegments.last}');
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        file == null ? '导出失败：$e' : '文件已保存到 ${file.path}，但调起分享失败：$e',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickImport() async {
    if (_exporting || _importing) return;
    String? raw;
    try {
      raw = await _channel.invokeMethod<String>('pickTextFile');
    } on MissingPluginException {
      if (mounted) showAppSnack(context, '当前平台暂不支持文件选择，请在安卓设备上使用', error: true);
      return;
    } catch (e) {
      if (mounted) showAppSnack(context, '选择文件失败：$e', error: true);
      return;
    }
    if (raw == null || raw.trim().isEmpty) return;
    if (!mounted) return;

    final svc = ref.read(appServicesProvider);
    final ExportPreview preview;
    try {
      preview = svc.export.previewImport(raw);
    } on ExportFormatException catch (e) {
      showAppSnack(context, '无法导入：${e.message}', error: true);
      return;
    } catch (e) {
      showAppSnack(context, '无法导入：$e', error: true);
      return;
    }

    final total = preview.counts.values.fold<int>(0, (a, b) => a + b);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('从备份恢复？'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('备份时间：${preview.exportedAt.isEmpty ? '未知' : preview.exportedAt.replaceFirst('T', ' ').split('.').first}（App ${preview.appVersion.isEmpty ? '未知版本' : preview.appVersion}）', style: const TextStyle(fontSize: 13, height: 1.55)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in preview.counts.entries)
                    Pill(text: '${_tableLabels[e.key] ?? e.key} ${e.value}', fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11.5),
                ],
              ),
              const SizedBox(height: 10),
              Text('导入会覆盖这台设备上当前的全部数据（共 $total 条记录），且无法撤销。API Key 不在备份里，导入后需在「AI 配置」重新填写。', style: const TextStyle(fontSize: 13, color: AppColors.danger, height: 1.55)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('覆盖导入'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _importing = true);
    try {
      await svc.export.importJson(raw);
      // v0.8.0：与弹窗口径一致——导入备份后强制重新填写 API Key，避免本机旧 Key 被发往备份里的 base_url。
      try {
        await svc.ai.keyStore.delete(AiTaskService.storageKeyName);
      } catch (_) {}
      _invalidateAll();
      if (mounted) {
        final hasBooks = preview.counts['books'] != null && (preview.counts['books'] ?? 0) > 0;
        showAppSnack(context, hasBooks ? '导入完成，共恢复 $total 条记录。书架已恢复元数据与进度，请到书架重新选择本地文件补回书原文' : '导入完成，共恢复 $total 条记录');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, '导入失败，原有数据未被改动或已回滚：$e', error: true);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _clearAll() async {
    if (_exporting || _importing) return;
    // v0.5.1：按规格 §4.7 给「清空」加一个「先导出备份再清空」的出口（三选一：取消 / 先导出 / 直接清空）。
    final choice = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空全部数据？'),
        content: const Text('订阅、文章、笔记、领域与水位、精选记录、冷却池、AI 配置（含 API Key）都会被删除，回到第一次打开的状态。此操作无法撤销——建议先导出备份。', style: TextStyle(height: 1.55)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 0), child: const Text('取消')),
          OutlinedButton(onPressed: () => Navigator.pop(ctx, 1), child: const Text('先导出备份')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, 2),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (choice == null || choice == 0 || !mounted) return;
    if (choice == 1) {
      await _export();
      if (!mounted) return;
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('备份已生成，继续清空？'),
          content: const Text('备份文件已通过系统分享面板保存到安全位置后，再点「确认清空」。', style: TextStyle(height: 1.55)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('暂不清空')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认清空'),
            ),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    final svc = ref.read(appServicesProvider);
    await svc.export.clearAll();
    try {
      await svc.ai.keyStore.delete(AiTaskService.storageKeyName);
    } catch (_) {
      // 忽略：Key 清理失败不影响主流程
    }
    _invalidateAll();
    if (mounted) {
      showAppSnack(context, '已清空全部数据');
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _invalidateAll() {
    ref.invalidate(appStateProvider);
    ref.invalidate(subscriptionsProvider);
    ref.invalidate(domainsProvider);
    ref.invalidate(waterLogsProvider);
    ref.invalidate(articlesProvider);
    ref.invalidate(providerConfigsProvider);
    ref.invalidate(aiStatusProvider);
    ref.invalidate(notesProvider);
    ref.invalidate(todayInfoProvider);
    ref.invalidate(weeklyProvider);
    ref.invalidate(cooldownProvider);
  }

  @override
  Widget build(BuildContext context) {
    final subs = ref.watch(subscriptionsProvider).value?.length ?? 0;
    final articles = ref.watch(articlesProvider).value?.length ?? 0;
    final notes = ref.watch(notesProvider).value?.length ?? 0;
    final domains = ref.watch(domainsProvider).value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('数据管理')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SoftCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
              children: [
                _StatCell(label: '订阅', value: '$subs'),
                _StatCell(label: '文章', value: '$articles'),
                _StatCell(label: '领域', value: '$domains'),
                _StatCell(label: '笔记', value: '$notes'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text('文章是本机抓取的内容池，每日精选从中按水位挑选 10 条。', style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text('你的数据完全属于你：全部存在本机 SQLite，没有任何云端同步。可以随时导出成一份可读的 JSON 文件，或换机恢复。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65)),
          ),
          // v0.6.0 F9 / v0.6.1 G3：三个数据操作统一为 OutlinedButton.icon 同一形态，靠语义色区分：导出主色、导入中性、清空危险红
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text('按钮样式统一为描边按钮，用颜色区分语义：导出为主色、导入为中性色、清空为红色警示（高度、圆角、图标尺寸一致）。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5)),
          ),
          const SizedBox(height: 4),
          // 导出
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.file_upload_outlined, size: 20, color: AppColors.brand),
                    SizedBox(width: 8),
                    Text('导出 JSON 备份', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  '包含：订阅、文章（纯文本正文，导出剥离冗余 HTML 缓存瘦身）、语义向量、学习路线与进度、成长证据册、间隔复习队列、领域与水位日志、笔记与高亮、精选记录、冷却池、AI 产物缓存、本地埋点与设置。\n书架只备份书籍元数据、章节难度与阅读进度，不备份书原文；导入后请到书架重新选择本地文件补回正文。\n不包含：任何 API Key、系统安全存储内容、文章原文以外的书籍正文。',
                  style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _exporting ? null : _export,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: AppColors.brand,
                      side: BorderSide(color: AppColors.brand.withValues(alpha: 0.55)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: _exporting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brand))
                        : const Icon(Icons.ios_share_rounded, size: 18),
                    label: Text(_exporting ? '正在打包导出…' : '导出并分享备份文件'),
                  ),
                ),
                if (_lastExportPath != null) ...[
                  const SizedBox(height: 8),
                  Text('最近导出位置：$_lastExportPath', style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 导入
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.file_download_outlined, size: 20, color: AppColors.brand),
                    SizedBox(width: 8),
                    Text('从 JSON 备份恢复', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('选择之前导出的 relevant-to-me-backup-*.json 文件。导入前会先展示备份信息与条目数量，确认后才会覆盖当前数据。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _importing || _exporting ? null : _pickImport,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: AppColors.inkSoft,
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: _importing
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.folder_open_rounded, size: 18),
                    label: Text(_importing ? '正在恢复数据…' : '选择备份文件并预览'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 清空
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFFBF3F1), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFF0D5CF), width: 0.9)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text('清空全部数据', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.danger)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('一键回到空白状态（包括 AI 配置与密钥）。该操作不可撤销，建议先导出备份。', style: TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.65)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _exporting || _importing ? null : _clearAll,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.delete_forever_outlined, size: 18),
                    label: const Text('清空全部数据…'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              '备份格式：JSON v2（剥离 HTML 缓存；书籍只带元数据与进度，不带原文）· schema v${ref.watch(appServicesProvider).db.schemaVersion} · ${kTableNames.length} 张表 · App $kAppVersion',
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}


class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.2)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
        ],
      ),
    );
  }
}