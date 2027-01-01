# 与我有关（relevant_to_me）

把「你订阅了什么」升级为「你现在应该读什么」——以读者知识水位为中心、按维果茨基最近发展区（ZPD）重组信息流的开源 AI 阅读器。

[![Version](https://img.shields.io/badge/Version-0.8.1-B26A2C.svg)](#下载与校验)
[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B.svg)](https://flutter.dev)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-2E6B5E.svg)](LICENSE)

> 只推「水位内（复习）」和「水位 +1（够得着）」的内容；本地优先、开源、零遥测，不配置 AI Key 也能完整使用。官网：[https://freeidea.cc](https://freeidea.cc) · 开发者：虽不失本心

## 核心亮点

- **ZPD 严格守门**：领域水位 0–5 级，由读完 / 高亮自评「懂」/「太难」等真实证据双向校准；太远内容先进冷却池，加载更多也不放宽水位，目标与画像只影响同水位内排序和理由。
- **三层内容供给**：首启 11 个精选 RSS 源 + 67 个可选推荐源（共 78 个）；可粘贴链接「存文章」；内置 32 条公版 / CC0 离线内容包，外部断流时按水位补位。
- **7 天主题路线**：首页常驻「生成 / 继续 7 天路线」入口（无路线也能随时开始）；按目标与水位生成“文章 + 书籍章节 + 概念卡 + 自检题”，必须真实读完 / 答对 / 完成自评才写证据；配套间隔复习、成长证据册与 AI 陪读（未配 Key 自动降级离线建议）。
- **每日阅读仪式与记忆点**：今日流顶部有「今日阅读签」（宜 / 忌 + 签语，可换一签）与「今日首读」主推荐卡；知识地图用水位地形图展示各领域水位，路线页用 7 天小径标记进度，书架为每本书自动生成纸感书封，读完 / 内化 / 通关都有一次性的完成仪式弹层。v0.8.1 起今日流把工具入口收进右上角「···」，路线 / 复习 / 简报 / 上手卡合并成一条可展开的「今日安排」，首屏只留签、今日首读和一条安排，下面直接接「继续读」。
- **本地书架**：导入自己的 TXT / Markdown / EPUB（原生解析，无额外 Dart 依赖），本地切章与难度评估，按水位和领域筛选；章节读完复用同一套真实阅读口径。
- **离线优先 · BYOK**：端侧 `bge-small-zh-v1.5` 量化语义模型约 24MB，断网也能算相关性；AI 仅使用你自己配置的 OpenAI 兼容端点，Key 存 Android Keystore，不参与今日流主筛选。

## 设计原则

- **水位不是积分**：只用来决定“现在读什么”，不做排行榜、不制造焦虑，断签不惩罚。
- **够得着优先**：宁少不滥，严格守住“水位内 / 水位 +1”；“太难”与“不感兴趣”都是有效反馈。
- **证据驱动**：读完、自检、概念卡、章节读完共用同一套真实阅读口径；AI 不替用户决定水位。
- **本地优先**：核心体验不依赖云端账号或服务端；AI 是 BYOK 的可选增强。
- **开源可审计**：无统计、无遥测、无广告；数据可导出、可清空，用户拥有最终控制权。

## 它能做什么

- **今日流**：每日首批 10 条，附一句本地规则或 AI 理由；只推水位内与水位 +1，上滑最多加载到 40 条；「不感兴趣」按 4 类原因进冷却池。每天先抽一支阅读签，再读「今日首读」；搜索在顶栏，成长回顾 / 冷却池 / 稍后再读在右上角「···」；路线、复习与简报收在一条「今日安排」里，点开即可查看，全部读完有庆祝卡。
- **文章详情**：离线桥接卡 / 前置概念卡、AI 摘要与三句话速览、富文本正文、高亮自评、笔记、收藏、TTS 朗读与应用内 WebView 阅读原文。
- **7 天路线与复习**：「生成 / 继续 7 天路线」入口常驻今日流（无路线也可随时进入）；上手卡第②步直接滚动到第一条今日精选；文章真实读完、自检答对、概念卡完成才推进；路线页的 7 天小径可点击定位到对应天；答对的自检 / 概念卡进入间隔复习，答错会留在复习页展示正确答案与解析，可一键加回当前路线再练一次。
- **本地书架与阅读**：书架与章节阅读独立成页，支持 TXT / MD / EPUB，按领域与水位筛选，为每本书生成自动书封，读完章节写入同一套真实阅读证据。
- **知识地图**：领域水位 0–5 级以水位地形图呈现，卡片带领域色徽章，自动识别的话题可随时点开调整。
- **沉淀与成长回顾**：笔记 / 高亮 / 收藏三胶囊；每周回顾水位曲线、命中率、证据与读完统计；成长证据册可导出本地 Markdown 报告。
- **搜索与订阅管理**：全文搜索含上下文片段与筛选；78 个可选源（首启 11 个）、源健康三态、失败重试与一键替换；支持自定义 RSSHub 兼容实例。
- **数据主权**：全量 JSON 导出、导入预览与一键清空；导出不含 API Key；书架正文不随备份带走，导入后重新选择本地文件即可补回。

## 界面预览

| 今日流 · 路线进度卡 | 知识地图 · 书架锚点 |
|---|---|
| ![今日流](docs/screenshots/v072/today_with_route.png) | ![知识地图](docs/screenshots/v072/map_shelf_anchor.png) |
| **本地书架** | **沉淀 · 笔记 / 高亮 / 收藏** |
| ![书架](docs/screenshots/v072/bookshelf.png) | ![沉淀](docs/screenshots/v072/notes_sediment.png) |

> 以上为 Android 16 模拟器运行正式签名包的界面记录（截图取自 v0.7.2；v0.8.0 起今日流新增每日阅读签与今日首读 Hero，知识地图新增水位地形图，路线页新增 7 天小径，书架新增自动书封与完成仪式弹层；v0.8.1 起今日流首屏进一步收拢为「签 + 今日首读 + 今日安排一条」）。

## 分享你的成长

v0.7.2 将分享图重做为三类可传播作品卡：**观点卡**（周回顾主卡）、**路线成果卡**（完成 7 天路线自动生成）、**洞察卡**（文章高亮 / 路线一句话输出）。三类卡片统一视觉规范，3 倍像素导出（1080×1920），支持 9:16 长图与 1:1 方图，自动脱敏——不含订阅源名、文章 URL、笔记原文与任何个人身份信息；底部统一「与我有关 · https://freeidea.cc · 虽不失本心」与随包离线静态二维码（无 UTM、不联网、零追踪）。

| 观点卡样例 | 路线成果卡 | 洞察卡 |
|---|---|---|
| ![观点卡](docs/screenshots/v072/opinion_card.png) | ![路线成果卡](docs/screenshots/v072/route_result_card.png) | ![洞察卡](docs/screenshots/v072/insight_card.png) |

**可直接复制的转发文案：**

```text
把「你订阅了什么」变成「你现在应该读什么」。开源、本地优先、零遥测的 AI 阅读器「与我有关」：https://freeidea.cc
```

## 下载与校验

- **最新版**：[GitHub Releases · v0.8.1](https://github.com/BlankFa1ry/relevant-to-me/releases/tag/v0.8.1)
- **官方直链**：[relevant-to-me-0.8.1-android-release.apk](https://github.com/BlankFa1ry/relevant-to-me/releases/download/v0.8.1/relevant-to-me-0.8.1-android-release.apk)（141,430,053 字节）
- **国内加速**（第三方免费代理，可能失效或限速，以官方直链为准）：[ghproxy.net 加速下载](https://ghproxy.net/https://github.com/BlankFa1ry/relevant-to-me/releases/download/v0.8.1/relevant-to-me-0.8.1-android-release.apk)
- **APK SHA-256**：`C2BF32D1C1441B630D9083CDD9920878D55243E9170FC2C44C6655873195A883`
- **签名证书 SHA-256**：`cda57bbc3da42de34bb09d23fa10e24063de27dab1ceacc35d3ed1e3438908ed`
- **升级**：与 v0.8.0 / v0.7.4 / v0.7.3 / v0.7.2 / v0.7.1 / v0.7.0 / v0.6.2 / v0.5.2 同一正式签名，可直接覆盖安装并保留数据；v0.8.1 给今日流首屏减负——工具入口收进右上角「···」，路线 / 复习 / 简报 / 上手卡合并成一条可展开的「今日安排」，签与首读都压薄；v0.8.0 带来的每日阅读签、今日首读 Hero、水位地形图、自动书封、7 天小径与完成仪式，以及复习页不闪屏、答错解析常驻、路线已完成回执、删除订阅清路线步骤、导入备份后清本机 Key 等改动全部保留；首次启动升级自 v0.7.2 及更早版本时仍会清洗旧版残留的脏 AI 理由与脏缓存。APK 仅作为 Release 附件发布，不提交进 Git。

## 快速开始

环境要求：Flutter ≥ 3.44（验证环境 Flutter 3.50.4 / Dart 3.14.4）、JDK 17、Android SDK（API 36，build-tools 36.0.0）。

```powershell
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --release --no-pub
```

- 首次启动自动写入 11 个精选 RSS 源并抓取；不配置任何东西即可使用纯 RSS + 本地规则 + 端侧语义引擎。
- 可选：在「设置 → AI 服务配置」填入任意 OpenAI 兼容端点（内置 10 个预设 + 自定义）启用摘要 / 简报 / 陪读等 BYOK 能力；不填则全部核心能力照常可用。
- 正式签名不随仓库分发：本地构建请将 keystore 与密码放在 `android/key.properties`，或使用环境变量 `RELEVANT_TO_ME_STORE_PASSWORD / KEY_PASSWORD / KEY_ALIAS / STORE_FILE`；`key.properties` 已在 `.gitignore` 中。
- 国内网络如遇 sqlite3 构建依赖下载慢，可参考 `pubspec.yaml` 末尾的镜像配置。

## 技术栈

| 层 | 选型 |
|---|---|
| 框架 | Flutter 3.50 / Dart 3.14（Material 3） |
| 状态 | Riverpod 3 |
| 数据库 | Drift + SQLite NativeDatabase（schemaVersion 4，21 张表） |
| 网络与解析 | Dio 5；自研 RSS 2.0 / Atom / JSON Feed 解析（xml + html） |
| 端侧语义 | ONNX Runtime Android + `bge-small-zh-v1.5` 量化模型（约 24MB） |
| 朗读 | Android TextToSpeech（MethodChannel） |
| 密钥 | flutter_secure_storage（Android Keystore） |
| 分享与相册 | share_plus + 原生 MediaStore MethodChannel |
| 应用内网页 | webview_flutter（受限 WebView，默认禁用 JS） |

## 工程结构

```text
lib/
  core/       常量、主题、设计色（AppColors）
  data/       Drift 数据表与数据库迁移
  domain/     水位 / ZPD / 推荐 / 离线概念卡 / 提示词防线 / 解析与预取
  services/   抓取、文章、路线、书架、成长、复习、AI、导出、相册保存、分享
  ui/         今日流 / 书架 / 地图 / 沉淀 / 路线 / 设置 / 分享卡 / 订阅管理
  providers.dart
android/      MainActivity.kt（原生相册保存 / EPUB 文件选择 / ONNX / TTS）
assets/       models（本地语义模型）· offline_pack（32 条离线内容）· share（官网静态二维码）
test/         267 例自动化测试（含 v0.8.1 首页「今日安排」收起/展开与顶栏菜单、v0.8 趣味化与复习/路线回归、v0.7.4 陪读防循环、v0.7.3 路线入口 smoke、v072 提示词防线、缓存清洗与分享卡脱敏）
docs/         架构说明、本地语义模型说明、内置内容来源与许可、公开版验收对照
```

## 常见问题

- **不配置 AI Key 能用吗？** 能。RSS 抓取、ZPD 推荐、水位、路线、书架、搜索、导出、分享卡全部本地可用；AI 功能是纯可选项。
- **今天为什么不足 10 条？** 严格 ZPD 守门优先于凑数：外部内容不足时由离线内容包与书架章节补位，仍不足就如实减少条数。
- **要联网吗？** 抓取 RSS 与阅读原文需要网络；端侧语义模型、离线内容包、本地书架、水位与分享卡生成均可离线工作。
- **分享卡会泄露我的订阅或笔记吗？** 不会。三类卡片只带聚合水位、观点句、选中摘句 / 本人备注与文章标题等最小字段，底部只有官网与静态二维码，不含渠道参数。
- **如何参与贡献？** 先读 [CONTRIBUTING.md](CONTRIBUTING.md)；发现安全问题按 [SECURITY.md](SECURITY.md) 私下报告，不要在公开 Issue 中贴敏感信息。

## 隐私与数据

- **零服务端、零遥测**：不含统计 / 广告 / 推送 SDK，不加入分享埋点或追踪参数；订阅、文章、笔记、水位、向量、书架元数据与本地统计只保存在设备内 SQLite，可一键导出 / 清空。
- **主动请求范围**：只包括你订阅的 Feed、你配置的 AI 端点、你主动粘贴的 http(s) 链接页面，以及阅读原文时由应用内 WebView 加载的原文站点。**阅读原文**时该站点可能收到你的 IP、UA 与 Cookie；默认禁用 JavaScript，进入 / 跨站 / 退出清空 Cookie，拦非 http(s) 跳转与文件下载，正文图片默认不自动加载。
- **存文章与 RSSHub**：不批量抓取、不维持登录态、不绕过验证码或签名，遇 401/403 即停并提示；RSSHub 桥接不内置默认实例，只有你自填地址并确认后才访问。
- **离线内容与本地书架**：离线内容包不联网、不上传；书架只解析你主动选择的本地文件，正文只存本机，备份只带书籍元数据与进度、不带书原文。
- **API Key**：只存 Android Keystore，不写数据库、不进导出备份；未配置 Key 时 AI 请求为 0。
- **分享卡**：本机离线生成与保存（Android MediaStore，不额外申请存储权限），二维码指向官网首页，不带任何渠道参数。

完整口径见 [PRIVACY.md](PRIVACY.md) 与 [SECURITY.md](SECURITY.md)。

## 测试与文档索引

本地已验证：`flutter analyze --no-pub` **0 error / 0 warning**（76 条 info）；`flutter test --no-pub` **267 例全部通过**；`flutter build apk --release --no-pub` 成功，`apksigner verify --print-certs` 证书指纹与 v0.5.2 以来一致。v0.8.1 重写了今日流入口测试以覆盖「工具收进 ··· 菜单」「今日安排默认收起、点开才显示路线 / 复习 / 简报 / 上手卡」「路线入口仍常驻且一键直达」；v0.8.0 在 `test/v08_delight_test.dart` 的 7 例回归（每日签、今日首读 Hero、水位地形图、复习答错解析常驻且不转圈、路线回执、删订阅清路线步骤）继续保留；v0.7.4 的陪读防循环、v0.7.3 的路线入口 smoke 与 v0.7.2 的提示词防线、缓存清洗、相册保存通道和分享卡脱敏测试也继续保留。

真机待实测：真机安装 / 覆盖升级、真实相册落盘与权限引导、系统分享面板、AI 真实端点、WebView 原文加载、书架系统文件选择、TTS 等交互项统一标「待实测」，本仓库不将模拟器或本地测试写成真机已验证。

- [CHANGELOG.md](CHANGELOG.md) — 历代版本明细与每个版本的验证记录
- [docs/架构说明.md](docs/架构说明.md) — 模块划分、数据表与关键流程
- [docs/本地语义模型说明.md](docs/本地语义模型说明.md) — BGE-small-zh-v1.5 来源、原理与边界
- [docs/内置内容来源与许可.md](docs/内置内容来源与许可.md) — 32 条内置离线内容逐条来源 / 许可
- [docs/验收对照.md](docs/验收对照.md) — 公开版验收对照（自动化覆盖与行为验证）
- [CONTRIBUTING.md](CONTRIBUTING.md) · [SECURITY.md](SECURITY.md) · [PRIVACY.md](PRIVACY.md)

## 参与与支持

欢迎提交 Issue 与 Pull Request；提交前请先看 [CONTRIBUTING.md](CONTRIBUTING.md)，安全问题请按 [SECURITY.md](SECURITY.md) 私下报告。项目坚持免费、开源、离线优先与零遥测；如果它对你有帮助，欢迎把上面那张观点卡或转发文案分享给同样在信息过载里找方向的人。

## 许可证

[GNU General Public License v3.0](LICENSE) © 2026 与我有关 contributors
