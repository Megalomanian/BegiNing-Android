<div align="center">
  <img src="assets/icon.png" width="88" height="88" alt="欢迎宁来 BegiNing" style="border-radius: 20px;" />
  <h1>欢迎宁来 · BegiNing for Android</h1>
  <p>面向宁夏大学教务系统的轻量级原生 Android 客户端（Flutter 构建 · 1:1 复刻移动端视觉与交互）</p>
  <p>
    <a href="https://course.20051004.xyz/download/BegiNing-android.apk">
      <img src="https://img.shields.io/badge/Android_APK-国内高速直链下载-D97757?style=for-the-badge&logo=android&logoColor=white" alt="Download Android APK" />
    </a>
    <a href="https://course.20051004.xyz/m">
      <img src="https://img.shields.io/badge/移动网页端-立即体验-2E6B4E?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Mobile Web" />
    </a>
    <a href="https://megalomanian.github.io/BegiNing-Home/">
      <img src="https://img.shields.io/badge/产品主页-BegiNing--Home-3D6B8E?style=for-the-badge" alt="BegiNing Home" />
    </a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=flat-square&logo=flutter" alt="Flutter 3.50+" />
    <img src="https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=flat-square&logo=dart" alt="Dart 3.14+" />
    <img src="https://img.shields.io/badge/Android-8.0%2B%20(API%2026%2B)-3DDC84?style=flat-square&logo=android" alt="Android 8.0+" />
    <img src="https://img.shields.io/badge/iOS-敬请期待-8A867C?style=flat-square&logo=apple" alt="iOS Coming Soon" />
    <img src="https://img.shields.io/badge/License-MIT-2E6B4E?style=flat-square" alt="MIT License" />
  </p>
</div>

---

## 🌐 多端矩阵与相关仓库

