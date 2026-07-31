# accounting — Flutter 技术架构文档

- 项目：accounting（个人/家庭记账软件）
- 域名：hhkkuu.com（预留给 Firebase Hosting 绑定 Web 端，当前无独立服务器）
- 范围：**仅 Flutter 客户端**；后端 = Firebase（Spark 免费层），无自建服务器
- 目标平台：iOS / Android / Web
- 文档状态：架构已落地并随实现同步；版本号以 `pubspec.yaml` 为准，升级前仍需重新核实官方兼容性

---

## 1. 核心产品原则（决定架构优先级，不是功能清单）

| 维度 | 原则 | 架构含义 |
|---|---|---|
| 核心价值 | 可信数据与恢复能力优先于自动化数量 | 余额必须可核对、可追溯；一切自动化(银行同步)让位于手动可控路径 |
| 首次体验 | 离线手动或 CSV 立即开始 | 不能有强制注册墙，需要匿名身份 |
| 数据输入 | 手动、CSV、PDF/账单、图片 OCR | 三条输入路径分工不同技术方案（银行同步已明确移出范围，见第 8 节） |
| 财务语义 | 消费/收入/转账/退款/待处理/已结算/信用卡还款/分期/借贷/费用/余额调整 | 需要轻量复式记账模型，不能是简单的"金额+账户" |
| 预算方式 | 预算/现金流预测/不规则支出，渐进开放 | 需要独立的预算与周期性规则实体，功能分层开关 |
| 家庭模式 | 个人/共同/可见范围/归属权分层，保留审计记录 | Firestore 模型从"按用户隔离"改为"按空间+账户归属隔离" |
| 退出机制 | 全量可导出（原始交易/分类/标签/附件/映射规则），导入可预览可回滚 | 导入需要批次追踪，导出需要结构化数据包而非纯 CSV |
| 商业化 | 免费手动基础层 + 付费同步/高级分析，本地化定价，故障期不强推续费 | 走平台原生 IAP，entitlement 系统需要容错降级 |
| 全球化 | 共享核心模型 + 中英文 ARB + 按币种分组 | 不依赖银行连接器或未经确认的汇率 |

**关键决策**：银行同步已明确从范围中移除（用户确认不做），不再作为后续路线图的一部分。这和核心价值原则本身也是一致的——银行同步是"自动化数量"且工程量最大（需要聚合服务+后端token交换，且大陆银行普遍没有对应开放 API），移出范围后可以把全部精力集中在手动+CSV+PDF+图片OCR这条"可信、可控"的路径上。

---

## 2. 分层架构

Feature-first + 分层（Presentation → Application → Domain → Data），贴近 Flutter 官方 MVVM 架构指南，但只在业务规则复杂时引入 UseCase，避免为简单 CRUD 强套抽象。

```
lib/
  app/                 # MaterialApp.router 装配、主题、l10n 注册
  core/
    database/          # Drift 本地事实源与可逆 schema 迁移
    security/           # RASP、生物识别网关、截屏防护
    router/             # go_router 配置 + 登录态守卫
    ocr/                # Gemini 图片/PDF 结构化提取封装
    import_export/      # CSV/Excel/结构化数据包 导入导出
    di/                 # get_it 组合根
  features/
    auth/        {data, domain, application, presentation}
    households/  {data, domain, application, presentation}  # 家庭空间与成员管理
    accounts/    {data, domain, application, presentation}
    transactions/{data, domain, application, presentation}
    budgets/     {data, domain, application, presentation}
    reports/     {data, domain, application, presentation}
    settings/    {data, domain, application, presentation}
    sync/        {data, domain, application, presentation}  # outbox 与云端镜像
  l10n/                 # 中英文 ARB 与生成代码
  shared/               # 跨 feature 复用的纯 UI 组件、formatter
```

