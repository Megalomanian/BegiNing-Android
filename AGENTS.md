# AGENTS.md — 欢迎宁来 · BegiNing for Android 开发与架构约定

> 本文件面向 AI Agent 与项目协作者，说明 **BegiNing for Android**（宁夏大学轻量级教务数据看板原生 Android 客户端）的架构不变量、安全与静态审计红线、后端契约及本地开发规范。

---

## 1. 项目定位与多端仓库矩阵

`BegiNing for Android`（Pub 工程名 `begining_app`，Android `applicationId = "xyz.begining.begining_app"`）是面向 **欢迎宁来 · BegiNing** 教务网关（默认生产服务 `https://course.20051004.xyz`）的**轻量级原生 Android 客户端**，1:1 复刻移动网页端（`/m`）暖色纸感视觉、流畅离线体验与全部学业核对能力。

### 技术栈与关键依赖约定
- **框架与语言**：Flutter `3.50+` / Dart `^3.14.2` / Android SDK（`compileSdk` API 35/36，JDK 17）
- **UI 组件库**：**必须使用** `package:material_ui/material_ui.dart`（`^1.1.0`，Flutter 3.50+ 拆分的独立 Material UI 包），**严禁**回退导入旧版 `package:flutter/material.dart`
- **网络与状态**：`package:http`（含 `POST /api/sync/stream` SSE 逐行流式解析）+ 原生 `ChangeNotifier` / `ListenableBuilder`（零第三方重型状态管理框架）
- **凭据与缓存**：`flutter_secure_storage`（Android Keystore 硬件级加密存储会话令牌）+ `shared_preferences`（离线看板快照与偏好设置）
- **系统能力**：`path_provider` + `share_plus`（临时目录生成 UTF-8 BOM CSV 并拉起系统分享面板，零外部存储权限）+ `url_launcher`（外部浏览器安全跳转）

### 多端仓库协作矩阵

| 仓库 | 职责与技术栈 | 跨仓联动约定 |
|---|---|---|
| **BegiNing-Android**（本仓） | Flutter 原生 Android 客户端（`v1.1.0+2`） | 消费 Go 后端 JSON/SSE 契约；构建产物发布至后端国内直链与 GitHub Releases |
| **BegiNing**（Go 服务端） | Go 1.26 单二进制教务网关、桌面端 `/` 与移动端 `/m`、国内 APK 直链托管 | 变更 `/api/*` 字段、选修/保研口径或 `announcement` 结构时须同步检查本仓 `portal_models.dart` |
| **BegiNing-Home**（产品主页） | GitHub Pages 全平台介绍与下载导航站 | 升级客户端版本号、变更下载直链或界面预览图时同步更新主页展示 |

---

## 2. 核心架构不变量与红线（修改代码时务必遵守）

### 2.1 认证链路、凭据分层存储与离线秒开
- **单一 Header 鉴权**：所有受保护接口统一通过 `PortalApiClient._headers` 注入 `X-Portal-Token` 请求头（不使用浏览器 Cookie Jar）。
- **凭据硬件级隔离存储（零明文密码）**：
  - 持久化设备令牌仅允许通过 `PortalStorage.readPortalAuth` / `writePortalAuth` 存入 `FlutterSecureStorage`（键名 `nxu_portal_session_v1`）。
  - **严禁**在客户端持久化保存用户的明文教务密码；**严禁**将密码、令牌、Cookie 或密钥写入 `SharedPreferences`（为避免误触发静态审计规则 `SEC-03`，代码中令牌变量统一命名为 `portalAuth` / `_portalAuth`）。
- **离线快照优先（Cold-Boot Offline-First）**：
  - `PortalController.init()` 启动时若同时读取到非空 `_portalAuth` 与 `nxu_dashboard_cache_v4`，必须**立即**反序列化渲染离线看板（`persistCache: false`，毫秒级冷启动），随后后台异步请求 `GET /api/dashboard` 静默刷新。
  - 后台刷新仅在服务端明确返回 HTTP `401` 时调用 `_clearAuthOnly()` 退回登录页；遇到断网、超时或 `5xx` 时**必须保留离线缓存视图**，确保无网环境下仍可随时查看课表与考场。