| 终端 / 仓库 | 适用场景 | 入口 / 地址 |
|---|---|---|
| **产品导航主页** | 功能导览、多端入口汇总与安装说明 | [BegiNing-Home](https://github.com/Megalomanian/BegiNing-Home) · [在线主页](https://megalomanian.github.io/BegiNing-Home/) |
| **桌面网页端** | 电脑大屏查课表、核对培养方案、导出留学 CSV | <https://course.20051004.xyz/?view=desktop> |
| **移动网页端** | 手机浏览器免安装即开即用 / PWA 添加主屏幕 | <https://course.20051004.xyz/m> |
| **Android 客户端** | 原生流畅体验、加密令牌持久化、离线快照秒开 | [国内高速直链下载 APK](https://course.20051004.xyz/download/BegiNing-android.apk)（[GitHub Release 备用源](https://github.com/Megalomanian/BegiNing-Android/releases/latest)） |
| **Apple / iOS 客户端** | iPhone / iPad 原生端规划中 | **敬请期待（Coming Soon）** · 现阶段推荐 Safari 打开移动网页端并「添加到主屏幕」 |
| **Go 服务端仓库** | 高并发教务网关、共享会话池与隐私排名后端源码 | [Megalomanian/BegiNing](https://github.com/Megalomanian/BegiNing) |

---

## ✨ 核心特性

- **1:1 复刻移动端纸感美学**：严格还原暖米色纸感浅色主题（`#FAF9F5`）与暖曜石深色主题（`#141413`），支持跟随系统 / 浅色 / 深色三态切换与中英双语即时切换。
- **同账号免验证码共享接入 + SSE 实时流式同步**：
  - 首次登录人工输入图形验证码，若服务端已有活跃上游会话，自动提示绿色**免验证码共享接入**横幅。
  - 原生解析 `POST /api/sync/stream` SSE 事件流，实时展示教务抓取百分比与分阶段状态；遇弱网反代缓冲时自动无感回退 `POST /api/sync`。
- **离线快照秒开**：课表、考试日程、成绩明细与选修核对快照缓存于本地，冷启动毫秒级渲染，无网亦可随时查看课表与考场。
- **服务端动态公告与轻量级版本更新**：
  - 原生解析看板下发的双语公告配置（支持顶栏 `✦` 胶囊常驻重看、`show_once` 单次防打扰自动弹窗与安全链接校验跳转）。
  - 内置零新增权限应用版本检测（对接 `GET /api/app/version` 与看板内联 `app_update`，支持自动提醒、忽略版本、强制升级门槛及账号抽屉手动检测，拉起系统浏览器经国内 HTTPS 直链或 GitHub Releases 备用源下载覆盖安装），并预留工信部 APP ICP 备案号合规展示位。
- **五大核心模块完整覆盖**：
  1. **数据看板**：时段问候、学业预警与紧急待办提醒（触发时展示，正常静默）、核心绩点/学分 2×2 卡片、同专业保研名次速览、今日课程、双曲线（实线 GPA + 虚线均分）学期走势图。
  2. **课程表**：支持学期切换、`周课表 / 按日看` 双视图、左右滑动切周、横向周次胶囊与课程详情底栏抽屉。
  3. **考试日程**：期末 / 补缓考倒计时提醒、大学英语四六级历史成绩与校外考试报名记录。
  4. **成绩与排名（四合一交互面板）**：
     - **官方绩点**：支持学期趋势节点联动筛选、关键词检索及点击查看平时 / 实验 / 期末分项成绩明细。
     - **保研分**：同专业方向隔离排名、前 30% 推免参考线刻度条、核心课程 `×92%` 折算分与推免资格核对。
     - **申研分（留学）**：内置 WES、改进 4.0、北大 4.0、标准 4.0 与原校绩点多口径取高引擎，支持 4 项模拟开关实时重算与 UTF-8 BOM CSV 导出分享。
     - **选修学分**：依据《宁夏大学本科生通识教育选修课管理办法》按课程号第 3 位（`1/2/3`）自动归类核对跨学科/美育模块，内嵌 2025–2026 学年 104 门通识课选课目录检索。
  5. **毕业选修（条件解锁）**：面向 2024 级工商管理专业自动解锁第 5 底栏，提供专业选修（18 分）与个性化培养（12 分）实心+斜纹在修进度核对与奇数分差提醒。

---

## 📱 实机界面预览

| 登录页（线上验证码） | 免验证码共享接入 | 数据看板（浅色） | 数据看板（深色） |
|---|---|---|---|
| <img src="docs/shots/android-login.png" width="200" /> | <img src="docs/shots/android-fast-attach.png" width="200" /> | <img src="docs/shots/android-overview-light.png" width="200" /> | <img src="docs/shots/android-overview-dark.png" width="200" /> |

| 周课表（浅色） | 周课表（深色） | 考试与四六级 | 成绩与走势筛选 |
|---|---|---|---|
| <img src="docs/shots/android-timetable-light.png" width="200" /> | <img src="docs/shots/android-timetable-dark.png" width="200" /> | <img src="docs/shots/android-exams.png" width="200" /> | <img src="docs/shots/android-grades-trend.png" width="200" /> |

| 平时/期末分项抽屉 | 同专业保研排名 | 海外申研多口径模拟 | 通识选修核对与目录 |
|---|---|---|---|
| <img src="docs/shots/android-grade-sheet.png" width="200" /> | <img src="docs/shots/android-baoyan.png" width="200" /> | <img src="docs/shots/android-abroad.png" width="200" /> | <img src="docs/shots/android-electives.png" width="200" /> |

> 注：以上截图中的姓名、学号与成绩均为本地测试沙箱生成的虚构演示数据，不包含任何真实学生信息。

---

## 🗂️ 代码架构

```text
BegiNing-Android/
├── android/                  # Android 原生工程、条件式正式签名配置、最小权限 Manifest 与 HTTPS 策略
├── assets/
│   └── icon.png              # 应用图标资源
├── lib/
│   ├── main.dart             # 应用入口与全局主题/状态挂载
│   ├── core/
│   │   ├── config.dart       # 版本常量、安全白名单/外链校验（仅允许 HTTPS 与本地回环）与 ICP 备案配置
│   │   ├── i18n.dart         # 中英双语文案字典
│   │   └── theme.dart        # 暖色纸感浅色 / 曜石深色主题令牌与衬线排版样式
│   ├── models/
│   │   └── portal_models.dart # 空安全强类型数据模型（对齐 Go 服务端 JSON 契约、公告与更新模型）
│   ├── services/
│   │   ├── api_client.dart   # X-Portal-Token 鉴权客户端、版本检查与 SSE 流式解析器
│   │   ├── study_abroad.dart # 留学多口径 GPA 转换与 UTF-8 BOM CSV 生成引擎
│   │   └── token_store.dart  # Android Keystore 加密令牌存储、离线快照与忽略版本持久化
│   ├── state/
│   │   └── portal_controller.dart # 全局认证、流式同步、学期/周次、核对与更新检查状态控制器
│   ├── screens/
│   │   ├── login_screen.dart # 登录、免密挂载、图形验证码、更新提示与服务地址切换页
│   │   ├── home_shell.dart   # 自定义顶栏（含公告胶囊）、同步状态条、弹窗调度与 4+1 动态底栏容器
│   │   └── tabs/             # 看板 / 课表 / 考试 / 成绩与排名 / 24 级工商管理毕业选修
│   └── widgets/
│       ├── account_sheet.dart # 账号会话状态、重连验证、外观语言与手动检查更新抽屉
│       ├── common_ui.dart    # 通用卡片、徽章、进度条、连通测试、公告/更新弹窗与 ICP 备案页脚
│       ├── trend_chart.dart  # Canvas 自定义双曲线虚实结合学期走势图
│       └── warning_sheet.dart # 宁大学业预警卡片、成绩页自检状态条与校规明细抽屉
├── test/
│   └── widget_test.dart      # URL/外链校验、版本一致性、更新流、GPA 引擎、SSE 与 390×844 窄屏测试
├── tool/
│   └── security_audit.dart   # 代码安全与隐私专项静态审计脚本（兼容 VS Code Problem Matcher）
├── AGENTS.md                 # AI Agent 与协作者架构不变量、安全红线及接口契约指南
└── analysis_options.yaml     # 严格类型检查（strict-casts / strict-inference / strict-raw-types）
```

---

## 🔒 安全与隐私设计

1. **硬件级加密凭据存储**：设备持久化令牌 `X-Portal-Token` 通过 `flutter_secure_storage`（底层基于 Android Keystore `EncryptedSharedPreferences`）加密保存，客户端**绝不持久化存储明文教务密码**。
2. **强制 HTTPS 与备份隔离**：`AndroidManifest.xml` 仅申请 `INTERNET` 单一网络权限，关闭系统自动云备份（`android:allowBackup="false"`）与明文流量（`android:usesCleartextTraffic="false"`）；`network_security_config.xml` 与 `AppConfig.validateServerUrl` 双重拦截非 HTTPS 外部地址。
3. **人工验证码与隐私边界**：严格遵循服务端安全规范，不包含任何验证码 OCR/自动识别逻辑；保研排名仅展示本人名次与同池总人数统计，严禁获取或展示他人隐私信息。
4. **内置安全审计工具**：仓库提供 `tool/security_audit.dart`（规则 `SEC-01` ~ `SEC-06`），自动扫描明文 HTTP、敏感字段日志泄露、`SharedPreferences` 凭据误存、TLS 证书校验绕过及 Android Manifest 安全基线。

---

## 🛠️ 本地开发、代码审计与构建

### 环境要求
- Flutter SDK `3.50+`（Dart `3.14+`）
- Android SDK（API 35/36）与 JDK 17+

### 常用命令

```bash
# 1. 安装依赖
flutter pub get

# 2. 代码格式校验与严格静态分析
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze --fatal-infos

# 3. 运行安全与隐私专项审计（0 error / 0 warning 方可通过）
dart run tool/security_audit.dart

# 4. 运行单元与移动端窄屏组件测试
flutter test

# 5. 构建 Release APK
flutter build apk --release
```

若使用 **VS Code**，直接打开仓库即可通过 `.vscode/tasks.json` 内置的 **`Audit: Full Flutter & Security Check`** 任务一键运行全套静态审计与测试，审计告警会自动映射至 VS Code `Problems` 面板。

---

## 👤 作者与开源协议

- **作者**：[VioLina](https://github.com/Megalomanian)
- **开源协议**：[MIT License](LICENSE)
