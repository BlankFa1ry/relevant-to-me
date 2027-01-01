import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../services/cooldown_service.dart';
import '../article/article_detail_page.dart';
import '../widgets/common.dart';

/// 10d 冷却池：太远 / 重复 / 信源待观察
class CooldownPage extends ConsumerStatefulWidget {
  const CooldownPage({super.key});

  @override
  ConsumerState<CooldownPage> createState() => _CooldownPageState();
}

class _CooldownPageState extends ConsumerState<CooldownPage> {
  int _tab = 0;
  static const _zones = [CooldownZone.far, CooldownZone.duplicate, CooldownZone.watch];

  static String _zoneDesc(String z) {
    switch (z) {
      case CooldownZone.far:
        return '因「太远」进入冷却池的文章（水位 +2 以上）。等对应领域水位涨到够得着（入池时 +1）且到期后，才会自动回到今日流的候选池；不到水位不会放行。';
      case CooldownZone.duplicate:
        return '主题与最近读过的内容高度重复，暂时不推；到期后自动解除观察。';
      default:
        return '来自近期多次跳过的信源，先放一放观察；到期后自动解除。';
    }
  }

  Future<void> _remove(CooldownView v) async {
    await ref.read(appServicesProvider).cooldown.removeItem(v.item.id);
    ref.invalidate(cooldownProvider);
    ref.invalidate(todayInfoProvider);
    if (mounted) showAppSnack(context, '已移出冷却池，文章回到普通候选池');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(cooldownProvider);
    final all = async.value ?? const <CooldownView>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('冷却池'),
        actions: [
          IconButton(
            tooltip: '重新检查激活条件',
            onPressed: () => ref.invalidate(cooldownProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // v0.6.0 F5：白话说明冷却池怎么工作
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: AppColors.brand),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '这里放的是被你跳过或暂时太难的文章；到期后会按条件重新进入候选，「太远」区还要等对应领域水位涨上来。',
                      style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFEDE8DB), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  for (var i = 0; i < _zones.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tab = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _tab == i ? AppColors.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: _tab == i ? const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))] : null,
                          ),
                          child: Text(
                            '${_zones[i]} ${all.where((v) => v.item.zone == _zones[i]).length}',
                            style: TextStyle(fontSize: 13.5, fontWeight: _tab == i ? FontWeight.w700 : FontWeight.w500, color: _tab == i ? AppColors.ink : AppColors.inkSoft),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: async.isLoading && all.isEmpty
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
                : _buildList(all),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<CooldownView> all) {
    final zone = _zones[_tab];
    final list = all.where((v) => v.item.zone == zone).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
          child: Text(_zoneDesc(zone), style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.6)),
        ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(color: AppColors.brandSoft, shape: BoxShape.circle),
                  child: Icon(zone == CooldownZone.far ? Icons.terrain_rounded : (zone == CooldownZone.duplicate ? Icons.copy_rounded : Icons.visibility_outlined), size: 27, color: AppColors.brand),
                ),
                const SizedBox(height: 12),
                Text(zone == CooldownZone.far ? '没有暂存「太远」的文章' : (zone == CooldownZone.duplicate ? '没有重复内容' : '没有待观察的信源内容'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('这是好事：说明当前信息流里的内容都和你更贴近。', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.inkFaint, height: 1.55)),
              ],
            ),
          )
        else
          for (final v in list) ...[
            _CooldownCard(v: v, onRemove: () => _remove(v)),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _CooldownCard extends StatelessWidget {
  final CooldownView v;
  final VoidCallback onRemove;
  const _CooldownCard({required this.v, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final a = v.article;
    final item = v.item;
    final stateColor = item.activated ? AppColors.amber : (v.readyByLevel ? AppColors.brand : AppColors.inkSoft);
    final stateBg = item.activated ? AppColors.amberSoft : (v.readyByLevel ? AppColors.brandSoft : const Color(0xFFEFEBE1));
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(15, 13, 10, 12),
      onTap: a == null
          ? null
          : () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleDetailPage(articleId: a.id, waterMark: item.activated ? WaterMark.challenge : null)));
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  a?.title ?? '（原文已删除）',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.45, color: a == null ? AppColors.inkFaint : AppColors.ink),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: '移出冷却池',
                onPressed: onRemove,
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.inkFaint),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Pill(text: v.stateLabel, fg: stateColor, bg: stateBg, fontSize: 11),
              if (v.domainName != null && v.domainName!.isNotEmpty)
                Pill(text: '${v.domainName} Lv.${v.currentLevel ?? 0}', fg: AppColors.inkSoft, bg: const Color(0xFFEFEBE1), fontSize: 11),
              if (a?.depthTag != null && a!.depthTag!.isNotEmpty) DepthPill(a.depthTag),
            ],
          ),
          if (item.reason.trim().isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(item.reason, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
          ],
          const SizedBox(height: 6),
          Text(
            '入池 ${humanTime(item.createdAt)} · ${v.expired ? '观察期已到（${v.readyByLevel ? '可激活' : '等待水位'}）' : '到期 ${humanTime(item.expireAt)}'}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
          ),
          if (item.activated) ...[
            const SizedBox(height: 7),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
              decoration: BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(10)),
              child: const Text(
                '已激活 · 待精选：下一步在下次刷新 / 生成今日流时，按你当前的水位重新参与挑选；仍需在「够得着」范围内（「太远」区还要水位达标）才能进入今日精选。',
                style: TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}