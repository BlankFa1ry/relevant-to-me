import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../../services/gallery_save_service.dart';
import '../../services/weekly_service.dart';

/// v0.7.2 N3/N4：三类可传播分享卡（观点卡 / 路线成果卡 / 洞察卡）。
/// 统一视觉规范：AppColors / 圆角 / 留白，3 倍像素密度导出，支持 9:16 与 1:1。
/// 脱敏底线：不渲染订阅源名、笔记原文以外的隐私、文章 URL、任何个人身份信息。

enum ShareCardRatio { portrait, square }

extension ShareCardRatioX on ShareCardRatio {
  String get label => this == ShareCardRatio.portrait ? '9:16 长图' : '1:1 方图';
  double get width => 360;
  double get height => this == ShareCardRatio.portrait ? 640 : 360;
  String get suffix => this == ShareCardRatio.portrait ? '9x16' : '1x1';
}

/// 去掉 URL / 多余空白并截断，保证摘句适合分享且不泄露链接。
String sanitizeShareExcerpt(String raw, {int maxChars = 72}) {
  var t = raw.replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.length > maxChars) t = '${t.substring(0, maxChars - 1)}…';
  return t;
}

class OpinionDomainItem {
  final String name;
  final int level;
  final List<int> levels;
  /// 本周水位变化（正数 = 上移几格，0 = 持平，负数 = 下调）
  final int weekChange;
  const OpinionDomainItem({required this.name, required this.level, required this.levels, this.weekChange = 0});
}

class OpinionCardData {
  static const defaultViewpoint = '把「你订阅了什么」变成「你现在应该读什么」';
  final String viewpoint;
  final String rangeLabel;
  final List<OpinionDomainItem> domains;
  final int readCount;
  final int evidenceCount;
  final int upCount;
  final int noteCount;
  const OpinionCardData({
    this.viewpoint = defaultViewpoint,
    required this.rangeLabel,
    required this.domains,
    required this.readCount,
    required this.evidenceCount,
    required this.upCount,
    this.noteCount = 0,
  });

  factory OpinionCardData.fromWeekly(WeeklyReviewData data) {
    final active = data.activeSeries.take(3).toList();
    final up = data.series.where((s) => s.leveledUp > 0).length;
    return OpinionCardData(
      rangeLabel: '${data.rangeStart.month}月${data.rangeStart.day}日 – ${data.rangeEnd.month}月${data.rangeEnd.day}日',
      domains: active
          .map((s) {
            final first = s.levels.isNotEmpty ? s.levels.first : s.domain.waterLevel;
            final last = s.levels.isNotEmpty ? s.levels.last : s.domain.waterLevel;
            return OpinionDomainItem(
              name: s.domain.name,
              level: s.domain.waterLevel,
              levels: s.levels,
              weekChange: s.leveledUp != 0 ? s.leveledUp : last - first,
            );
          })
          .toList(),
      readCount: data.readCount,
      evidenceCount: data.evidenceCount,
      upCount: up,
      noteCount: data.noteCount,
    );
  }
}

class RouteCardData {
  final int dayNumber;
  final int totalDays;
  final List<String> quotes;
  final String line;
  final String cta;
  const RouteCardData({
    required this.dayNumber,
    required this.totalDays,
    this.quotes = const [],
    this.line = '我在这条路上往前走了一格',
    this.cta = '建一条属于你的路线',
  });
}

class InsightCardData {
  final String quote;
  final String note;
  final String articleTitle;
  final String label;
  const InsightCardData({
    required this.quote,
    this.note = '',
    required this.articleTitle,
    this.label = '阅读洞察 · 高亮',
  });
}

