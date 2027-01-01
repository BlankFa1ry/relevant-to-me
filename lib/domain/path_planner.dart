import '../core/constants.dart';
import 'offline_pack_item.dart';
import 'recommendation.dart';

/// 一条离线路线步骤（v0.6 S4，R2 学习路线 / 路径规划的最小离线实现）
class OfflineRouteStep {
  final String itemId;
  final String title;
  final String domain;
  final int level;
  final String type;
  final String source;
  final String license;
  final String why;

  const OfflineRouteStep({
    required this.itemId,
    required this.title,
    required this.domain,
    required this.level,
    required this.type,
    required this.source,
    required this.license,
    required this.why,
  });
}

/// 离线路线：无网络时仅靠内置离线内容包，按用户当前水位规划 [days] 天可完成的阅读路线。
///
/// 严格守 ZPD：只选复习区（required <= water）与够得着（required == water + 1）的条目，
/// 绝不把「太远」条目塞进路线；同领域先补齐复习再进阶，每天最多 [perDay] 条。
List<OfflineRouteStep> planOfflineRoute({
  required List<OfflinePackItem> items,
  required Map<String, int> domainWaterLevels,
  String? focusDomain,
  int days = 7,
  int perDay = 2,
}) {
  if (items.isEmpty || days <= 0 || perDay <= 0) return const [];
  final scored = <({OfflinePackItem item, int water, String zone})>[];
  for (final it in items) {
    if (focusDomain != null && focusDomain.isNotEmpty && it.domain != focusDomain) continue;
    final water = domainWaterLevels[it.domain] ?? 1;
    final required = requiredLevelFor(offlineDepthTagForLevel(it.level), offlineRelevanceForLevel(it.level));
    final zone = zoneFor(required, water);
    // 仅复习与够得着进入路线；太远一律不进
    if (zone != WaterMark.review && zone != WaterMark.reach) continue;
    scored.add((item: it, water: water, zone: zone));
  }
  scored.sort((a, b) {
    final za = a.zone == WaterMark.review ? 0 : 1;
    final zb = b.zone == WaterMark.review ? 0 : 1;
    if (za != zb) return za.compareTo(zb);
    final la = a.item.level.compareTo(b.item.level);
    if (la != 0) return la;
    return a.item.id.compareTo(b.item.id);
  });
  final limit = days * perDay;
  final out = <OfflineRouteStep>[];
  for (final s in scored.take(limit)) {
    out.add(OfflineRouteStep(
      itemId: s.item.id,
      title: s.item.title,
      domain: s.item.domain,
      level: s.item.level,
      type: s.item.type,
      source: s.item.source,
      license: s.item.license,
      why: s.zone == WaterMark.review ? '复习 · 巩固当前水位（Lv.${s.water}）' : '够得着 · 水位 +1（Lv.${s.water} → Lv.${s.water + 1}）',
    ));
  }
  return out;
}