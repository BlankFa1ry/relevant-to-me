import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../services/app_services.dart';
import '../home/map_page.dart';
import '../home/notes_page.dart';
import '../home/settings_page.dart';
import '../home/today_page.dart';
import '../route/book_reader_page.dart';

/// 主导航：今日流 / 书架 / 知识地图 / 沉淀 / 设置
/// v0.4：首启抓取、自动更新检查、定时器都挪到这里（ConsumerStatefulWidget），
/// 也就是「问卷填完 / 跳过之后」才启动 —— 保证抓取与精选生成一定用的是用户真实的画像。
class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key});

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell> {
  int _index = 0;
  AppServices? _svc;
  late final List<Widget> _pages = const [
    TodayPage(),
    BookshelfPage(),
    MapPage(),
    NotesPage(),
    SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // 已有订阅 / 已写入内置源时，ensureDefaultsSeeded 是空操作（或接上引导页已启动的那次抓取）
      unawaited(_svc!.ensureDefaultsSeeded());
      unawaited(_svc!.maybeAutoRefresh());
      _svc!.startAutoRefreshWatcher();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_svc == null) {
      _svc = ref.read(appServicesProvider);
      _svc!.rootTab.addListener(_onRootTabChanged);
      _index = _svc!.rootTab.value;
    }
  }

  void _onRootTabChanged() {
    final i = _svc?.rootTab.value ?? 0;
    if (mounted && i != _index) setState(() => _index = i);
  }

  @override
  void dispose() {
    _svc?.rootTab.removeListener(_onRootTabChanged);
    _svc?.stopAutoRefreshWatcher();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) {
          _svc?.rootTab.value = 0;
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE4DFD3), width: 0.8))),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) {
              _svc?.rootTab.value = i;
              setState(() => _index = i);
            },
            destinations: const [
              NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), selectedIcon: Icon(Icons.wb_sunny_rounded), label: '今日'),
              NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories_rounded), label: '书架'),
              NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map_rounded), label: '地图'),
              NavigationDestination(icon: Icon(Icons.bookmark_border_rounded), selectedIcon: Icon(Icons.bookmark_rounded), label: '沉淀'),
              NavigationDestination(icon: Icon(Icons.tune_rounded), selectedIcon: Icon(Icons.tune_rounded), label: '设置'),
            ],
          ),
        ),
      ),
    );
  }
}