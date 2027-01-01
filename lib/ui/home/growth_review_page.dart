import 'package:flutter/material.dart';

import '../home/analytics_page.dart';
import '../weekly/weekly_review_page.dart';
import '../route/growth_page.dart';

/// v0.6.1 G6：成长回顾（合并「本地统计」与「每周回顾」两个页签，入口放今日流顶部）
class GrowthReviewPage extends StatelessWidget {
  const GrowthReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('成长回顾'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: '本地统计'),
              Tab(text: '每周回顾'),
              Tab(text: '成长证据册'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AnalyticsPage(embedded: true),
            WeeklyReviewPage(embedded: true),
            GrowthPage(embedded: true),
          ],
        ),
      ),
    );
  }
}
