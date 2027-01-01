# 更新日志

本项目遵循 [语义化版本](https://semver.org/lang/zh-CN/)。

## [0.8.1] - 2027-01-01

主题：**V0.8.1 今日流首屏减负 —— 工具入口收进「···」，路线 / 复习 / 简报 / 上手卡合并为可展开的「今日安排」**。版本 `kAppVersion='0.8.1'`，`pubspec version: 0.8.1+17`；数据库 `schemaVersion=4`，共 **21 张表**（结构未变）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.8.0 / v0.7.4 / v0.7.3 / v0.7.2 / v0.7.1 / v0.7.0 / v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送或遥测；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与双向校准未放宽。

### 改动
- **顶栏只留搜索 + 「···」**：`today_page.dart` 去掉今日流首屏的四格工具条 `_topShortcuts()`；搜索改为顶栏放大镜（`today-search`）；成长回顾、冷却池、稍后再读和刷新今日流收进右上角 `PopupMenuButton`（`today-more-menu`）；「存文章」保留原入口。加载页 `_TodayLoading` 不再渲染工具条。
- **新增「今日安排」折叠条**（`today-agenda-bar`）：默认只占一行，左侧 `today-agenda-toggle` 负责展开/收起，行内仍保留一键直达的路线入口（无路线 `today-path-entry`「生成我的 7 天路线」，有路线 `today-path-progress`「路线 done/total」）和到期复习入口（仅 `due > 0` 时显示 `today-review-entry`「复习 N 张」）。点开后才显示路线进度卡、复习卡、书架导入提示、3 步上手卡、跳过问卷提示、AI 状态提示与 AI 今日简报。
- **新手指引不被藏掉**：仍有未关闭的 3 步上手卡时「今日安排」自动展开；关掉上手卡或已有路线后自动收起，用户手动展开/收起后按用户选择保持。`_firstPickKey` 与上手卡第②步滚动定位不变。
- **今日签与首读 Hero 压薄**：`delight.dart` 的 `DailyOracleCard` 收紧内边距、印章尺寸与字号（签语最多两行，仍可换签）；`_HeroPickCard` 收紧标题字号/行数、内边距、理由条与按钮高度（「开始读这篇」+ 稍后 / 不感兴趣保留）。
- **「继续读」直达**：首读下方不再隔着工具条和三张卡，直接出现「继续读 · 还有 N 篇」与列表；去掉重复的「更多今日精选」小标题和「带相关理由」提示，改为右侧显示「已读 x / y」。
- **顺手文案同步**：稍后再读相关提示改为「右上角「···」→「稍后再读」」。
- **测试同步**：`v06_feedback_fixes_test.dart` 改为验证顶栏搜索 + 「···」菜单四入口与跳转；`v08_delight_test.dart` 验证今日流默认收起「今日安排」、路线入口仍常驻、点开后显示路线 / 复习详情；`v07_u_test.dart` 验证无到期复习时不硬凑复习数字、点开后显示路线进度与复习入口；`v074_flicker_test.dart` 展开「今日安排」后再核对 AI 陪读文案；`route_entry_smoke_test.dart` 继续验证关闭上手卡且无路线时仍可一键进入路线页。
- **文档与口径同步**：`README` / `docs/README` / `exports/README` / `CHANGELOG` / `docs/CHANGELOG` / `exports/CHANGELOG` / `docs/验收对照.md` / `PRIVACY.md` / `SECURITY.md` / Issue 模板统一 0.8.1、267 例测试与 76 条 info；下载链接与校验值切换到 v0.8.1。

### 验证
- `flutter analyze --no-pub`：**0 error / 0 warning**（76 条 info，均为既有风格 / 弃用提示）。
- `flutter test --no-pub`：**267 通过 / 0 失败**（未删除旧测试；按新布局重写入口断言并保留全部回归口径，版本断言同步到 `0.8.1`）。
- `flutter build apk --release --no-pub` 成功，产物 `exports/relevant-to-me-0.8.1-android-release.apk`（141,430,053 字节；APK SHA-256 `C2BF32D1C1441B630D9083CDD9920878D55243E9170FC2C44C6655873195A883`）；`apksigner verify --print-certs` 证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，`aapt dump badging` 确认 versionName `0.8.1` / versionCode `17`，可直接覆盖安装。用户已真机体验预览版并确认「这版没有问题」；真实 AI 端点、相册 / 分享、WebView、书架文件选择、TTS 等系统交互项仍标「待实测」。

## [0.8.0] - 2027-01-01

主题：**V0.8.0 趣味化与阅读仪式升级 —— 每日阅读签、今日首读、水位地形图、自动书封、7 天小径与完成仪式**。版本 `kAppVersion='0.8.0'`，`pubspec version: 0.8.0+16`；数据库 `schemaVersion=4`，共 **21 张表**（结构未变）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.7.4 / v0.7.3 / v0.7.2 / v0.7.1 / v0.7.0 / v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送或遥测；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与双向校准未放宽。**真机安装与全新界面观感标「待实测」。**

### 新增与改动
- **每日阅读签**：新增 `lib/ui/widgets/delight.dart`，内置 12 条「宜 / 忌 + 签面 + 签语 + 今日小建议」，`dailyOracleFor(date, shift)` 按日期确定性取签；`DailyOracleCard` 采用票根 + 印章样式，右侧「换一签」带轻触感与 220ms 切换动画。今日流顶部（含有空态）都先看到今日签。
- **今日首读 Hero**：`today_page.dart` 首屏重排为「每日阅读签 → 今日首读 Hero → 紧凑工具行 → 路线卡 → 复习卡 → 其余精选」；原 4 个等高工具方块改为一行轻量图标入口（保留 搜索 / 成长回顾 / 冷却池 / 稍后再读 文本）；`_HeroPickCard` 用暖纸渐变、巨号淡「01」、橙色「今日首读」标、21.5px 标题与推荐理由引用条，底部「开始读这篇」+ 稍后 / 不感兴趣；全部读完显示庆祝 Hero；其余精选卡增加 01/02 序号。保留 `_firstPickKey` 让上手卡第②步滚动继续有效。
- **知识地图水位地形图**：头卡改为墨绿水波渐变 + `_WaterWavePainter` 纹理，原大段规则说明收进 `?`（`map-water-info`）弹窗；新增 `_WaterTerraceCard`（`water-terrace-card`）按 Lv.5→Lv.0 画水位地形图；领域卡增加水位色圆角首字徽章。
- **自动书封**：`book_reader_page.dart` 新增 `_BookCover`（58×84，6 套纸感渐变按书名 hash 选色，书脊、书名前两字、在读 / 读完 / 格式标签与进度），书架卡片改为「书封 + 信息列」；顶部说明精简。
- **7 天路线小径与完成仪式**：`path_page.dart` 新增 `_dayTrail`（`path-day-trail`，7 个可点节点 `path-day-node-$day`，点击滚动到对应天），文案改为更轻松的「每天走一小格，不赶路」；`showCelebrationDialog` 一次性入场动画（不循环），按场景显示通关 / 水位涨一格 / 答对 / 明天再见 / 点亮一步，通关弹层可跳成果卡。
- **复习页正向反馈与不闪屏**：`review_page.dart` 改为本地队列状态加载，答题后不再全屏转圈；答错卡片保留在「刚答错 · 明天再练」区并展示正确答案、解析与「加回当前路线再练一次」；连对 2 次内化时弹完成仪式。
- **顺手修复高优审计项**：A01 导入备份后删除本机 Keystore 的 API Key；A02 删除订阅时清理未完成路线文章步骤（`feed_service.dart`）；A04 详情页读完返回路线不再误报「没读完」（`path_service.dart` 新增 `pathViewById` / `isStepDone` / `completionOfStep`，`path_page.dart` 幂等同步）；A05 最后一步完成后「通关」弹层可达；A07 复习答错解析可见且不闪屏。
- **新增测试**：`test/v08_delight_test.dart` 7 例（每日签确定性与换签、每日签组件、今日流 Hero + 紧凑工具入口、地图水位地形图、路线幂等回执、删订阅清路线步骤、复习答错解析常驻且无转圈）。
- **文档与口径同步**：`README` / `docs/README` / `exports/README` / `CHANGELOG` / `docs/CHANGELOG` / `exports/CHANGELOG` / `docs/验收对照.md` / `PRIVACY.md` / `SECURITY.md` / Issue 模板统一 0.8.0、267 例测试与 76 条 info；下载链接与校验值切换到 v0.8.0。

### 验证
- `flutter analyze --no-pub`：**0 error / 0 warning**（76 条 info，均为既有风格 / 弃用提示）。
- `flutter test --no-pub`：**267 通过 / 0 失败**（v0.7.4 基线 260 + v0.8 新增 7 例；版本断言同步到 `0.8.0`）。
- `flutter build apk --release --no-pub` 成功，产物 `exports/relevant-to-me-0.8.0-android-release.apk`（141,413,533 字节；APK SHA-256 `4D23852208CA85BE3BAEC9E2157177DAE7A823377D4D4D0D22C06AEF29446855`）；`apksigner verify --print-certs` 证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，`aapt dump badging` 确认 versionName `0.8.0` / versionCode `16`，可直接覆盖安装。**真机覆盖安装、新界面观感（每日签 / Hero / 水位地形图 / 书封 / 7 天小径 / 完成弹层 / 复习答错解析与完成仪式）及真实 AI 端点等交互项全部「待实测」。**

## [0.7.4] - 2027-01-01

主题：**V0.7.4 修复 AI 陪读循环刷新导致路线页 / 今日流 / 书架闪烁卡顿**。版本 `kAppVersion='0.7.4'`，`pubspec version: 0.7.4+15`；数据库 `schemaVersion=4`，共 **21 张表**（结构未变）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.7.3 / v0.7.2 / v0.7.1 / v0.7.0 / v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送或遥测；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与双向校准未放宽。**真机安装与交互项全部标「待实测」。**

### 修复
- **根因**：`pathCompanionProvider` 监听 `appStateProvider`（`kv.watchAll()`），其内部会调用 AI 陪读；`AiTaskService._executeOutcome` 每次调用成功都无条件把 `breakerConsecutive='0'`、`breakerLastCode=''` 写回 kv；`KeyValueStore.set` 未做同值判断，无意义写入也会触发 `appState` 变更流，于是形成「AI 调用 → 写 kv → appState 发射 → 陪读重算 → 再调 AI」的无限循环；同时 `pathProvider`、`PathPage`、`dueReviewsProvider`、`booksProvider` 都挂载了 `appStateProvider`，导致进入路线页后陪读持续刷新，退回今日流与书架也一起闪烁。
- **`lib/services/key_value.dart`**：`set` 先读现有值，新值与当前值相同则直接返回，不再写库和触发变更流。
- **`lib/services/ai_task_service.dart`**：`_executeOutcome` 成功分支只在熔断字段确实需要复位时写入（`breakerConsecutive` 非空且不为 `'0'` 才置 `'0'`，`breakerLastCode` 非空才清空），避免每次 AI 成功都写无意义 kv。
- **`lib/providers.dart`**：`pathProvider` 去掉 `appStateProvider` 与 `articlesProvider` 监听，只保留 `learningRefreshProvider` 与 `waterLogsProvider`；`pathCompanionProvider` 去掉 `appStateProvider` 与 `waterLogsProvider` 监听，只跟随 `pathProvider.future` 重算。
- **`lib/ui/route/path_page.dart`**：`build` 去掉 `ref.watch(appStateProvider)`，任意 kv 变更不再重建整页；路线增删改仍由显式 invalidate 触发刷新。
- **新增回归测试**：`test/v074_flicker_test.dart` 2 例——同值写入 `KeyValueStore.set` 不触发 `app_state` 变更流；有路线且配置 AI 时今日流陪读只请求 1 次、不循环刷新。
- **文档与口径同步**：`README` / `docs/README` / `exports/README` / `CHANGELOG` / `docs/CHANGELOG` / `exports/CHANGELOG` / `docs/验收对照.md` / `PRIVACY.md` / `SECURITY.md` / Issue 模板与 CI 注释统一 0.7.4、260 例测试与 74 条 info；README 下载与校验值切换到 v0.7.4。

### 验证
- `flutter analyze --no-pub`：**0 error / 0 warning**（74 条 info：原 73 条既有 info + 新增测试文件的 `material.dart` 弃用提示）。
- `flutter test --no-pub`：**260 通过 / 0 失败**（v0.7.3 基线 258 + 新增 `test/v074_flicker_test.dart` 2 例）；定向测试 `flutter test --no-pub test/v074_flicker_test.dart` 为 `+2: All tests passed!`。
- `flutter build apk --release --no-pub` 成功，产物 `exports/relevant-to-me-0.7.4-android-release.apk`（141,216,409 字节；APK SHA-256 `9AFA85D18BB6ECCFFBF0C73789A7CE22A92A635D1666BF72929B9A857FDD5389`）；`apksigner verify --print-certs` 复核证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，与 v0.7.3 / v0.7.2 一致，可直接覆盖安装。**真机安装 / 路线页陪读刷新观感 / 退回今日流与书架是否仍闪烁 / 真实 AI 端点等交互项全部「待实测」。**

## [0.7.3] - 2027-01-01

主题：**V0.7.3 首页路线入口常驻与上手卡滚动定位**。版本 `kAppVersion='0.7.3'`，`pubspec version: 0.7.3+14`；数据库 `schemaVersion=4`，共 **21 张表**（结构未变）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.7.2 / v0.7.1 / v0.7.0 / v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送或遥测；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与双向校准未放宽。**真机安装与交互项全部标「待实测」。**

### 新增与改动
- **首页路线入口常驻**：`today_page.dart` 的路线卡不再只在已有路线时出现——无路线时显示「生成我的 7 天路线」，有路线时显示进度与「已完成 X / Y 步 · 继续路线」；今日精选列表、无订阅空态与今日已读完空态都保留入口，不再依赖 3 步上手卡第③步才能进入 `PathPage`。
- **上手卡第②步滚动定位**：点击「去看今日精选」后先本地收起并持久化上手卡，再在下一帧平滑滚动到第一条今日精选（`Scrollable.ensureVisible`，320ms，`easeOutCubic`，顶部留白 8%）；没有今日精选时给轻提示，不再只弹提示。
- **新增 smoke 测试**：`test/route_entry_smoke_test.dart` 覆盖「关闭上手卡且无路线时仍能进入路线页」，并校验持久化标记为 `1`、常驻入口仍在、点击后进入 `PathPage` 并显示「7 天主题路线」；测试收尾先卸载页面再清理数据库，避免失败时卡住。
- **文档与口径同步**：`README` / `docs/README` / `exports/README` / `CHANGELOG` / `docs/CHANGELOG` / `exports/CHANGELOG` / `docs/验收对照.md` / `PRIVACY.md` / `SECURITY.md` / Issue 模板与 CI 注释统一 0.7.3、258 例测试与 73 条 info；README 下载与校验值切换到 v0.7.3。
- **验证**：`flutter analyze --no-pub` 0 error / 0 warning（73 条 info：原 72 条既有 info + 新增测试文件的 `material.dart` 弃用提示）；`flutter test --no-pub` **258 通过 / 0 失败**（v0.7.2 基线 257 + 新增 `test/route_entry_smoke_test.dart` 1 例）；`flutter build apk --release --no-pub` 成功，产物 `exports/relevant-to-me-0.7.3-android-release.apk`（141216413 字节；APK SHA-256 `970AF115FD97506DFDB938F35367925528015B7C35C558892F79BDA94DA1A109`）；`apksigner verify --print-certs` 复核证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，与 v0.7.2 一致，可直接覆盖安装。**真机安装 / 上手卡滚动观感 / 无路线入口点击等交互项全部「待实测」。**

## [0.7.2] - 2027-01-01

主题：**V0.7.2 提示词防线加固、分享卡重做与本地相册保存（N1→N5）**。版本 `kAppVersion='0.7.2'`，`pubspec version: 0.7.2+13`；数据库 `schemaVersion=4`，共 **21 张表**（结构未变）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.7.1 / v0.7.0 / v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送、分享埋点或遥测；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与双向校准未放宽。**真机安装与交互项全部标「待实测」。**

### 新增与改动
- **N1 提示词泄露彻底堵住 + 历史脏数据清理**：`lib/domain/ai_text_guard.dart` 扩充特征词（需要引用 / 证据某一条 / 不超过 N 字 / 推荐理由克制 / 可用引号模板 / 克制 / 语气 / 必须明确引用 / 不得编造等）与指令句式正则；新增理由专用 `looksLikeReasonPromptLeak`（禁冒号指令、引号模板、规则元描述词「推荐理由 / 证据 / 字数」），命中即回退 `localRuleReason` 且不写 `llm_cache`；`ai_task_service.dart` 对推荐理由、简报、TL;DR、桥接卡、概念卡、AI 问答、划词解释、阅读笔记、AI 陪读、周成长时刻输出与缓存统一走 `looksLikePromptLeak`；`today_page.dart` 简报输入改传 `safeReasonForDisplay` 后的理由；`cleanLeakedDataV72` + `migrateToV72IfNeeded`（`migrationV72` 标记）在升级首次启动时一次性清洗 `daily_picks.reason_text` 脏理由与 `ai_artifacts` 脏缓存（保留正常缓存，不把 `cache_input` 当脏文案）。真机截图原文固化为回归用例。
- **N2 分享图真正保存到本地**：`MainActivity.kt` 新增原生通道 `dev.relevance.relevant_to_me/media` 的 `saveImageToGallery`（Android 10+ 用 MediaStore.Images + `RELATIVE_PATH` + `IS_PENDING`，按 DISPLAY_NAME + 相对路径查询去重返回 `duplicate=true`，不重复插入；Android 9 及以下无存储权限时返回 `PERMISSION_REQUIRED` 明确引导；AndroidManifest 未新增任何存储权限）；新增 `lib/services/gallery_save_service.dart` 统一处理成功 / 重复 / 失败原因；`weekly_review_page.dart` 与新分享弹层拆成「保存到相册」与「分享」两个明确按钮，保存成功提示「已保存到相册」，重复保存提示已在相册且不重复写入，失败给出原因与权限引导；分享保留 `SharePlus` 并带 PNG 文件。
- **N3 分享卡重做为观点卡 / 路线成果卡 / 洞察卡**：新增 `lib/ui/share/share_cards.dart` 统一视觉（AppColors / 圆角 / 留白 / 3 倍像素导出 / 9:16 与 1:1 双比例）：① **观点卡**（周回顾主卡）：顶部观点「把「你订阅了什么」变成「你现在应该读什么」」+ 领域水位阶梯与本周变化 + 三个核心数字 + 品牌区；② **路线成果卡**：完成 7 天路线自动写入 `growth_artifacts(kind=route_card)`（`path_service.dart` 脱敏收集自检 / 输出摘句，去 URL、截断、最多 3 条），成长证据册展示「生成路线成果卡」入口，含「第 N 天 / 共 N 天 · 我在这条路上往前走了一格」+ 摘句 +「建一条属于你的路线」；③ **洞察卡**：文章详情页每处高亮新增「生成洞察卡」（高亮句 + 本人备注 + 文章标题），路线页一句话输出新增「洞察卡」入口（输出摘句 + 题目反馈 + 标题），不含全文、URL、订阅源与个人身份信息。
- **N4 官网署名与回流入口**：`assets/share/freeidea_qr.png` 随包内置离线静态二维码（内容 `https://freeidea.cc`，已用解码器核验；无 UTM / 无渠道参数 / 不联网不追踪）；三类分享卡底部统一显示「与我有关 · https://freeidea.cc · 虽不失本心」+ 二维码；关于页新增官网链接与开发者署名（可点击访问）；全仓无第三方统计域名与追踪参数。
- **N5 文档与口径同步**：`README` / `docs/README` / `CHANGELOG` / `docs/CHANGELOG` / 关于页 / 周回顾页脚统一 0.7.2、21 张表、257 例测试、分享卡三类能力、本地相册保存与零遥测口径、官网 freeidea.cc 与署名；真机项一律「待实测」。
- **验证**：`flutter analyze --no-pub` 0 error / 0 warning（72 条既有 info）；`flutter test --no-pub` **257 通过 / 0 失败**（v0.7.1 基线 243 + 新增 `test/v072_n_test.dart` 14 例）；`flutter build apk --release --no-pub` 成功，产物 `exports/relevant-to-me-0.7.2-android-release.apk`（141216413 字节；APK SHA-256 `EE53C7A675FE68837A9F173C61C77F06B444E83C4ADFD4D2217FA2351027392B`）；`apksigner verify --print-certs` 复核证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，与 0.7.1 / 0.7.0 / 0.6.2 / 0.5.2 一致，可直接覆盖安装。**真机安装 / 真实相册落盘与权限引导 / MediaStore 去重 / 三类卡片实际保存与分享 / AI 真实端点 / 书架系统文件选择等交互项全部「待实测」。**
## [0.7.1] - 2026-12-29

主题：**V0.7.1 交互与动线整改（M1→M6）**。版本 `kAppVersion='0.7.1'`，`pubspec version: 0.7.1+12`；数据库 `schemaVersion=4`，共 **21 张表**（结构未变）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.7.0 / v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与双向校准未放宽。**真机安装与交互项全部标「待实测」。**

### 新增与改动
- **M1 入口收敛与命名统一**：底部导航与页面标题统一为「沉淀」（`root_shell.dart` / `notes_page.dart`，新增 `AppServices.rootTab` 跨页跳转）；删除 `notes_page.dart` / `later_page.dart` / `settings_page.dart` 三处重复「存文章」入口，设置页原位置改为可点击跳回首页的说明；首次上手卡与详情页摘要源引导保留为场景化引导；存入成功提示「已存入『沉淀 → 收藏』」并新增「去沉淀」按钮（`url_import_sheet.dart`）。
- **M2 今日简报口径修正**：`today_page.dart` 与 `ai_task_service.dart` 固定只基于今日精选前 10 条（不随加载更多 40 条膨胀），按钮旁标注「基于今日精选」；文案与实际列出条数一致；artifact 记 `briefingVersion: 2`，旧缓存自动失效重生成。
- **M3 提示词与内部术语防线**：新增 `lib/domain/ai_text_guard.dart`（提示词特征词 / 角色行 / 多行回显拦截 + 本地人话理由）；`ai_task_service.dart` 对推荐理由 / 简报 / TL;DR / 桥接卡 / 概念卡输出与缓存统一过滤并回退本地规则；`today_page.dart`「为什么是这篇」改为「难度刚好差一格 / 适合巩固」等用户语言，不展示内部规则与证据原文。
- **M4 不感兴趣弹层小屏修复**：`today_page.dart` 抽出 `SkipReasonSheet`，`showModalBottomSheet(isScrollControlled: true)` + 最大 85% 屏高 + `SingleChildScrollView` + 底部安全区；卡片底部操作按钮补 key 便于验证，360×640 小屏四项原因与说明完整可滚动点击。
- **M5 书架锚点**：`map_page.dart` 对停滞 / 新开拓 / 连续太难领域展示人话理由与「这个领域建议读一章书」，直达书架并按领域 + 当前水位筛选，显示本领域已导入 N 本 / 可读章节 M 章；`path_page.dart` 章节步骤显示「本篇阶段书：《书名》第 N 章 · 难度 Lv.X」直达阅读并沿用真实读完回写，空日可去书架选阶段书；`today_page.dart` 离线包 / 书籍章节补位标注来源与原因，无书时一次性轻提示导入；`book_reader_page.dart` 增加领域 / 水位筛选、章节难度水位对照、最近阅读进度与地图带入说明；`book_service.dart` / `providers.dart` 提供 ZPD 判定、领域统计与章节水位对照纯函数；全部锚点不放宽 ZPD、不强制读书。
- **M6 文档口径同步**：`docs/CHANGELOG.md` 补齐 0.7.0 与 0.7.1 条目；README / docs/README / 关于页 / 数据管理页统一 0.7.1、schemaVersion 4、21 张表、243 例测试、入口命名「沉淀 / 存一篇好文章」、书架仅元数据与进度不进备份、EPUB 原生 `ZipInputStream` 无新依赖、AI 陪读与离线降级、隐私方案 B；真机项一律「待实测」。
- **验证**：`flutter analyze --no-pub` 0 error / 0 warning（68 条既有 info）；`flutter test --no-pub` **243 通过 / 0 失败**（v0.7.0 基线 230 + 新增 `test/v071_m_test.dart` 13 例，另按新口径更新 4 个旧测试文件，未删测、未改文档掩盖）；`flutter build apk --release --no-pub` 成功，产物 `exports/relevant-to-me-0.7.1-android-release.apk`（140853073 字节；APK SHA-256 `3674C37C0D2CABFEB29F23C64C3F46146F1F79C16EE535DB107931F90691630B`）；`apksigner verify --print-certs` 复核证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，与 0.7.0 / 0.6.2 / 0.5.2 一致，可直接覆盖安装。**真机安装 / 小屏弹层 / 书架系统选择与 EPUB 解析 / 地图→书架联动 / AI 真实端点 / 阅读计时等交互项全部「待实测」。**
## [0.7.0] - 2026-12-29

主题：**功能终局收口（U1→U8 一次性完成）**。版本 `kAppVersion='0.7.0'`，`pubspec version: 0.7.0+11`；数据库 `schemaVersion=4`，共 **21 张表**（新增 `books` / `book_chapters` / `growth_artifacts` / `review_items`，`path_steps` 增 `options_json / answer / explanation / chapter_ref`，`path_progress` 增 `answer_text / answer_correct / feedback`）；沿用同一正式证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`（alias `relevant_to_me_052`），可覆盖 v0.6.2 / v0.5.2。未新增第三方 Dart 依赖、第三方域名、云端 / 社区 / 书城 / 广告 / 推送；离线优先，未配 AI Key 全部能力可用；隐私沿用方案 B；ZPD 守门与 v0.5.2 双向校准未放宽。**真机安装与交互项全部标「待实测」。**

### 新增与改动
- **U1 路线真完成**：`lib/domain/reading_evidence.dart` 抽出统一规则（滚到底 ≥97% / 有效停留 45 秒且读到一半 / 概念卡 15 秒）；`path_service.dart` 重写 `completeStep`（article / chapter 直接调用恒返回 null，必须经真实读完的 `syncArticleCompletion` / `syncChapterCompletion` 回写并复用已写证据；自检 3 选 1 答对才写 `highlightUnderstood` 并完成，答错写 `highlightNotRead`、保存解析、不完成、次日复习；概念卡停留 ≥15 秒或自评「我看懂了 / 还不懂」；同一步骤单飞防抖防连点重复写证据）；`path_page.dart` 自检选项 / 概念展开 / 去文章或章节真实读完；`article_detail_page.dart` 读完自动同步路线。
- **U2 本地书架**：新增 `book_service.dart`（TXT / Markdown / EPUB 解析与切章，EPUB 用纯 Dart ZIP + XHTML 解析，同时 `MainActivity.kt` 新增原生文件选择与 `ZipInputStream` 解析通道；本地 0–5 难度启发式对齐水位；同名书更新章节）；`book_reader_page.dart`（书架页 + 章节阅读页，复用富文本渲染与划词高亮、字号 / 进度 / 章节跳转，读完一章按同一真实证据口径写 `book_chapter:<id>` 与水位证据）；底部导航新增「书架」；`path_service.dart` 在够得着文章不足时用难度不超过水位 +1 的书籍章节补位（far 不进）；导出仅含 `books` 元数据与 `book_chapters` 元数据（无正文），导入后 `needsFile=true` 并提示重新选择本地文件。
- **U3 成长证据册**：新增 `growth_service.dart`（证据卡 / 连续阅读 / 里程碑 / 离线陪读 / Markdown 报告导出，不含文章原文与 API Key）；`growth_page.dart` 与「成长回顾」第三页签展示时间轴、水位曲线与下一步建议；`weekly_service.dart` `WeeklyReviewData` 增证据册摘要；读完三选、自检卡、概念卡、一句话输出、路线成果卡、里程碑统一写入 `growth_artifacts`。
- **U4 AI 陪读**：`ai_task_service.dart` 新增 `CompanionAdvice` / `pathCompanion`（离线 / 熔断降级 / AI 三态，遵守熔断且仅连接测试成功恢复，失败降级不空白）；`providers.dart` `pathCompanionProvider`；路线页与今日流路线卡显示陪读建议；AI 不参与今日流主筛选。
- **U5 间隔重复**：新增 `review_service.dart` 与 `review_page.dart`；答对的自检 / 概念卡 3 天后回测，答错次日重现并写负向证据，连续答对 2 次内化退出，错题可重新进入当前路线；今日流与路线页顶部「今日复习 N 张」入口。
- **U6 克制牵引**：`GrowthService` 记录连续阅读天数（断签不惩罚、温和提示从今天重新开始）、里程碑幂等写入；路线完成确认与明日预告「明天 · 第 N 天：X 篇文章 + Y 章书 + Z 道自检」。
- **U7 首屏减负与路线自由度**：今日流首屏只留顶部入口 + 路线进度卡 + 复习入口 + 最多 3 条精选，其余在「更多今日精选（继续下滚可见）」；已有路线时隐藏 3 步上手卡片；路线页新增「换一条目标路线」与「今天先跳过」（不改水位 / 证据 / 冷却池 / 不扣分）。
- **U8 口径统一与回归**：文章详情真读完 + 三选、路线真完成、书架章节读完共用 `ReadingEvidenceRule` 与单飞防抖；数据管理页显示 `JSON v2 · schema v4 · 21 张表 · App 0.7.0`；关于页 / 引导页 / 数据管理页 / 周回顾图例 / README / CHANGELOG 同步版本与口径；新增 `test/v07_u_test.dart` 17 例覆盖 U1–U8；更新 `test/v062_path_test.dart` 旧闭环用例为真实读完流程（未删测、未改文档掩盖）。
- **验证**：`flutter analyze --no-pub` 0 error / 0 warning（62 条既有 info）；`flutter test --no-pub` **230 通过 / 0 失败**（基线 213 + 新增 17）；`flutter build apk --release` 成功，产物 `exports/relevant-to-me-0.7.0-android-release.apk`（140,738,217 字节；APK SHA-256 `1FBB149BB64C013120F1AD34FDB924DA83E582D85E23DE51089C6675972A3506`）；`apksigner verify --print-certs` 复核证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`、SHA-1 `2b029b614159b49f4dc3f0633064f7a88fd5c620`，与 0.5.2 / 0.6.2 一致，可直接覆盖。**真机安装 / 交互项（含 EPUB 系统文件选择、书架长按高亮、AI 真实端点、真机阅读计时等）全部「待实测」。**
## [0.6.2] - 2026-12-29

主题：**H1→H6 精修（滑动动效与单状态源、存一篇好文章口径、首次上手、7 天主题路线最小闭环、导出瘦身、读完三选与 AI 用量可读性）**。版本 `kAppVersion='0.6.2'`，`pubspec version: 0.6.2+10`；数据库 schemaVersion 3（新增 learning_paths / path_steps / path_progress 三张表）；沿用同一正式证书 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`。未开始完整书架 R6–R9 与成长档案 R10–R12。

- **H1 笔记页滑动动效与单状态源**：我的沉淀改回 `PageView`，点击胶囊只调 `animateToPage`，选中态与指示条只由 `onPageChanged` 驱动，动画期间防抖禁止重复点击，支持左右滑动；新增点击 / 滑动 / 快速连点单测。
- **H2「存一篇好文章」**：全部 UI 文案从「贴链接读正文」改为「存一篇好文章」，明确是存档入口（不重读）；存入成功自动进「我的沉淀 → 收藏」，不写 read_success / 读完 / 水位证据；解析失败（401/403/需登录等）提供「只存链接 + 一句话备注」兜底；首页右上角改为图标+文字「存文章」。
- **H3 首次上手与入口文字化**：首页首次显示可关闭的「3 步上手」卡片（存一篇好文章 / 今天先读 3 条 / 建一条 7 天路线），关闭或点击任一行动后持久化不再出现；设置页「自定义订阅桥接（可选）」补醒目标注「需自建 RSSHub 服务器，普通用户请用『存一篇好文章』」并折叠进「高级选项」。
- **H4 7 天主题路线最小闭环**：新增 learning_paths / path_steps / path_progress 三张表与迁移；新增 `lib/services/path_service.dart` 与 `lib/ui/route/path_page.dart`；每天 2~3 篇水位内或 +1 文章 + 一张离线概念卡 + 一道自检题，严禁 far 进入、不足时减少当天篇数不放宽 ZPD；完成一步写进度并写真实水位证据；今日流顶部显示「我的路线 · 第 N 天 / 共 7 天」进度卡；三张表随备份导出 / 导入。
- **H5 导出瘦身与恢复演练**：导出格式 v2 剥离冗余 `content_html_cache`，保留 `plainTextCache` 等必要字段；Android 导入上限从 64MB 提到 256MB；新增 1000 篇样例导出体积对比（实测旧 7,151,740 字节 → 新 2,017,767 字节，下降 71.8%）与清空导入端到端回归（文章 / 笔记 / 水位 / 向量 / 路线 / 设置还原，API Key 不进备份）。
- **H6 读完三选与 AI 用量可读性**：读完证据后显示「懂了 / 半懂 / 没懂」三选反馈，按 v0.5.2 双向校准规则写水位证据，不替代滚到底 / 停留 45 秒判定；AI 用量卡新增「本月估算花费」与「缓存命中累计省下约 X 次调用 / 估算金额」，标注「估算，以服务商账单为准」。
- **构建与验证**：`flutter analyze --no-pub` 0 error / 0 warning（55 条既有 info）；`flutter test --no-pub` **213 通过 / 0 失败**（0.6.1 基线 201 + 本轮新增 12 例）；`exports/relevant-to-me-0.6.2-android-release.apk`（139,622,945 字节，APK SHA-256 `AD11BEFDD7CD5D90E0FD0EC540E90DA4094985326DC497AC4AB840AE80985396`，证书 SHA-256 与 0.6.0/0.6.1 一致）。真机观感 / 覆盖安装 / 实际服务商账单核对均标「待实测」。

## [0.6.1] - 2026-12-29

主题：**G1→G6 精修（省 token / 去重 / 页面动线 / 三胶囊闪烁根治）并产出可覆盖安装的正式签名 APK**。版本 `kAppVersion='0.6.1'`，`pubspec version: 0.6.1+9`；数据库 schemaVersion 仍为 2；沿用同一正式证书 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`。三层内容供给（S1–S5）源码保留未回退。

- **G1 省 token 与缓存命中**：① `ai_artifacts(kind='llm_cache')` 内容哈希缓存（`sha256(providerId|model|taskType|规范化输入)`，TTL 30 天），领域标注+摘要、推荐理由、TL;DR、桥接卡、概念卡全接入；② Prompt 前缀稳定化（system 指令 + 领域词表 + 画像固定段逐字不变放最前），兼容 Anthropic 端点尾部加 `cache_control: ephemeral`，不支持或返回 400/422 时自动降级重试一次；③ 推荐理由只带标题 + 摘要 + top-5 证据，不再重发 2000 字正文，`buildEvidenceLines` 默认 6+6→3+3；④ 10 条推荐理由合并为 1 次 JSON 数组请求（maxTokens 600），失败逐条降级并逐条缓存；⑤ `runAiTagging` 只处理未标注且未被跳过 / 不感兴趣文章，每日上限 20 篇；⑥ 输出预算：标注 350 / 理由 80 / 批量 600 / 概念卡 400；AI 用量卡新增缓存命中次数、命中率、估算省下 token、今日已用 token 与可选每日 token 上限，全部本地计算。
- **G2 本地统计去重**：设置页删除「本地统计」入口，只保留今日流顶部「成长回顾 → 本地统计」；指向设置页找统计的旧文案已更新。
- **G3 数据管理按钮统一**：导出 / 导入 / 清空统一为 `OutlinedButton.icon`（高度 48、图标 18、圆角 14），语义色区分：导出主色、导入中性色、清空危险红。
- **G4 笔记页改名 + 稍后再读独立**：「我的笔记」改名「我的沉淀」，移除稍后再读胶囊，只保留 笔记 / 高亮 / 收藏 三个胶囊；稍后再读为独立页面，入口移到今日流顶部。
- **G5 根治三胶囊切换闪烁**：改用 `IndexedStack` 直接切换，单一状态源 `_tab`，删除 PageController 动画与 onPageChanged 回写竞态；新增快速连点状态一致性单测（真机观感待实测）。
- **G6 今日流顶部入口精简**：合并为 搜索 / 成长回顾（内含本地统计 + 每周回顾两个页签）/ 冷却池 / 稍后再读 四个入口，贴链接与刷新图标保持不变。
- **构建与验证**：`flutter analyze --no-pub` 0 error / 0 warning（53 条既有 info）；`flutter test --no-pub` **201 通过 / 0 失败**（0.6.0 基线 187 + 本轮 `test/v061_g_precision_test.dart` 14 例）；`exports/relevant-to-me-0.6.1-android-release.apk`（139,212,513 字节，APK SHA-256 `3F5A0BD7673E161E74A3F70EB180F5D93D6CBA18592DCC6017923A8AC2B51AF3`，证书 SHA-256 与 0.6.0 一致）。真机观感 / 覆盖安装 / 真实服务商计费核对均标「待实测」。

## [0.6.0] - 2026-12-29

主题：**三层内容供给（S1→S5）落地 + 用户真机反馈整改（F1→F10）并产出可覆盖安装的正式签名 APK**。版本 `kAppVersion='0.6.0'`，`pubspec version: 0.6.0+8`；数据库 schemaVersion 仍为 2（14 张表）；沿用 v0.5.2 同一正式证书（alias `relevant_to_me_052`，SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`），可直接覆盖安装 v0.5.2。

### 内容供给体系（2026-12-27 S1→S5，保留未回退）
- **S1 首启源治理**：`kFeedPresets` 78 = 首启内置 11 + 可选 67；中新网 2（滚动 + 财经）、英文 1（MIT Technology Review）、中文深度 8（界面新闻、华尔街见闻、虎嗅、钛媒体、量子位、InfoQ 中文、少数派、阮一峰的网络日志）；其余原内置源改为可选保留不删除。
- **S2 源健康看板**：`lib/domain/feed_health.dart` 三态（正常 / 降级 / 长期无更新）+ 最近成功时间 / 连续失败 / 近 30 天文章数；降级 / 停更降权，订阅页提示「该源可能已停更」并提供一键替换 / 关闭。
- **S3 贴链接读正文**：`lib/services/url_import_service.dart` + `url_import_sheet.dart`，只处理用户主动粘贴的 http(s) 链接（单条 / 批量），本地解析正文入库（来源=用户带入，`subscriptionId=0`），同库参与 ZPD / 路线 / 高亮 / 笔记 / 导出；401/403 即停并给「用浏览器打开」兜底。
- **S4 内置离线内容包**：`assets/offline_pack/pack.json` 32 条（35,677 字节 < 2MB），含领域 / 水位 0–5 / 来源 / 许可；外部内容不足 10 条时按当前水位补位并标注「内置内容」，far 不进精选；`path_planner.dart` 支持离线路线；逐条登记见 `docs/内置内容来源与许可.md`。
- **S5 RSSHub 可选桥接**：`rsshub_bridge_page.dart` 只接受用户自填实例地址，不内置默认实例、不自动请求，确认后才作为普通订阅加入；不新增第三方依赖 / 云端服务 / 第三方数据 API。

### 用户真机反馈整改（F1→F10，2026-12-29）
- **F1 收藏入口去重**：详情页删除顶栏 AppBar 收藏按钮，只保留底栏收藏 / 已收藏（与高亮、笔记、阅读原文并列），收藏状态与「我的笔记 → 收藏」同步。
- **F2 AI 卡片排版统一**：`common.dart` 新增统一 `AiPanelCard` / `AiPanelActionButton`；摘要、和这篇聊聊、TL;DR、桥接卡、前置概念卡全部统一标题字号、内边距、间距与全宽按钮；配 AI 与离线规则卡两种状态均无溢出。
- **F3 高亮回跳精确到块内**：`reader_marks.dart` 新增 `locateMarkInBlocks`（精确 offsets 命中→exact；失配时按引文模糊查找并说明原因）；详情页按块内字符偏移比例二次滚动定位；命中后该高亮闪烁约 1.2 秒（#FFCF4D）再恢复；找不到时给出说明。
- **F4 不感兴趣透明度 + 来源级降权**：`SkipReason` 为四项分别写明冷却时长（太难 3 天 / 无关 30 天 / 重复 14 天 / 信源差 30 天）与后果；弹窗明确提示「跳过不会立刻补位，今日 10 条保持不变，可点加载更多」；「信源差」对 subscriptionId 累计计数，连续 2 次自动降权并在订阅页提示。
- **F5 冷却池原理说明**：冷却池页顶部加白话说明（到期按条件重新进入候选；「太远」区需领域水位涨上来）；「已激活 · 待精选」补充下一步说明。
- **F6 设置页入口重排**：「稍后再读」移到「我的笔记」第四个胶囊；「每周回顾」「冷却池」从设置页移到今日流顶部入口区（与搜索、统计并列）；设置页只保留配置项；全局不再出现指向设置页找稍后再读的旧文案。
- **F7 InfoQ 摘要源标记**：`feed_health.dart` 新增纯跳转摘要识别 `isJumpOnlySummaryHtml` / `looksLikeSummaryOnlyFeed`；`feed_service` 写入 `feed.summary_only.{id}`；订阅页健康看板标「摘要源」不误报失败；详情页引导「该源只提供摘要，点此贴链接读正文」并预填链接。
- **F8 搜索范围说明**：搜索页顶部常显「搜索范围为全部已抓取文章，不受今日流筛选与水位限制」；截断时显示「仅显示前 100 条」。
- **F9 数据管理解释与按钮层级**：统计区加「文章是本机抓取的内容池，每日精选从中按水位挑选 10 条」；导出为实心主操作、导入 / 清空为描边次操作（清空保留红色警示）。
- **F10 AI 用量与费用估算**：新增 `lib/services/ai_usage_service.dart`；AI 配置页新增「AI 用量」卡：总调用次数（成功 / 失败）、按任务类型分组、累计输入 / 输出 token、近 7 天趋势；用户自填每百万 token 输入 / 输出单价后本地估算花费并标注「估算，以服务商账单为准」；不联网查价格、不上传数据。

### 构建与验证
- **构建产物**：`flutter build apk --release` 成功，`exports/relevant-to-me-0.6.0-android-release.apk`（138,819,241 字节；APK SHA-256 `5D45576A90C2019ED8018813550ADAB93DB3FC9439AAC7EC21DC3A46764849B5`；证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`，与 0.5.2 一致）。
- **验证**：`flutter analyze --no-pub` 0 error / 0 warning（50 条 info 为既有风格 / SDK 弃用提示）；`flutter test --no-pub` **187 通过 / 0 失败**（v0.5.2 基线 141 + 内容供给 22 + 本轮 `test/v06_feedback_fixes_test.dart` 24 例）。
- **未真机实测**：F1–F10 的真机观感 / 覆盖安装 / 真实站点与 AI 账单核对均待用户实测，本文不写「已验证」。

## [0.5.2] - 2026-12-26

主题：**按拍板口径落地 P0-3 / P2-28 / P2-29 / P2-30 / P2-31，并轮换 release 签名证书**。版本 `kAppVersion='0.5.2'`，`pubspec version: 0.5.2+7`；数据库 schemaVersion 仍为 2（14 张表）；**签名证书已轮换，与旧版不兼容覆盖**，老用户「导出备份 → 卸载旧版 → 安装 0.5.2 → 导入备份」。

### 修复与新增
- **P0-3 隐私方案 B（保留应用内 WebView）**：新增 `lib/domain/web_guard.dart`（`isHttpUrl` / `isLikelyDownloadUrl` / `inAppNavigationBlockReason` / `isSameSite`）；`in_app_browser_page.dart` 默认 `JavaScriptMode.disabled`，右上角菜单「启用脚本（需确认）」二次确认后才放开，「在浏览器打开」改为打开 `_currentUrl`（校验 http/https）；`onNavigationRequest` 拦截非 http(s) 与下载；进入/跨站跳转/退出清空 Cookie；底部隐私提示条；`AndroidManifest.xml` 删除 `usesCleartextTraffic="true"`，改 `android:networkSecurityConfig` + `res/xml/network_security_config.xml`（默认禁明文，仅 localhost / 127.0.0.1 / 10.0.2.2 回环放行；内置 34 RSS 源与 10 AI 预设全 https，无内置 http 源）；关于页 / README / AC-09 如实改口（IP、UA、Cookie、图片点按加载、不内置遥测）。
- **P2-28 恢复 ZPD 守门 + 动态初始水位**：`recommendation.dart` 删除 `goalOverrideThreshold` 对 far→reach 的提升与 `allowFarAsExtension` 加载更多补位、challenge 配额；冷却池文章只有水位涨到够得着才按 `cooldown_service.processActivations` 激活；`today_page.dart` 删除「略挑战」分支，空态改「今天的够得着读完了，明天再来或去冷却池看看」；新增 `water_rules.initialAutoDomainLevel({stage, depthPref})`：按阶段（业务骨干/团队负责人 +1）与深度偏好（解读 +1、长文 +2、快讯 0）给自动领域 Lv.1–3 起步（上限 3），`ensureLocalDomains` 落库，升级时 `migrateToV52IfNeeded` 按当前画像重定未动过的自动领域水位；目标命中只影响同水位内排序与理由。
- **P2-29 水位双向校准**：`water_rules.dart` 负向证据支持下降：`skip_too_hard` 近 30 天连续 3 次且至少 2 篇不同文章、或高亮「没读过」近 14 天连续 2 次且近 14 天无「懂」→ 降 1 级；降后 14 天冷静期、手动校准冻结自动下降 7 天、不低于 minLevel；`water_level_service.dart` `recordEvidence(delta: -1)`；`domain_detail_page.dart` 展示自动下降日志；`weekly_review_page.dart` 图例补下降与动态起步说明。
- **P2-30 文档与实现统一**：README / CHANGELOG / 验收对照 / 架构说明 / 本地语义模型说明 / 关于页 / 引导页 / 设置页 / 周回顾统一到最终代码：schemaVersion=2、14 张表、冷却池自动激活已启用、自动领域动态起步、测试数以实测为准（141 例）、Q1 仍含「其他（自行填写）」、语义截断 160 / 80 token、自动更新非真后台、正文图片点按加载。
- **P2-31 性能前两项**：`article_service.ensureLocalDomains` 改增量扫描（`app_state` 缓存 lastId/pool/counts，只扫新增文章，回填 topics 时与已有标签合并）；`recommendation_service.resurfaceNotes` 去掉 `ORDER BY RANDOM()`，改为 `ORDER BY id DESC LIMIT 50` 后 Dart 侧加权随机。导出体积瘦身 / 导入上限调整登记到 v0.6，本轮未改。
- **签名证书轮换**：旧 `release-keystore.jks` 删除作废；新 keystore alias `relevant_to_me_052`，4096 RSA / 10000 天；密码仅通过环境变量 / CI Secret（`RELEVANT_TO_ME_STORE_PASSWORD / KEY_PASSWORD / KEY_ALIAS / STORE_FILE`）注入 `android/key.properties`（本机已 gitignore），不写入任何文档 / 代码 / 模板；新证书 SHA-256 `cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`。
- **构建产物**：`flutter build apk --release` 成功，`exports/relevant-to-me-0.5.2-android-release.apk`（138,461,560 字节，APK SHA-256 `39B67D68B1F1FBD1B5753C7C220DC4577718A3383A448574F40DCD28FE8E89BB`）。
- **验证**：`flutter analyze --no-pub` 0 error / 0 warning（43 条 info 均为官方弃用提示等）；`flutter test --no-pub` 141 通过 / 0 失败（新增 `test/v052_test.dart` 12 例）。无头模拟器 `relevance-avd` 上验证了应用内 WebView 打开原文、刷新、「启用脚本」二次确认、下拉菜单「在浏览器打开」落 Chrome、返回退出 WebView；**真机未验证**，清单 A–E 32 项留空待用户实测。
- **未改（需产品决策）**：导出体积瘦身 / 导入上限（v0.6）。

## [0.5.1] - 2026-12-26

主题：**第三方评审 32 条意见核实与修复**。版本 `kAppVersion='0.5.1'`，`pubspec version: 0.5.1+6`；数据库表结构未变（schemaVersion 2）；与 v0.5.0 同签名，可直接覆盖安装（versionCode 5 → 6）。

### 修复与新增
- **密钥安全**：三份文档不再出现签名密码明文；`android/app/build.gradle.kts` 改为环境变量优先（`RELEVANT_TO_ME_STORE_PASSWORD / KEY_PASSWORD / KEY_ALIAS / STORE_FILE`）、`android/key.properties` 本地兜底；新增 `android/key.properties.example` 占位模板（无真实密码）。
- **AI 连接测试文案统一**：`AiClient.test()` 区分「正常回复 / 正文为空仅回思维链 / 真正空回复」，`v05_features_test.dart:50` 断言「模型已应答」恢复通过，全量测试全绿。
- **备份补齐语义向量**：导出/导入包含 `article_embeddings`（base64 + dim 校验，坏行跳过，旧备份仍可导入）；数据页标签加「语义向量」，页脚改为动态 `schemaVersion=2 · 14 张表`。
- **解除熔断必须真实连接测试**：`testBeforeCloseBreaker()` 用已存配置与密钥实测，成功才 `closeBreaker()`；AI 配置页按钮与提示同步。
- **应用内浏览器「在浏览器打开」**：改为打开用户网页内跳转后的当前 URL（仅 http/https）。
- **正文富文本渲染**：新增 `lib/domain/article_html.dart`（标题 / 段落加粗斜体行内代码链接 / 图片 / 代码块 / 引用 / 列表 / 表格），详情页按块渲染；不执行脚本、不自动加载外部图片（点按后加载）。
- **高亮记录真实偏移 + 点击回跳**：正文划选高亮保存真实 `offset_start/offset_end`（手输文本则为 0）；详情页新增「本篇高亮」chips，点击滚动回原文位置；正文内高亮片段也可点按回跳。
- **AI 领域标注遵守墓碑与上限**：不重建用户删除过的领域；`AI聚类` 来源领域最多 8 个；首启完成抓取后也会在 AI 可用时执行一次 `runAiTagging`。
- **离线规则卡兜底**：未配 AI 时，详情页桥接卡与前置概念卡改显示「离线规则卡」（依据画像领域 + 标题 / 内置词表 + 文中原句拼装，不冒充 AI）；`knownConcepts` 只取当前文章 + 当前主领域内文章的高亮，不再混用全库旧句子。
- **AI 理由增强放宽并接入首启**：门槛从 ≥20 篇行为放宽到 ≥3 篇，3 路并发、每篇前检查可用/熔断；首启首批出片、全部抓完重排与画像重排都接入 `withAiEnhance: true`；修复 `buildEvidenceLines` / `resurfaceNotes` 的 SQL 双引号字面量在 SQLite 3.45+ 触发 `no such column: ""` 导致 AI 理由永远静默失败的问题（改为单引号）。
- **抓取后本地标注分批清空队列**：`processFetchedArticles` 默认循环到 `fetched` 清空（上限 50 批），不再每轮只处理 40 篇；`drainAll:false` 可保留单批行为。
- **读完证据与打开解耦**：点「阅读原文」只记 `recordOriginalOpen`（`original_open` 埋点，不写 `read_success`）；滚到底（≥97%）或停留 ≥45 秒且读到一半才调 `recordFinishReading` 记水位证据；周回顾文案同步改为「已读（点开即算）」与「读完 = 滚到底或停留 45 秒且读到一半」。
- **订阅分组视图 + 按组筛选**：订阅管理新增分组 chips 与分组标题视图（可切换）。
- **本地统计页**：设置 →「本地统计」，展示累计 / 今天 / 本周（周一起）次数、事件分布、最近 60 条明细（含「读完」「打开原文」事件的中文标签）；全部本机计算不外发。
- **搜索增强**：结果标题 / 摘要 / 正文命中片段关键词高亮；正文命中显示上下文片段；上限 80 → 100 并在超出时提示。
- **TTS 进度与当前句高亮**：新增 `TtsService.splitSentences / estimateSentenceDuration`；朗读时顶部显示进度条与「正在朗读 n/N · 当前句」，正文中当前句高亮并自动滚动跟随。
- **「和这篇聊聊」对话持久化**：历史存本机 `ai_artifacts`（kind=chat，最多 40 轮），关闭重开可回看，可一键清空。
- **本地语义引擎真实就绪探测**：原生 `isReady` 改为真正加载 ONNX 会话并跑一次 3-token 推理探测，返回 `{ready, error}`；失败时设置页弹窗显示具体原因，不再只查文件存在。
- **关于页文案与版本**：版本号改用 `kAppVersion`（V0.5.1）；说明文案对齐 v0.5 实际规则（水位 Lv.1–Lv.5、连续 3 次「懂」、真正读完的标准、先 10 条后加载更多、离线规则卡）。
- **引导页 AI 能力数量**：9 项 → 11 项（补三句话速览 / 每日简报，且不含不存在的项）。
- **死代码清理**：删除恒为 false 的 `TodayInfo.timeFlowOnly`、`_buildTimeFlow`、`_openPlain`、`_PlainArticleCard` 与 `timeFlowProvider`（跳过问卷已直接走离线个性化引擎）。
- **自动更新口径**：设置页明示「前台常驻 / 回前台到点刷新；进程被回收后不会后台定时抓（未接入系统后台调度）」。
- **本地语义模型说明**：如实披露实际截断长度（文章 160 token、目标锚点 80 token，而非 512），并说明取舍。
- **文档更正**：CHANGELOG v0.3 曾写「问卷不再支持『其他（自行填写）』阶段手写项」，实际代码仍保留该选项（`kStageOptions` + `onboarding_flow.dart` 自定义阶段输入，`profile_edit_page.dart` 过滤占位值显示真实阶段），以代码为准。
- **未改（需产品决策）**：P0-3 隐私与 WebView、P2-28 ZPD 守门、P2-29 水位双向校准、P2-30 文档统一、P2-31 性能；相关方案与真机验收记录（内部资料，不随开源仓库提供；v0.5.2 已按拍板口径落地，见上）。
- **测试**：`test/v051_review_test.dart` 19 例（备份向量、熔断测试、HTML 解析、AI 领域墓碑/上限、聊天持久化、AI 理由增强、抓取分批、离线规则卡、高亮分段、朗读分句、高亮偏移、首启第一批出片、搜索高亮、本地统计）。全量 128 通过 / 0 失败。

## [0.5.0] - 2026-12-26

主题：**v0.4.0 真机测试反馈修复 —— AI 连接测试不再误报 + 今日流上拉加载更多 + 不感兴趣弹层精简 + 原文应用内阅读 + 笔记切换动画 + 每周回顾白话解释 + 信源扩到 78 个 + 画像补充信息**。数据库表结构未变（schemaVersion 2），新增数据都放在现有表 / `app_state` 键值里；**与 v0.4 同签名，可直接覆盖安装（versionCode 4 → 5）**。

### 一、AI 配置：「功能正常，但『保存并测试连接』提示失败」

**根因**：v0.4 的连接测试发的是 `max_tokens: 4` 的探测请求，且只认 `choices[0].message.content` 为非空。你用的推理型模型（如 deepseek-reasoner / Qwen3 / GLM-4.5 / Kimi K2 等）会把这 4 个 token 全花在思维链（`reasoning_content`）上，正文 `content` 为空 → 被误判为「模型返回了空内容 / 端点地址错误」；而正式功能给的 token 多，所以能正常用。

**修复（`lib/services/ai_client.dart` 重写 + 8 个单测）**：
- 测试连接改为 `max_tokens: 64`，且**只要端点返回了合法 `choices` 就算连通**（正文为空不再算失败，如推理模型只回思维链也判成功）；
- 兼容 `content` 为数组（多段文本）、`reasoning_content` / `reasoning` / `delta` / `text` 形态、服务端以 `text/plain` 返回 JSON、无视 `stream:false` 返回 SSE 流；
- Base URL 自动纠正：首尾空格、零宽字符、结尾斜杠、直接粘贴了完整 `/chat/completions` 都能识别；**漏写 `/v1` 时先试 `/chat/completions`，404/405 自动改用 `/v1/chat/completions`**；
- 部分模型（Kimi K2、o 系列等）拒绝 `temperature` / `max_tokens` 返回 400 时，自动去掉可选参数重试一次；
- 失败提示带服务端原文 + 排查建议（401 Key 无效、404 模型/端点不存在、超时/网络、配额、限流分门别类）；
- 新增 4 个国内 OpenAI 兼容预设：豆包·火山方舟、百度千帆、MiniMax、阶跃星辰（原有 DeepSeek / 通义千问 / 智谱 GLM / Kimi / 硅基流动 / OpenAI）。

### 二、今日流上拉加载更多（内容不再只有 10 条）

- 新增 `RecommendationService.loadMoreTodayPicks()`：滑到列表底部附近（距底 < 480px）自动加载下一批，**每次 +10 条，一天最多 40 条**；不重复推荐、不把文章误打进冷却池；单领域上限放宽到 5、单来源上限 3、候选用完时允许「略超水位」的文章作为扩展阅读补位。
- 今日流底部新增三种状态：`正在按你的画像再挑一批…`（转圈）/ `继续上滑，自动加载更多（已 N 条）` / `今天的精选到底了 · 共 N 条（下拉刷新订阅或明天再来）`。下拉刷新后「到底」状态自动复位，可重新加载。
- 看完全部精选、或点「不感兴趣」后滑到底，也会触发补位（补回被换掉的条数）。

### 三、「不感兴趣」弹层去掉「稍后」

- 点「不感兴趣」后只保留 4 个原因（太难 / 无关 / 重复 / 信源差），底部加一行提示：「想先留着以后读？关掉这里，点卡片上的『稍后』即可」。
- 卡片上的「稍后」按钮仍可把文章放进「稍后再读」，两者职责分开。

### 四、「阅读原文」改为应用内打开（WebView）

- 新增 `lib/ui/article/in_app_browser_page.dart`：在 App 内嵌网页打开原文，不再跳系统浏览器；
  - 顶部进度条、网页标题，页面内点链接仍在应用内继续浏览；
  - 左上返回键 = 先退网页（可后退时标题显示「原文 · 可后退」），退无可退再关页面；
  - 右上角：刷新、手动「在浏览器打开」兜底；
  - 加载失败（断网 / 站点禁止内嵌）显示说明 + 「重新加载」「用浏览器打开」「返回文章」。
- 引入 `webview_flutter` 4.14.1；`android/build.gradle.kts` 关闭 `lintVital*` 任务（Android lint 在 JDK 17 下解析 webview_flutter_android 时触发 `NoSuchMethodError: List.removeLast()` 的已知缺陷，不影响编译、打包与签名）。`AndroidManifest.xml` 保留 http/https 的外部打开声明作为兜底。

### 五、笔记 / 高亮 / 收藏切换动画

- `notes_page.dart`：三段内容从「点击瞬间整块替换」改为 `PageView` 横向滑动（280ms `easeOutCubic` 缓动），支持左右滑动手势，顶部段指示与页面同步。

### 六、每周回顾：把「领域水位变化」「证据」讲成大白话

- 标题「领域水位移动」→「各领域水位变化」，副标题「近 7 天每天结束时的水位：柱子越高 = 这个领域会得越多」；
- 新增说明卡片「这几个词是什么意思？」三行：
  - **水位**：每个领域从 Lv.0 到 Lv.5 共 6 档（0 没接触 → 5 很懂），由真实行为累加，不是系统打分；
  - **证据**：每一次「算数」的行为——读完原文、高亮并自评（懂/模糊/没读过）、手动校准水位；证据够了水位才会升级；
  - **柱子**：每根柱子是当天结束时停在 Lv.几。连续几天都是 2 = 这一周一直在 Lv.2 没升降；不同领域有的是 1 有的是 2，只是因为起步不同（问卷选过「有基础」的从 2 起步，系统自动识别的从 1 起步）。
- 卡片文案：`Lv.x → Lv.y · 本周证据 N 条` → `周初 Lv.x → 周末 Lv.y · 本周留下 N 条证据（这周没升降）`；徽章「本周升级 +N」→「本周升了 N 级」；指标卡副标题「阅读原文 · 高亮自评 · 校准」→「读完 · 高亮 · 校准 次数」。

### 七、信源继续扩充：26 + 22 → **34 内置 + 44 可选 = 78 个**（14+ 品类）

- 逐一联网探活并校验最近 72 小时是否仍在更新（记录见 `build/feed_probe_v5c.txt`）。
- 新增 **8 个内置源**：中新网国际、中新网国内、中新网社会、中新网体育、东方财富（财经）、NPR News（综合英文）、Lifehacker（效率生活）、Apartment Therapy（家居生活）。
- 新增 **22 个可选源**（可选共 44）：Fast Company、Entrepreneur、MarketWatch、CNBC Top、NPR Business / Health / Science、Phys.org、InsideEVs、Electrek、ESPN、Variety、EdSurge、Inside Higher Ed、Google Blog、Android Authority、9to5Mac、MacRumors、Mashable、Product Hunt、UX Collective、Lenny's Newsletter、Ness Labs（原来可选的「中新网体育」升为内置，不再重复列出）。
- 新增 `StateKeys.defaultsSeededV5`：老用户首次启动自动补齐 8 个新增内置信源（已存在的 URL 跳过，不重复），并后台刷新一轮。
- **实话**：不存在「全网最全」的 RSS 列表。新华社 / 人民网 RSS 停更、36 氪 / 财新 / 第一财经 / 澎湃 / 极客公园 / 机器之心 / 果壳 / 丁香园等已失效或 403、BBC / NYT / Nature 等在当前网络环境不可达（本次探测也再次确认）；同时大量中文站点近年关闭了 RSS。当前 78 个是「在本网络环境下逐个实测可用、且 12-26 当天有更新」的集合，覆盖综合 / 国内 / 国际 / 社会 / 财经 / 商业科技 / 技术 / 科学 / 文化 / 健康 / 教育 / 产品职场 / 心理 / 体育 / 影视娱乐 / 汽车 / 家居生活 / 效率数码等品类。以后失效可在 SubscriptionPage 单源诊断 / 删除，或反馈给我替换。

### 八、画像补充信息：五个问题之外，再多说两句（选填）

- 新增 4 个选填字段：**当前职位 / 身份**（带快捷选项：产品经理 / 运营 / 开发 / 设计师 / 市场销售 / 内容媒体 / 教师学生 / 管理者 / 自由职业 / 创业者）、**目前在做的事 / 处境**、**接下来想达成什么（期望）**（带快捷选项：升职加薪 / 转行找方向 / 搞副业赚钱 / 提升专业技能 / 考研留学 / 带好团队 / 健康规律生活 / 提升表达沟通）、**正在做的工作 / 项目**；每项截断到 300 字，存 `app_state` 的 `profile.extra`（JSON），不动数据库表。
- 入口两处：① 问卷 Q2「你的目标」下面直接多出「再多告诉我一点」选填区；② 设置 → 我的画像 → 「6 · 再多告诉我一点（选填）」。
- 参与推荐：`ProfileView.intentText` = 目标 + 期望 + 职位 + 现状 + 项目，一起送进目标理解（16 → **17 个主题组**，新增「产品与运营」：产品经理 / 运营 / 需求 / 用户体验 / 增长 / 营销 / 转化 / PRD / A/B 测试…）；语义目标锚点文本 `semanticGoalText` = 目标 + 期望 + 项目 + 职位。**没写目标只填了补充信息也能生效**：理由写成「结合你的画像「…」：讲到 …」；写了目标时仍优先显示「和你想搞懂的「…」相关：讲到 …」。设置页「本地语义引擎」弹窗里的目标理解也同步使用合并后的画像。
- 改了「不感兴趣」/目标不硬套：`goalScore` 未达阈值（0.34）时不在理由里硬提目标 / 画像，逻辑与 v0.4 一致。

### 九、知识地图 8 个领域是哪来的？要不要改？

- **不是预设死的**，两个来源：① 问卷 Q5 你亲手选的「有基础领域」（source=问卷，Lv.2）；② 系统从你订阅内容里按关键词 / 主题自动识别出来的领域（source=本地识别，v0.4 起 Lv.1「入门」，带「自动识别 · 未校准」标签）。你订阅了 26 个跨领域信源，系统识别出 8 个左右的话题领域属正常；不想要的可在「地图 → 领域详情」删除（写入墓碑不再自动长回），也可以手动添加领域提高 / 自评水位。**按你的要求（如果基于画像就不用改），本次未改动地图领域逻辑。**

### 十、本地语义模型说明

- 新增 `docs/本地语义模型说明.md`：BAAI/bge-small-zh-v1.5（智源 FlagOpen，MIT 可商用，24M 参数、512 维、`[CLS]` 池化 + L2 归一化、最大 512 token）；实际内置文件来自 Xenova/bge-small-zh-v1.5 的 `onnx/model_quantized.onnx`（24,010,842 字节，SHA-256 `15B717C3…9BCC`）；说明了 App 内分词 → ONNX Runtime 推理 → 存 `article_embeddings` → 双锚点（目标 ≥0.47 / 阅读 ≥0.50）→ 0–14 分加分的全过程、校准方法与边界（不生成文字、长文截断、量化略掉精度、中文强于英文、主题组是规则表）。

### 测试

- 新增 `test/v05_features_test.dart`（13 例）：AI 客户端 8 例（64 token 探测 + 推理模型空正文判成功、只有 choices 也成功、缺 `/v1` 自动兜底、完整地址 + 零宽字符、400 参数被拒自动重试、数组 content / text/plain / SSE、401 与 404 文案、正式对话空内容可读提示）；服务层 5 例（加载更多 10→20→…→40 不重复 / 位置连续 / 到上限 exhausted、文章不够不硬凑、画像补充信息入库 + 跨主题打分 + 理由 + 语义文本、字段截断 300 字 + skipOnboarding 清空、信源矩阵 34 + 44 唯一且 14+ 品类）。
- 适配旧断言：`v04_features_test.dart` 信源数量改为动态对比 `kBuiltinFeeds.length`；`settings_page` 语义状态「已就绪 · 目标 + N 篇」。
- **合计 109 个自动化测试全部通过**；`flutter analyze` 0 error、0 warning（仅剩 info）。

### 构建与签名

- `flutter build apk --release` → 137,526,492 字节（约 131.2 MB），包名 `dev.relevance.relevant_to_me`，versionName 0.5.0 / versionCode 5，与 v0.3 / v0.4 同 keystore（证书 SHA-256 `bac6b305…82df4`），可直接覆盖安装 v0.4。
- 交付文件：`exports/relevant-to-me-0.5.0-android-release.apk`（137,526,492 字节，SHA-256 `F76A1A0E71682B49E75F6A375025EEFEA41479161B88A520316A80AC50C41B5B`）。

### 已知限制

- 加载更多后的「扩展阅读」可能包含略高于你当前水位的文章（v0.4 规则里这类文章原本进冷却池，v0.5 只在「加载更多」里补位用），理由会按实际命中生成；如果觉得太难可点「太难」。
- 中文 / 英文混合信源下，英文内容在「领域自动识别」上偏弱（关键词规则以中文为主），主要靠语义向量与目标 / 阶段词，推荐命中率会低于中文源。
- 应用内 WebView 打不开的站点（禁止内嵌、证书异常等）会显示失败页并提供「用浏览器打开」兜底。
- 连接测试失败时的详细错误仍会存入 `provider_configs.last_test_result`；不影响正式 AI 功能的熔断逻辑（成功即自动解除熔断）。
- 其余同 v0.4：仅 Android、自动更新非真后台、包体约 140MB、模拟器验证为主。
- **未做**：AI 对话持久化 / 每日简报 / 跨篇综述 / 学习路径（v0.4.2 计划）本版没带；中文目标在真机上的 UI 复测仍待你完成。

## [0.4.0] - 2026-12-26

主题：**真机测试反馈修复 —— 画像真正驱动推荐 + 本地语义引擎冷启动可用 + 信源扩充到 26 个 + 今日流卡片修整**。数据库结构未变（schemaVersion 仍为 2），**与 v0.3 同签名，可直接覆盖安装（versionCode 3 → 4）**；首次启动自动做一次 v0.4 数据迁移（老数据、已读、笔记、水位全部保留）。

### 修复的三个真机反馈

1. **「填完问卷，今日流和画像没有任何联系；知识地图 8 个领域全显示有基础；本地语义引擎像没起作用」**——三条根因都已定位并修复：
   - **根因 A · 首启时序抢跑**：v0.3 在 `RootGate`（首屏闸门）里就无条件后台启动抓取 + 生成精选并标记「已展示」，此时用户还在填问卷，用的是**空画像**；问卷填完再调用 `ensureTodayPicks()` 时因为今天已有精选而直接返回，**不会按新画像重排**。
     修复：首启抓取、自动更新检查、定时器统一挪到 `RootShell`（只有问卷填完 / 跳过、真正进入主框架后才启动）；`RootGate` 只保留 `app_open` 埋点与冷却激活。问卷「生成中」最后一步改为 `regenerateTodayPicksForProfile(force: true)` 按新画像重排；「我的画像」保存后同样立即重排（今天还没读过 / 跳过过任何一条时），今天已动过则尊重用户今天的阅读、明天起生效。
   - **根因 B · 目标根本没被用上**：v0.3 把目标切成 2-gram 去和文章字面比对（「怎么/么才/能挣/挣到/好多…」几乎不可能出现在文章里），`goalRel` 恒约等于 0，目标权重形同虚设。
     修复：新增 `lib/domain/goal_intent.dart`「目标理解（离线规则）」——把口语目标归到 **16 个主题组**（赚钱与副业、理财与投资、前沿科技与 AI、编程与技术、求职与就业、考研与升学、创业与做生意、自媒体与内容创作、职场与管理、健康与精力、心理与情绪、自律与个人成长、读书与表达沟通、设计与影像创作、人文与思考、生活与消费），用组内的领域词扩展匹配文章标题 / 正文（标题命中 +0.5×权重、正文 +0.12~0.18×权重，≤2 字的短词权重 0.6 防误判）；另加 6 类阶段词（在校学生 / 初入职场 / 业务骨干 / 团队或业务负责人 / 自由职业 / 转换赛道）。打分：目标命中最多 **+34 分**、阶段最多 **+10 分**；目标命中分 ≥ 0.34 时**越过领域冷却**（水位只是系统猜的，「想搞懂什么」是用户自己说的，应优先满足）。推荐理由新增两种：「和你想搞懂的「…」相关：讲到 副业、变现」「适合「在校学生」现在读：讲到 大学、学生」。
   - **根因 C · 知识地图满屏「有基础」**：v0.3 系统从订阅内容「本地识别」自动长出来的领域统一以 **Lv.2 有基础** 起步（当初是为了避免 Lv.1 时解读类文章都被判太远），导致新用户什么也没读就 8 个领域全「有基础」。
     修复：自动识别领域改为 **Lv.1「入门」** 起步（`RuleConstants.defaultLevelAutoDomain = 1`），地图卡片加「自动识别」标签与说明「系统识别的话题领域 · Lv.1 起步、未校准，不代表你的真实水平；点开可手动调整」，头部说明同步更新；只有问卷里亲自挑的「有基础领域」才是 Lv.2（source=问卷）。老用户升级迁移：`source='本地识别'` 且水位为 2 且**没有任何水位证据日志**的领域降回 Lv.1，有证据 / 手动校准过的不动。
   - **根因 D · 本地语义引擎冷启动不工作**：v0.3 只把「你读过 / 收藏 / 高亮过的文章」当锚点，新用户零锚点 → 直接返回空；没配 AI 时用户看不到任何语义效果。
     修复：把**用户目标做成第 2 类语义锚点**——`GoalIntent.expansionText`（目标原句 + 前 14 个扩展词）送进端侧 `bge-small-zh-v1.5` 算目标向量，候选文章向量与它比余弦；**用真实模型离线实测校准**（`build/calibrate_semantic.py`，onnxruntime + numpy）：原句「怎么才能挣到好多好多钱」对赚钱类文章 0.56–0.57、无关文章 0.18–0.25；加扩展词后「大学生兼职赚钱…」0.666、「副业月入过万…」0.637、「为什么总存不下钱」0.552、「小红书涨粉变现」0.546、「小生意」0.514，无关的「校招面试」0.426、「纳瓦尔」0.408、「考研」0.399、「红烧肉」0.386、「新能源车」0.281、「量子计算」0.274、「GPT-5」0.258、「AI 大模型」0.240。**阈值取 0.47**，score=(sim−0.44)/0.22。目标锚点排在文章锚点之前（分高者生效）；命中理由写「和你想搞懂的「…」意思相近」。`ensureEmbeddings` 批量 24 → 36 篇。
   - 设置 →「本地语义引擎」弹窗重写：逐步说明原理（512 维语义向量、目标锚点 ≥0.47、阅读锚点、理由样式），并实时显示**你的目标被理解成了什么**（例：「你的目标『AI』被理解为：前沿科技与 AI（关注 人工智能、AI、大模型、智能体、Agent…）」）；列表右侧状态改为「已就绪 · 目标 + 36 篇」。

2. **今日流卡片**：去掉右上角「⋯」三点图标（它打开的就是不感兴趣 / 稍后弹层，容易误解成别的菜单；长按卡片仍可呼出）；来源 / 时间独占一行，**「稍后」「不感兴趣」改为卡片底部整行各占一半的大按钮**（高 ≥40、带图标），不再被挤到屏幕外或截断；今日流 / 时间流 / 空态列表底部统一加 `MediaQuery.padding.bottom + 28`，最后一张卡片的按钮可完整滑出、不被底部导航栏遮挡。

3. **订阅源太少、太偏科技**：对 300+ 候选源逐一联网探活并**校验最近 72 小时是否仍在更新**（记录见 `build/feed_probe*.tsv`、`build/feed_fresh.tsv`）。结论：**新华社、人民网的官方 RSS 早已停更**（实测返回 200 但最新条目停在 2016–2025），36 氪 / 财新 / 第一财经 / 澎湃 / 极客公园 / 机器之心 / 果壳 / 丁香园等已失效或被 403；本网络环境下 BBC / NYT / Nature 等超时。据此重排：
   - **内置默认源 9 → 26 个，覆盖 12 个品类**：综合新闻（中国新闻网、界面新闻）、财经（华尔街见闻、雪球·今日话题、中新网财经）、商业科技（虎嗅、钛媒体、爱范儿、IT之家、量子位）、技术 / 数字生活（InfoQ 中文、阮一峰、少数派、小众软件）、科学科普（Solidot、MIT Technology Review、Quanta Magazine）、文化读书（豆瓣最受欢迎的书评、中新网文化、Aeon）、健康医学（中新网健康）、教育学习（中新网教育、芥末堆）、产品与职场（人人都是产品经理）、心理成长（Psyche、Farnam Street）。
   - **可选推荐源 9 → 22 个**：补编程（掘金、开源中国、博客园、美团技术团队、HelloGitHub、GitHub Blog、Hacker News）、AI（Simon Willison）、互联网（月光博客）、数字生活（异次元软件）、科学（NASA、ScienceDaily）、科技（Ars Technica、Wired、The Verge）、健康（Medical Xpress、STAT）、文化（豆瓣影评、Literary Hub、The Marginalian）、体育（懂球帝、中新网体育）。
   - 老用户升级自动补齐新增内置信源（`defaults.seeded.v4` 标记，已存在的 URL 跳过、不重复）；引导页 / 配 AI 页文案改为动态读取 `kBuiltinFeeds.length`。
   - **单来源上限**：候选来源 ≥8 时每个来源每天最多 2 条；4–7 个源 → 3 条；2–3 个源 → 5 条；只有 1 个源不限——避免同一家刷屏、内容重复，同时来源少时也能凑满。

### 迁移（v0.3 → v0.4，首次启动自动执行一次）

- `water.normalizeAutoDomainLevels()`：无证据的「本地识别」领域 Lv.2 → Lv.1。
- `recommend.clearTodayPicksIfUntouched()`：作废旧规则生成、且用户还没动过的今日精选，文章状态复位（selected_today / delivered → scored），随后按新规则重排；动过（读过 / 跳过 / 稍后）的不动。
- 补齐 17 个新增内置信源并后台抓取一轮。

### 测试

- 新增 `test/v04_features_test.dart`（18 例）：目标解析（「怎么才能挣到好多钱」→ 赚钱与副业 + 副业/变现/收入/创业）、标题/正文命中计分、短词打折、阶段词（含「初入职场（0–3 年）」括注）、目标命中把长文从太远提升为够得着、阶段加分、目标理由文案、空目标不硬套词表、9 源单源上限 2 / 3 源放宽到 5、语义目标锚点（无阅读记录也命中 goalAnchor=true、无关不命中、理由写「和你想搞懂的…意思相近」）、自动领域 Lv.1、迁移降水位（有证据/问卷不动）、画像保存后重排（没动过重排 / 读过不重排）、迁移作废旧精选并复位状态、26 个内置信源与 22 个可选源去重 + 品类覆盖 + 种子幂等。
- 适配旧断言：自动领域水位 2 → 1（`services_integration_test.dart` 2 处）；`v03_features_test` 保持语义理由优先（语义命中理由优先于目标关键词理由）。
- **合计 96 个自动化测试全部通过**；`flutter analyze` 0 error、0 warning（仅剩 info）。

### 模拟器实测（Pixel 8 / Android 16，全新安装 → 走完五问问卷）

- 问卷：Q1 在校学生、Q2 目标「AI」（adb 输入的 ASCII 替身，中文目标逻辑由自动化测试覆盖）、Q4 解读、Q5 只选「人工智能」；选信源页文案显示「自动内置 26 个精选信源」，共 26 源抓取约 45 秒（10 条约 10 秒出第一批）。
- **今日流**：10 条精选全部出现，来源含 虎嗅 / 华尔街见闻 / InfoQ 中文 / 中新网文化；理由出现「和你想搞懂的「AI」相关：讲到 人工智能、AI」「适合「在校学生」现在读：讲到 大学、学生」「「编程开发」正在你的复习区」；卡片右上角无三点，底部「稍后」「不感兴趣」两个整行按钮；连滑 8 次到底，最后一张卡片与按钮完整可见、不被底栏遮挡。
- **知识地图**：9 个领域——人工智能 Lv.2「有基础」（问卷所选），其余 8 个均为「自动识别」+ Lv.1「入门」+ 未校准说明；头部新增自动识别说明。
- **设置**：订阅管理显示「26 个源」，版本 `V0.4.0`，本地语义引擎「已就绪 · 目标 + 36 篇」，弹窗显示「你的目标『AI』被理解为：前沿科技与 AI（关注 人工智能、AI、大模型、智能体、Agent…）」「已理解 36 篇文章」。

### 构建与签名

- `flutter build apk --release` → 130.2 MB（见交付文件），包名 `dev.relevance.relevant_to_me`，versionName 0.4.0 / versionCode 4，与 v0.3 同 keystore（证书 SHA-256 `bac6b305…82df4`），可直接覆盖安装 v0.3。
- 交付文件：`exports/relevant-to-me-0.4.0-android-release.apk`，136,556,267 字节，SHA-256 `C5F39EB751A945F95D971C408B3122B44EA3DB4B91626680AD425143BA5D02A5`（实测 `adb install -r` 覆盖安装后原有数据、画像、向量与今日流保留，设置页语义标签完整显示）。

### 已知限制

- 内置默认源虽已联网逐一验证（2026-12-26 均新鲜），但个别站点仍可能随时间改版或限流；失效可在「订阅管理」单源诊断 / 删除。新华社、人民网 RSS 已停更，无法作为内置源；本网络环境访问 BBC / NYT / Nature 等超时，未纳入。
- 目标理解是「主题组 + 扩展词」规则 + 端侧语义向量两层：目标写得越具体越准；完全没有命中主题组时会只走语义向量（不会胡编主题词），此时语义阈值 0.47 对某些冷门目标可能偏保守。
- 中文目标在模拟器 UI 里是用自动化测试验证的（adb 无法直接输入中文），真机请用你的真实目标（如「怎么才能挣到好多钱」）再走一遍问卷。
- 首启仍需等 26 个源抓完（约 45 秒；第一批约 10 秒出现，但问卷「生成中」页会等到全部抓完）；「第一批提前出片」在问卷流程里仍未提前结束等待。
- 其余同 v0.3：仅 Android、自动更新非真后台、包体约 130MB、未在真机验证。

## [0.3.0] - 2026-12-26

主题：**体验补全 + 端侧本地语义引擎 + 正式签名与新图标**。数据库升级到 schemaVersion 2（新增 `ArticleEmbeddings` 向量表，旧数据自动迁移，阅读记录、笔记、水位全部保留）。**注意：签名从 debug 演示签名换成了正式 release 签名，v0.2 不能直接覆盖升级——请先在旧版「数据管理 → 导出 JSON」备份，卸载旧版后再装本版。**

### 新增

- **应用图标**：全新设计并替换——深墨绿渐变底 + 白色「翻开的书 × 水波（水位线）」符号；输出 5 个密度 legacy 图标与自适应图标前景（`mipmap-anydpi-v26/ic_launcher.xml`，背景 `#2E6B5E`）；已在模拟器桌面实测显示正常（圆形遮罩）。
- **正式 release 签名**：`android/app/release-keystore.jks`（alias `relevant_to_me`，有效期 10000 天）+ `android/key.properties`（已加入 `.gitignore`）；`build.gradle.kts` 读取签名配置，release 包使用正式签名（证书 SHA-256 `bac6b305…82df4`）。**keystore 文件与密码请务必备份，丢失后无法覆盖升级。**
- **端侧本地语义小模型（离线、不花钱、不传数据）**：内置 `bge-small-zh-v1.5` 量化版（约 24MB，512 维）ONNX 模型，通过 ONNX Runtime（`onnxruntime-android` 1.20）在手机本地算文章语义向量：
  - 新 `SemanticTokenizer`（WordPiece 分词，中文逐字、英文小写、[CLS]/[SEP] 规则）+ `LocalSemanticEngine`（MethodChannel 调 Kotlin 侧推理，L2 归一化、余弦相似度、float32 BLOB 存取，非 Android 平台自动降级）+ `EmbeddingService`（为最近 24 篇文章补向量；
  - 每日精选打分时：取你最近读过 / 收藏 / 做过笔记的最多 12 篇做锚点，算候选文章与锚点的语义相似度，相似度 ≥0.5 才命中并加分（最多 +8 分），推荐理由写「和你最近读过的《X》意思相近」；
  - 新表 `ArticleEmbeddings`（articleId / vector BLOB / model / dim / updatedAt），`schemaVersion` 1 → 2 自动迁移；清空数据、删除订阅时同步清理孤儿向量；
  - 模拟器实测：设置页显示「本地语义引擎 · 已就绪 · 已理解 24 篇」；飞行模式下冷启动仍正常推荐。
- **AI 能力 9 → 11 项**（仅 AI 激活时显示）：
  - **AI 今日简报**：今日流顶部渐变卡，把今天 10 条精选压成 ≤120 字的 2–3 句导语（缓存到 `ai_artifacts`，当天不重复调用，可点重新生成）；
  - **AI 三句话速览**：文章详情内一键生成「这篇到底说了啥」（3 句以内，缓存复用）。
- **我的画像 / 随时改问卷**：设置 →「我的画像」，可随时修改阶段、目标、阅读深度、不想看、有基础的领域（最多 6 个）；跳过问卷的用户在今日流顶部有「补填画像」按钮，补完后立即按新画像重排。五问问卷本身不再支持「其他（自行填写）」阶段手写项（可点「业务骨干」等最接近的，再在画像页写目标）。
- **领域可自己增删**：知识地图右上角「+」添加自定义领域（≤12 字，起步 Lv.1 入门，已有文章自动补标签）；领域详情右上角「⋮ → 删除领域」（二次确认，删除水位记录与文章上的该领域标签，已读与笔记保留；删除后本地自动识别不再重建，需要时可手动再添加）。
- **搜索与筛选**：今日流右上角搜索图标 → 搜索页，按标题 / 正文 / 摘要关键词搜索，可按领域与来源横向筛选；无筛选显示最近 20 条，有筛选最多 80 条；结果带领域、已读 / 稍后读标记，点进详情。实测搜「AI」找到 98 篇。
- **稍后再读清单**：今日流点「稍后」不再只是丢进冷却池，而是进入「稍后再读」清单（v0.3 位于设置页；v0.6.0 起入口移到「我的笔记 → 稍后再读」）；清单里可按加入时间倒序查看、显示已读进度条、「继续读」或「移回」（移回后回到精选候选）。
- **阅读进度记忆**：文章详情自动记录滚动进度（分 5% 粒度），重开时回到上次位置并提示「已回到上次读到的位置（X%）」；稍后再读清单与今日精选卡片显示「已读 X%」。
- **系统 TTS 朗读**：文章详情右上角耳机图标一键朗读全文（调用系统 TextToSpeech，中文、1.0 倍速、长文自动按 ≤2200 字切块续读），再点停止；不联网、不花钱、不配 AI 也能用。已在模拟器确认拉起 Google TTS（cmn-CN 合成；真机出声待用户实测）。
- **自动更新**：设置 →「自动更新」，可选 每 6 小时 / 每 12 小时 / 每天 / 关闭；应用运行中每 20 分钟检查一次、回到前台时也会检查，到期静默抓取 + 本地语义理解 + 重新出精选。**取舍：未使用 WorkManager，应用被系统杀掉后不会后台定时抓取**（避免与 Flutter 3.50 / AGP 9.3 的兼容风险）。
- **首启更快更稳**：`ensureSubscriptionsSeeded()` 毫秒级写入 9 个默认源后即返回，抓取改为 4 并发 worker 在后台进行，不阻塞首屏；今日流顶部显示「正在抓取：X（d/t）」进度；抓取 UA 改为 `RelevantToMe/0.3 (private RSS reader)`。实测冷启约 13 秒出 10 条精选（v0.2 约 40 秒）。
- **设置页更新**：新增「我的画像」「稍后再读（N 篇）」「自动更新（每 6 小时）」「本地语义引擎（状态 + 已理解 N 篇 + 说明弹窗）」入口；关于页版本 `V0.3.0`、隐私条目补充本地语义模型与系统朗读、技术栈补充 ONNX Runtime / TextToSpeech。
- **新增 3 个页面**：我的画像、搜索与筛选、稍后再读；页面总数 13 → 16。
- 版本号 0.3.0（versionCode 3），`kAppVersion='0.3.0'`。

### 变更 / 修复

- 「稍后」从直接进冷却池改为进「稍后再读」清单（`status=deferred`，不增加跳过次数、不进冷却池）；已读文章点稍后也按 deferred 处理。
- 从稍后再读清单打开文章后仍保留在清单中（修复打开后即从清单消失的问题）。
- 知识地图添加 / 删除领域后，地图与领域列表即时刷新。
- 今日流新增两个 `ref.listen`：首启完成、数据版本变化时自动刷新精选 / 今日信息 / 时间流 / 冷却池 / AI 状态 / 领域 / 周回顾 / 语义状态。

### 测试

- 新增 `test/v03_features_test.dart`（17 例）：WordPiece 分词、向量归一化 / 余弦 / BLOB 往返、EmbeddingService 命中与冷启动不命中与不可用降级、稍后再读 / 移回 / 阅读进度、自定义领域增删与墓碑、语义加分进 ZPD 与理由、TTS 文本整理、自动更新间隔与关闭、DB v2 向量表随 clearAllData 清空、ensureSubscriptionsSeeded 快速空操作。
- `test/app_flow_test.dart` 适配首启异步进度动画并新增「我的画像」「稍后再读」断言。
- 合计 **78** 个自动化测试全部通过；`flutter analyze` 0 error（剩 34 条 info，多为框架版本导致的 `flutter/material.dart` deprecated 提示）。

### 构建与签名

- `flutter build apk --release` → `app-release.apk`，130.1 MB（136,392,447 字节），含 arm64-v8a / armeabi-v7a / x86_64；包名 `dev.relevance.relevant_to_me`，versionName 0.3.0 / versionCode 3，minSdk 24 / targetSdk 36。
- 签名：`apksigner verify --print-certs` 通过，证书 DN `CN=Relevant To Me, OU=App, O=RelevantToMe, L=Beijing, ST=Beijing, C=CN`，SHA-256 `bac6b305d47fa52570b416deb7aefc7c3282107466d02a078cbc58c1d4982df4`。
- APK SHA-256：`148559451A9C5B327FF3EEE71699DF1AA1330378138BD835BEA75DB52BC0CAA0`；交付文件 `exports/relevant-to-me-0.3.0-android-release.apk`。

### 已知限制

- 首启「第一批先出片、慢源后台补」未达预期：当前仍是抓取全部源后一次性出精选（冷启约 13 秒，v0.2 约 40 秒），代码中已有提前出片尝试但实测未提前生效，留待 v0.4 排查。
- 自动更新仅在应用运行 / 回到前台时检查，**进程被杀后不会后台定时抓取**。
- APK 130 MB 偏大（ONNX Runtime 三 ABI 原生库 + 24MB 量化模型）；首次使用需把模型从 assets 拷到 filesDir 并加载（约 1–2 秒）。
- 未配置 AI 时简报 / 速览入口隐藏，真实 Key 下的生成质量未在模拟器验证。
- TTS 没有朗读进度条 / 自动翻页 / 高亮跟随，真机中文语音包是否可用待用户实测。
- 搜索无关键词高亮、无「只搜标题」，有筛选时最多 80 条。
- 未在真机测试，仅 Android 16 模拟器；仅 Android 构建。

## [0.2.0] - 2026-12-26

主题：**开箱即用 + 离线个性化引擎 + AI 能力扩展**。数据表结构未变，可直接覆盖安装 0.1.0。

### 新增

- **内置 9 个默认订阅源（首启自动写入并抓取）**：少数派、阮一峰的网络日志、量子位、InfoQ 中文、爱范儿、虎嗅、钛媒体、Solidot、人人都是产品经理——2026-12-26 对 37 个候选源逐一联网探活后筛选；v0.1 预设中已失效的机器之心 / 36氪 / 果壳 / 极客公园等已替换。首次启动自动写入 → 抓取 → 本地标注 → 直接生成今日精选，不需要点任何设置。
  - `FeedService.seedDefaultSubscriptions()`（只入库、按 url 去重）；`AppServices.ensureDefaultsSeeded()`（记忆化调度，已有订阅时什么都不做）。
  - 引导页「下一步」默认使用内置默认信源；可选推荐源另存 9 个（The Verge、MIT Technology Review、GitHub Blog、博客园、开源中国、HelloGitHub、美团技术团队、界面新闻、Simon Willison）。
- **跳过问卷不再空窗**：`ArticleService.ensureLocalDomains()` 在抓取后按内置主题词库（每领域 20–30 个中英关键词）自动长出 `source='本地识别'` 的领域（起步 Lv.2）并给文章补标 topics；`todayInfoProvider` 始终生成今日精选，跳过问卷也直接给带理由的精选，顶部一行说明「默认画像 + 离线规则为你挑选」。
- **离线个性化引擎（不联网、不调 AI）**：新建 `lib/domain/interest_model.dart`——阅读 +1 / 收藏 +1.5 / 高亮与笔记 +2 / 跳过 −0.8，21 天半衰期；产出领域偏好权重（−2.5～3.5）与高亮关键词偏好（最强 60 个）；打分时偏好领域最多 ±9 分、关键词命中最多 +9.6 分；理由新增「你最近标注过「kw」相关内容」「你在「领域」已读过 N 篇，这是下一步」「你在「领域」读过《标题》」。
- **AI 能力 6 → 9 项**（仅 AI 激活时出现，未配置 / 纯 RSS / 熔断时自动隐藏）：
  - **和这篇文章聊聊**：就当前文章多轮问答（带正文前 3500 字 + 最近 6 轮上下文，回答 ≤180 字，先结论后原文依据，原文没写会明说「文章没提到」）；入口：详情页 AppBar 图标、AI 摘要下方卡片、划选菜单上方。
  - **划词 AI 解释**：选中一句话 → 弹层用人话解释（≤120 字）。
  - **AI 写笔记**：笔记弹层「没思路？让 AI 先写一版（可改）」，生成一句话概括 + 2 条要点并可手改后保存。
  - 对应任务类型名：`文章问答`、`划词解释`、`AI笔记`，共用队列、重试、熔断与 `ai_tasks` 记录。
- **知识地图空态**：说明领域会自动从订阅内容里识别，新增「从订阅里识别领域」按钮。
- 版本号 0.2.0（versionCode 2），`kAppVersion` 统一版本展示。

### 测试

- 60 个自动化测试全部通过（v0.1 为 45）：新增 `interest_model_test.dart` 7 例；`recommendation_test.dart` +3 例；`services_integration_test.dart` +5 例（默认源种子幂等、本地领域自动生长、跳过问卷离线出精选、兴趣事件派生、新 AI 能力未配置时短路）；`app_flow_test.dart` 更新描述。
- `flutter analyze` 0 error / 0 warning。

### 已知限制（v0.2 未变）

- 无后台定时抓取（仍为手动 / 首次自动抓取）；无文章搜索；设置里暂无重做问卷入口；release 仍为模板 debug 演示签名；仅 Android。以上列入 v0.3 及之后，详见当时内部路线记录（不随开源仓库提供）。

## [0.1.0] - 2026-12-26

首个 Android V1 版本，对应《与我有关-V1 需求规格》v1.0（AC-01 ~ AC-12）。

### 新增

- **冷启动**：五问问卷（阶段 / 目标 / 不想看 / 深度 / 已有基础领域），进度持久化断点续填；可跳过问卷走默认画像；首次订阅建议与 AI 配置（可跳过）三步引导。
- **今日流**：每日 ≤10 条精选卡片，带水位标记（够得着 / 复习 / 略挑战）、来源、预计时长、相关理由；长按不感兴趣（太难 / 无关 / 重复 / 信源差）、稍后入冷却池；空态浮现旧高亮；刷新失败给出失败态提示。
- **文章详情**：桥接卡（AI 不可用时显示生成入口 / 无卡降级）、AI 摘要（标注「AI 生成，仅供参考」）、正文（可选中，上下文菜单「高亮」）、前置概念解释卡（最多 3 张，可展开）、底部「高亮 / 笔记 / 收藏 / 阅读原文」；来源与抓取时间标识。
- **高亮自评与水位**：高亮后即时自评「懂 / 模糊 / 没读过」→ 写 `water_level_log`；连续 3 次「懂」类证据水位 +1（上限 5）；每领域每周最多 +1 防抖；领域详情可手动校准（`trigger_type=manual`，不计入升级）。
- **订阅管理**：新增 / 编辑 / 删除 / 启停 / 分组 / 单源刷新 / 全部刷新；14 个预设源 + 任意 RSS / Atom / JSON Feed；ETag / Last-Modified 条件请求；添加失败入库回滚。
- **知识地图**：领域卡（领域名、水位五点、近 7 天证据、成长中 / 新开拓 / 停滞状态）；顶部统计卡；领域详情（水位卡 + 手动校准、下一步建议读、证据时间线）。
- **我的笔记**：笔记 / 高亮 / 收藏三段切换，删除确认、取消收藏。
- **每周回顾**：成长时刻卡（本地统计版 + 手动触发 AI 版）、4 个指标（精选数 / 命中率 / 证据 / 读过 + 笔记）、各领域 7 天水位柱状序列、**脱敏分享图**（PNG 经系统分享，仅领域名 / 水位曲线 / 统计数字）。
- **AI 配置（BYOK）**：6 个 OpenAI 兼容预设 + 自定义；Base URL / API Key / 模型 / 温度 / 超时；连接测试并展示成功耗时或 401、超时、限流、配额等原因；API Key 存 `flutter_secure_storage`。
- **AI 任务与熔断**：领域标注、摘要、相关理由、桥接卡、前置概念、周成长时刻；`queued → calling → succeeded | failed | skipped`；失败指数退避重试（<2 次）；连续 3 个任务同类失败自动熔断并降级规则模式；测试连接成功自动解除熔断；纯 RSS 模式关闭全部 AI 调用。
- **冷却池**：太远 / 重复 / 信源待观察三段列表、到期说明、移出冷却池。
- **数据管理**：全量 JSON 导出并系统分享；备份文件导入（MethodChannel 调系统文件选择器，先预览各表条数再确认）；一键清空（二次确认，可选先导出）；导出文件不含 API Key。
- **设置 / 关于**：AI 状态灯、纯 RSS 开关、每周回顾 / 冷却池 / 数据管理入口、关于页（简介、数据隐私、GPL-3.0）。
- **本地埋点**：今日流打开、卡片点开、理由展开、高亮 / 笔记频次、周回顾查看、熔断次数等，只写本机 `analytics_local` 表。
- **合规与开源**：GPL-3.0 `LICENSE`、本 `CHANGELOG`、`README`（含定位 / 架构 / 构建说明）、`docs/架构说明.md`、`docs/验收对照.md`。

### 测试

- 45 个自动化测试：纯逻辑（水位规则 / 推荐引擎 / Feed 解析）、组件冒烟、真实 SQLite 内存库服务集成（13 项场景）、整机 App 流程 widget 测试。

### 已知限制

- 仅 Android；release 使用模板 debug 签名（演示签名）；无后台定时抓取；心光数据导入为 V1 占位。