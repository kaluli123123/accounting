# accounting — AI 编码助手必读（Codex / 通用）

个人/家庭记账软件，Flutter 客户端。**完整架构文档见 `docs/architecture.md`，本文件只是快速参考 + 硬性约束清单，任何改动前先读那份文档，不要凭空重新推导技术选型。**（Claude Code 用户见项目根目录 `CLAUDE.md`，内容与本文件同步维护，两者是同一套约束的两份独立副本，改一处记得同步改另一处。）

UI 设计参考：`~/Downloads/记账软件调研/`（含产品 PRD、原型 HTML、竞品调研，19 号文件是当前对齐的低保真原型）。

---

## 范围边界（改动前必须遵守）

- **只做 Flutter 客户端。** 后端 = Firebase Spark 免费层，没有自建服务器，不要引入需要独立后端的方案。
- **不做银行账户同步。** 这是产品明确排除的功能，不是"延后"，不要因为"顺手"或"看起来简单"而添加任何银行连接器/聚合服务代码。UI 上也要保持"银行账户同步：本产品不提供此功能"这行文案。
- **DI 用 get_it + Riverpod 分工，不是二选一**：get_it 只当组合根(composition root)，注册 Repository 的具体实现(`data/` 层)；Riverpod 继续管响应式状态(`application/` 层的 Notifier)，从 get_it 里解析出 Repository 再往下传。不要让 get_it 去注册 Notifier/Controller，也不要让 Riverpod provider 里直接 `new` 具体实现类，各管一层，不要混。
- **不要因为"方便"引入 Syncfusion 系列付费授权库**（有营收门槛的商业授权，与"零预算"前提冲突）。Excel/PDF 相关需求已经有免费方案（`excel` 包、Gemini 结构化提取），不要用 Syncfusion 替代。

## 开发规范（不可违反）

- **CodeGraph 与 RTK 是强制工具。** Claude Code 和 Codex CLI 必须遵守
  `PERFORMANCE_CONSTITUTION.md`：代码结构探索先用 CodeGraph，Shell 命令优先用 RTK。
- **暂不新增测试用例。** 除非用户明确要求，否则新功能、修改和重构都不写测试；已有测试不删除，详见 `PERFORMANCE_CONSTITUTION.md`。

- **禁止硬编码用户可见文本。** 错误提示、SnackBar、按钮文案、页面标题等所有用户可见字符串必须走 ARB(`lib/l10n/*.arb` + `AppLocalizations`)，不能直接写 `Text('字面量')`。种子数据和导入导出格式中的稳定字段名不属于 UI 文案；新增 UI 文本一律照此执行。
- **主要方法必须带注释。** 每个非 trivial 的 public 方法/函数要写清楚它做什么、为什么这么做(尤其是 SHORTCUT/边界条件)，不能裸交不写注释。这条覆盖默认的"能不写注释就不写"倾向，本项目明确要求写。
- **所有对话、思考过程用中文。** 不管是 Claude Code 还是 Codex 等其他工具在这个项目里工作，用户可见的自然语言输出(包括可见的 thinking/reasoning、状态更新、commit message 描述性文字)一律使用中文，代码/标识符/日志原文除外。

## 架构分层（DDD + Clean，新 feature 照这个结构建）

```
features/<feature>/
  domain/         # 纯 Dart：Entity/Value Object + Repository 抽象接口，不 import Flutter/Firebase/Riverpod
  data/           # Repository 具体实现（调 Firebase/SharedPreferences/第三方SDK），实现 domain 定义的接口
  application/    # Riverpod Notifier，只编排状态，业务规则委托给 domain/data，不在这层堆逻辑
  presentation/   # Widget，只做展示+转发用户输入
core/di/service_locator.dart   # get_it 组合根：唯一能把 data/ 具体实现 new 出来注册的地方
```

依赖方向单向：`presentation → application → domain ← data`（data 依赖 domain 的接口，不是反过来）。
`application` 层要拿 Repository，走 `getIt<XxxRepository>()`，不是自己 `new` 具体实现类。
简单 CRUD 不强制套 UseCase，只有复杂业务规则(比如余额调整审计、分期计划生成)才独立封装。

## 技术栈（版本锁定，升级前跟用户确认）

| 类别 | 选型 |
|---|---|
| 状态管理 | `flutter_riverpod` + `riverpod_generator`（codegen 风格，`@riverpod` 注解 + `part '*.g.dart'`） |
| DI/组合根 | `get_it`，只在 `core/di/service_locator.dart` 里注册 Repository 实现，见上面"架构分层" |
| 路由 | `go_router`，`ShellRoute` 承载底部导航壳 |
| 后端 | Firebase：`firebase_auth` / `cloud_firestore` / `firebase_storage` / `cloud_functions` / `firebase_app_check` / `firebase_ai`（Gemini，OCR/PDF 结构化提取用这个，不用 ML Kit——ML Kit 官方不支持 Web 且非 Google 官方维护） |
| 第三方登录 | Apple / Google / Facebook 走各自 SDK + firebase_auth 联合登录；X(Twitter) 用 firebase_auth 内置 `TwitterAuthProvider`；微信用 `fluwx` + 一个 Cloud Function 铸造 custom token（这是唯一需要写后端代码的地方） |
| 数据输入/导出 | `csv`、`excel`（读写同一个包）、分享用 `share_plus` + `fluwx`(微信朋友圈) |
| 安全 | `local_auth`(生物识别锁屏)、`freerasp`(RASP，仅移动端)、`firebase_app_check` |
| i18n | 官方 `flutter_localizations` + ARB(`l10n.yaml` 已配置，`arb-dir: lib/l10n`) |
| 主题 | `core/theme/app_theme.dart` 配色来自原型 CSS 变量；`core/theme/theme_mode_controller.dart` 用 Riverpod + SharedPreferences 做浅色/深色/跟随系统持久化切换 |