/// 品牌页脚（v0.7.2 N4）：离线静态二维码 + 官网 + 开发者署名。
/// 不联网、不追踪、不带任何渠道参数或 UTM。
class ShareBrandFooter extends StatelessWidget {
  final bool compact;
  const ShareBrandFooter({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final qrSize = compact ? 30.0 : 42.0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: compact ? 5 : 7),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line, width: 0.8),
      ),
      child: Row(
        children: [
          Image.asset('assets/share/freeidea_qr.png', width: qrSize, height: qrSize, filterQuality: FilterQuality.none),
          SizedBox(width: compact ? 6 : 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '与我有关 · https://freeidea.cc · 虽不失本心',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: compact ? 8.2 : 10.2, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.25),
                ),
                SizedBox(height: compact ? 1 : 2),
                Text(
                  compact ? '扫码打开官网 · 离线生成 · 零追踪' : '扫码打开官网 · 本地优先 · 零追踪 · 开源',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: compact ? 7.2 : 8.6, color: AppColors.inkFaint, height: 1.2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareCardFrame extends StatelessWidget {
  final ShareCardRatio ratio;
  final String tag;
  final String? trailing;
  final Widget child;
  const _ShareCardFrame({required this.ratio, required this.tag, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    final compact = ratio == ShareCardRatio.square;
    return Container(
      width: ratio.width,
      height: ratio.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: AppColors.paper, borderRadius: BorderRadius.circular(26)),
      child: Stack(
        children: [
          Positioned(
            right: compact ? -40 : -56,
            top: compact ? -46 : -64,
            child: Container(
              width: compact ? 150 : 190,
              height: compact ? 150 : 190,
              decoration: BoxDecoration(color: AppColors.brandSoft.withValues(alpha: 0.72), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: compact ? -36 : -54,
            bottom: compact ? -50 : -64,
            child: Container(
              width: compact ? 130 : 170,
              height: compact ? 130 : 170,
              decoration: BoxDecoration(color: AppColors.accentSoft.withValues(alpha: 0.55), shape: BoxShape.circle),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 16 : 22, compact ? 14 : 20, compact ? 16 : 22, compact ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: compact ? 24 : 28,
                      height: compact ? 24 : 28,
                      decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(8)),
                      child: Icon(Icons.water_drop_rounded, color: Colors.white, size: compact ? 13 : 15),
                    ),
                    const SizedBox(width: 7),
                    Text('与我有关', style: TextStyle(fontSize: compact ? 12 : 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.brandSoft, borderRadius: BorderRadius.circular(6)),
                      child: Text(tag, style: TextStyle(fontSize: compact ? 8 : 9.5, fontWeight: FontWeight.w700, color: AppColors.brand)),
                    ),
                    const Spacer(),
                    if (trailing != null && trailing!.trim().isNotEmpty)
                      Flexible(
                        child: Text(
                          trailing!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: compact ? 8.5 : 10.5, fontWeight: FontWeight.w600, color: AppColors.inkFaint),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 8 : 14),
                Expanded(child: child),
                SizedBox(height: compact ? 7 : 10),
                ShareBrandFooter(compact: compact),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 观点卡（周回顾主卡）。
class OpinionShareCard extends StatelessWidget {
  final OpinionCardData data;
  final ShareCardRatio ratio;
  const OpinionShareCard({super.key, required this.data, this.ratio = ShareCardRatio.portrait});

  @override
  Widget build(BuildContext context) {
    final compact = ratio == ShareCardRatio.square;
    return _ShareCardFrame(
      ratio: ratio,
      tag: '观点卡 · 每周回顾',
      trailing: data.rangeLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.viewpoint,
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 17 : 23, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.28, letterSpacing: 0.1),
          ),
          SizedBox(height: compact ? 8 : 16),
          Row(
            children: [
              _StatCell(value: '${data.readCount}', label: '本周读过', compact: compact),
              _StatCell(value: '${data.evidenceCount}', label: '成长证据', compact: compact),
              _StatCell(value: '${data.upCount}', label: '水位上移', compact: compact),
            ],
          ),
          SizedBox(height: compact ? 7 : 14),
          if (compact)
            Row(
              children: [
                for (final d in data.domains.take(3))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.line, width: 0.7)),
                        child: Text(
                          '${d.name} Lv.${d.level}${d.weekChange > 0 ? ' ↑${d.weekChange}' : (d.weekChange < 0 ? ' ↓${-d.weekChange}' : '')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else ...[
            const Text('我的领域水位阶梯', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            if (data.domains.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line, width: 0.8)),
                child: const Text('这一周还没有水位记录，下一周从这里开始。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
              )
            else
              for (final d in data.domains)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: _OpinionDomainRow(item: d),
                ),
          ],
          const Spacer(),
          if (!compact && data.noteCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('本周还留下 ${data.noteCount} 条自己的笔记与高亮', style: const TextStyle(fontSize: 10, color: AppColors.inkFaint, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final String label;
  final bool compact;
  const _StatCell({required this.value, required this.label, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: compact ? 24 : 34, fontWeight: FontWeight.w800, color: AppColors.brand, height: 1.05)),
          SizedBox(height: compact ? 1 : 2),
          Text(label, style: TextStyle(fontSize: compact ? 9.5 : 11.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _OpinionDomainRow extends StatelessWidget {
  final OpinionDomainItem item;
  const _OpinionDomainRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 8, 11, 7),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line, width: 0.8)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(
                  'Lv.${item.level} ${kLevelNames[item.level.clamp(0, 5)]} · ${item.weekChange > 0 ? '本周 +${item.weekChange}' : (item.weekChange < 0 ? '本周 ${item.weekChange}' : '本周持平')}',
                  style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 120,
            height: 30,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Container(
                        height: 4 + (i < item.levels.length ? item.levels[i].clamp(0, 5) : 0) * 4.2,
                        decoration: BoxDecoration(
                          color: i < item.levels.length && item.levels[i] > 0 ? AppColors.water(item.levels[i]) : AppColors.line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 路线成果卡（完成一条 7 天路线时自动生成）。
class RouteResultShareCard extends StatelessWidget {
  final RouteCardData data;
  final ShareCardRatio ratio;
  const RouteResultShareCard({super.key, required this.data, this.ratio = ShareCardRatio.portrait});

  @override
  Widget build(BuildContext context) {
    final compact = ratio == ShareCardRatio.square;
    final quotes = data.quotes.map((e) => sanitizeShareExcerpt(e, maxChars: compact ? 42 : 58)).where((e) => e.isNotEmpty).take(compact ? 2 : 3).toList();
    return _ShareCardFrame(
      ratio: ratio,
      tag: '路线成果卡',
      trailing: '第 ${data.dayNumber} 天 / 共 ${data.totalDays} 天',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '第 ${data.dayNumber} 天 / 共 ${data.totalDays} 天',
            style: TextStyle(fontSize: compact ? 11 : 12.5, fontWeight: FontWeight.w700, color: AppColors.brand, letterSpacing: 0.4),
          ),
          SizedBox(height: compact ? 3 : 6),
          Text(
            data.line,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 19 : 25, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.26),
          ),
          SizedBox(height: compact ? 7 : 14),
          if (quotes.isNotEmpty)
            for (final q in quotes)
              Padding(
                padding: EdgeInsets.only(bottom: compact ? 5 : 8),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 12, vertical: compact ? 6 : 9),
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(11), border: Border.all(color: AppColors.line, width: 0.8)),
                  child: Text(
                    '“$q”',
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: compact ? 10.5 : 12.5, color: AppColors.inkSoft, height: 1.45, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          const Spacer(),
          Container(
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 13, vertical: compact ? 6 : 8),
            decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(11)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.route_rounded, size: compact ? 13 : 15, color: Colors.white),
                const SizedBox(width: 6),
                Text(data.cta, style: TextStyle(fontSize: compact ? 10.5 : 12, color: Colors.white, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 洞察卡（文章高亮 / 路线一句话输出）。
class InsightShareCard extends StatelessWidget {
  final InsightCardData data;
  final ShareCardRatio ratio;
  const InsightShareCard({super.key, required this.data, this.ratio = ShareCardRatio.portrait});

  @override
  Widget build(BuildContext context) {
    final compact = ratio == ShareCardRatio.square;
    final quote = sanitizeShareExcerpt(data.quote, maxChars: compact ? 96 : 170);
    final note = sanitizeShareExcerpt(data.note, maxChars: compact ? 60 : 110);
    final title = sanitizeShareExcerpt(data.articleTitle, maxChars: compact ? 30 : 46);
    return _ShareCardFrame(
      ratio: ratio,
      tag: '洞察卡',
      trailing: data.label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.format_quote_rounded, size: compact ? 22 : 30, color: AppColors.accent),
          SizedBox(height: compact ? 1 : 4),
          Text(
            quote,
            maxLines: compact ? 3 : 6,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 15 : 21, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.36),
          ),
          if (note.isNotEmpty) ...[
            SizedBox(height: compact ? 5 : 10),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 11, vertical: compact ? 5 : 8),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.line, width: 0.8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('我的备注', style: TextStyle(fontSize: compact ? 8 : 9.5, fontWeight: FontWeight.w700, color: AppColors.inkFaint)),
                  const SizedBox(height: 2),
                  Text(note, maxLines: compact ? 2 : 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: compact ? 10 : 12, color: AppColors.inkSoft, height: 1.45)),
                ],
              ),
            ),
          ],
          const Spacer(),
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, size: 12, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '读自《$title》',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: compact ? 9 : 10.5, color: AppColors.inkFaint, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 分享卡预览弹层：比例切换 + 保存到相册 + 分享。
class ShareCardPreviewSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final Widget Function(ShareCardRatio ratio) cardBuilder;
  final String fileNamePrefix;
  final String shareSubject;
  final String shareText;
  final GallerySaveService gallery;
  final ShareCardRatio initialRatio;
  const ShareCardPreviewSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.cardBuilder,
    required this.fileNamePrefix,
    required this.gallery,
    this.shareSubject = '与我有关',
    this.shareText = '',
    this.initialRatio = ShareCardRatio.portrait,
  });

  @override
  State<ShareCardPreviewSheet> createState() => _ShareCardPreviewSheetState();
}

class _ShareCardPreviewSheetState extends State<ShareCardPreviewSheet> {
  final GlobalKey _cardKey = GlobalKey();
  late ShareCardRatio _ratio;
  bool _busy = false;
  String? _message;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _ratio = widget.initialRatio;
  }

  Future<Uint8List?> _capturePng() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _cardKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  String get _fileName => '${widget.fileNamePrefix}-${_ratio.suffix}.png';

  Future<void> _saveToGallery() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final bytes = await _capturePng();
      if (bytes == null) {
        setState(() {
          _error = true;
          _message = '图片生成失败，请稍后再试';
        });
        return;
      }
      final res = await widget.gallery.saveImage(bytes, fileName: _fileName);
      if (!mounted) return;
      setState(() {
        _error = !res.ok;
        _message = res.message;
      });
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = true;
          _message = '保存到相册失败：$e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final bytes = await _capturePng();
      if (bytes == null) {
        setState(() {
          _error = true;
          _message = '图片生成失败，请稍后再试';
        });
        return;
      }
      final name = _fileName;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'image/png', name: name)],
          fileNameOverrides: [name],
          subject: widget.shareSubject,
          text: widget.shareText.isEmpty ? widget.shareSubject : widget.shareText,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = true;
          _message = '分享没有成功：$e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = _ratio == ShareCardRatio.square;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 10),
            Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(widget.subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.4)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  key: const ValueKey('share-ratio-portrait'),
                  label: Text(ShareCardRatio.portrait.label),
                  selected: _ratio == ShareCardRatio.portrait,
                  onSelected: _busy ? null : (_) => setState(() => _ratio = ShareCardRatio.portrait),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  key: const ValueKey('share-ratio-square'),
                  label: Text(ShareCardRatio.square.label),
                  selected: _ratio == ShareCardRatio.square,
                  onSelected: _busy ? null : (_) => setState(() => _ratio = ShareCardRatio.square),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: compact ? 300 : 430),
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _ratio.width,
                  height: _ratio.height,
                  child: RepaintBoundary(key: _cardKey, child: widget.cardBuilder(_ratio)),
                ),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(_message!, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: _error ? AppColors.danger : AppColors.brand, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('share-save-gallery'),
                    onPressed: _busy ? null : _saveToGallery,
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: const Text('保存到相册'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('share-share-image'),
                    onPressed: _busy ? null : _share,
                    icon: _busy
                        ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.ios_share_rounded, size: 17),
                    label: const Text('分享'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 调起分享卡预览弹层（内部统一先跑一遍展示端脱敏文本组装）。
Future<void> showShareCardPreview(
  BuildContext context, {
  required String title,
  required String subtitle,
  required Widget Function(ShareCardRatio ratio) cardBuilder,
  required String fileNamePrefix,
  required GallerySaveService gallery,
  String shareSubject = '与我有关',
  String shareText = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.paper,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => ShareCardPreviewSheet(
      title: title,
      subtitle: subtitle,
      cardBuilder: cardBuilder,
      fileNamePrefix: fileNamePrefix,
      gallery: gallery,
      shareSubject: shareSubject,
      shareText: shareText,
    ),
  );
}
