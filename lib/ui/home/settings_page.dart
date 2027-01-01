import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../ai/ai_config_page.dart';
import '../subscription/rsshub_bridge_page.dart';
import '../data/data_page.dart';
import '../profile/profile_edit_page.dart';
import '../subscription/subscription_page.dart';
import '../widgets/common.dart';

/// 09 设置（我的）
String _shortGoal(String g) {
  final s = g.trim();
  return s.length <= 8 ? s : '${s.substring(0, 8)}…';
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final svc = ref.watch(appServicesProvider);
    final state = ref.watch(appStateProvider).value ?? const <String, String>{};
    final raw = state[StateKeys.pureRss];
    final pureRss = raw == '1' || raw == 'true';
    final aiAsync = ref.watch(aiStatusProvider);
    final configs = ref.watch(providerConfigsProvider).value ?? const [];
    final subs = ref.watch(subscriptionsProvider).value ?? const [];
    final autoHours = int.tryParse(state[StateKeys.autoRefreshHours] ?? '') ?? 6;
    final autoLabel = kAutoRefreshOptions.where((e) => e.$1 == autoHours).map((e) => e.$2).firstOrNull ?? '每 6 小时';
    final semanticAsync = ref.watch(semanticStatusProvider);
    final semantic = semanticAsync.value;
    final semanticLabel = semantic == null
        ? '检查中…'
        : (semantic.available
            ? (semantic.goal.isEmpty ? '已就绪 · 只认目标 / 已读' : (semantic.goalGroups.isEmpty ? '已就绪 · 正在理解「${_shortGoal(semantic.goal)}」' : '已就绪 · 目标 + ${semantic.embedded} 篇'))
            : '不可用 · 走离线规则');

    Future<void> pickAutoRefresh() async {
      final picked = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('自动更新'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('应用在前台常驻、或从后台回到前台时，到点会自动抓取（不弹通知、不打扰）；进程被系统回收后不会在后台定时抓——本应用未接入系统级后台调度，避免常驻耗电；关闭则只在手动刷新时更新。', style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.5)),
            ),
            for (final o in kAutoRefreshOptions)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, o.$1),
                child: Row(
                  children: [
                    Icon(o.$1 == autoHours ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, size: 20, color: o.$1 == autoHours ? AppColors.brand : AppColors.inkFaint),
                    const SizedBox(width: 10),
                    Text(o.$2, style: TextStyle(fontSize: 15, fontWeight: o.$1 == autoHours ? FontWeight.w700 : FontWeight.w500)),
                  ],
                ),
              ),
          ],
        ),
      );
      if (picked == null) return;
      await svc.setAutoRefreshHours(picked);
    }

    Future<void> showSemanticInfo() async {
      final goalNote = semantic == null || semantic.goal.isEmpty
          ? '· 你还没有填写「目标」，填了之后它会被当作第一条语义锚点；'
          : (semantic.goalGroups.isEmpty
              ? '· 你的目标「${semantic.goal}」没有命中固定主题词，直接按原句意思去比；'
              : '· 你的目标「${semantic.goal}」被理解为：${semantic.goalGroups.join(' / ')}（关注 ${semantic.goalKeywords.take(6).join('、')}…）；');
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('本地语义引擎'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  semantic?.available == true
                      ? '端侧中文小模型（bge-small-zh-v1.5 量化版）已随 App 安装，完全离线运行：\n\n· 把每篇文章变成一串 512 维「语义向量」存本机（不上传）；\n· 锚点一 · 你的目标：把「目标原句 + 扩展词」也算成向量，看候选文章和它意思像不像（相似度 ≥ 0.47 才算命中）——所以你还没读过任何文章也能按目标挑；\n· 锚点二 · 你的阅读：对比你读过 / 收藏 / 高亮过的文章，意思越像推荐分越高；\n· 命中后推荐理由会写「和你想搞懂的『…』意思相近」或「和你最近读过的《…》意思相近」；\n$goalNote\n· 不联网、不上传文字，也不消耗任何 AI 额度。'
                      : '当前设备上本地语义模型暂不可用${(semantic?.error ?? '').trim().isEmpty ? '' : '（原因：${semantic!.error}）'}，App 会自动退回关键词 + 行为兴趣的离线推荐，其它功能不受影响。',
                  style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.65),
                ),
                if (semantic != null && semantic.available) ...[
                  const SizedBox(height: 10),
                  Text('已理解 ${semantic.embedded} 篇文章 · 模型约 24MB', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                ],
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('知道了'))],
        ),
      );
    }

    String aiTrailing;
    Color aiDot;
    final ai = aiAsync.value;
    if (ai == null) {
      aiTrailing = '检查中…';
      aiDot = AppColors.inkFaint;
    } else if (!ai.configured) {
      aiTrailing = '未配置 · 走规则模式';
      aiDot = AppColors.inkFaint;
    } else if (ai.breakerOpen) {
      aiTrailing = '已熔断 · 停用中';
      aiDot = AppColors.danger;
    } else if (pureRss) {
      aiTrailing = '已开启纯 RSS';
      aiDot = AppColors.inkFaint;
    } else if (ai.hasKey) {
      aiTrailing = configs.isNotEmpty ? '已连接 · ${configs.first.model}' : '已配置';
      aiDot = AppColors.brand;
    } else {
      aiTrailing = '缺少 API Key';
      aiDot = AppColors.danger;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
        children: [
          // 品牌小卡
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF2E6B5E), Color(0xFF3F8574)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.water_rounded, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('与我有关', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      SizedBox(height: 3),
                      Text('只推送与你有联系、且够得着的内容。', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Group(children: [
            _Tile(
              icon: Icons.badge_outlined,
              title: '我的画像',
              subtitle: '随时改：阶段 / 目标 / 偏好 / 不想看 / 有基础的领域',
              trailing: const Icon(Icons.edit_outlined, size: 18, color: AppColors.inkFaint),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileEditPage())),
            ),
            _Tile(
              icon: Icons.auto_awesome_outlined,
              title: 'AI 配置',
              subtitle: '自带 Key（BYOK），没有也能用规则模式',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: aiDot, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 138),
                    child: Text(aiTrailing, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                  ),
                ],
              ),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiConfigPage())),
            ),
            _Tile(
              icon: Icons.rss_feed_rounded,
              title: '订阅管理',
              subtitle: '添加、刷新、暂停信息源',
              trailing: Text('${subs.length} 个源', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SubscriptionPage())),
            ),
            _Tile(
              key: const ValueKey('settings-go-home-import'),
              icon: Icons.bookmark_add_outlined,
              title: '存文章请点首页右上角',
              subtitle: '存进来的好文章在「沉淀 → 收藏」；点这里回首页用右上角「存文章」',
              onTap: () {
                svc.rootTab.value = 0;
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
            ]),
          const SizedBox(height: 14),
          // v0.6.2 H3：自定义 RSSHub 桥接属于高级能力，折叠进「高级选项」并明确提示普通用户无需使用
          _Group(children: [
            Material(
              color: Colors.transparent,
              child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                childrenPadding: const EdgeInsets.only(bottom: 4),
                leading: const Icon(Icons.settings_suggest_outlined, size: 22, color: AppColors.inkSoft),
                title: const Text('高级选项', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                subtitle: const Text('需要自建服务器的进阶配置（普通用户可忽略）', style: TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.4)),
                children: [
                  _Tile(
                    icon: Icons.hub_outlined,
                    title: '自定义订阅桥接（可选）',
                    subtitle: '需自建 RSSHub 服务器，普通用户请用首页右上角「存文章」',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RsshubBridgePage())),
                  ),
                ],
              ),
            ),
            ),
          ]),
          const SizedBox(height: 14),
          _Group(children: [
            _Tile(
              icon: Icons.tune_rounded,
              title: '纯 RSS 模式',
              subtitle: '开启后完全不调用 AI：不标注、不摘要、不生成理由',
              trailing: Switch.adaptive(
                value: pureRss,
                activeTrackColor: AppColors.brand,
                onChanged: (v) async {
                  await svc.ai.setPureRss(v);
                  if (context.mounted) {
                    showAppSnack(context, v ? '已开启纯 RSS 模式，AI 全部停用' : '已关闭纯 RSS 模式');
                  }
                },
              ),
              onTap: () async {
                await svc.ai.setPureRss(!pureRss);
                if (context.mounted) showAppSnack(context, !pureRss ? '已开启纯 RSS 模式，AI 全部停用' : '已关闭纯 RSS 模式');
              },
            ),
            _Tile(
              icon: Icons.update_rounded,
              title: '自动更新',
              subtitle: '到点在后台自动抓取新文章（回前台 / 应用打开时检查）',
              trailing: Text(autoLabel, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
              onTap: pickAutoRefresh,
            ),
          ]),
          const SizedBox(height: 14),
          _Group(children: [
            _Tile(
              icon: Icons.psychology_outlined,
              title: '本地语义引擎',
              subtitle: '端侧中文小模型，离线判断「这篇像不像你的目标 / 读过的」',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: semantic?.available == true ? AppColors.brand : AppColors.inkFaint, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text(semanticLabel, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                  ),
                ],
              ),
              onTap: showSemanticInfo,
            ),
            _Tile(
              icon: Icons.data_usage_rounded,
              title: '数据管理',
              subtitle: '导出 / 导入 JSON 备份、清空数据',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DataPage())),
            ),
            _Tile(
              icon: Icons.info_outline_rounded,
              title: '关于「与我有关」',
              subtitle: '开源协议、数据与隐私说明',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPage())),
            ),
          ]),
          const SizedBox(height: 22),
          Center(
            child: Column(
              children: [
                Text('与我有关 V$kAppVersion · GPL-3.0 开源', style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                const SizedBox(height: 4),
                const Text('所有数据只保存在这台设备上，不注册、不上传、不追踪。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line, width: 0.8)),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const Padding(padding: EdgeInsets.only(left: 54), child: Divider(height: 1)),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _Tile({super.key, required this.icon, required this.title, this.subtitle, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.brand),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.4)),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            if (onTap != null) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.inkFaint)),
          ],
        ),
      ),
    );
  }
}