- **同账号免验证码共享接入**：
  - 登录页输入学号（≥ 5 位，260 ms 防抖 + `_precheckSeq` 竞态序号保护）自动调用 `GET /api/auth/precheck?student_id=...`。
  - 若 `can_fast_attach == true` 且未手动强制切换验证码，展示绿色共享会话提示条，`POST /api/auth/login` 传空 `challenge_id`/`captcha` 与 `defer_sync: true` 直接校验服务端 `scrypt` 摘要并挂载；若服务端返回 `error_type == 'need_captcha'`，自动调用 `enableManualCaptcha()` 回退图形验证码流程。

### 2.2 强制 HTTPS、最小权限与静态安全审计（`SEC-01` ~ `SEC-06`）
- **三层防明文流量防线**：
  1. `AndroidManifest.xml` 固定 `android:usesCleartextTraffic="false"`；
  2. `res/xml/network_security_config.xml` 固定 `<base-config cleartextTrafficPermitted="false" />`，仅对本地调试回环域名（`10.0.2.2`、`127.0.0.1`、`localhost`，`includeSubdomains="false"`）放行明文调试；
  3. `AppConfig.validateServerUrl` 与 `AppConfig.resolveSafeExternalUri` 在 Dart 层强制校验：远程地址必须为 `https://`，仅上述 3 个本地回环主机允许 `http://`。
- **最小权限与备份隔离**：`AndroidManifest.xml` 仅申请单一 `android.permission.INTERNET` 权限，固定 `android:allowBackup="false"` 并绑定 `backup_rules.xml` 与 `data_extraction_rules.xml`（阻断 ADB 导出与 Android 12+ 云端/换机提取）。**严禁**添加存储、相机、定位、通讯录或设备状态等敏感权限。
- **静态安全审计门禁**：每次修改必须以 **0 error / 0 warning** 通过 `dart run tool/security_audit.dart`：
  - `SEC-01`：禁止非本地回环 `http://` 字面量（合法的模拟器预设如 `http://10.0.2.2:18580` 须显式附带 `// audit:allow SEC-01` 注释），校验 Manifest 与 NSC HTTPS 基线。
  - `SEC-02`：`lib/` 生产代码**严禁**出现 `print(...)` 或 `debugPrint(...)`，杜绝 Android `logcat` 泄露学号、密码或令牌。
  - `SEC-03`：禁止 `SharedPreferences`（`prefs.setString`/`getString`）参数中出现 `password|passwd|pwd|token|cookie|secret`。
  - `SEC-04`：禁止硬编码管理员密钥或私钥特征（`X-Admin-Token`、`admin_token`、`secret.key`、`-----BEGIN`）。
  - `SEC-05`：严禁覆盖或绕过 TLS 证书校验（`badCertificateCallback` / `onBadCertificate`）。
  - `SEC-06`：校验 Manifest `allowBackup="false"`、`dataExtractionRules` 与危险权限黑名单。

### 2.3 人工验证码合规、排名隐私边界与学业核对规则
- **人工验证码红线**：**严禁**引入任何图形验证码 OCR、自动识别或绕过教务验证码的逻辑。首次建立上游会话及遇到 `409 UPSTREAM_EXPIRED`（自动拉起 `AccountSheet` 重连）均须由用户人工输入验证码。
- **保研排名隐私红线**：客户端仅消费并展示本人排名整数（`position`）、本人核心课程指标（`coreWeightedAvg` / `baoyanScore92` / `eligibility`）与同池总人数统计（`recordedTotal` / `officialTotal`），**严禁**请求、缓存或展示同专业其他同学任何信息。
- **动态 4+1 底栏与四大核对视图一致性**：
  - 主底栏默认固定 4 项（`看板 · 课表 · 考试 · 成绩与排名`）；仅当 `PortalController.isBA24Eligible` 判定为 **2024 级 · 工商管理**（优先依据服务端 `ba24_audit.eligible`，兼容 `grade_year` + `major`/`admin_class` 兜底识别转专业同学）时动态解锁第 5 项 **`毕业选修`**（`BA24Tab`，展示专业选修 18 分与个性化培养 12 分的实心已获+斜纹在修进度及奇数分差提醒）。
  - `GradesTab` 顶部由 4 枚交互式按钮卡片切换 `官方绩点 (official)`、`保研分 (baoyan)`、`申研分 (abroad)`、`选修学分 (electives)`，各子视图底部必须保留对应中英双语免责声明 `DisclaimerBanner`。
  - `StudyAbroadEngine`（`lib/services/study_abroad.dart`）纯本地计算 WES 4.0、改进 4.0、北大 4.0、标准 4.0、原校内绩点及算术/加权百分制均分并自动取高，支持「重修取最高分、剔除通识选修（含 `88[123]...`）、剔除体育/思政/军事公共课、仅看后两年」4 项实时开关与 `\ufeff` UTF-8 BOM CSV 导出，修改算法时须与服务端 Web 前端保持口径一致。

