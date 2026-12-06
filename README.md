# 广工商极速课表 (`gdbtu-kebiao`)

专为广东工商职业技术大学设计的极速离线课表 App：**首次登录统一身份认证自动同步整学期课表与校历，之后离线秒开直达「今日课程」**。

## 核心特性
- **零点击全自动同步**：内置 WebView 登录统一身份认证（WebVPN + CAS），登录成功后自动免密跳转教务电脑端、识别当前教学周与开学日，一次性抓取整学期全部课程（含单双周、4 节连堂去重、无固定时间公选课）。
- **100% 本地隐私优先**：所有课表与账号会话仅保存在手机本地，不向第三方服务器上传任何个人数据。
- **轻量远程规则热更新**：仅从 `https://arousx.fun/kebiao/config.json` 与 `parser.js` 拉取作息时间与网页解析脚本（内置本地兜底，断网照常运行）。
- **今日优先主页**：打开直达今日课表 + 下一节倒计时，当天课结束后自动预告明天课表；底部可一键切换整周滑动网格。
- **智能刷新与手动微调**：支持手动加课/蹭课、微调临时教室、隐藏课程；刷新课表时自动保留手动项并检测冲突。
- **原生桌面小组件与课前提醒**：Android 2×2「下一节课」+ 4×2「今日课表」小组件、iOS SwiftUI WidgetKit 模板、本地课前 15 分钟滚动提醒。

## 本地与云端构建
1. 推送代码到 GitHub 后，`.github/workflows/build.yml` 会自动执行：
   - Node.js 解析器测试 (`node test/parser_test.mjs`)
   - Flutter 静态分析 (`flutter analyze`) 与 Dart 单元测试 (`flutter test`)
   - 生成可安装 **Android Release APK**（可在 Actions → Artifacts 直接下载）与 iOS 无签名验证构建。
2. 如在本机安装 Flutter 后手动构建：
   ```bash
   flutter create --org fun.arousx --project-name gdbtu_kebiao --platforms android,ios .
   node scripts/prepare_native.mjs
   flutter pub get
   flutter build apk --release
   ```
