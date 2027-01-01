import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../widgets/common.dart';

/// 我的画像 / 重做问卷（v0.3）：随时修改 5 个问卷问题，保存后立刻影响后续推荐。
class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});

  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  final _stageCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();
  // v0.5：画像补充信息（选填）
  final _roleCtrl = TextEditingController();
  final _situationCtrl = TextEditingController();
  final _expectationCtrl = TextEditingController();
  final _projectsCtrl = TextEditingController();
  final Set<String> _dislikes = {};
  String _depth = DepthTag.analysis;
  final Set<String> _known = {};
  bool _loading = true;
  bool _saving = false;
  bool _skippedBefore = false;

  static const _depthOptions = <(String, String)>[
    (DepthTag.news, '快讯 · 几分钟看完'),
    (DepthTag.analysis, '解读 · 1000–2500 字'),
    (DepthTag.longform, '长文 · 深度长读'),
  ];

  static const _roleChips = ['产品经理', '运营', '开发 / 程序员', '设计师', '市场 / 销售', '内容 / 媒体', '教师 / 学生', '管理者', '自由职业', '创业者'];
  static const _expectationChips = ['升职加薪', '转行 / 找方向', '搞副业赚钱', '提升专业技能', '考研 / 留学', '带好团队', '健康规律生活', '提升表达沟通'];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final svc = ref.read(appServicesProvider);
    final p = await svc.profile.getProfileView();
    final skipped = await svc.profile.wasOnboardingSkipped();
    if (!mounted) return;
    setState(() {
      _stageCtrl.text = p.stage;
      _goalCtrl.text = p.goal;
      _roleCtrl.text = p.role;
      _situationCtrl.text = p.situation;
      _expectationCtrl.text = p.expectation;
      _projectsCtrl.text = p.projects;
      _depth = DepthTag.all.contains(p.depthPref) ? p.depthPref : DepthTag.analysis;
      _dislikes
        ..clear()
        ..addAll(p.dislikes);
      _known
        ..clear()
        ..addAll(p.knownDomains);
      _skippedBefore = skipped;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _stageCtrl.dispose();
    _goalCtrl.dispose();
    _roleCtrl.dispose();
    _situationCtrl.dispose();
    _expectationCtrl.dispose();
    _projectsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final svc = ref.read(appServicesProvider);
    try {
      await svc.profile.saveProfile(
        stage: _stageCtrl.text.trim(),
        goal: _goalCtrl.text.trim(),
        dislikes: _dislikes.toList(),
        depthPref: _depth,
        knownDomains: _known.toList(),
        extra: {
          'role': _roleCtrl.text,
          'situation': _situationCtrl.text,
          'expectation': _expectationCtrl.text,
          'projects': _projectsCtrl.text,
        },
      );
      // 原来跳过过问卷的：补完画像后视为已填写，今日流提示条不再出现
      if (_skippedBefore) {
        await svc.kv.setBool(StateKeys.onboardingSkipped, false);
      }
      await svc.kv.setBool(StateKeys.onboardingDone, true);
      // v0.4：按新画像立刻重排今天的精选（只有今天还没读过 / 跳过过任何一条时才重排，动过就留给明天）
      ({int count, bool regenerated})? regen;
      try {
        regen = await svc.recommend.regenerateTodayPicksForProfile(force: true);
      } catch (_) {}
      ref.invalidate(todayInfoProvider);
      ref.invalidate(domainsProvider);
      ref.invalidate(aiStatusProvider);
      ref.invalidate(semanticStatusProvider);
      final regenOk = regen != null && regen.regenerated && regen.count > 0;
      if (!mounted) return;
      showAppSnack(
        context,
        regenOk
            ? '画像已保存，今日精选已按新画像重新挑了 ${regen.count} 条'
            : (_known.isEmpty ? '画像已保存，今天已读过的精选保持不变，明天起按新画像推荐' : '画像已保存，已把 ${_known.length} 个领域设为「有基础」（Lv.2 起步），明天起按新画像推荐'),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAppSnack(context, '保存失败：$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final domains = ref.watch(domainsProvider).value ?? const <Domain>[];
    final extraDomains = domains.map((d) => d.name).where((n) => !kKnownDomainOptions.contains(n)).toList();
    final allKnownOptions = <String>[...kKnownDomainOptions, ...extraDomains];

    return Scaffold(
      appBar: AppBar(title: const Text('我的画像')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
              children: [
                NoticeBar.brand(
                  _skippedBefore
                      ? '你之前跳过了问卷：现在补上画像，推荐会立刻更懂你。全部可跳过，只填想填的。'
                      : '修改后保存即可，不需要重做整个问卷；保存后会立刻按新画像重排今天的精选（今天已经读过 / 跳过过则从明天起生效）。',
                  icon: Icons.tune_rounded,
                ),
                const SizedBox(height: 16),
                _section('1 · 你现在的阶段', '选一个最接近的，也可以自己写'),
                const SizedBox(height: 8),
                TextField(
                  controller: _stageCtrl,
                  decoration: const InputDecoration(hintText: '例如：业务骨干 / 自由职业 / 在校学生'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final s in kStageOptions)
                      if (s != '其他（自行填写）')
                        ActionChip(
                          label: Text(s, style: const TextStyle(fontSize: 12.5)),
                          onPressed: () => setState(() => _stageCtrl.text = s),
                        ),
                  ],
                ),
                const SizedBox(height: 20),
                _section('2 · 最近想搞懂什么', '写一个具体的问题或目标，推荐会围绕它挑选'),
                const SizedBox(height: 8),
                TextField(
                  controller: _goalCtrl,
                  maxLines: 2,
                  minLines: 1,
                  decoration: const InputDecoration(hintText: '例如：想弄明白大模型 Agent 到底怎么落地到工作里'),
                ),
                const SizedBox(height: 20),
                _section('3 · 你更愿意读多深', '按你的习惯来，太深或太浅的会被降权'),
                const SizedBox(height: 8),
                Column(
                  children: [
                    for (final it in _depthOptions) ...[
                      _ChoiceTile(
                        title: it.$2,
                        selected: _depth == it.$1,
                        onTap: () => setState(() => _depth = it.$1),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                _section('4 · 不想看什么', '勾选后，命中这些标签的文章会被直接过滤，不占你的今日 10 条'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in kDislikeOptions)
                      FilterChip(
                        label: Text(d, style: const TextStyle(fontSize: 12.5)),
                        selected: _dislikes.contains(d),
                        onSelected: (_) => setState(() => _dislikes.contains(d) ? _dislikes.remove(d) : _dislikes.add(d)),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                _section('5 · 你已经有哪些领域的底子', '选中的领域会直接以 Lv.2 起步（不用从 Lv.1 慢慢爬）；未选中的自动识别领域按你的阶段与深度偏好从 Lv.1–3 起步'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in allKnownOptions)
                      FilterChip(
                        label: Text(d, style: const TextStyle(fontSize: 12.5)),
                        selected: _known.contains(d),
                        onSelected: (_) => setState(() {
                          if (_known.contains(d)) {
                            _known.remove(d);
                          } else if (_known.length < 6) {
                            _known.add(d);
                          } else {
                            showAppSnack(context, '最多选 6 个「有基础」的领域，贪多反而不准');
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                _section('6 · 再多告诉我一点（选填）', '职位、现状、期望、正在做的项目——都会和「目标」一起参与推荐，比如职位写「产品经理」会多推产品/运营内容，期望写「搞副业赚钱」会多推副业变现内容。'),
                const SizedBox(height: 10),
                _extraField(
                  label: '当前职位 / 身份',
                  hint: '例如：产品经理 / 后端开发 / 在校学生 / 自由职业',
                  controller: _roleCtrl,
                  chips: _roleChips,
                ),
                const SizedBox(height: 14),
                _extraField(
                  label: '目前在做的事 / 处境',
                  hint: '例如：刚接手一个 To B 产品，团队 3 个人，在补数据分析的短板',
                  controller: _situationCtrl,
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                _extraField(
                  label: '接下来想达成什么（期望）',
                  hint: '例如：半年内搞出稳定副业收入 / 明年转行做 AI 产品',
                  controller: _expectationCtrl,
                  chips: _expectationChips,
                ),
                const SizedBox(height: 14),
                _extraField(
                  label: '正在做的工作 / 项目',
                  hint: '例如：在做公司内部的数据看板；业余写一个公众号，每周更新 1 篇',
                  controller: _projectsCtrl,
                  maxLines: 2,
                ),
                const SizedBox(height: 26),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check_rounded),
                  label: Text(_saving ? '保存中…' : '保存画像'),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text('所有画像只保存在本机，不上传。', style: TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                ),
              ],
            ),
    );
  }

  Widget _extraField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    List<String> chips = const [],
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          minLines: 1,
          decoration: InputDecoration(hintText: hint),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              for (final c in chips)
                ActionChip(
                  label: Text(c, style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final cur = controller.text.trim();
                    if (cur.contains(c)) return;
                    controller.text = cur.isEmpty ? c : '$cur；$c';
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _section(String title, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(height: 2),
        Text(hint, style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.45)),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;
  const _ChoiceTile({required this.title, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandSoft : AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.brand : AppColors.line, width: selected ? 1.4 : 0.8),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, size: 20, color: selected ? AppColors.brand : AppColors.inkFaint),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: TextStyle(fontSize: 14, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: AppColors.ink))),
          ],
        ),
      ),
    );
  }
}