/// 07 关于
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2E6B5E), Color(0xFF4E9A87)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.water_rounded, color: Colors.white, size: 38),
                ),
                const SizedBox(height: 12),
                Text('与我有关', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 22)),
                const SizedBox(height: 4),
                Text('V$kAppVersion · 安卓端', style: const TextStyle(fontSize: 13, color: AppColors.inkFaint)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                const Icon(Icons.public_rounded, size: 20, color: AppColors.brand),
                const SizedBox(width: 9),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('官网 · 开发者', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      SizedBox(height: 2),
                      Text('https://freeidea.cc · 虽不失本心', style: TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                TextButton(
                  key: const ValueKey('about-open-website'),
                  onPressed: () => launchUrl(Uri.parse('https://freeidea.cc'), mode: LaunchMode.externalApplication),
                  child: const Text('访问官网'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('它想解决什么', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text(
                  '信息流不是太少，而是太多「与我无关」或「我暂时够不着」的内容。\n\n'
                  '「与我有关」用「知识水位」组织阅读：每个领域都有自己的水位（Lv.1–Lv.5）。今日精选严格按最近发展区来选：只推水位内（复习）和水位 +1（够得着）的内容，远高于水位的（水位 +2 以上）先放进冷却池，等你长上来再回到候选池；目标 / 阶段 / 补充信息只影响同一水位内的排序和理由，不会越级放行。每天前 10 条里尽量覆盖不同领域与信源，避免同一家刷屏；当天不够时还可以上拉加载更多（同样不放宽水位门槛）。\n\n'
                  '水位靠真实证据双向变化：高亮时自评「懂」（同一领域连续 3 次）或真正读完（滚到底，或停留 45 秒以上且读到一半）会记下「懂」类证据并推动升级；仅仅点开详情或「阅读原文」只算打开过，不算读完。反复标「太难」（近 30 天连续 3 次且至少 2 篇不同文章）或连续 2 次「没读过」且近 14 天无「懂」，水位会自动下降 1 级（降后 14 天冷静期，手动校准后 7 天内不自动降）。\n\n'
                  'AI 只做配角：写推荐理由、搭桥接卡、解释概念、提炼速览、陪你聊文章；未配置 AI 时，桥接卡与概念卡自动改用离线规则模板，推荐、理由、水位全部由本机离线引擎完成。\n\n'
                  '内容供给分三层（v0.6）：① 你订阅的 RSS 源（首启精选 11 个中文/英文深度源，其余 67 个保留为可选推荐源）；② 你主动「存一篇好文章」带入的 http(s) 页面文章（与 RSS 同库，优先级仅限同一水位内）；③ 内置离线内容包（32 条公版书摘与 CC0 原创概念卡，外部内容不足 10 条时按当前水位补位并标注「内置内容」）。三层供给都走同一套 ZPD 守门，不放宽水位门槛。',
                  style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.75),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('数据与隐私', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                _bullet('无账号、无云端：订阅、文章、笔记、水位全部存在本机数据库。'),
                _bullet('零上传埋点：使用统计只记在本机 SQLite，用来驱动水位和推荐。'),
                _bullet('AI 为自带 Key（BYOK）：只在开启 AI 时，把必要文本发送给你自己配置的模型服务；Key 存在系统安全存储里。'),
                _bullet('本地语义小模型（v0.3 起；v0.4 起用你的目标做语义锚点）：bge-small-zh-v1.5 量化版随安装包提供，完全离线运行；文章向量只存本机，不联网、不上传。'),
                _bullet('系统朗读（v0.3）：调用手机自带文字转语音引擎，朗读内容不出设备。'),
                _bullet('应用不内置任何遥测、广告或统计 SDK；除订阅源与你在 AI 配置里自填的端点外，应用不主动请求第三方域名。'),
                _bullet('阅读原文时，在你的操作下由应用内 WebView 加载原文站点；该站点可能收到你的 IP、UA 与 Cookie（默认禁用脚本、进入/跨站/退出时清空 Cookie、不下载文件；个别站点需脚本时由你二次确认后才启用）。'),
                _bullet('正文图片默认不自动加载，需点按后加载；文章原文缓存保存在本机，可随时在「数据管理」里清空。'),
                _bullet('存一篇好文章（v0.6.2）：只在你主动粘贴 http(s) 链接后请求该页面并解析正文（存档入口，不写读完 / 水位证据）；不批量抓取、不绕过登录 / 验证码 / 签名，遇到 401/403 即停止，可改用「只存链接 + 一句话备注」。'),
                _bullet('内置离线内容包（v0.6）：随安装包提供 32 条公版书摘与 CC0 原创概念卡，不联网、不上传，来源与许可逐条登记在 docs/内置内容来源与许可.md。'),
                _bullet('自定义订阅桥接（v0.6，可选）：应用不内置任何 RSSHub 默认实例，也不会自动访问；只有你自己填写实例地址并点「加入订阅」后，才会访问你填的实例。'),
                _bullet('本地书架（v0.7.0）：只解析你主动选择的 TXT / Markdown / EPUB 文件；书正文只保存在这台设备，不上传、不联网抓书，也不内置任何盗版或版权不明内容。备份只带书籍元数据与阅读进度，不带原文；导入后到书架重新选择本地文件即可补回。'),
                _bullet('路线真完成与间隔复习（v0.7.0）：文章 / 章节必须真实读完，自检答对才写正向证据，答错或概念卡「还不懂」写负向证据，复习 3 天后回测、连续答对 2 次才内化；任何按钮都不能跳过真实判定。'),
                _bullet('AI 陪读（v0.7.0）：只在你已配置 Key 且未熔断时，把本机阶梯、最近证据册与水位变化发给你的模型服务换取建议；未配置或熔断时自动显示离线规则版「下一步建议」，AI 不参与今日流主筛选。'),
                _bullet('入口与措辞（v0.7.1）：「存一篇好文章」常驻入口只保留首页右上角「存文章」，存入后进「沉淀 → 收藏」；底部导航统一叫「沉淀」（笔记 / 高亮 / 收藏）。AI 简报固定基于今日精选前 10 条；推荐理由拒绝提示词回显与内部规则术语，异常时回退本地人话理由。'),
                _bullet('书架锚点（v0.7.1）：知识地图里停滞 / 新开拓 / 连续太难 的领域可一键到书架，并按领域与当前水位筛出匹配章节；路线当天文章不足或含章节步骤时显示阶段书《书名》第 N 章 · 难度 Lv.X 直达阅读；今日流由离线包或书籍章节补位时明确标注来源与原因，不放宽水位门槛。'),
                _bullet('分享卡与相册保存（v0.7.2）：每周观点卡、路线成果卡、洞察卡都在本机离线生成（3 倍像素密度，9:16 与 1:1 两种比例），脱敏不含订阅源 / 文章链接 / 个人身份；「保存到相册」走系统 MediaStore（Android 10+ 无需存储权限），不新增任何权限、不接统计或分享埋点；卡片底部二维码为离线静态图，指向官网 https://freeidea.cc，不带 UTM 等追踪参数。'),
                _bullet('提示词防线与历史清洗（v0.7.2）：AI 输出统一拦截提示词回显与内部规则术语，异常时回退本地规则文案；升级后首次启动会一次性清洗旧库中残留的脏理由与脏 AI 缓存，清理后不再出现。'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('开源协议', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text(
                  '本项目以 GNU General Public License v3.0（GPL-3.0）开源发布。你可以自由使用、研究、修改和分发，但分发修改版时需同样以 GPL-3.0 开放源代码。',
                  style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.7),
                ),
                SizedBox(height: 8),
                Text('技术栈：Flutter · Riverpod · Drift(SQLite) · 纯本地解析 RSS/Atom/JSON Feed · ONNX Runtime（端侧语义）· Android TextToSpeech（朗读）', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.6)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text('感谢每一个认真阅读的人。', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint)),
          ),
        ],
      ),
    );
  }

  static Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.only(top: 7, right: 8), child: Icon(Icons.circle, size: 5, color: AppColors.brand)),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.65))),
          ],
        ),
      );
}