完整版本号见 `docs/architecture.md` 第 3 节（每次核实版本请重新查 pub.dev，不要用文档里的旧数字直接升级）。

## 领域模型硬性规则

- **余额不是自由字段。** 允许用户直接编辑余额，但每次编辑必须落一条带日期/操作人/增减金额的审计记录（`balanceAdjustment`），不能只改一个数字不留痕。
- **转账/信用卡还款记录两个账户**（`fromAccountId`/`toAccountId`），不是单一 `accountId`——不要退化成"金额正负号+单账户"这种简单模型，会导致转账被误算进收支总额。
- **家庭空间用账户级归属隔离**，不是逐条交易打可见性标记：账户本身属于某个成员(private)或属于家庭共同(shared)，交易可见性继承自账户。
- **导入必须可回滚**：每次 CSV/PDF 导入的记录打同一个 `importBatchId`，撤销 = 按批次删除，不要做成不可逆的一次性写入。
- **OCR/AI 识别结果只能预填表单，不能自动写入交易记录。** 用户必须手动确认/编辑后点保存，低置信度字段要有视觉提示。这条不可省略，是财务数据准确性的底线。

## 已知的坑（踩过一次，不要重踩）

- `intl` 版本被 Flutter SDK 的 `flutter_localizations` 锁死（当前 SDK 3.44.7 锁 0.20.2），不要手动改成 pub.dev 上的"最新版"，会导致 `flutter pub get` 失败。
- Riverpod 3.x 把 `AsyncValue.valueOrNull` 改名成了 `.value`（旧的 `.value` 语义变了），2.x 时代的代码示例/记忆里的 API 在这里不适用。
- `flutter analyze` 默认会扫描 `build/ios/SourcePackages/**` 里 Firebase 插件自带的 example/test 代码并报一堆无关错误——`analysis_options.yaml` 已经加了 `exclude: build/**`，如果又看到这类报错先检查这个配置有没有被覆盖掉。
- `build_runner` 版本要用 `any`（不要写死具体版本号），否则会和 `riverpod_generator` 依赖的 analyzer 版本冲突。
- `freerasp` 8.0.0（pub.dev 当前最新版）的 `consumer-rules.pro` 里有一行裸 `-flattenpackagehierarchy`（没带 package 参数），AGP 9.0+ 把这类全局 keep 选项当成非法内容，会在 `:freerasp:mergeDebugConsumerProguardFiles`/`exportReleaseConsumerProguardFiles` 任务上直接构建失败（上游 bug，见 [issue #222](https://github.com/talsec/Free-RASP-Flutter/issues/222)，尚无修复版本）。已在 `android/build.gradle.kts` 里加了一个 Gradle 任务钩子，在该任务执行前自动注释掉这一行，不需要手动改 pub-cache 里的文件；等 freerasp 出新版本修掉这行后可以把这段钩子删掉。

## 尚未完成，接手时注意

- Firebase 项目仍未配置。`main.dart` 会通过 `FirebaseRuntime.initializeIfConfigured()` 安全尝试初始化，未配置时本地记账不受影响；真实登录、App Check、Firebase AI、云同步和家庭邀请仍需 `flutterfire configure` 生成平台配置后单独验收，Web 还需把生成的 `FirebaseOptions` 接入启动流程。
- 微信登录/文件分享仍需要已确认的微信 AppID、iOS Universal Link 和已部署的 `mintWeChatCustomToken` Cloud Function；客户端通过 `WECHAT_APP_ID` / `WECHAT_UNIVERSAL_LINK` dart-define 注入，Function 通过同名 AppID secret 与 `WECHAT_APP_SECRET` 注入，值不能写入仓库。
- P0/P1 本地页面、outbox/revision 双向同步、冲突选择、家庭邀请/角色、Firestore/Storage Rules 与微信 token Function 源码均已完成；真实 Firebase 项目部署和跨设备同步仍待外部配置。
- 新增功能的用户可见文本已统一走 ARB；真机上的生物识别、RASP、截图权限、第三方登录、OCR 和同步按用户要求在功能确认后统一验收，优先 Android。
- P2 商业化尚未开始，必须先确认 IAP/entitlement 方案、商品 ID、定价和权益边界。

## 路线图（做需求判断优先级时参考）

- P0：手动记账、多账户(家庭空间账户级隔离)、CSV 导入导出、余额编辑+审计、匿名登录离线优先、生物识别锁屏、基础分类预算。
- P1：图片/PDF OCR 结构化识别(自动记账预填)、Excel 导入导出、分享、现金流预测、多语言。
- P2：商业化(IAP/entitlement)。银行同步：**不在任何阶段，已移出范围。**

@RTK.md
