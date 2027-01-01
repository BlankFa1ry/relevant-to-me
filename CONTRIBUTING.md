# 参与贡献（Contributing）

感谢你愿意改进「与我有关」。这是一个本地优先、零遥测的开源 Flutter 阅读器，提交前请先了解下面的约定。

## 开发环境

- Flutter 3.50.4（stable）/ Dart 3.14.4
- JDK 17
- Android SDK：API 36，build-tools 36.0.0
- 首次拉取代码后执行 `flutter pub get`（国内网络可按 `pubspec.yaml` 末尾镜像配置）

## 本地检查

每个 PR 都必须通过与 `.github/workflows/ci.yml` 相同的检查：

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

- `flutter analyze --no-pub` 必须 0 error / 0 warning（info 不阻断，但请勿新增明显问题）。
- `flutter test --no-pub` 必须全绿；改动行为时同步补测试或更新受影响断言，**不要删除测试或改文档来掩盖问题**。
- 涉及 UI / Android 原生 / 系统权限 / 相册 / 分享 / 文件选择的改动，请在 PR 里说明本地验证方式；未真机验证的项请如实标「待实测」。

## 改动边界

- 不新增第三方统计、埋点、广告、推送或追踪 SDK / 域名 / 渠道参数。
- 不新增第三方 Dart 依赖，除非在 Issue / PR 中说明必要性并确认不影响离线可用与安装包体积。
- 不抓取需要登录、验证码或签名绕过的站点；贴链接功能只解析用户主动提供的公开 http(s) 页面，遇 401/403 停止并提示。
- 保持离线优先与 BYOK：未配置 AI Key 时核心能力必须完整可用；AI 不能替代本地 ZPD 守门。
- 分享卡必须保持脱敏：不包含订阅源名、文章 URL、笔记原文、API Key 或任何个人身份信息。
- 外部链接只允许官网 `https://freeidea.cc` 与官网静态二维码；不要加 UTM 或渠道参数。
- 不要提交 keystore、`android/key.properties`、API Key、真实备份文件或 APK 产物。

## 提交与 PR

1. 从 `main` 切出主题分支（如 `fix/xxx`、`feat/xxx`）。
2. 提交信息用短句说明「改了什么 / 为什么」，一次提交聚焦一件事。
3. 填写 [PR 模板](.github/PULL_REQUEST_TEMPLATE.md)，列明改动文件、验证命令与结果、真机待实测项。
4. 涉及用户可见行为或界面变化时，附截图或简短说明；涉及隐私口径变化时同步更新 `PRIVACY.md`、关于页与相关文档。
5. 维护者会尽量在空闲时间回复；请保持讨论就事论事。

## 报告问题

- 普通 Bug / 功能建议请按 Issue 模板提交。
- 安全问题请**不要**发公开 Issue，按 [SECURITY.md](SECURITY.md) 私下报告。

## 许可证

提交贡献即表示你同意以 [GPL-3.0](LICENSE) 许可发布你的贡献，并确认你有权提交相关代码与内容。
