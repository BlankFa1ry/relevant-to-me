import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/ai_client.dart';
import '../../services/ai_task_service.dart';
import '../../services/feed_service.dart';
import '../../services/profile_service.dart';
import '../widgets/common.dart';

/// 冷启动：01 五问问卷 → 02 首次订阅建议 → 03 配置 AI（可跳过）→ 生成首条流
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingStep {
  String title;
  String detail;
  int state; // 0 待执行 1 进行中 2 完成
  _OnboardingStep(this.title, {this.detail = '', this.state = 0});
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _page = 0; // 0..4 五问；5 订阅；6 AI；7 构建首条流
  bool _restoring = true;

  // 问卷答案
  String _stage = '';
  final _stageCustomCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();
  // v0.5：画像补充信息（选填，放在 Q2 下面）
  final _roleCtrl = TextEditingController();
  final _situationCtrl = TextEditingController();
  final _expectationCtrl = TextEditingController();
  final _projectsCtrl = TextEditingController();
  final Set<String> _dislikes = {};
  String _depth = DepthTag.analysis;
  final Set<String> _known = {};

  // 订阅
  final Set<String> _presetUrls = {};
  final List<String> _customUrls = [];
  final _customUrlCtrl = TextEditingController();
  String? _subscribeError;

  // AI
  final _baseUrlCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  double _temperature = RuleConstants.defaultTemperature;
  double _timeoutSec = 15;
  bool _testing = false;
  bool _obscureKey = true;
  String? _aiMessage;
  bool _aiMessageOk = false;

  // 构建
  final List<_OnboardingStep> _steps = [];
  String _buildDetail = '';
  bool _buildFailed = false;

  static const _stepNames = [
    OnboardingStep.q1,
    OnboardingStep.q2,
    OnboardingStep.q3,
    OnboardingStep.q4,
    OnboardingStep.q5,
    OnboardingStep.subscriptions,
    OnboardingStep.aiConfig,
    OnboardingStep.building,
  ];

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final svc = ref.read(appServicesProvider);
    final step = await svc.profile.getOnboardingStep();
    final idx = _stepNames.indexOf(step);
    final cfg = await svc.ai.getConfig();
    if (cfg != null) {
      _baseUrlCtrl.text = cfg.baseUrl;
      _modelCtrl.text = cfg.model;
      _temperature = cfg.temperature;
      _timeoutSec = (cfg.timeoutMs / 1000).clamp(3, 120);
    }
    if (!mounted) return;
    setState(() {
      _page = idx < 0 ? 0 : idx;
      _restoring = false;
    });
    if (_page == 7) {
      _startBuilding();
    }
  }

  @override
  void dispose() {
    _stageCustomCtrl.dispose();
    _goalCtrl.dispose();
    _roleCtrl.dispose();
    _situationCtrl.dispose();
    _expectationCtrl.dispose();
    _projectsCtrl.dispose();
    _customUrlCtrl.dispose();
    _baseUrlCtrl.dispose();
    _apiKeyCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  ProfileService get _profile => ref.read(appServicesProvider).profile;

  Future<void> _go(int page) async {
    setState(() => _page = page);
    await _profile.setOnboardingStep(_stepNames[page]);
  }

  String get _effectiveStage {
    if (_stage == '其他（自行填写）') return _stageCustomCtrl.text.trim();
    return _stage;
  }

  bool get _q1Valid => _effectiveStage.isNotEmpty;
  bool get _q2Valid => _goalCtrl.text.trim().isNotEmpty;

  Future<void> _confirmSkip() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('跳过问卷？'),
        content: Text('跳过后也能直接用：自动内置 ${kBuiltinFeeds.length} 个精选信源（综合新闻、财经、科技、文化、健康、教育、心理等），由本地规则（不用 AI、离线也能算）按你写的目标为你挑选并写明推荐理由。之后随时可在「订阅管理」里增删信源。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('继续作答')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('跳过问卷')),
        ],
      ),
    );
    if (ok != true) return;
    await _profile.skipOnboarding();
    // RootGate 监听到 onboarding.done 后自动切换到主页
  }

  Future<void> _saveProfileAndGoSubscriptions() async {
    final svc = ref.read(appServicesProvider);
    await svc.profile.saveProfile(
      stage: _effectiveStage,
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
    await _go(5);
  }

  Future<void> _subscribeSelectedAndNext() async {
    final urls = <String>[..._presetUrls, ..._customUrls];
    final svc = ref.read(appServicesProvider);
    if (urls.isNotEmpty) {
      final progress = ValueNotifier<String>('准备订阅…');
      unawaited(showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          content: Row(
            children: [
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
              const SizedBox(width: 16),
              Expanded(child: ValueListenableBuilder<String>(valueListenable: progress, builder: (_, v, __) => Text(v))),
            ],
          ),
        ),
      ));
      final failures = <String>[];
      var i = 0;
      for (final url in urls) {
        i++;
        progress.value = '正在订阅 $i / ${urls.length}：${FeedService.fallbackTitle(url)}';
        try {
          await svc.feeds.addSubscription(url);
        } catch (e) {
          failures.add('${FeedService.fallbackTitle(url)}：${e is FeedServiceException ? e.message : e}');
        }
      }
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      progress.dispose();
      if (!mounted) return;
      if (failures.isNotEmpty) {
        setState(() => _subscribeError = '有 ${failures.length} 个订阅没加上：${failures.join('；')}');
      } else {
        setState(() => _subscribeError = null);
      }
    }
    await _go(6);
  }

  void _applyPreset(ProviderPreset p) {
    setState(() {
      _baseUrlCtrl.text = p.baseUrl;
      _modelCtrl.text = p.modelHint;
      _aiMessage = null;
    });
  }

  Future<void> _testAndContinue() async {
    final svc = ref.read(appServicesProvider);
    setState(() {
      _testing = true;
      _aiMessage = null;
    });
    final AiTestResult res;
    try {
      res = await svc.ai.saveAndTest(
        baseUrl: _baseUrlCtrl.text,
        apiKey: _apiKeyCtrl.text,
        model: _modelCtrl.text,
        temperature: _temperature,
        timeoutMs: (_timeoutSec * 1000).round(),
      );
    } on AiConfigException catch (e) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _aiMessageOk = false;
        _aiMessage = e.message;
      });
      return;
    }
    ref.invalidate(aiStatusProvider);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _aiMessageOk = res.ok;
      _aiMessage = res.ok ? '连接成功（${res.latencyMs} ms），AI 功能已开启' : '连接失败：${res.message}';
      _apiKeyCtrl.clear();
    });
    if (res.ok) {
      await _go(7);
      _startBuilding();
    }
  }

  Future<void> _saveWithoutTest() async {
    final svc = ref.read(appServicesProvider);
    try {
      await svc.ai.saveConfig(
        baseUrl: _baseUrlCtrl.text,
        apiKey: _apiKeyCtrl.text,
        model: _modelCtrl.text,
        temperature: _temperature,
        timeoutMs: (_timeoutSec * 1000).round(),
      );
      ref.invalidate(aiStatusProvider);
      _apiKeyCtrl.clear();
      await _go(7);
      _startBuilding();
    } on AiConfigException catch (e) {
      setState(() {
        _aiMessageOk = false;
        _aiMessage = e.message;
      });
    }
  }

  Future<void> _startBuilding() async {
    final svc = ref.read(appServicesProvider);
    if (_steps.isNotEmpty) return; // 已在构建
    final now = DateTime.now();
    setState(() {
      _buildFailed = false;
      _steps.addAll([
        _OnboardingStep('保存你的阅读画像', detail: '阶段、目标、偏好已记录在本机', state: 2),
        _OnboardingStep('抓取你选的信源'),
        _OnboardingStep('整理内容：切分正文、本地关键词标注领域'),
        _OnboardingStep('生成第一条「与你有关」流'),
        _OnboardingStep('完成'),
      ]);
    });
    try {
      // 1) 抓取：用户没选信源时，先自动写入内置默认源并抓取一轮（v0.2 开箱即有内容）
      setState(() => _steps[1].state = 1);
      final boot = await svc.ensureDefaultsSeeded(onProgress: (done, total, title) {
        if (!mounted) return;
        setState(() => _buildDetail = '正在抓取 $done / $total：$title');
      });
      if (boot != null) {
        if (!mounted) return;
        setState(() {
          _steps[1].detail = '已内置 ${kBuiltinFeeds.length} 个精选信源：${boot.summary}';
          _steps[1].state = 2;
        });
      } else {
        final subs = (await svc.feeds.listSubscriptions()).where((s) => s.enabled).toList();
        if (subs.isEmpty) {
          setState(() {
            _steps[1].detail = '还没有订阅，稍后可在「订阅管理」里添加';
            _steps[1].state = 2;
          });
        } else {
          final outcome = await svc.feeds.refreshAll(onProgress: (done, total, title) {
            if (!mounted) return;
            setState(() => _buildDetail = '正在抓取 $done / $total：$title');
          });
          if (!mounted) return;
          setState(() {
            _steps[1].detail = outcome.summary;
            _steps[1].state = 2;
          });
        }
      }

      // 2) 本地标注（含离线领域自动生长）+ AI 标注
      setState(() {
        _buildDetail = '';
        _steps[2].state = 1;
      });
      final localCount = await svc.articles.processFetchedArticles();
      final localDomains = (await svc.water.listDomains()).where((d) => d.source == '本地识别').length;
      var aiCount = 0;
      if (await svc.ai.isAvailable()) {
        if (mounted) setState(() => _buildDetail = '已用 AI 标注 $aiCount 篇…');
        aiCount = await svc.recommend.runAiTagging(max: 4);
      }
      if (!mounted) return;
      setState(() {
        final domainNote = localDomains > 0 ? '，自动长出 $localDomains 个领域' : '';
        _steps[2].detail = aiCount > 0 ? '本地标注 $localCount 篇$domainNote，AI 标注 $aiCount 篇' : '已标注 $localCount 篇（本地关键词$domainNote）';
        _steps[2].state = 2;
      });

      // 3) 首条流：跳过问卷也直接由离线个性化引擎挑（v0.2）
      setState(() {
        _buildDetail = '';
        _steps[3].state = 1;
      });
      await svc.cooldown.processActivations();
      // v0.4：按「你的目标 + 阶段 + 深度偏好」重新排一遍今日精选（本地语义引擎会把目标也算成语义锚点）
      final regen = await svc.recommend.regenerateTodayPicksForProfile(force: true);
      final n = regen.count;
      if (!mounted) return;
      setState(() {
        _steps[3].detail = n > 0 ? '按你的目标与偏好为你挑出 $n 条，每条都带相关理由（离线推荐，无需 AI）' : '暂时没有新内容，先去添加订阅或手动刷新';
        _steps[3].state = 2;
      });

      // 4) 完成
      setState(() => _steps[4].state = 1);
      final elapsed = DateTime.now().difference(now);
      if (elapsed < const Duration(milliseconds: 500)) {
        await Future<void>.delayed(const Duration(milliseconds: 500) - elapsed);
      }
      if (!mounted) return;
      setState(() => _steps[4].state = 2);
      await _profile.finishOnboarding();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _buildFailed = true;
        _buildDetail = '准备过程出了点问题：$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(strokeWidth: 2.4)));
    }
    switch (_page) {
      case 0:
      case 1:
      case 2:
      case 3:
      case 4:
        return _buildQuestionPage();
      case 5:
        return _buildSubscriptionPage();
      case 6:
        return _buildAiPage();
      default:
        return _buildBuildingPage();
    }
  }

  // ---------------------------------------------------------------------------
  // 01 五问问卷
  // ---------------------------------------------------------------------------

  Widget _buildQuestionPage() {
    final titles = [
      ('你目前的生活 / 工作阶段是？', '帮我们校准推荐内容的视角与深浅。'),
      ('最近 3 个月，你最想搞懂的一件事是什么？', '写得越具体，推荐理由越贴近你。最多 200 字。'),
      ('你最不想看到哪类内容？', '选中的类别会被直接过滤，不会出现在今日流。可多选，也可不选。'),
      ('你习惯的阅读深度是？', '决定我们优先挑多长的文章。'),
      ('挑 3 个你已有基础的领域', '选中的领域直接以 Lv.2 起步（不用从 Lv.1 慢慢爬）；其余系统自动识别的领域会按你的阶段与深度偏好从 Lv.1–3 起步。最多 3 个。'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Text('问题 ${_page + 1} / 5', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.brand, fontSize: 13)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: (_page + 1) / 5, minHeight: 5, backgroundColor: AppColors.line),
                    ),
                  ),
                  TextButton(onPressed: _confirmSkip, child: const Text('跳过问卷', style: TextStyle(color: AppColors.inkFaint, fontSize: 13))),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titles[_page].$1, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 23)),
                    const SizedBox(height: 8),
                    Text(titles[_page].$2, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5)),
                    const SizedBox(height: 22),
                    ..._questionBody(),
                    const SizedBox(height: 18),
                    Text(
                      'V$kAppVersion · 离线优先：未配 AI Key 也能推荐、读书架、走路线和复习；AI 陪读在未配置或熔断时自动降级为离线建议。隐私沿用方案 B：不内置遥测，WebView 默认禁脚本、清 Cookie，除订阅源与自配 AI 端点外不主动请求第三方域名。',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
            _bottomBar(
              showBack: _page > 0,
              label: _page == 4 ? '下一步：选信源' : '下一步',
              enabled: _page == 0 ? _q1Valid : (_page == 1 ? _q2Valid : true),
              onNext: () async {
                if (_page == 4) {
                  await _saveProfileAndGoSubscriptions();
                } else {
                  await _go(_page + 1);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _questionBody() {
    switch (_page) {
      case 0:
        return [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kStageOptions.map((s) {
              final selected = _stage == s;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _stage = s),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.brandSoft : AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: selected ? AppColors.brand : AppColors.line, width: selected ? 1.4 : 0.8),
                  ),
                  child: Text(s, style: TextStyle(fontSize: 14.5, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: selected ? AppColors.brand : AppColors.ink)),
                ),
              );
            }).toList(),
          ),
          if (_stage == '其他（自行填写）')
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TextField(
                controller: _stageCustomCtrl,
                maxLength: 30,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: '用一句话描述你的阶段，例如：刚转行做内容', counterText: ''),
              ),
            ),
        ];
      case 1:
        return [
          TextField(
            controller: _goalCtrl,
            maxLength: 200,
            maxLines: 5,
            minLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: '例如：搞懂大模型是怎么改变内容生产工作流的，好用到我的日常栏目里',
              counterText: '',
            ),
          ),
          const SizedBox(height: 22),
          // v0.5：除五个问题外，再给一个选填区，让用户自己补充画像
          Row(
            children: [
              const Icon(Icons.person_outline_rounded, size: 17, color: AppColors.brand),
              const SizedBox(width: 6),
              const Text('再多告诉我一点', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(width: 6),
              Text('选填 · 会一起用来挑文章', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('职位 / 现状 / 期望 / 正在做的项目，写得越具体，推荐越贴近你的处境。现在不填，之后也能在「设置 → 我的画像」里补。', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint, height: 1.5)),
          const SizedBox(height: 12),
          TextField(controller: _roleCtrl, decoration: const InputDecoration(labelText: '当前职位 / 身份', hintText: '例如：产品经理 / 在校学生 / 自由职业')),
          const SizedBox(height: 10),
          TextField(controller: _situationCtrl, maxLines: 2, minLines: 1, decoration: const InputDecoration(labelText: '目前在做的事 / 处境', hintText: '例如：刚接手一个项目，在补数据分析的短板')),
          const SizedBox(height: 10),
          TextField(controller: _expectationCtrl, decoration: const InputDecoration(labelText: '接下来想达成什么（期望）', hintText: '例如：半年内做出稳定副业收入 / 明年转行')),
          const SizedBox(height: 10),
          TextField(controller: _projectsCtrl, maxLines: 2, minLines: 1, decoration: const InputDecoration(labelText: '正在做的工作 / 项目（选填）', hintText: '例如：在做公司数据看板；业余写公众号')),
        ];
      case 2:
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kDislikeOptions.map((s) {
              final selected = _dislikes.contains(s);
              return FilterChip(
                label: Text(s),
                selected: selected,
                showCheckmark: false,
                avatar: selected ? const Icon(Icons.block_rounded, size: 15, color: AppColors.brand) : null,
                onSelected: (_) => setState(() => selected ? _dislikes.remove(s) : _dislikes.add(s)),
              );
            }).toList(),
          ),
        ];
      case 3:
        final items = [
          (DepthTag.news, '快讯', '1 分钟内能看完，快速知道发生了什么'),
          (DepthTag.analysis, '解读', '3–5 分钟，讲清楚来龙去脉与影响'),
          (DepthTag.longform, '长文', '8 分钟以上，系统、深入的完整论述'),
        ];
        return items.map((it) {
          final selected = _depth == it.$1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _depth = it.$1),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: selected ? AppColors.brandSoft : AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? AppColors.brand : AppColors.line, width: selected ? 1.4 : 0.8),
                ),
                child: Row(
                  children: [
                    Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? AppColors.brand : AppColors.inkFaint),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(it.$2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          const SizedBox(height: 3),
                          Text(it.$3, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList();
      default:
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kKnownDomainOptions.map((s) {
              final selected = _known.contains(s);
              return FilterChip(
                label: Text(s),
                selected: selected,
                showCheckmark: false,
                avatar: selected ? const Icon(Icons.check_rounded, size: 16, color: AppColors.brand) : null,
                onSelected: (_) {
                  setState(() {
                    if (selected) {
                      _known.remove(s);
                    } else if (_known.length < 3) {
                      _known.add(s);
                    } else {
                      showAppSnack(context, '最多选 3 个已有基础的领域');
                    }
                  });
                },
              );
            }).toList(),
          ),
        ];
    }
  }

  Widget _bottomBar({required String label, required VoidCallback onNext, bool enabled = true, bool showBack = false}) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
        child: Row(
          children: [
            if (showBack) ...[
              OutlinedButton(
                onPressed: () => _go(_page - 1),
                style: OutlinedButton.styleFrom(minimumSize: const Size(88, 52)),
                child: const Text('上一步'),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(
                onPressed: enabled ? onNext : null,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                child: Text(label),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 02 首次订阅建议
  // ---------------------------------------------------------------------------

  Widget _buildSubscriptionPage() {
    final categories = <String, List<FeedPreset>>{};
    for (final p in kFeedPresets) {
      categories.putIfAbsent(p.category, () => []).add(p);
    }
    final selectedCount = _presetUrls.length + _customUrls.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('STEP 2 / 3', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.brand, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Text('挑几个你愿意读的信源', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text('只消费你主动订阅的公开信源。不知道选什么？可以直接下一步——我们会自动内置 ${kBuiltinFeeds.length} 个精选信源（覆盖综合新闻、财经、商业科技、科普、文化、健康、教育、心理等），之后在「订阅管理」随时增删。', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: [
                  if (_subscribeError != null) ...[
                    NoticeBar.warn(_subscribeError!),
                    const SizedBox(height: 12),
                  ],
                  for (final entry in categories.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 8),
                      child: Text(entry.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                    ),
                    ...entry.value.map((p) {
                      final selected = _presetUrls.contains(p.url);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SoftCard(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          color: selected ? AppColors.brandSoft : AppColors.card,
                          border: Border.all(color: selected ? AppColors.brand : AppColors.line, width: selected ? 1.2 : 0.8),
                          onTap: () => setState(() => selected ? _presetUrls.remove(p.url) : _presetUrls.add(p.url)),
                          child: Row(
                            children: [
                              Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, size: 22, color: selected ? AppColors.brand : AppColors.inkFaint),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                                    const SizedBox(height: 2),
                                    Text(p.note, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 8),
                  const Text('自己添加 RSS / Atom 地址', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customUrlCtrl,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: const InputDecoration(hintText: 'https://example.com/feed', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          final url = FeedService.normalizeUrl(_customUrlCtrl.text);
                          if (url.isEmpty) {
                            showAppSnack(context, '请输入有效的 http/https 地址', error: true);
                            return;
                          }
                          if (_presetUrls.contains(url) || _customUrls.contains(url)) {
                            showAppSnack(context, '这个地址已经选过了');
                            return;
                          }
                          setState(() {
                            _customUrls.add(url);
                            _customUrlCtrl.clear();
                          });
                        },
                        child: const Text('添加'),
                      ),
                    ],
                  ),
                  if (_customUrls.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _customUrls.map((u) {
                        return InputChip(
                          label: Text(u, overflow: TextOverflow.ellipsis),
                          onDeleted: () => setState(() => _customUrls.remove(u)),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        OutlinedButton(onPressed: () => _go(4), style: OutlinedButton.styleFrom(minimumSize: const Size(88, 52)), child: const Text('上一步')),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _subscribeSelectedAndNext,
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                            child: Text(selectedCount == 0 ? '下一步（用内置默认信源）' : '订阅所选 $selectedCount 个并继续'),
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => _go(6),
                      child: const Text('先不订阅，使用内置默认信源', style: TextStyle(color: AppColors.inkFaint)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 03 配置 AI（BYOK，可跳过）
  // ---------------------------------------------------------------------------

  Widget _buildAiPage() {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                children: [
                  const Text('STEP 3 / 3', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.brand, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Text('接入你的 AI（可跳过）', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text('配置后开启 11 项 AI 能力：领域标注、摘要、引用真实行为的推荐理由、桥接卡、前置概念卡、三句话速览、「和这篇聊聊」文章问答、划词解释、一键生成笔记、周度成长时刻、每日简报。\n不配置也能用：内置默认信源 + 离线规则引擎会负责挑文章、写理由、记水位，桥接卡与概念卡自动改用离线规则模板。\nBYOK：用你自己的 OpenAI 兼容接口，密钥只存在本机系统安全存储里；本应用没有自建服务器。', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5)),
                  const SizedBox(height: 16),
                  const Text('常用服务（点一下自动填入地址与模型名）', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kProviderPresets.map((p) => ActionChip(label: Text(p.label), onPressed: () => _applyPreset(p))).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(controller: _baseUrlCtrl, keyboardType: TextInputType.url, autocorrect: false, decoration: const InputDecoration(labelText: 'Base URL', hintText: 'https://api.deepseek.com/v1')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: _obscureKey,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: 'sk-…（仅保存在本机安全存储）',
                      suffixIcon: IconButton(icon: Icon(_obscureKey ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => _obscureKey = !_obscureKey)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _modelCtrl, autocorrect: false, decoration: const InputDecoration(labelText: '模型名', hintText: 'deepseek-chat / qwen-plus …')),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const SizedBox(width: 84, child: Text('温度', style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft))),
                      Expanded(child: Slider(value: _temperature, min: 0, max: 1, divisions: 10, label: _temperature.toStringAsFixed(1), onChanged: (v) => setState(() => _temperature = v))),
                      SizedBox(width: 34, child: Text(_temperature.toStringAsFixed(1), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
                    ],
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 84, child: Text('超时上限', style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft))),
                      Expanded(child: Slider(value: _timeoutSec, min: 5, max: 60, divisions: 11, label: '${_timeoutSec.round()} 秒', onChanged: (v) => setState(() => _timeoutSec = v))),
                      SizedBox(width: 44, child: Text('${_timeoutSec.round()}s', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
                    ],
                  ),
                  if (_aiMessage != null) ...[
                    const SizedBox(height: 8),
                    _aiMessageOk ? NoticeBar.brand(_aiMessage!, icon: Icons.check_circle_outline_rounded) : NoticeBar.warn(_aiMessage!),
                  ],
                  const SizedBox(height: 8),
                  const Text('连接测试只发送一个极小的探测请求，不携带正文或任何个人数据。', style: TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        OutlinedButton(onPressed: () => _go(5), style: OutlinedButton.styleFrom(minimumSize: const Size(88, 52)), child: const Text('上一步')),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _testing ? null : _testAndContinue,
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                            child: _testing
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                                : const Text('测试连接并继续'),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _testing ? null : _saveWithoutTest,
                          child: const Text('先保存，稍后测试'),
                        ),
                        const Text('·', style: TextStyle(color: AppColors.inkFaint)),
                        TextButton(
                          onPressed: _testing ? null : () => _go(7).then((_) => _startBuilding()),
                          child: const Text('跳过，先用纯 RSS 模式', style: TextStyle(color: AppColors.inkSoft)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 生成首条流
  // ---------------------------------------------------------------------------

  Widget _buildBuildingPage() {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 22),
              Text('正在为你准备今日流', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('全部在你本机完成；未配置 AI 时自动走纯 RSS 模式。', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5)),
              const SizedBox(height: 28),
              ...List.generate(_steps.length, (i) {
                final s = _steps[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: s.state == 2
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.brand, size: 24)
                            : s.state == 1
                                ? const Padding(padding: EdgeInsets.all(3), child: CircularProgressIndicator(strokeWidth: 2.2))
                                : const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.line, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title, style: TextStyle(fontSize: 15.5, fontWeight: s.state == 0 ? FontWeight.w400 : FontWeight.w600, color: s.state == 0 ? AppColors.inkFaint : AppColors.ink)),
                            if (s.detail.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(s.detail, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (_buildDetail.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(_buildDetail, style: const TextStyle(fontSize: 12.5, color: AppColors.brand)),
              ],
              const Spacer(),
              if (_buildFailed)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await _profile.finishOnboarding();
                    },
                    child: const Text('先进入应用'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}