```mermaid
flowchart TB
    subgraph Presentation
        UI[Widgets / Pages]
    end
    subgraph Application
        CTL[Riverpod Notifier/Controller]
    end
    subgraph Domain
        ENT[Entity: Transaction/Account/Household]
        REPO_I[Repository 接口]
    end
    subgraph Data
        REPO[Drift Repository 实现]
        DB[(Drift 本地事实源)]
        OUTBOX[(sync_outbox / metadata / conflicts)]
        SYNC[FirestoreSyncRepository]
        FS[(Firestore)]
        STORAGE[(Firebase Storage)]
        AI[Gemini via firebase_ai]
    end
    subgraph Infra
        SEC[flutter_secure_storage 不再需要-由SDK内部管理]
        BIO[local_auth 生物识别]
        RASP[freerasp 反调试/越狱检测]
        AUTHSDK[Apple/Google/Facebook/微信/X 登录]
    end

    UI --> CTL --> REPO_I --> REPO
    REPO --> DB
    REPO --> OUTBOX
    OUTBOX --> SYNC
    SYNC --> FS
    SYNC --> STORAGE
    FS -->|revision 增量| SYNC
    SYNC -->|remote apply，不回写 outbox| DB
    REPO --> AI
    CTL --> AUTHSDK
    UI --> BIO
    RASP -.监控.-> UI
```

各层职责：

| 层 | 职责 |
|---|---|
| Presentation | Widget 展示 + 用户输入转发，不含业务逻辑 |
| Application | Riverpod `Notifier`/`AsyncNotifier`，编排状态(loading/error/data) |
| Domain | 纯 Dart Entity + Repository 接口；仅复杂规则(预算超支、经常性交易生成、余额调整审计)封装 UseCase |
| Data | 业务 Repository 以 Drift 为事实源并原子写 outbox；同步 Repository 将变更镜像到 Firestore/Storage；OCR Repository 调用 Gemini |

---

## 3. 技术选型总表

### 3.1 客户端基础

| 领域 | 选型 | 版本 | 理由 |
|---|---|---|---|
| 状态管理 | `flutter_riverpod` + `riverpod_generator` | ^3.3.2 / ^4.0.4 | 编译期安全、`AsyncValue` 处理三态、`select` 精确重建、可脱离 widget 单测 |
| 路由 | `go_router` | ^17.3.0 | Flutter 官方维护，Web URL 同步/深链接/`ShellRoute` 自适应导航 |
| 依赖注入 | `get_it` + Riverpod 分工 | ^9.2.1 | get_it 只当组合根，在 `core/di/service_locator.dart` 注册 Repository 的具体实现(`data/`层)；Riverpod 继续管响应式状态(`application/`层的 Notifier)，从 get_it 解析出 Repository 再往下传，不是两套 DI 并存，是分层分工。完整分层约定见 `CLAUDE.md`/`AGENTS.md`"架构分层"一节 |
| 图表 | `fl_chart` | ^1.2.0 | 纯 Dart 渲染，三端一致 |
| 序列化/不可变模型 | `freezed` + `json_serializable` | ^3.2.5 / ^6.14.0 | Union 类型表达交易类型/同步状态机 |
| i18n | 官方 `flutter_localizations`(SDK内置) + `intl` | ^0.20.2 | ARB 驱动，`gen-l10n` 编译期生成，金额/日期本地化；版本由当前 Flutter SDK 锁定 |
| 生物识别 | `local_auth` | ^3.0.2 | Face ID/指纹/设备 PIN |
| 反逆向/RASP | `freerasp` | ^8.0.0 | 越狱/root/调试器/模拟器检测（仅移动端） |
| 单元测试 Mock | `mocktail` | ^1.0.5 | Riverpod 官方推荐，无需 build_runner |

当前 Firebase iOS 插件要求最低 iOS 15，`ios/Podfile` 与 Runner 的 Xcode deployment target 必须保持为 15.0，避免 CocoaPods 解析出不兼容依赖。

### 3.2 Firebase 后端（免费 Spark 层，零服务器）

| 包 | 版本 | 用途 |
|---|---|---|
| `firebase_core` | ^4.12.1 | 初始化 |
| `firebase_auth` | ^6.5.6 | 匿名登录 + Google/Apple/Facebook/X 联合登录 |
| `cloud_firestore` | ^6.7.1 | Drift 账本的跨设备 revision 镜像、家庭成员与邀请 |
| `firebase_storage` | ^13.4.5 | 按用户/家庭路径同步收据和账单原图 |
| `cloud_functions` | ^6.3.5 | 调用微信 custom token 铸造函数(唯一需要写少量后端代码的地方) |
| `firebase_app_check` | ^0.4.5+2 | 防滥用，验证请求来自正版 App |
| `firebase_ai` | ^3.14.1 | 官方 Firebase AI Logic SDK，调用 Gemini 做图片/PDF 结构化提取，三端全覆盖 |