### 2.4 SSE 流式同步与弱网无感回退契约
- `PortalController._runSyncInternal` 优先调用 `POST /api/sync/stream?force=true|false`，通过 `LineSplitter` 流式读取事件：自动跳过空行与服务端首包 1 KB 防缓冲注释（`: ...`），解析 `data:` JSON 事件，保持 `syncPercent` 单调递增刷新顶栏/登录卡 `SyncProgressStrip`，并在 `type == 'done'` 时直接消费内联 `dashboard` 快照避免二次请求。
- **异常分流原则**：
  - 业务级 `ApiException`（`401` 令牌失效清空登录态、`409 UPSTREAM_EXPIRED` 拉起验证码重连抽屉、或 SSE `type == 'error'`）**必须原样抛出**交由上层 UI 处理，不得吞掉或盲目重试；
  - 非 `ApiException` 的流传输中断（如弱网或边缘节点截断 chunked 响应、`ClientException`、流超时）自动无感回退至单次 `POST /api/sync`（`syncFallback`）。

### 2.5 后端驱动公告/推广弹窗（`PromoAnnouncement`）契约
- `/api/dashboard` 返回的可选 `announcement` 对象经 `PromoAnnouncement.fromJson` 解析，仅当 `enabled == true` 且 `title_zh` 或 `body_zh` 非空（`isRenderable == true`）时挂载至 `DashboardData.announcement`。
- **展示与防打扰机制**：
  - 当 `d.announcement != null` 时，主界面顶栏常驻显示琥珀色 `✦` 胶囊按钮（`HomeShell`），点击可随时手动呼出 `showPromoAnnouncementDialog`；
  - 自动弹窗仅在**网络刷新落盘**（`_applyDashboard(..., persistCache: true)`）时评估，冷启动加载本地缓存快照（`persistCache: false`）**不触发**自动弹窗；若 `showOnce == true` 且 `nxu_promo_seen_<id>` 已标记为 `true`，不再自动弹出；弹窗关闭后统一调用 `ctrl.acknowledgePromo(ann)` 记录已读状态。
- **安全跳转**：弹窗 `cta_url` 必须经过 `AppConfig.resolveSafeExternalUri(ann.ctaUrl, ctrl.serverUrl)` 净化（支持单斜杠相对路径 `/download/...` 自动拼接当前 `serverUrl`，或绝对 `https://` URL，拦截 `//` 协议相对路径、`javascript:` 与外部明文 `http://`），并通过 `LaunchMode.externalApplication` 交由系统浏览器打开。

### 2.6 轻量级应用更新（方案 1）、条件正式签名与 ICP 备案展示契约
- **零新增权限检测与直链下载**：
  - 客户端保持 `AndroidManifest.xml` 仅申请 `INTERNET` 单一权限，不引入应用内安装权限（`REQUEST_INSTALL_PACKAGES`）。
  - 联网启动时静默请求 `GET /api/app/version?platform=android&version=...&build=...`（同时兼容 `/api/dashboard` 内联可选 `app_update` 字段）；若后端尚未部署返回 `404`/`204`，自动静默降级不打扰用户；账号抽屉点击「应用更新」可随时手动复查，并在 `404` 时提供直达 `/download/BegiNing-android.apk` 的快捷入口。
  - 下载链接（缺省回退 `AppConfig.defaultApkDownloadPath`）与备用源（缺省 `AppConfig.fallbackReleasesUrl`）均须经过 `AppConfig.resolveSafeExternalUri` 净化后，通过 `LaunchMode.externalApplication` 拉起系统浏览器下载覆盖安装。
