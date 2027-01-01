import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../services/ai_client.dart';
import '../../services/ai_task_service.dart';
import '../../services/ai_usage_service.dart';
import '../widgets/common.dart';

/// 10a AI 配置（BYOK）
class AiConfigPage extends ConsumerStatefulWidget {
  const AiConfigPage({super.key});

  @override
  ConsumerState<AiConfigPage> createState() => _AiConfigPageState();
}

class _AiConfigPageState extends ConsumerState<AiConfigPage> {
  final _baseUrlCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _tempCtrl = TextEditingController(text: RuleConstants.defaultTemperature.toString());
  final _timeoutCtrl = TextEditingController(text: RuleConstants.defaultTimeoutMs.toString());
  // v0.6.0 F10：AI 用量与本地费用估算
  final _priceInCtrl = TextEditingController();
  final _priceOutCtrl = TextEditingController();
  // v0.6.1 G1：每日 token 上限（可选，本地护栏）
  final _limitCtrl = TextEditingController();
  AiUsageSummary? _usage;

  bool _loaded = false;
  bool _hasStoredKey = false;
  bool _obscure = true;
  bool _saving = false;
  bool _testing = false;
  int? _presetIndex;
  AiTestResult? _testResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final svc = ref.read(appServicesProvider);
    final cfg = await svc.ai.getConfig();
    final status = await svc.ai.runtimeStatus();
    final usage = await svc.aiUsage.summary();
    final pIn = await svc.aiUsage.priceIn();
    final pOut = await svc.aiUsage.priceOut();
    final limit = await svc.aiUsage.dailyTokenLimit();
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _hasStoredKey = status.hasKey;
      _usage = usage;
      if (limit > 0) _limitCtrl.text = '$limit';
      if (pIn != null) _priceInCtrl.text = pIn.toString();
      if (pOut != null) _priceOutCtrl.text = pOut.toString();
      if (cfg != null) {
        _baseUrlCtrl.text = cfg.baseUrl;
        _modelCtrl.text = cfg.model;
        _tempCtrl.text = cfg.temperature.toString();
        _timeoutCtrl.text = cfg.timeoutMs.toString();
        final idx = kProviderPresets.indexWhere((p) => cfg.baseUrl.startsWith(p.baseUrl));
        _presetIndex = idx >= 0 ? idx : null;
      } else {
        _presetIndex = 0;
        _baseUrlCtrl.text = kProviderPresets.first.baseUrl;
        _modelCtrl.text = kProviderPresets.first.modelHint;
      }
    });
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _keyCtrl.dispose();
    _modelCtrl.dispose();
    _tempCtrl.dispose();
    _timeoutCtrl.dispose();
    _priceInCtrl.dispose();
    _priceOutCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  double get _temperature => double.tryParse(_tempCtrl.text.trim()) ?? RuleConstants.defaultTemperature;
  int get _timeoutMs => int.tryParse(_timeoutCtrl.text.trim()) ?? RuleConstants.defaultTimeoutMs;

  Future<void> _save({required bool test}) async {
    FocusScope.of(context).unfocus();
    final svc = ref.read(appServicesProvider);
    setState(() {
      if (test) {
        _testing = true;
      } else {
        _saving = true;
      }
      _testResult = null;
    });
    try {
      if (test) {
        final r = await svc.ai.saveAndTest(
          baseUrl: _baseUrlCtrl.text,
          apiKey: _keyCtrl.text,
          model: _modelCtrl.text,
          temperature: _temperature,
          timeoutMs: _timeoutMs,
        );
        if (!mounted) return;
        setState(() {
          _testing = false;
          _testResult = r;
          if (r.ok) _hasStoredKey = true;
        });
        ref.invalidate(aiStatusProvider);
        if (r.ok) {
          _keyCtrl.clear();
          showAppSnack(context, '配置已保存，连接成功（${r.latencyMs}ms）');
        } else {
          showAppSnack(context, '配置已保存，但连接测试未通过', error: true);
        }
      } else {
        await svc.ai.saveConfig(
          baseUrl: _baseUrlCtrl.text,
          apiKey: _keyCtrl.text,
          model: _modelCtrl.text,
          temperature: _temperature,
          timeoutMs: _timeoutMs,
        );
        if (!mounted) return;
        setState(() {
          _saving = false;
          _hasStoredKey = true;
        });
        _keyCtrl.clear();
        ref.invalidate(aiStatusProvider);
        showAppSnack(context, 'AI 配置已保存');
      }
    } on AiConfigException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _testing = false;
      });
      showAppSnack(context, e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _testing = false;
      });
      showAppSnack(context, '保存失败：$e', error: true);
    }
  }

  Future<void> _closeBreaker() async {
    if (_testing) return;
    // v0.5.1：解除熔断前必须做一次真实连接测试，成功才恢复（规格 §6.3）。
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final r = await ref.read(appServicesProvider).ai.testBeforeCloseBreaker();
    ref.invalidate(aiStatusProvider);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = r;
    });
    if (r.ok) {
      showAppSnack(context, '连接测试通过，已解除熔断（${r.latencyMs}ms）');
    } else {
      showAppSnack(context, '连接测试未通过，熔断保持：${r.message}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(aiStatusProvider).value;
    final busy = _saving || _testing;

    return Scaffold(
      appBar: AppBar(title: const Text('AI 配置')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                NoticeBar.brand(
                  'AI 是可选配角：只负责标注领域、写一句推荐理由、搭桥接卡 / 概念卡。不配置也能正常用——所有能力会自动退回纯规则模式。',
                ),
                if (status != null && status.breakerOpen) ...[
                  const SizedBox(height: 10),
                  NoticeBar.warn(
                    _testing
                        ? '正在用已保存的配置做连接测试，通过后自动解除熔断…'
                        : 'AI 已因连续失败自动熔断（${status.breakerCauseLabel}），当前处于规则模式。检查网络与 Key 后，点「解除熔断」会先做一次真实连接测试，通过才会恢复；也可以直接重新「保存并测试」。',
                    actionLabel: _testing ? '测试中…' : '解除熔断',
                    onAction: _testing ? null : _closeBreaker,
                  ),
                ],
                const SizedBox(height: 16),
                const SectionTitle('服务商预设', subtitle: '点一下自动填入 Base URL 与示例模型，仍可手动修改'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < kProviderPresets.length; i++)
                      ChoiceChip(
                        label: Text(kProviderPresets[i].label),
                        selected: _presetIndex == i,
                        selectedColor: AppColors.brandSoft,
                        onSelected: (_) {
                          setState(() {
                            _presetIndex = i;
                            _baseUrlCtrl.text = kProviderPresets[i].baseUrl;
                            _modelCtrl.text = kProviderPresets[i].modelHint;
                          });
                        },
                      ),
                    ChoiceChip(
                      label: const Text('自定义'),
                      selected: _presetIndex == -1,
                      selectedColor: AppColors.brandSoft,
                      onSelected: (_) => setState(() => _presetIndex = -1),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _baseUrlCtrl,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Base URL（OpenAI 兼容接口）', hintText: 'https://api.deepseek.com/v1'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _keyCtrl,
                  obscureText: _obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'API Key',
                    hintText: _hasStoredKey ? '已保存（留空表示不修改）' : 'sk-…',
                    helperText: '仅保存在本机系统安全存储（Keystore），不会同步或上传',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _modelCtrl,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: '模型名称', hintText: 'deepseek-chat'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tempCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: '温度（0–2）', helperText: '越低越稳定，默认 0.3'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _timeoutCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '超时（毫秒）', helperText: '默认 15000'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : () => _save(test: false),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                        child: _saving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('仅保存'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: busy ? null : () => _save(test: true),
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                        icon: _testing
                            ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.wifi_tethering_rounded, size: 19),
                        label: Text(_testing ? '正在测试连接…' : '保存并测试连接'),
                      ),
                    ),
                  ],
                ),
                if (_testResult != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _testResult!.ok ? const Color(0xFFEAF4EF) : const Color(0xFFFBEDEA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _testResult!.ok ? const Color(0xFFBFDCCE) : const Color(0xFFF0C9C2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_testResult!.ok ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 20, color: _testResult!.ok ? AppColors.brand : AppColors.danger),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_testResult!.ok ? '连接成功 · ${_testResult!.latencyMs}ms' : '连接失败${_testResult!.error == null ? '' : '（${_testResult!.error!.label}）'}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _testResult!.ok ? AppColors.brand : AppColors.danger)),
                              if (_testResult!.message.trim().isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(_testResult!.message, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5)),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (status != null) ...[
                  const SizedBox(height: 18),
                  SoftCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('当前状态', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        _statusRow('AI 运行态', status.aiActive ? '可用' : (status.breakerOpen ? '熔断中（规则模式）' : (status.pureRss ? '纯 RSS 模式' : '未启用'))),
                        _statusRow('密钥', status.hasKey ? '已保存' : '未保存'),
                        _statusRow('纯 RSS 模式', status.pureRss ? '开启' : '关闭'),
                        if (status.breakerOpenedAt != null) _statusRow('熔断开始于', '${fullTime(status.breakerOpenedAt!)}（${status.breakerCauseLabel}）'),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _buildUsageCard(),
              ],
            ),
    );
  }

  Widget _buildUsageCard() {
    final u = _usage;
    final priceIn = parsePricePerMillion(_priceInCtrl.text);
    final priceOut = parsePricePerMillion(_priceOutCtrl.text);
    final cost = u == null
        ? null
        : estimateAiCost(tokensIn: u.tokensIn, tokensOut: u.tokensOut, priceInPerMillion: priceIn, priceOutPerMillion: priceOut);
    final monthCost = u == null
        ? null
        : estimateAiCost(tokensIn: u.monthTokensIn, tokensOut: u.monthTokensOut, priceInPerMillion: priceIn, priceOutPerMillion: priceOut);
    final cacheSavedCost = u == null ? null : estimateAiCacheSavings(cacheSavedTokens: u.cacheSavedTokens, priceInPerMillion: priceIn);
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, size: 18, color: AppColors.brand),
              const SizedBox(width: 6),
              const Text('AI 用量', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const Spacer(),
              const Pill(text: '仅本机统计', fg: AppColors.inkSoft, bg: Color(0xFFEFEBE1), fontSize: 11),
            ],
          ),
          const SizedBox(height: 10),
          if (u == null)
            const Text('正在统计本机 AI 调用记录…', style: TextStyle(fontSize: 12.5, color: AppColors.inkFaint))
          else ...[
            Text(
              '总调用 ${u.totalCalls} 次（成功 ${u.succeededCalls} · 失败 ${u.failedCalls}）',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.45),
            ),
            const SizedBox(height: 4),
            Text(
              '累计输入 ${_formatInt(u.tokensIn)} tokens · 输出 ${_formatInt(u.tokensOut)} tokens',
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.45),
            ),
            if (u.byType.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in u.byType.entries)
                    Pill(text: '${e.key} ×${e.value}', fg: AppColors.brand, bg: AppColors.brandSoft, fontSize: 11),
                ],
              ),
            ],
            const SizedBox(height: 12),
            const Text('近 7 天调用趋势', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
            const SizedBox(height: 6),
            _usageTrend(u),
            if (u.totalCalls == 0)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('还没有 AI 调用记录：配置并实际使用 AI 功能后，这里会按次累计（只存在本机）。', style: TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5)),
              ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          const Text('费用估算（按服务商定价自填，仅本机计算）', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
          const SizedBox(height: 8),
          TextField(
            controller: _priceInCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '每百万 token 单价（输入）',
              hintText: '例如 2（单位：元）',
              isDense: true,
            ),
            onChanged: (_) async {
              await ref.read(appServicesProvider).aiUsage.setPriceIn(_priceInCtrl.text);
              if (mounted) setState(() {});
            },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _priceOutCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '每百万 token 单价（输出）',
              hintText: '例如 8（单位：元）',
              isDense: true,
            ),
            onChanged: (_) async {
              await ref.read(appServicesProvider).aiUsage.setPriceOut(_priceOutCtrl.text);
              if (mounted) setState(() {});
            },
          ),
          const SizedBox(height: 8),
          if (u != null && cost != null)
            Text(
              '估算花费约 ¥${cost.toStringAsFixed(4)}（估算，以服务商账单为准）',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.brand, height: 1.45),
            )
          else
            const Text('单价留空时不显示金额；填写后按本机记录的 token 估算，不联网查询价格。', style: TextStyle(fontSize: 11.5, color: AppColors.inkFaint, height: 1.5)),
          if (u != null && monthCost != null) ...[
            const SizedBox(height: 4),
            Text(
              '本月估算花费约 ¥${monthCost.toStringAsFixed(4)}（本月 ${u.monthCalls} 次 · 输入 ${_formatInt(u.monthTokensIn)} / 输出 ${_formatInt(u.monthTokensOut)} tokens；估算，以服务商账单为准）',
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          const Text('缓存与每日护栏（v0.6.1 · 全部本机计算）', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
          const SizedBox(height: 6),
          Text(
            u == null
                ? '缓存命中统计加载中…'
                : '缓存命中 ${u.cacheHits} 次 · 命中率 ${u.cacheHitRate == null ? '—' : '${(u.cacheHitRate! * 100).round()}%'} · 估算省下 ${_formatInt(u.cacheSavedTokens)} tokens',
            style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5),
          ),
          if (u != null && cacheSavedCost != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '缓存命中累计省下约 ${u.cacheHits} 次调用 / 估算金额 ¥${cacheSavedCost.toStringAsFixed(4)}（估算，以服务商账单为准）',
                style: const TextStyle(fontSize: 12, color: AppColors.brand, height: 1.5, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            '今日已用约 ${_formatInt(u?.todayTokens ?? 0)} tokens${(_limitCtrl.text.trim().isNotEmpty && int.tryParse(_limitCtrl.text.trim()) != null) ? ' / 上限 ${_formatInt(int.parse(_limitCtrl.text.trim()))}' : '（未设上限）'}',
            style: const TextStyle(fontSize: 12, color: AppColors.inkFaint, height: 1.5),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _limitCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '每日 token 上限（可选，留空 = 不限）',
              hintText: '例如 50000；到达后当天暂停 AI 调用，不报错',
              isDense: true,
            ),
            onChanged: (_) async {
              await ref.read(appServicesProvider).aiUsage.setDailyTokenLimit(_limitCtrl.text);
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
    );
  }

  Widget _usageTrend(AiUsageSummary u) {
    final maxV = u.maxDailyCalls == 0 ? 1 : u.maxDailyCalls;
    return SizedBox(
      height: 72,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < u.dailyCalls.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${u.dailyCalls[i]}', style: const TextStyle(fontSize: 10, color: AppColors.inkFaint)),
                    const SizedBox(height: 2),
                    Container(
                      height: 4 + 24 * (u.dailyCalls[i] / maxV),
                      decoration: BoxDecoration(
                        color: u.dailyCalls[i] > 0 ? AppColors.brand : AppColors.line,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text('${u.days[i].month}/${u.days[i].day}', style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _formatInt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  Widget _statusRow(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 96, child: Text(k, style: const TextStyle(fontSize: 13, color: AppColors.inkFaint))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 13, color: AppColors.ink, fontWeight: FontWeight.w500))),
          ],
        ),
      );
}