### 3.3 第三方登录

| 渠道 | 方案 | 备注 |
|---|---|---|
| Apple | `sign_in_with_apple` ^8.1.0 + firebase_auth `OAuthProvider('apple.com')` | iOS 强制要求 |
| Google | `google_sign_in` ^7.2.0 + firebase_auth `GoogleAuthProvider` | 官方维护 |
| Facebook | `flutter_facebook_auth` ^7.2.0 + firebase_auth `FacebookAuthProvider` | 社区最活跃封装 |
| X(Twitter) | firebase_auth 内置 `TwitterAuthProvider` | 官方文档确认仍支持，自动处理浏览器授权 |
| 微信 | `fluwx` ^6.0.2 → Cloud Function 铸造 custom token → `signInWithCustomToken` | Firebase 无原生微信 provider，是唯一跳出"纯 Flutter 端"范围的部分 |

### 3.4 数据输入与识别

| 需求 | 方案 | 理由 |
|---|---|---|
| 收据/发票 OCR | 复用 `firebase_ai`(Gemini)，输出结构化 JSON 而非纯文字 | 三端覆盖(ML Kit 官方文档明确不支持 Web，且非 Google 官方维护，故不采用) |
| PDF 识别(账单/流水) | 复用 `firebase_ai`，Gemini 原生支持 PDF 输入(mimeType application/pdf，单请求最多1000页) | 不需要额外 PDF 解析包 |
| CSV 识别/导入 | `csv` ^8.0.0 | 纯 Dart，结构规整，规则解析即可，不占用 AI 额度 |
| Excel 识别/导出 | `excel` ^4.0.6 | 纯 Dart 读写同一个包，三端可用，避开 Syncfusion 系列的营收门槛商业授权风险 |
| 分享 | `share_plus` ^13.3.0(系统分享面板) + `fluwx`(微信文件会话) | 微信 SDK 不支持任意文件直发朋友圈，不能伪造成功 |

微信客户端用 `--dart-define=WECHAT_APP_ID=...` 注入 AppID；iOS 还需
`--dart-define=WECHAT_UNIVERSAL_LINK=...`。`WeChatRuntime` 在启动时注册
SDK，缺值、注册失败或未安装微信都只关闭微信入口，不影响系统分享与本地账本。
`fluwx 6.0.2` 明确不支持 `WeChatShareFileModel` 的朋友圈场景，因此
CSV/Excel 专用通道发送到微信会话；朋友圈不得显示虚假文件分享成功。

### 3.5 商业化

| 方案 | 特点 | 权衡 |
|---|---|---|
| `in_app_purchase` ^3.3.0(Flutter 官方) | 完全免费，官方维护 | 收据校验/entitlement 同步要自己写，通常还要搭 Cloud Function 做服务端校验 |
| `purchases_flutter`(RevenueCat) | 帮你管理 entitlement + 收据校验 + 本地化定价看板 | 2026-07-30 核实：每月追踪收入不超过 2,500 美元免费，超过后按追踪收入的 1% 收费；接入前仍需重新核对定价页。 |

**待你决策**：两者工程量差异明显，倾向 RevenueCat（省去自建校验）；免费门槛已在 `docs/2026-07-30-free-for-dev.md` 记录，仍需确认商品 ID、定价和权益边界。

---

## 4. 领域模型（记账语义 —— 轻量复式记账）

不能用"金额正负号+单账户"表达业务，需要显式的类型/状态/账户关系：

```dart
// 概念性草图，非最终实现
enum TransactionType {
  expense,           // 消费
  income,            // 收入
  transfer,          // 转账（fromAccount -> toAccount，不计入收支总额）
  refund,            // 退款（可关联原始交易）
  creditCardPayment, // 信用卡还款（转账的特例：储蓄->信用卡负债账户）
  installment,       // 分期（一笔购买生成/关联未来分期计划）
  loan,              // 借贷（借出=应收，借入=应付，影响净资产不影响收支）
  fee,               // 费用（银行手续费等）
  balanceAdjustment, // 余额调整（见下）
}

enum TransactionStatus { pending, settled } // 与 type 正交
```