- **版本同步、忽略与强更规则**：
  - `AppConfig.appVersion` / `AppConfig.appBuildNumber`（支持 `--dart-define=APP_VERSION=...`、`APP_BUILD_NUMBER=...`）必须与 `pubspec.yaml` 中 `version: X.Y.Z+N` 严格一致（由 `test/widget_test.dart` 自动断言守护）。
  - 升级判定优先比较 `latest_build > currentAppBuild`，若 `latest_build == 0` 则回退 semver 字符串比较；当 `force == true` 或 `min_supported_build > 0 && currentAppBuild < min_supported_build` 时触发强制更新（忽略用户跳过记录并禁用弹窗关闭入口）。
  - 普通更新支持「忽略此版本」，记录版本标识至 `nxu_update_ignored_v1`（自动弹窗不再打扰，但账号抽屉保留 `NEW` 徽标供随时手动升级）。`HomeShell` 优先弹出 `pendingAutoUpdate`，待无更新弹窗后再评估 `pendingAutoAnnouncement`，避免双弹窗重叠；`LoginScreen` 同样监听 `pendingAutoUpdate`。
- **条件 Release 签名与 ICP 备案号展示**：
  - `android/app/build.gradle.kts` 检测到 `android/key.properties`（参考 `android/key.properties.example`，已忽略切勿提交）存在时自动使用正式 `release` 签名；未配置时平滑回退 `debug` 签名保障本地开发构建。面向公网分发或提交 APP ICP 备案前务必先切换至永久备份的正式 `.jks` 签名证书。
  - `CreditFooter` 在 `AppConfig.icpFilingNumber`（支持 `--dart-define=ICP_FILING_NO=...`）非空时自动展示备案号，并支持点击跳转工信部核验地址 `https://beian.miit.gov.cn/`。

### 2.7 严格类型安全、零 `dynamic` 与 1:1 纸感视觉规范
- **严格静态分析红线**：`analysis_options.yaml` 强制启用 `strict-casts: true`、`strict-inference: true`、`strict-raw-types: true` 及 `avoid_dynamic_calls: error`。所有 JSON 解析必须通过 `portal_models.dart` 顶部的窄化辅助函数（`_asMap`、`_asList`、`_asString`、`_asInt`、`_asDouble`、`_asBool`）转换为强类型不可变模型，禁止裸 `dynamic` 访问；所有火发即忘的 `Future` 必须包裹 `unawaited(...)`，保持单引号字符串（`prefer_single_quotes`）与导入排序（`directives_ordering`），确保 `flutter analyze --fatal-infos` 零告警。
- **暖色纸感设计令牌（`lib/core/theme.dart`）**：
  - 浅色模式：画布 `#FAF9F5`、卡片表面 `#FFFFFF`、次级底块 `#F3F0E7`、边框 `#E6E3D8`、主文字 `#141413`；
  - 深色模式：画布 `#1B1A17`、卡片表面 `#252420`、次级底块 `#2F2E29`、边框 `#383630`、主文字 `#EEECE3`；
  - 品牌强调色：陶土橙 `#D97757`（双曲线次轴青蓝 `#3B6B8C` / `#7AB0D6`，课表固定 6 组柔和低饱和色板 `coursePalettesLight` / `coursePalettesDark`）；
  - 排版与窄屏适配：章节标题与关键大数字统一使用 `context.serifStyle(...)`（自带 `FontFeature.tabularFigures()` 等宽数字对齐），登录输入框字号保持 `16px`，所有组件必须在 `390×844` 窄屏视口下无横向/纵向像素溢出；新增 UI 文案须同步补齐 `lib/core/i18n.dart` 中英双语词条。

---

## 3. 目录模块、后端接口与本地存储速查

### 3.1 目录与核心模块

