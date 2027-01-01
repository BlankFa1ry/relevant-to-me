import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../providers.dart';
import '../services/app_services.dart';
import 'home/root_shell.dart';
import 'onboarding/onboarding_flow.dart';

class RelevanceApp extends StatelessWidget {
  const RelevanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RootGate(),
    );
  }
}

/// 根闸门：冷启动未完成 → 引导流程；已完成 → 主框架
class RootGate extends ConsumerStatefulWidget {
  const RootGate({super.key});

  @override
  ConsumerState<RootGate> createState() => _RootGateState();
}

class _RootGateState extends ConsumerState<RootGate> with WidgetsBindingObserver {
  bool _loggedOpen = false;
  bool _onboardingDone = false;
  AppServices? _services;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_loggedOpen) return;
      _loggedOpen = true;
      final svc = ref.read(appServicesProvider);
      _services = svc;
      await svc.analytics.log('app_open');
      // v0.4 修复：这里**不再**抓取 / 生成精选。
      // 原因：首启时用户还在填问卷，这时用「空画像」去抓取、生成今日流并标记已读，
      // 会抢在问卷填完之前把精选定死，导致「填完问卷后今日流和画像没有任何联系」。
      // 现在首启抓取与自动更新统一交给 RootShell（只有完成 / 跳过问卷进入主框架后才会启动）。
      try {
        await svc.cooldown.processActivations();
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _onboardingDone) {
      final svc = _services;
      if (svc != null) unawaited(svc.maybeAutoRefresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    return state.when(
      loading: () => const _SplashScreen(),
      error: (e, _) => Scaffold(
        body: Center(child: Padding(padding: const EdgeInsets.all(32), child: Text('启动失败：$e'))),
      ),
      data: (kv) {
        final done = kv[StateKeys.onboardingDone] == '1';
        _onboardingDone = done;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: done ? const RootShell(key: ValueKey('shell')) : const OnboardingFlow(key: ValueKey('onboarding')),
        );
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 38),
            ),
            const SizedBox(height: 20),
            Text(kAppName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(kAppTagline, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 28),
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
          ],
        ),
      ),
    );
  }
}