- `Account` 需要 `kind`（checking / savings / credit_card / cash / loan / investment）—— 信用卡账户余额语义是负债，"消费"增加欠款而非减少可用资金，和储蓄账户相反。
- 转账/信用卡还款类交易记录 `fromAccountId` + `toAccountId`，不是单一 `accountId`。

### 余额：可直接编辑，但强制审计留痕

- 用户可以直接编辑账户余额（产品决策，非我的默认建议）。
- 底层机制：编辑动作 = 计算 `新余额 - 当前计算余额` 的差值 → 生成一条不可篡改的 `balanceAdjustment` 审计记录（日期、操作人 uid、增减金额、调整前/后余额）。
- 效果：用户体验是"直接改数字"，但余额始终可以从流水+调整记录反推验证，满足"某日某人增加/减少xx元"的可查要求，同时不产生无法解释的余额漂移。

---

## 5. 数据与安全模型

### 5.1 认证：匿名起步 + 渐进升级

- 首次打开 App 可用纯本地访客会话立即记账，不发起网络请求，不设注册墙。
- 用户主动开启跨设备或家庭协作时，才创建 Firebase 匿名 UID；本地 outbox 随后认领到该 UID。
- 用户绑定 Google、Apple、Facebook、X、邮箱或微信凭据时使用 `linkWithCredential` 保留匿名 UID；凭据已属于其他账号时停止迁移并显示冲突，不静默切换用户。
- **已知限制**：匿名身份天然绑定单一设备/安装，换设备或重装前若未升级绑定，数据无法自动合并——需要 UI 上提前提醒，属于产品要接受的已知边界，不是技术能完全消除的风险。

### 5.2 家庭模式：空间(household) + 账户级归属隔离

不是"每条交易打可见性标记"，而是**账户本身归属于个人成员或归属于家庭共同**，交易的可见性直接继承自其账户归属：

```
users/{uid}/entities/{entityId}                 # 个人账户及其流水/附件元数据
households/{householdId}
  members/{uid}                                 # owner/member
  entities/{entityId}                           # 只允许共同账户及其流水
householdMemberships/{uid}                      # 当前激活的家庭映射
householdInvites/{inviteCode}                   # 一次性、可撤销、带过期时间

Storage:
users/{uid}/attachments/{entityId}/{mutationId}
households/{householdId}/attachments/{entityId}/{mutationId}
```

个人实体从不写入家庭路径；共同实体的 payload 必须为 `ownerType=shared` 且 `ownerUid=householdId`。一个成员可以同时拥有若干私有账户（其他成员不可见）和若干共同账户（家庭空间内所有成员可见可记账）。审计记录覆盖余额调整和家庭协作两个场景。

### 5.3 Firestore Security Rules（核心安全防线）

Firestore 是客户端直连数据库，没有自建后端兜底。仓库中的 `firestore.rules` 和 `storage.rules` 均默认拒绝，并实施两层门禁：

- 用户路径只允许相同 Firebase UID，个人账户 payload 还必须声明 `ownerType=individual` 与该 UID。
- 家庭路径读写必须存在 `households/{householdId}/members/{uid}`，账户 payload 只能是共同归属。
- 邀请只能精确读取；所有者创建/撤销，一次性接受通过同一原子批次的 `getAfter` 校验邀请、成员和 membership。
- 同步文档要求 revision 单调递增并保留 mutation ID/指纹；不匹配时客户端写入冲突记录，不能最后写入覆盖。
- Storage 复用同一用户/家庭边界，并限制为图片/PDF及 20 MB。

### 5.4 离线同步与冲突

- Drift schema v12 包含 `sync_metadata`、`sync_outbox` 和 `sync_conflicts`。
- 业务写入与 outbox 处于同一个 Drift 事务；Firebase 未配置、断网或上传失败不会回滚本地账本。
- Web 使用仓库锁定版本的 `sqlite3.wasm` 与 Drift Worker，并由 Drift 的
  `sharedIndexedDb` 后端持久化。当前锁定的 Drift/sqlite3 组合在远程事务提交后
  不会主动刷新 VFS，因此 `AppDatabase.transaction` 只在 Web 顶层事务提交后执行
  无副作用语句刷新待写块；依赖升级后以“保存交易后立即整页刷新仍保留数据”的
  浏览器 E2E 作为删除该兼容层的触发条件。