| 文件 / 目录 | 职责 |
|---|---|
| `lib/main.dart` | 应用入口、`PortalController` 生命周期托管与 `AuthBootState` 三态路由（加载屏 / 登录页 / 主壳层） |
| `lib/core/config.dart` | 客户端版本号/构建号、默认网关与下载路径常量、可选 ICP 备案号、`validateServerUrl` 与 `resolveSafeExternalUri` 安全校验 |
| `lib/core/theme.dart` | 浅色纸感 / 深色曜石色板、6 色课表调色盘、`ThemeContextExt` 扩展与衬线体等宽数字样式 |
| `lib/core/i18n.dart` | 中英双语（`zh` / `en`）全量字典与模板变量插值 `AppI18n.tr` |
| `lib/models/portal_models.dart` | 零 `dynamic` 强类型数据模型（会话、档案、课表、考试、四六级、成绩走势、保研排名、通识核对、24 级工商管理核对、`AcademicWarningReport`、`PromoAnnouncement`、`AppUpdateInfo`） |
| `lib/services/api_client.dart` | `X-Portal-Token` HTTP 客户端、版本检查（`/api/app/version`）、免密预检、图形验证码解码、SSE 流式同步生成器与 REST 接口封装 |
| `lib/services/study_abroad.dart` | 海外申研 5 种 4.0 GPA 口径 + 2 种百分制均分取高引擎、4 项过滤开关与 UTF-8 BOM CSV 导出 |
| `lib/services/token_store.dart` | `FlutterSecureStorage` 加密令牌读写与 `SharedPreferences` 离线看板/偏好/忽略版本持久化封装 |
| `lib/state/portal_controller.dart` | 全局认证、免密挂载、SSE 同步与回退、学期/周次切换、筛选器、公告已读与自动/手动更新检查控制器 |
| `lib/screens/login_screen.dart` | 登录页、学号防抖免密预检、图形验证码刷新、内联同步进度条、更新弹窗响应与后端地址配置入口 |
| `lib/screens/home_shell.dart` | 自定义顶栏（公告 `✦`、旋转同步按钮、中英切换、三态主题、在线状态绿/黄点账号胶囊）、进度条、更新/公告防重叠弹窗调度与 4+1 动态底栏容器 |
| `lib/screens/tabs/overview_tab.dart` | 数据看板（时段问候、2×2 核心绩点卡片、保研名次速览条、今日课程、双曲线走势图、近期考试） |
| `lib/screens/tabs/timetable_tab.dart` | 课程表（学期下拉、`周课表 / 按日看` 切换、左右滑动切周、周次胶囊条与课程详情底部抽屉） |
| `lib/screens/tabs/exams_tab.dart` | 考试日程（期末/补缓考倒计时标签、四六级历史成绩单、校外考试报名记录） |
| `lib/screens/tabs/grades_tab.dart` | 成绩与排名四合一面板（官方绩点及平时/期末分项抽屉、保研分 30% 刻度条、申研模拟器与分享导出、通识第 3 位代码高亮核对与 104 门选课目录检索） |
| `lib/screens/tabs/ba24_tab.dart` | 2024 级工商管理条件解锁模块（专业选修 18 分 + 个性化培养 12 分实心/斜纹双层进度条与 `95*` 普通话剔除说明） |
| `lib/widgets/account_sheet.dart` | 账号与会话详情底部抽屉（多设备在线数、`409` 上游掉线验证码重连表单、服务地址切换、手动检查更新与版本状态、退出登录） |
| `lib/widgets/common_ui.dart` | 通用卡片、胶囊按钮、分数徽章、免责声明框、连通测试弹窗、`showPromoAnnouncementDialog`、`showAppUpdateDialog` 与含可选 ICP 备案链接的 `CreditFooter` |
| `lib/widgets/trend_chart.dart` | `CustomPainter` 双轴双曲线（实线 GPA + 虚线百分制均分）交互式走势图，支持点击学期节点联动筛选成绩 |
| `lib/widgets/warning_sheet.dart` | 宁大学业预警与紧急待办概览卡片、成绩页自检状态条与底部明细抽屉（对照宁大校发〔2025〕20号与宁大学位发〔2022〕8号） |
| `tool/security_audit.dart` | 代码安全与隐私专项静态审计器（`SEC-01` ~ `SEC-06`，输出兼容 VS Code Problem Matcher） |
| `test/widget_test.dart` | URL/外链白名单、`pubspec.yaml` 版本一致性、更新判定与强更策略、留学 GPA/CSV、SSE 与回退、公告/更新弹窗及 `390×844` 窄屏全视图组件测试 |
| `android/` | `app/build.gradle.kts`（支持条件 `key.properties` 正式签名）、`key.properties.example`、`AndroidManifest.xml` 最小权限与 `network_security_config.xml` |

### 3.2 消费的 Go 后端接口契约

