import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';

/// 水位点状进度（0–5）
class WaterDots extends StatelessWidget {
  final int level;
  final double size;
  final double spacing;

  const WaterDots({super.key, required this.level, this.size = 10, this.spacing = 5});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < level;
        return Container(
          width: size,
          height: size,
          margin: EdgeInsets.only(right: i == 4 ? 0 : spacing),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? AppColors.water(level) : AppColors.line,
          ),
        );
      }),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;
  final IconData? icon;
  final double fontSize;

  const Pill({super.key, required this.text, required this.fg, required this.bg, this.icon, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: fontSize + 1, color: fg), const SizedBox(width: 3)],
          Text(text, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: fg, height: 1.2)),
        ],
      ),
    );
  }
}

class WaterMarkChip extends StatelessWidget {
  final String mark;
  const WaterMarkChip(this.mark, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (mark) {
      case WaterMark.reach:
        return const Pill(text: '够得着', fg: AppColors.brand, bg: AppColors.brandSoft, icon: Icons.trending_up_rounded);
      case WaterMark.review:
        return const Pill(text: '复习', fg: AppColors.reviewBlue, bg: AppColors.reviewSoft, icon: Icons.refresh_rounded);
      case WaterMark.challenge:
        return const Pill(text: '略挑战', fg: AppColors.amber, bg: AppColors.amberSoft, icon: Icons.terrain_rounded);
      default:
        return Pill(text: mark, fg: AppColors.inkSoft, bg: AppColors.line);
    }
  }
}

class DepthPill extends StatelessWidget {
  final String? depth;
  const DepthPill(this.depth, {super.key});

  @override
  Widget build(BuildContext context) {
    if (depth == null || depth!.isEmpty) return const SizedBox.shrink();
    return Pill(text: depth!, fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1));
  }
}

/// AI 生成标识（§7 硬约束：所有 AI 输出必须标注）
class AiBadge extends StatelessWidget {
  final String text;
  const AiBadge({super.key, this.text = 'AI 生成，仅供参考'});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.auto_awesome, size: 12, color: AppColors.inkFaint),
        const SizedBox(width: 3),
        Text(text, style: const TextStyle(fontSize: 11, color: AppColors.inkFaint, height: 1.2)),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16.5)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: AppColors.brandSoft, shape: BoxShape.circle),
              child: Icon(icon, size: 30, color: AppColors.brand),
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5)),
            if (actionLabel != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// 顶部提示条（灰条 / 黄条 / 绿条）
class NoticeBar extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color fg;
  final Color bg;
  final String? actionLabel;
  final VoidCallback? onAction;

  const NoticeBar({super.key, required this.icon, required this.text, required this.fg, required this.bg, this.actionLabel, this.onAction});

  factory NoticeBar.gray(String text, {IconData icon = Icons.info_outline_rounded, String? actionLabel, VoidCallback? onAction}) =>
      NoticeBar(icon: icon, text: text, fg: const Color(0xFF5A5F5C), bg: const Color(0xFFE9E7E1), actionLabel: actionLabel, onAction: onAction);

  factory NoticeBar.warn(String text, {String? actionLabel, VoidCallback? onAction}) =>
      NoticeBar(icon: Icons.warning_amber_rounded, text: text, fg: AppColors.amber, bg: AppColors.amberSoft, actionLabel: actionLabel, onAction: onAction);

  factory NoticeBar.brand(String text, {IconData icon = Icons.eco_rounded, String? actionLabel, VoidCallback? onAction}) =>
      NoticeBar(icon: icon, text: text, fg: AppColors.brand, bg: AppColors.brandSoft, actionLabel: actionLabel, onAction: onAction);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, color: fg, height: 1.45, fontWeight: FontWeight.w500))),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: fg, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 32), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: Text(actionLabel!, style: const TextStyle(fontSize: 12.5)),
            ),
        ],
      ),
    );
  }
}

/// 圆角卡片容器
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Border? border;

  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap, this.onLongPress, this.border});

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: border ?? Border.all(color: AppColors.line, width: 0.8),
      ),
      child: child,
    );
    if (onTap == null && onLongPress == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: content,
      ),
    );
  }
}

/// v0.6.0 F2：文章详情页统一 AI 卡片外框（桥接卡 / 前置概念卡 / 三句话速览 / 聊聊 / 摘要）。
///
/// 统一内边距 14、圆角 16、标题字号 13.5 加粗、标题行与内容间距 10；
/// 所有卡片占满可用宽度，避免宽度不一或空态留白过大。
class AiPanelCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;
  final Widget child;
  final Color background;
  final Color borderColor;

  const AiPanelCard({
    super.key,
    required this.title,
    this.icon = Icons.auto_awesome_rounded,
    this.trailing,
    required this.child,
    this.background = const Color(0xFFF0F6F3),
    this.borderColor = const Color(0xFFCFE2DA),
  });

  static const EdgeInsetsGeometry cardPadding = EdgeInsets.all(14);
  static const double titleFontSize = 13.5;
  static const double titleGap = 10;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: cardPadding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: AppColors.brand),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: titleFontSize, fontWeight: FontWeight.w700, color: AppColors.brand, height: 1.25),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: titleGap),
          child,
        ],
      ),
    );
  }
}

/// v0.6.0 F2：AI 卡片内的统一主操作按钮（整行、最小高度 46、单行省略防溢出）。
class AiPanelActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;

  const AiPanelActionButton({
    super.key,
    required this.label,
    this.icon = Icons.auto_awesome_outlined,
    this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            else
              Icon(icon, size: 18),
            const SizedBox(width: 7),
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

void showAppSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: error ? const Color(0xFF7A2E29) : const Color(0xFF24322D),
    duration: const Duration(seconds: 3),
  ));
}