- `web/flutter_bootstrap.js` 在 Flutter 启动前注册项目维护的 Service Worker；
  Service Worker 对应用外壳采用网络优先、缓存兜底策略，使已加载过的 Web 客户端
  在断网或静态服务器不可达时仍能整页启动，本地账本继续从 IndexedDB 恢复。
- 同一 mutation 重放由 mutation ID + 指纹确认“已应用”，不会再次推进 revision。
- 外部设备已推进 revision 时，本地与远端 payload、双方 revision 和发现时间均被保留，必须由用户在同步页选择版本。
- 设置页和同步页区分：云端未配置、纯本地身份、已排队、离线、同步中、冲突、失败与已完成。

### 5.5 App Check + 其他安全加固

- `firebase_app_check`：验证调用来自正版 App，防止 API 被抓包重放滥用。
- `local_auth` 生物识别网关 + 可配置后台超时自动锁屏；当前支持立即、30 秒、
  1 分钟和 5 分钟，设置持久化在本地。
- `freerasp`：越狱/root/调试器/模拟器检测（仅移动端，Web 无等价能力，需在方案里明确说明三端安全模型不对等）。
- `flutter build --obfuscate --split-debug-info` 作为发布构建标准流程。
- **Firestore 项目区域(region)是创建时一次性选定、之后不可更改的硬约束**，需要在明确第一批目标市场后尽早决定，涉及数据合规/延迟。

---

## 6. 导入 / 导出（退出机制）

### 6.1 导入：批次追踪 + 可预览 + 可回滚

- 每次 CSV/Excel 导入生成的所有记录打同一个 `importBatchId` 标签。
- 导入前有预览步骤：展示"新增 N 条 / 疑似重复 M 条 / 解析失败 K 条"，用户确认后才写入。
- 撤销：按 `importBatchId` 批量删除，不需要用户手动逐条查找。

### 6.2 导出：两种形态服务不同场景

| 形态 | 内容 | 用途 |
|---|---|---|
| CSV/Excel | 人类可读的交易明细 | 给表格软件、财务顾问看 |
| 结构化数据包(JSON，带格式与 schema 版本号) | 账户、分类、流水、交易状态、预算、余额审计、导入批次、映射规则、模板、现金流规则、附件二进制和 OCR 原始候选值 | 完整备份/恢复/迁移，是"退出机制"的核心保障 |

当前结构化备份格式为 v3，本地 Drift schema 为 v12。导出从同一个数据库事务读取全部本地业务表，并写入导入批次摘要及 CSV/Excel 的稳定映射规则；导入先在后台计算中解码大 JSON，再做字段、枚举、大小与跨表引用校验，经用户确认后原子替换账本，任一写入失败会整体回滚。附件保存原始字节，OCR 原始候选值和最终交易字段分开留痕；恢复成功后写入 `fullResync` 标记，等待云端身份和网络可用时重建镜像。

图片通过相册/相机入口选择，PDF 通过系统文件选择器进入同一附件管线；两者均只交给
Firebase AI 生成表单候选，不自动写入交易。对多附件执行识别时只更新第一份附件的
OCR 候选，其余附件原样保留。

---

## 7. 预算与现金流

- `Budget`：按分类的预算实体（初期：月度）。
- `TransactionTemplate`：保存可重复使用的记账预填项，使用时仍由用户确认后保存。
- `CashFlowRule`：一次性、每周、每月或每年的未来收支计划（订阅、工资、年度保险等），只用于未来 30 天预测，不自动生成正式交易。
- 预测按币种独立计算，并展示每个预测结果对应的规则来源，避免无权威汇率时生成虚假的跨币种总额。
- "渐进开放"：功能开关(feature flag)控制复杂预算功能的可见性，可与商业化的付费分层复用同一套开关机制，避免新手一上来就被复杂预算吓退。

---

## 8. 全球化（银行同步已移出范围）