| 方法与路径 | 鉴权头 | 用途与关键行为 |
|---|---|---|
| `GET /api/health` | 无 | 服务连通性探测（校验 `ok == true`） |
| `GET /api/app/version` | 无 | 查询最新 Android 版本号/构建号、更新日志、强制升级门槛与国内直链 APK 路径（404 静默兼容） |
| `GET /api/auth/precheck?student_id=` | 无 | 学号失焦/防抖预检服务端是否有可免密挂载的活跃上游会话（`can_fast_attach`） |
| `GET /api/auth/captcha` | 无 | 获取教务图形验证码（返回 `challenge_id` 与 Base64 Data URL 图片） |
| `POST /api/auth/login` | 可选 `X-Portal-Token` | 登录、免密共享挂载或上游掉线重连（固定传 `defer_sync: true`，返回 `portal_token` 与 `attached_shared`） |
| `GET /api/dashboard` | `X-Portal-Token` | 拉取聚合看板快照（含档案、课表、考试、成绩、保研排名、通识核对、可选 `ba24_audit`、`academic_warning`、可选 `announcement` 与可选 `app_update`） |
| `POST /api/sync/stream?force=` | `X-Portal-Token` | SSE 实时流式教务抓取（`progress` / `done` / `error`；`409` 表示上游 Cookie 过期需重连） |
| `POST /api/sync?force=` | `X-Portal-Token` | SSE 流被中间网络代理截断时的同步回退接口 |
| `GET /api/timetable/{semesterId}` | `X-Portal-Token` | 按需拉取未内联在快照中的历史学期课表并合并至内存 `timetablesBySem` |
| `GET /api/grades/detail/{gradeId}` | `X-Portal-Token` | 查询单门课程平时/实验/期末分项成绩明细（`409` 提示重连上游） |
| `POST /api/auth/logout` | `X-Portal-Token` | 吊销当前设备令牌（6 秒超时尽力吊销，不影响同账号其他在线设备） |

### 3.3 本地持久化键名规范

| 存储介质 | 键名 | 内容说明 |
|---|---|---|
| `FlutterSecureStorage` | `nxu_portal_session_v1` | Android Keystore 加密的 `X-Portal-Token` 设备会话令牌 |
| `SharedPreferences` | `nxu_dashboard_cache_v4` | 最近一次成功同步的完整 `/api/dashboard` JSON 快照（供离线秒开） |
| `SharedPreferences` | `nxu_server_url_v1` | 自定义或默认的后端网关地址（读取时二次经过 `validateServerUrl` 校验） |
| `SharedPreferences` | `nxu_lang` | 界面语言偏好（`zh` / `en`） |
| `SharedPreferences` | `nxu_theme_pref` | 主题外观偏好（`system` / `light` / `dark`） |
| `SharedPreferences` | `nxu_last_sid` | 上次成功登录的学号（退出后自动回填并触发免密预检） |
| `SharedPreferences` | `nxu_elective_track_<sid>` | 按学号隔离的通识选修学科门类手动覆盖项（`stem` / `humanities_arts`） |
| `SharedPreferences` | `nxu_elective_memo_<sid>` | 按学号隔离的个人培养方案通识目标总学分备忘值 |
| `SharedPreferences` | `nxu_promo_seen_<id>` | 后端公告/推广弹窗（`show_once: true`）按活动 `id` 记录的已读标记 |
| `SharedPreferences` | `nxu_update_ignored_v1` | 用户主动点击「忽略此版本」时记录的版本标识（强更版本不受忽略限制） |

---

## 4. 本地开发、静态审计与构建验证

提交代码或打包发布前，**必须**按顺序通过以下全量检查（全部零错误、零警告）：

```bash
# 1. 安装 / 同步依赖
flutter pub get

# 2. 代码格式校验（零未格式化差异）
dart format --output=none --set-exit-if-changed lib test tool

# 3. 严格静态类型与 Lint 分析（--fatal-infos 将 info/warning 均视为失败）
flutter analyze --fatal-infos

# 4. 代码安全与隐私专项静态审计（0 error / 0 warning 方可通过）
dart run tool/security_audit.dart

# 5. 运行全量单元与 390×844 窄屏组件测试
flutter test

# 6. 构建 Android Release APK（产物位于 build/app/outputs/flutter-apk/app-release.apk）
flutter build apk --release
```

- **VS Code 一键门禁**：仓库 `.vscode/tasks.json` 已内置默认测试任务 **`Audit: Full Flutter & Security Check`**，可串行执行上述分析、安全扫描、格式检查与测试，并将 `SEC-*` 规则违规精确映射至 `Problems` 面板。

> **本地发布与运维补充**：若工作区根目录存在 `AGENTS.local.md`（已在 `.gitignore` 与 `.git/info/exclude` 双重忽略，**严禁提交**），执行 Release APK 上传生产服务器国内直链、GitHub 推送/发版或真机联调前应同时阅读该文件。