- **银行同步：明确不做。** 用户已确认排除该功能，不再是路线图的一部分。原本银行同步需要依赖第三方聚合服务(如 Plaid)做 token 交换，密钥不能放客户端，会重新引入 Cloud Function 依赖——移出范围后，"只做 Flutter 端"这个约束不再有被动扩大的风险。
- 全球化范围收窄为：货币/分类/日期格式的本地化（已由 3.1 节的官方 i18n 方案覆盖），不再需要设计地区适配包或连接器插件架构。

---

## 9. 测试与性能基线

| 场景 | 目标 |
|---|---|
| 交易长列表 | `CustomScrollView` + `SliverList.builder` 惰性构建，60fps(单帧 ≤16.6ms) |
| 报表聚合 | 使用 Drift 在本地按日期、状态和类型查询；同一 Provider 列表实例只做一次 O(n) 汇总并缓存，Firestore 只作 revision 镜像，不作为 UI 事实源 |
| Widget 重建(局部刷新) | Riverpod 监听 Drift stream；同步远端变化先原子应用到 Drift，再由同一数据流刷新 UI |
| CSV/Excel/结构化备份大文件导入 | CSV、Excel 解码及结构化备份 JSON 解码使用 `compute()`，避免阻塞主线程 |
| 测试策略 | 当前按项目宪法执行：默认不新增测试用例，直到用户明确恢复测试要求 |

---

## 10. 已知风险与待确认事项

1. Firebase 免费额度存在被 Google 单方面调整的先例（如 Firebase Studio 已于 2026年3月关停），属于选择托管平台必须接受的权衡。
2. Web 端 Drift 已接入 SQLite WASM + Worker 持久化，并已通过保存交易、在线
   刷新、跨标签读取和静态服务器停止后的离线整页重载 E2E；后续升级
   Drift/sqlite3 或变更 Web 应用外壳时必须重复这组回归。
3. `firebase_storage` 已不支持 Spark：启用 Cloud Storage 必须升级到 Blaze，即使仍可使用免付费用量；配置 Firebase 前必须决定是否接受 Billing 与预算上限，或暂缓云附件同步。详见 `docs/2026-07-30-free-for-dev.md`。
4. RevenueCat 的当前免费门槛为每月追踪收入 2,500 美元；商业化技术选型仍待确认，定价变动时需重新核对官网。
5. 微信登录在 iOS 上依赖 Universal Link 配置，国内分发若涉及应用宝/华为渠道包需额外处理。
6. 匿名用户换设备数据合并问题是已知产品限制，非纯技术可解决，需要产品侧提前提示用户。
7. Web 端安全模型弱于移动端（无证书锁定、无 RASP、Token 存储需退化为 httpOnly Cookie 并需后端配合），这是选择 Firebase 客户端直连架构的固有权衡，非本文档能消除。
8. Firestore 项目 region 是一次性决策，需要在明确首批目标市场后尽快拍板，否则会阻塞正式开发。

---

## 11. 分期路线图与当前状态

基于"可信数据优先于自动化数量"的核心原则：

- **P0（可信基础）**：本地手动记账、待处理/已结算状态、原子编辑删除、多账户、信用卡负债语义、账户归档、家庭账户级隔离、多币种分组、CSV 导入导出与回滚、余额审计、生物识别锁屏、RASP、分类预算及 Web SQLite WASM 持久化均已完成代码；Web 的记账、在线/离线整页重载和跨标签一致性已通过浏览器 E2E，移动端硬件相关能力仍需真实配置后统一验收。
- **P1（效率增强）**：Excel 双向导入导出、模板、现金流规则、30 天预测、附件、结构化备份恢复、系统分享、中英文本地化，以及图片/收据/PDF 的 Firebase AI 结构化预填代码均已完成。真实 OCR 调用仍依赖尚未配置的 Firebase 项目。
- **P1 云端协作**：匿名身份升级、revision/outbox 双向同步、冲突选择、家庭邀请与角色、Firestore/Storage Rules 和 App Check 强制的微信 token Function 源码已完成并通过 Emulator 非真机验证；真实项目配置、密钥注入、部署与跨设备真机验收仍待用户确认后执行。
- **P2（规模化）**：商业化 IAP/entitlement 需先确认选型、商品 ID、定价和权益边界。

**银行同步已从路线图中移除**（用户确认不做），不再作为任何阶段的目标——不是延后，是明确排除在产品范围之外。
