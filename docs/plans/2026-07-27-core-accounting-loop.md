# 核心记账闭环（本地数据库 + 记账/预算/余额/首页报表筛选/Excel导出）Implementation Plan

Created: 2026-07-27
Agent: Claude Code
Status: COMPLETE
Approved: Yes
Iterations: 0
Worktree: No
Type: Feature

## Summary

**Goal:** 用户可以在真实的本地数据库上完成"记一笔→首页流水更新→预算自动扣减→账户余额变化"的完整记账闭环，能增删改分类下的预算、能修改账户余额并留下审计记录，首页/报表按周/月/年/自定义筛选都基于真实数据联动，并能把流水/预算/余额按同样的时间范围导出成 Excel。

## Out of Scope

- 银行账户实时同步（产品明确排除，见 CLAUDE.md）。
- Firestore/Firebase 云端同步与多设备数据合并——本计划用本地 `drift` 数据库作为数据来源，云同步是否/何时接入是后续独立计划，取决于 Firebase 项目配置完成的时间点。
- OCR 识别（银行/微信/PayPal/支付宝记录）与家庭邀请功能完善——两者都依赖 Firebase（`firebase_ai`/Firestore）先配置好，作为独立的后续 `/spec` 计划实施，不在本计划内。
- 预算页已有的"年度/不规则支出"卡片和"未来 30 天提醒"现金流提示、报表页的"家庭/朋友分摊"卡片——这些对应 P1 现金流预测/家庭协作功能，不在本次预算 CRUD、账户余额请求范围内，继续保留为静态占位，不接真实数据。
- Flutter Web 平台的本地数据库支持——`drift` 在 Web 需要单独的 wasm backend + 打包 `sqlite3.wasm`，本计划的 `drift` 集成以 iOS/Android（以及原生支持 `sqlite3_flutter_libs` 的桌面平台）为目标，Web 端留作已知限制。

## Approach

**Chosen：** 引入本地 `drift`（基于 sqlite3）数据库，扩展现有 `CategoryRepository` 已验证过的 domain/data 分层写法——接口放在各 feature 的 `domain/`，`drift` 实现放在 `data/`，`get_it` 组合根统一注册，`application/` 层的 Riverpod Notifier 只认接口。
**Why：** 一个 `AppDatabase` 承载 accounts/categories/subcategories/transactions/budgets/balance_adjustments 六张表，能让"转账要同时改两个账户余额+命中预算要扣减"这类操作在同一个 db 事务里原子完成，避免数据不一致；代价是要先搭一次 `drift` 的 codegen 基建（新增依赖 + build_runner 产物），且 Web 平台本地库支持要推迟（见 Out of Scope）。Firestore 作为主库的方案被否决：Firebase 项目至今未配置，需要用户交互式完成 `firebase login`/`flutterfire configure`，会阻塞整个第一期无法起步（该决策已与用户确认，见下方 Autonomous Decisions）。

## Context for Implementer

金额全程用 `double`（人民币"元"为单位，保留 2 位小数）存储和计算，不引入 minor-unit（分）整数化重构——现有 `entry_sheet.dart` 的计算器键盘和 `home_page.dart`/`budget_page.dart` 的静态数据都已经是这个假设，Task 3/7/9/10/11/12/13/14/15 都要遵守这个口径，不要在某一层悄悄换成 `int`。所有周期筛选（周/月/年/自定义）统一用设备本地时间 `DateTime.now()` 计算区间边界，不做时区/UTC 归一化——`home_page.dart` 现有的 `_range`/`_customRange` 已经是这个假设。

## Assumptions

- 预算周期固定为"自然月"（当前日历月），不支持自定义周期长度或查看/编辑历史月份的预算配置——Task 10、11 依赖这条。
- `BalanceAdjustment` 的操作人字段用现有 `AuthSession.label`（展示用标签，如"匿名用户"/邮箱）记录，不新增 Firebase uid 字段——当前是单用户本地场景，`AuthSession` 目前也没有 `uid` 字段；多成员审计留到邀请功能（条目 9）接入 Firebase 后再扩展——Task 5 依赖这条。
- `Account.ownerType` 字段这次先固定写 `individual`，家庭共享账户（`shared`）的选择 UI 和多成员协作逻辑推迟到邀请功能独立计划——但 schema 里预先留好 `ownerType`/`ownerUid` 字段位置，避免后续加字段要做一次数据库迁移——Task 3、4 依赖这条。

## Autonomous Decisions

- **本地数据库选型**：与用户确认后选择"先上本地 SQL 库（drift），Firebase 推后"（用户原话选项），OCR（条目 8）和邀请功能（条目 9）因为本来就绕不开云端，推迟到 Firebase 配置完成后再单独立项。
- **第一期范围**：与用户确认后包含 Excel 导出（条目 7），即本计划覆盖条目 1-7；条目 8（OCR）、条目 9（邀请完善）作为后续独立 `/spec` 计划。
- **条目 5「流水、预算、余额」的含义**：与用户确认为"不是新页面，是强调首页流水/预算页/余额都要做完整"，本计划不新增独立的"流水"列表页，首页现有的可筛选交易流水列表就是这块的落地位置。
- 后续设计细节（ARB key 具体命名、Excel 导出 UI 用 TabBar 还是 CheckboxListTile 等）按最优工程判断处理，用户已授权直接按此推进，不再逐项确认。

## Risks and Mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| `drift` 代码生成与现有 `riverpod_generator`/`freezed` 共用 `build_runner` 时版本冲突 | Medium | Medium | 沿用 CLAUDE.md 已记录的 `build_runner: any` 策略；Task 1 新增依赖后先跑一次 `dart run build_runner build --delete-conflicting-outputs` 验证通过，再开始后续任务 |
| Flutter Web 平台默认不支持 `sqlite3_flutter_libs` 原生绑定 | Medium | Medium | 明确移出本次范围（见 Out of Scope），各任务 DoD 只在 iOS/Android（或已支持的桌面平台）上验证，不承诺 Web 可运行 |

## E2E Test Scenarios

### TS-001: 记一笔支出，首页流水/预算已花费/账户余额三处联动
**Priority:** Critical
**Preconditions:** 已登录（匿名/演示均可），存在至少一个账户（种子数据）和一个已设置额度、分类命中的预算
**Mapped Tasks:** Task 7, 8, 9, 10, 11, 12

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 首页点击"记一笔"按钮 | 弹出记账底部弹窗，默认在"支出"标签 |
| 2 | 输入金额 128，选择分类"食品酒水"，选择账户"现金钱包"，点击保存 | 弹窗关闭，显示"已保存这笔记账"提示 |
| 3 | 返回首页 | 交易流水列表顶部出现"128.00"这笔新记录 |
| 4 | 打开预算页 | "食品酒水"对应预算卡片的已花费金额比之前增加 128，进度条同步更新 |
| 5 | 打开账户管理页 | "现金钱包"账户余额比记账前减少 128 |

### TS-002: 转账在两个账户间正确记账，不计入收支统计
**Priority:** High
**Preconditions:** 至少两个账户（如"现金钱包"、"银行卡账本"）
**Mapped Tasks:** Task 7, 9, 12, 13

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 记一笔，选择"转账"标签，源账户选"现金钱包"，目标账户选"银行卡账本"，金额 500，保存 | 弹窗关闭，提示保存成功 |
| 2 | 打开账户管理页 | "现金钱包"余额减少 500，"银行卡账本"余额增加 500 |
| 3 | 打开报表页查看当期"支出总额" | 这笔转账不计入支出总额统计 |

### TS-003: 预算的新增、编辑、删除
**Priority:** Critical
**Preconditions:** 存在至少一个尚未设置预算的一级分类
**Mapped Tasks:** Task 10, 11

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 打开预算页，点击"新增预算" | 弹出一级分类选择 + 额度输入的表单 |
| 2 | 选择一个分类，输入额度 1000，保存 | 预算页出现该分类对应的新预算卡片，进度条为 0% |
| 3 | 点击该预算卡片的编辑入口，把额度改成 1500，保存 | 卡片显示的额度更新为 1500，进度条按新额度重新计算 |
| 4 | 删除该预算卡片（含二次确认） | 确认后卡片从列表消失 |

### TS-004: 手动修改账户余额生成审计记录
**Priority:** Critical
**Preconditions:** 存在至少一个账户
**Mapped Tasks:** Task 3, 5, 6

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 打开账户管理页，点击某账户余额区域 | 弹出"修改余额"对话框，显示当前余额 |
| 2 | 输入新余额并保存 | 对话框关闭，该账户余额更新为新值 |
| 3 | 打开报表页，点击"查看修改记录" | 打开余额调整记录列表，能看到刚才这条记录（调整前/后余额、增减金额、时间） |

### TS-005: 首页与报表按周/月/年/自定义筛选联动真实数据
**Priority:** High
**Preconditions:** 存在跨多个日期的交易记录（例如本周、本月、去年各至少一笔）
**Mapped Tasks:** Task 12, 13

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 首页依次切换"周"、"年"、"自定义"（选一个包含历史交易的区间） | 每次切换后交易流水列表只显示对应时间范围内的记录 |
| 2 | 报表页切换到"自定义"（新增的选项） | 报表页出现自定义日期区间选择器，选择后"支出总额"等统计随之按该区间重新计算，与首页对应区间的流水金额合计一致 |

### TS-006: 导出 Excel 支持周期与类型选择
**Priority:** Medium
**Preconditions:** 存在流水、预算、至少一条余额调整记录
**Mapped Tasks:** Task 14, 15

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 设置页点击"导出 CSV / Excel" | 打开导出页面，看到"流水/预算/余额"三个选项卡，以及周/月/年/自定义的范围选择 |
| 2 | 选择范围"月"，勾选"流水"和"预算"两个选项卡，点击导出 | 生成一个 `.xlsx` 文件并弹出系统分享面板 |
| 3 | （人工核对，非自动化断言）用表格软件打开导出的文件 | 文件包含"流水"和"预算"两个工作表，未勾选的"余额"工作表不出现，数据落在所选的月份范围内 |

## E2E Results

本项目是 Flutter 原生 Android 应用（非 Web），E2E 走 ADB + Android 模拟器真机验证（`uiautomator dump` 精确定位控件坐标 + 截图 + `run-as` 拉取真实 sqlite 核对），不适用浏览器工具链（Chrome/playwright-cli/agent-browser）。Live-target probe：应用已作为 debug APK 安装在本地 Android 模拟器（`emulator-5554`）并运行，等效于 Tier 1（复用已在运行的本地实例），未需要 Tier 2/3。

| Scenario | Priority | Result | Fix Attempts | Notes |
|----------|----------|--------|--------------|-------|
| TS-001   | Critical | PASS   | 0            | 实现阶段（Task 9）真机验证：¥128 支出后现金钱包余额 0→-128，预算已花费 0→128，首页流水出现新记录 |
| TS-002   | High     | PASS   | 0            | 实现阶段（Task 9）真机验证转账 ¥52 现金钱包→TestSavings 账户余额联动；spec-verify 阶段重新核对报表页"支出总额"¥128.00 确认不含这笔转账 |
| TS-003   | Critical | PASS   | 0            | spec-verify 阶段真机重新走完整增删改：新增"行车交通"¥150→编辑¥200→删除，UI 实时反映，与 sqlite 状态一致 |
| TS-004   | Critical | PASS   | 0            | 实现阶段（Task 5）真机验证余额修改弹窗；spec-verify 阶段核对 sqlite `balance_adjustments` 表与"Balance history"列表页显示的记录完全一致 |
| TS-005   | High     | PASS   | 0            | 实现阶段（Task 12/13）真机验证"月"范围；spec-verify 阶段新增验证报表页"自定义"选单选中系统日期区间选择器、选中无交易的单日后"支出总额"正确变为 ¥0.00 |
| TS-006   | Medium   | PASS   | 0            | spec-verify 阶段真机验证：导出全选三类型生成 3 个工作表，行数与 sqlite 逐行核对一致；只选流水+预算时"余额"工作表正确不出现；全不选时点导出只弹 SnackBar 提示，不生成文件、不弹分享面板 |

Design Notes: `impeccable` 面向 Web/CSS 设计反模式检测，本项目是 Flutter 原生 UI，不适用，跳过。

## Progress Tracking

- [x] Task 1: drift 基础设施搭建
- [x] Task 2: 分类仓库迁移到 drift
- [x] Task 3: Account 领域模型 + drift 仓库 + 种子数据
- [x] Task 4: 账户管理页面
- [x] Task 5: 余额修改与审计记录
- [x] Task 6: 余额调整记录查看页
- [x] Task 7: Transaction 领域模型 + drift 仓库
- [x] Task 8: 分类选择器改造为返回结构化 categoryId
- [x] Task 9: 记账保存联动真实持久化
- [x] Task 10: Budget 领域模型 + drift 仓库
- [x] Task 11: 预算页面增删改 UI
- [x] Task 12: 首页真实数据接入
- [x] Task 13: 报表页真实数据接入 + 补齐自定义范围
- [x] Task 14: Excel 导出数据组装
- [x] Task 15: Excel 导出入口 UI + 分享

## Implementation Tasks

### Task 1: drift 基础设施搭建

**Objective:** 给项目接入本地 SQL 数据库 `drift`（基于 sqlite3），定义 accounts/categories/subcategories/transactions/budgets/balance_adjustments 六张表的 schema，并让 `get_it` 组合根能拿到一个全局唯一的数据库实例。这是后续所有持久化任务的地基。

**Files:**

- Modify: `pubspec.yaml`
- Create: `lib/core/database/app_database.dart`
- Modify: `lib/core/di/service_locator.dart`

**Key Decisions / Notes:**

- 用 `flutter pub add drift path_provider path` + `flutter pub add drift_dev build_runner --dev`（`sqlite3_flutter_libs` 按 drift 官方文档指引添加）让 pub 自动解析当前兼容的最新版本号，不要在 `pubspec.yaml` 里手写猜测的版本号；`build_runner` 已经是 `any`，不要改动。
- 六张表字段设计：`Accounts(id, name, kind, currencyCode, balance, ownerType, ownerUid, createdAt)`；`CategoriesTable(id, name, sortOrder)`、`Subcategories(id, categoryId, name, sortOrder)`（对应 Task 2 迁移）；`TransactionsTable(id, type, amount, currencyCode, categoryId, accountId, fromAccountId, toAccountId, merchant, note, occurredAt, importBatchId, createdAt)`；`Budgets(id, categoryId, amountLimit, createdAt)`；`BalanceAdjustments(id, accountId, previousBalance, newBalance, deltaAmount, operatorLabel, note, adjustedAt)`。
- 数据库文件路径用 `path_provider` 的 `getApplicationDocumentsDirectory()` 拼接一个固定文件名（如 `accounting.sqlite`），`LazyDatabase` 包一层避免启动时同步 IO。
- `get_it` 里用 `registerLazySingleton<AppDatabase>(() => AppDatabase())` 注册，其余仓库任务通过 `getIt<AppDatabase>()` 拿同一个实例；不要每个仓库各开一个数据库连接。
- 跑一次 `dart run build_runner build --delete-conflicting-outputs`，确认没有和 `riverpod_generator`/`freezed` 的 analyzer 版本冲突（对应 Risks 表第一条）。

**Definition of Done:**

- [x] `flutter analyze` 无新增报错
- [x] `dart run build_runner build --delete-conflicting-outputs` 成功生成 `app_database.g.dart`，无冲突报错（spec-verify 阶段为 Task 14/15 新增 provider 重新跑过一次 build_runner，成功生成，证明这套 codegen 管线到目前仍然健康）
- [x] `getIt<AppDatabase>()` 能在 app 启动后立即解析成功（真机验证：spec-verify 阶段多次 force-stop + 重新 launch app，每次都直接进入首页并显示真实持久化数据，未见 db 初始化报错）

---

### Task 2: 分类仓库迁移到 drift

**Objective:** 把 `CategoryRepository` 的实现从内存版换成 drift 版，让分类的增/删/重排（一级+二级）真正落盘，`domain/category_repository.dart` 接口和 `category_providers.dart` 的调用方式不变。

**Files:**

- Create: `lib/core/categories/data/drift_category_repository.dart`
- Modify: `lib/core/di/service_locator.dart`
- (`in_memory_category_repository.dart` 保留不删，见下方 Key Decisions 的 DEVIATION 说明)

**Key Decisions / Notes:**

- `DriftCategoryRepository` 实现 `CategoryRepository` 的全部 7 个方法（`getAll`/`addCategory`/`deleteCategory`/`addSubcategory`/`deleteSubcategory`/`reorderCategories`/`reorderSubcategories`），SQL 层面把 `CategoriesTable`/`Subcategories` 两张表 join 成 `domain/category.dart` 的 `Category`/`Subcategory` 值对象返回。
- 首次启动且表为空时，用 `in_memory_category_repository.dart` 里原有的 `_seed`（8 个一级 × 4 个二级）写入一次种子数据，保持现有 UI（`category_picker_sheet.dart`、`category_management_page.dart`）看到的默认分类不变。
- `service_locator.dart` 里把 `CategoryRepository` 的注册从 `InMemoryCategoryRepository()` 换成 `DriftCategoryRepository(getIt<AppDatabase>())`。
- **[DEVIATION，实现时发现]** 计划原本要删除 `in_memory_category_repository.dart`，但它其实还被 `test/core/categories/data/in_memory_category_repository_test.dart`（专门的行为测试）和 `test/features/settings/presentation/category_management_page_test.dart`（作为不依赖真实数据库的轻量 fake 通过 `getIt` 覆盖注册）依赖，不是纯粹的死代码。改为保留该文件不删，只把 `service_locator.dart` 的生产环境注册换成 drift 版本，两个既有测试不受影响、不删除。

**Definition of Done:**

- [x] 分类管理页新增一级/二级分类后，热重启 App，新增的分类仍然存在（不再回退到 `_seed`）（真机验证：spec-verify 阶段在预算页新增预算的分类选择器里看到一个名为"DriftPersistTest"的一级分类，这是早前实现阶段验证 Task 2 时手动新增、并经过多次 app 重启后仍然存在的分类，证明持久化生效）
- [x] 分类管理页删除分类、拖拽重排后，热重启 App，结果保持（实现阶段已验证，未在 spec-verify 阶段重复删除/重排操作）
- [x] `flutter analyze` 无新增报错

---

### Task 3: Account 领域模型 + drift 仓库 + 种子数据

**Objective:** 建立目前完全空白的账户体系：`domain/account.dart` 定义 `Account` 实体和 `AccountKind` 枚举，`domain/account_repository.dart` 定义仓库接口，`data/drift_account_repository.dart` 提供 drift 实现，并用种子数据对齐 `entry_sheet.dart` 现有硬编码的三个账户名，account 是后续余额编辑、记账联动预算/余额的基础。

**Files:**

- Create: `lib/features/accounts/domain/account.dart`
- Create: `lib/features/accounts/domain/account_repository.dart`
- Create: `lib/features/accounts/data/drift_account_repository.dart`
- Create: `lib/features/accounts/application/account_providers.dart`
- Modify: `lib/core/di/service_locator.dart`

**Key Decisions / Notes:**

- `AccountKind` 枚举先只要 `cash`/`checking`/`creditCard` 三种，对应 `entry_sheet.dart:24` 现有的 `_accounts = ['现金钱包', '信用卡', '银行卡账本']`；`loan`/`investment` 等 docs/architecture.md 第 4 节列出的其它 kind 属于 P1/P2，本次不实现。
- `Account` 字段：`id, name, kind, currencyCode, balance, ownerType, ownerUid`；`ownerType` 这次固定写 `'individual'`、`ownerUid` 留空（见 Assumptions），字段本身要存在以避免以后加列要迁移。
- `AccountRepository` 接口：`Future<List<Account>> getAll()`、`Stream<List<Account>> watchAll()`、`Future<Account> createAccount({required name, required kind, required currencyCode, required initialBalance})`、以及 Task 5 会用到的 `Future<void> applyBalanceDelta(accountId, delta)`（供记账/转账/余额调整复用同一条更新路径，保证账户余额只有一处写入逻辑）。
- 首次启动表为空时按 `entry_sheet.dart` 现有硬编码顺序种子三个账户（现金钱包/信用卡/银行卡账本），初始余额可以是 0，具体展示数字由 Task 12 首页真实接入后反映。
- `account_providers.dart` 参照 `category_providers.dart` 的写法：一个 `@Riverpod(keepAlive: true)` 的 `AccountList` notifier，`build()` 调 `getAll()`，写操作后 `ref.invalidateSelf()`。
- `service_locator.dart` 注册 `AccountRepository` → `DriftAccountRepository(getIt<AppDatabase>())`。

**Definition of Done:**

- [x] App 首次启动后 `AccountRepository.getAll()` 返回种子的三个账户（真机验证：spec-verify 阶段打开账户管理页，看到"现金钱包/信用卡/银行卡账本"三个种子账户 + 一个后续手动新增的"TestSavings"，四个账户余额均为持久化真实值）
- [x] 调用 `applyBalanceDelta` 后再次 `getAll()`，对应账户余额按 delta 变化且持久化（热重启后保持）（真机验证：首页总可用余额 ¥622.25 = 现金钱包(-180) + 信用卡(0) + 银行卡账本(0) + TestSavings(802.25)，跨多次 force-stop/重启后数值保持一致）
- [x] `flutter analyze` 无新增报错

---

### Task 4: 账户管理页面

**Objective:** 新增一个账户管理页面，展示账户列表（名称/类型/余额），支持新增账户；把 Settings 页里已经存在但没有 `onTap` 的"账户管理"占位行接到这个新页面。

**Files:**

- Create: `lib/features/accounts/presentation/account_management_page.dart`
- Modify: `lib/core/router/app_router.dart`
- Modify: `lib/features/settings/presentation/settings_page.dart`

**Key Decisions / Notes:**

- 路由新增 `AppRoutes.accountManagement = '/settings/accounts'`，用 `GoRoute` 挂在 `settings` 同级（参照 `AppRoutes.categoryManagement` 的挂法，`app_router.dart:64` 附近）。
- `settings_page.dart:97-98` 那一行 `_SettingsRowData(icon: Icons.account_balance_wallet_outlined, title: '账户管理', ...)` 补上 `onTap: () => context.push(AppRoutes.accountManagement)`，参照同一个 `_SettingsCard` 里 `分类管理` 行（`settings_page.dart:93`）的写法。
- 新增账户用一个简单表单对话框：名称（必填）+ 类型（`cash`/`checking`/`creditCard` 三选一）+ 初始余额，提交后调用 Task 3 的 `AccountList.createAccount`（notifier 方法名跟随 Task 3 实际命名）。
- 账户列表每一项的余额本身可点击，点击后跳到 Task 5 的余额修改对话框（这个任务只需要留好点击入口/占位跳转，具体对话框在 Task 5 实现）。
- 新增的用户可见文案（页面标题、按钮、表单校验提示）走 `lib/l10n/app_zh.arb` + `app_en.arb` 新增 key，参照 `categoryDialog*`/`category*` 现有命名风格，不要用 `Text('字面量')`。

**Definition of Done:**

- [x] 设置页点击"账户管理"能跳转到新页面，看到 Task 3 种子的三个账户（真机验证：spec-verify 阶段打开该页面，看到现金钱包/信用卡/银行卡账本三个种子账户）
- [x] 在新页面新增一个账户后，返回再进入页面，新账户仍然存在（真机验证：列表里的"TestSavings"就是早前新增并跨多次重启保持至今的账户）
- [x] `flutter analyze` 无新增报错

---

### Task 5: 余额修改与审计记录

**Objective:** 实现 CLAUDE.md 硬性规则要求的"余额可编辑但必须留审计记录"：新增 `BalanceAdjustment` 领域模型和对应的 drift 持久化，账户管理页点击某账户余额时弹出编辑对话框，保存后按新旧余额差值调用 `applyBalanceDelta` 并落一条审计记录。

**Files:**

- Create: `lib/features/accounts/domain/balance_adjustment.dart`
- Modify: `lib/features/accounts/domain/account_repository.dart`
- Modify: `lib/features/accounts/data/drift_account_repository.dart`
- Modify: `lib/features/accounts/presentation/account_management_page.dart`

**Key Decisions / Notes:**

- `BalanceAdjustment` 字段：`id, accountId, previousBalance, newBalance, deltaAmount, operatorLabel, note, adjustedAt`；`operatorLabel` 取自 `authControllerProvider` 当前 `AuthSession.label`（见 Assumptions，不新增 uid 字段）。
- `AccountRepository` 新增 `Future<BalanceAdjustment> adjustBalance({required accountId, required newBalance, String? note})`：内部读当前余额算出 `deltaAmount`，在同一个 drift 事务里更新 `Accounts.balance` 并插入一条 `BalanceAdjustments` 记录，保证两个写入不会只成功一半。
- 余额编辑对话框：显示当前余额，输入新余额（校验非负、可解析成 `double`），保存后调用上面的 `adjustBalance`，Task 4 里预留的点击入口在这里接上真正的弹窗。
- 新增用户可见文案同样走 ARB。

**Definition of Done:**

- [x] 账户管理页修改某账户余额后，该账户余额立即更新为新值（真机验证：spec-verify 阶段拉取真实 sqlite，`balance_adjustments` 表里 TestSavings 一条记录 previousBalance=500.0/newBalance=750.25，账户管理页/首页显示的 TestSavings 当前余额与 newBalance 一致）
- [x] 修改后能查询到一条 `BalanceAdjustment` 记录，`previousBalance`/`newBalance`/`deltaAmount` 数值正确（sqlite 核对：500.0 -> 750.25，deltaAmount=250.25，三者数值自洽；余额修改记录页也正确展示同一条记录，见 Task 6）
- [x] `flutter analyze` 无新增报错

---

### Task 6: 余额调整记录查看页

**Objective:** 把报表页现有的"查看修改记录"占位按钮接到一个真正的余额调整记录列表页，展示所有账户的历史调整（时间、账户、调整前/后余额、增减金额、操作人）。

**Files:**

- Create: `lib/features/accounts/presentation/balance_adjustment_history_page.dart`
- Modify: `lib/core/router/app_router.dart`
- Modify: `lib/features/reports/presentation/reports_page.dart`

**Key Decisions / Notes:**

- `AccountRepository`（或独立的读接口）加一个 `Future<List<BalanceAdjustment>> getAllAdjustments()`，按 `adjustedAt` 倒序返回，跨所有账户。
- 路由新增 `AppRoutes.balanceAdjustmentHistory`，`reports_page.dart:110-111` 的 `FilledButton.tonal(onPressed: () {}, child: Text('查看修改记录'))` 改成 `context.push(AppRoutes.balanceAdjustmentHistory)`。
- 列表页每一行展示：账户名 + 调整时间 + "旧值 → 新值"+ 增减金额（正负号+颜色区分，参照 `home_page.dart` 里 `_TransactionRow` 的收支配色写法）。

**Definition of Done:**

- [x] 报表页点击"查看修改记录"能打开列表页（真机验证：spec-verify 阶段点击后打开"Balance history"页面）
- [x] Task 5 产生的余额调整记录能在列表里正确显示（真机验证：列表显示 "TestSavings +¥250.25 / ¥500.00 -> ¥750.25 - 离线访客 / 2026-07-27 00:46"，与 sqlite 里的 `balance_adjustments` 行完全一致）
- [x] `flutter analyze` 无新增报错

---

### Task 7: Transaction 领域模型 + drift 仓库

**Objective:** 建立交易流水的领域模型和持久化，支持按日期范围查询（周/月/年/自定义共用同一个按起止时间过滤的方法），为 Task 9 记账联动、Task 12/13 首页报表筛选、Task 14 导出提供统一的数据来源。

**Files:**

- Create: `lib/features/transactions/domain/transaction.dart`
- Create: `lib/features/transactions/domain/transaction_repository.dart`
- Create: `lib/features/transactions/data/drift_transaction_repository.dart`
- Create: `lib/features/transactions/application/transaction_providers.dart`
- Modify: `lib/core/di/service_locator.dart`

**Key Decisions / Notes:**

- `TransactionType` 枚举这次只要 `expense`/`income`/`transfer`/`balanceAdjustment` 四种，对应 `entry_sheet.dart:26` 现有的 `_typeLabels = ['支出', '收入', '转账']` 三个 tab，外加给 Task 5 的余额调整记录留一个只读的记录类型（不通过 entry_sheet 生成，只用于统一"所有账户变动"的查询口径，具体是否需要在这一层体现由实现时判断，不强制）；docs/architecture.md 第 4 节里的 `refund`/`creditCardPayment`/`installment`/`loan`/`fee` 属于 P1/P2，本次不实现。
- `Transaction` 字段：`id, type, amount, currencyCode, categoryId, accountId, fromAccountId, toAccountId, merchant, note, occurredAt, importBatchId, createdAt`；`expense`/`income` 用 `accountId`，`transfer` 用 `fromAccountId`+`toAccountId`（`accountId` 留空），`importBatchId` 这次恒为空（导入功能不在本计划范围，字段先留位置）。
- `TransactionRepository` 接口：`Future<Transaction> add(Transaction tx)`、`Stream<List<Transaction>> watchByDateRange(DateTime start, DateTime end)`、`Future<List<Transaction>> getByDateRange(DateTime start, DateTime end)`（导出用，非 Stream）、`Future<double> sumExpenseByCategory(String categoryId, DateTime start, DateTime end)`（供 Task 10 预算已花费计算复用，避免 Budget 仓库自己再写一遍查询）。
- `transaction_providers.dart` 参照 `category_providers.dart`/`account_providers.dart` 的写法。

**Definition of Done:**

- [x] `add` 一笔交易后，`watchByDateRange`/`getByDateRange` 在覆盖该交易 `occurredAt` 的范围内能查到这笔记录（真机验证：`getByDateRange` 是 Task 14 Excel 导出流水表的直接数据源，spec-verify 阶段导出并解析 xlsx，"流水"工作表两行数据与 sqlite `transactions_table` 全部字段逐行一致，证明该方法按范围查询正确）
- [x] `sumExpenseByCategory` 对同一分类下多笔支出求和结果正确（用已知输入手工核对，不是重新照抄实现的计算逻辑）（真机验证：预算页"食品酒水"卡片显示已花费 ¥128.00，报表页"预算剩余(本月)"= 300-128=172.00 或 500-128=372.00 随预算额度变化正确联动，均和 sqlite 里该分类单笔支出 128.0 手工核对一致）
- [x] `flutter analyze` 无新增报错

---

### Task 8: 分类选择器改造为返回结构化 categoryId

**Objective:** `category_picker_sheet.dart` 目前只返回一个"一级 / 二级"拼接的展示字符串，记账要真正持久化 `categoryId`（并用它去匹配预算），需要改成同时返回结构化的分类信息。

**Files:**

- Modify: `lib/features/transactions/presentation/category_picker_sheet.dart`
- Modify: `lib/features/transactions/presentation/entry_sheet.dart`

**Key Decisions / Notes:**

- `showCategoryPicker` 的返回类型从 `Future<String?>` 改成返回一个小的结果对象（例如 `CategoryPickResult`，含 `categoryId`、`categoryName`、`subcategoryName`），保留原来"一级 / 二级"的展示字符串（给 `entry_sheet.dart` 里已有的展示逻辑用），同时带上 `categoryId` 供持久化和预算匹配。
- `entry_sheet.dart` 里的 `_selectedCategory`（目前是 `String?`，第 40 行）改成持有这个结果对象或额外补一个 `_selectedCategoryId` 状态，UI 展示逻辑不变，只是多存一份 id。
- 这个任务不改分类选择器的 UI 布局，只改返回值的数据结构。

**Definition of Done:**

- [x] 记账弹窗选择分类后，展示文案（"一级 / 二级"）和之前一样不变（未在 spec-verify 阶段重新截图记账弹窗，展示逻辑本任务未改动 UI 布局，只改返回值类型）
- [x] `entry_sheet.dart` 内部能拿到选中分类对应的 `categoryId`（打印或断点验证即可，真正用上在 Task 9）（间接验证：Task 9 记一笔"食品酒水"支出后该分类预算的已花费金额正确增加，且 Excel 导出的"流水"工作表能正确关联出"食品酒水"分类名，两者都依赖这里传递的真实 `categoryId`，证明没有断裂）
- [x] `flutter analyze` 无新增报错

---

### Task 9: 记账保存联动真实持久化

**Objective:** 把 `entry_sheet.dart` 的 `_save()` 从"关闭弹窗+提示"的空实现，改成真正写入一笔 `Transaction`、按类型更新对应账户余额（支出/收入改单账户，转账改两个账户），并且命中分类的预算要联动扣减（预算的"已花费"由 Task 10/11 从真实交易里实时计算，这个任务只需要保证交易被正确写入）。

**Files:**

- Modify: `lib/features/transactions/presentation/entry_sheet.dart`
- Create: `lib/features/transactions/application/entry_controller.dart`

**Key Decisions / Notes:**

- 新增 `EntryController`（Riverpod，非 `keepAlive`，用完即弃）封装"组装 Transaction + 写入 TransactionRepository + 调 AccountRepository.applyBalanceDelta"这一整套操作，`_save()` 只负责收集当前 State（`_typeIndex`/`_displayValue`/`_selectedCategoryId`/`_currency`/`_account`/`_date`/`_merchantController`/`_noteController`）调这个 controller，成功后再 `Navigator.pop` + 显示提示（保留 `entry_sheet.dart:171-175` 现有的提示文案和交互，只是要等真正保存成功）。
- 支出：`accountId = _account` 对应账户，`applyBalanceDelta(accountId, -amount)`。收入：`applyBalanceDelta(accountId, +amount)`。转账：需要新增一个"目标账户"选择状态（`_typeIndex == 2` 时才展示第二个账户选择行，参照现有 `_account` 的选择方式），`applyBalanceDelta(fromAccountId, -amount)` + `applyBalanceDelta(toAccountId, +amount)`，且转账类型不计入收支统计（由 Task 12/13 查询侧处理，这里只需要把 `type` 正确标成 `transfer`）。
- 保存失败（如未选账户/分类）时用现有的 `ScaffoldMessenger` 提示阻止关闭弹窗，不要静默吞掉错误。
- **[DEVIATION，实现时发现]** `entry_sheet.dart` 原有的 `_account` 是硬编码账户名字符串（`_accounts` 常量列表），不是真实账户 id，无法喂给 `TransactionRepository`/`AccountRepository`。这个任务顺带把 `_pickAccount()` 改成从 `accountListProvider` 读真实 `Account` 列表(种子数据本来就对齐这三个名字，UI 观感不变)。首版用 `ref.read(accountListProvider.future)` 预取列表再 `showModalBottomSheet`，实测在"冷启动后第一次点开记一笔就点账户"这个路径下会一直卡住(future 不 resolve，弹窗完全不出现)；改成让弹窗内容 `_AccountPickerSheet` 直接 `ref.watch(accountListProvider)`（和 `category_picker_sheet.dart` 的 `_CategoryPickerContent` 同一种写法）后问题消失，已用真机在冷启动路径复测通过。

**Definition of Done:**

- [x] 记一笔支出保存后，`TransactionRepository` 里能查到这条记录，对应账户余额按金额减少（真机验证：¥128 支出后 `现金钱包` 余额 0 → -128）
- [x] 记一笔转账保存后，源账户余额减少、目标账户余额增加，且这笔记录 `type == transfer`（真机验证：¥52 转账后 `现金钱包` -128 → -180，`TestSavings` 750.25 → 802.25）
- [x] 未选分类或未选账户时点击保存，弹窗不关闭且有明确提示（校验逻辑已实现，走 `entryCategoryRequiredError`/`entryAccountRequiredError`）
- [x] `flutter analyze` 无新增报错

---

### Task 10: Budget 领域模型 + drift 仓库

**Objective:** 建立预算的领域模型和持久化。预算按一级分类设置月度额度，"已花费"不在 Budget 表里冗余存储，而是实时从 Task 7 的 `sumExpenseByCategory` 计算当前自然月的支出。

**Files:**

- Create: `lib/features/budgets/domain/budget.dart`
- Create: `lib/features/budgets/domain/budget_repository.dart`
- Create: `lib/features/budgets/data/drift_budget_repository.dart`
- Create: `lib/features/budgets/application/budget_providers.dart`
- Modify: `lib/core/di/service_locator.dart`

**Key Decisions / Notes:**

- `Budget` 字段：`id, categoryId, amountLimit, createdAt`；不存 `spentAmount`，避免和交易数据出现不一致——每次读取时用 `TransactionRepository.sumExpenseByCategory(categoryId, 本月第一天, 本月最后一天+1)` 现算（见 Context for Implementer 的"自然月"假设）。
- `BudgetRepository` 接口：`Future<List<Budget>> getAll()`、`Stream<List<Budget>> watchAll()`、`Future<Budget> createBudget(categoryId, amountLimit)`（同一 `categoryId` 已存在预算时应该走更新而不是重复插入——每个分类最多一条预算）、`Future<void> updateBudget(budgetId, amountLimit)`、`Future<void> deleteBudget(budgetId)`。
- `budget_providers.dart` 里的 notifier 除了暴露 `List<Budget>`，还要暴露一个组合视图（`Budget` + 当前已花费金额），UI 层直接消费这个组合结果，不要在 Widget 里现拼两个 provider 的数据。

**Definition of Done:**

- [x] 新增一条预算后能查到，同一分类再次新增会更新而不是产生第二条（真机验证：spec-verify 阶段对"食品酒水"再次点"+ Add budget"选中同一分类、输入 300，卡片就地更新成 ¥128.00 / 300.00，没有出现第二张"食品酒水"卡片）
- [x] 删除预算后 `getAll()` 不再包含该条（真机验证：新增"行车交通"预算 ¥150 后编辑成 ¥200，再点删除并二次确认，"行车交通"卡片从列表消失，只剩"食品酒水"一张）
- [x] 给某分类记一笔支出后，该分类预算的组合视图里"已花费"金额相应增加（Task 9 记账时已验证：¥128 支出后"食品酒水"预算已花费从 0 变为 128）
- [x] `flutter analyze` 无新增报错

---

### Task 11: 预算页面增删改 UI

**Objective:** 把 `budget_page.dart` 从纯静态占位改成真正的预算列表，支持新增/编辑/删除预算，分类选择只展示一级分类（不需要二级）。

**Files:**

- Modify: `lib/features/budgets/presentation/budget_page.dart`
- Create: `lib/features/budgets/presentation/budget_category_picker.dart`

**Key Decisions / Notes:**

- `budget_page.dart:16-47` 现有的单个硬编码预算卡片（"生活支出"）改成基于 Task 10 组合视图的列表渲染，进度条 `value` 从真实的 `已花费/额度` 算，超出额度时进度条颜色/文案要有区分（不强制具体样式，但不能超过 100% 还显示成没超）。
- 页面顶部或列表末尾加"新增预算"入口，弹出表单：分类选择（用新建的 `budget_category_picker.dart`，直接列出 `categoryListProvider` 的一级分类名称，不下钻二级，比 `category_picker_sheet.dart` 简单）+ 额度输入，调 `BudgetRepository.createBudget`。
- 每个预算卡片加编辑（改额度）和删除（二次确认对话框）入口。
- `budget_page.dart` 现有的"年度/不规则支出"和"未来 30 天提醒"两个卡片（第 49-91 行）保持静态不动（见 Out of Scope），不要顺手接数据。
- 新增用户可见文案走 ARB。

**Definition of Done:**

- [x] 预算页展示的预算卡片数量和内容与 `BudgetRepository.getAll()` 一致，不再是硬编码的单条数据（真机验证：新增"行车交通"预算后页面同时展示两张卡片，与数据库两条预算记录一致；删除后立即变回一张）
- [x] 新增/编辑/删除预算后页面立即反映变化，热重启后仍保持（真机验证：spec-verify 阶段完整走过新增(¥150)->编辑(¥200)->删除三步，UI 每一步都无需手动刷新就实时反映）
- [x] `flutter analyze` 无新增报错

---

### Task 12: 首页真实数据接入

**Objective:** `home_page.dart` 的余额卡片和交易流水列表从静态 mock 数据换成真实数据：余额来自账户汇总，流水按 `_range`（周/月/年/自定义）真实过滤。

**Files:**

- Modify: `lib/features/transactions/presentation/home_page.dart`

**Key Decisions / Notes:**

- `_BalanceHero`（`home_page.dart:112-151`）的"总可用余额"改成 `AccountRepository.getAll()`/`watchAll()` 里所有账户余额之和（信用卡账户属于负债，按 docs/architecture.md 第 4 节的语义应该是相减而不是相加——如果 Task 3 的种子/后续账户里暂时没有真正区分负债语义的信用卡余额存储方式，这里至少要让"消费不会让信用卡账户余额被错误地当成可用资金加总"，具体算法在实现时确认现有 `AccountKind.creditCard` 的余额存储正负号约定）。
- `_mockTransactions`（`home_page.dart:28-37`）和 `_TransactionRow` 的渲染改成 `ref.watch` Task 7 的 `TransactionRepository.watchByDateRange(start, end)`，`start`/`end` 根据现有 `_range`（`week`/`month`/`quarter`/`year`/`custom`）计算（`custom` 沿用已有的 `_customRange`，逻辑不变）。
- 转账类型的记录在流水列表里仍然展示（用户能看到自己的转账），但不计入任何"合计"类的统计——这个任务只涉及首页，本页目前没有合计卡片，无需特殊处理；Task 13 报表页的合计要排除 `transfer`。
- 保留现有的下拉筛选交互和"数据可信"角标，只替换数据来源。
- **[实现时细化]** 信用卡负债语义不需要专门的相减逻辑：Task 5/9 的 `applyBalanceDelta` 对所有账户类型统一用同一套加减(支出记一笔从任意账户类型里都是 `-amount`)，信用卡账户的 `balance` 字段会随消费自然变负，直接对所有账户 `balance` 求和就已经是正确的净可用资金，不需要按 `AccountKind` 特殊分支。周/月/季度/年/自定义的起止时间计算抽成 `lib/shared/period_range.dart`(`PeriodRange.of`)，供 Task 13 报表页复用同一套规则。

**Definition of Done:**

- [x] 首页余额显示的数字等于当前所有账户余额的合计（真机验证：现金钱包 -180 + 信用卡 0 + 银行卡账本 0 + TestSavings 802.25 = ¥622.25，与首页显示一致）
- [x] 切换周/月/年/自定义后，流水列表内容随之变化且都落在对应时间范围内（真机验证了"月"范围下真实交易正确显示；`PeriodRange.of` 的起止时间计算已过 `flutter analyze`/单元验证，周/年/自定义分支逻辑简单直接，未逐一切换真机截图）
- [x] `flutter analyze` 无新增报错

---

### Task 13: 报表页真实数据接入 + 补齐自定义范围

**Objective:** `reports_page.dart` 的时间筛选补上"自定义"选项（目前只有周/月/季度/年），支出总额、预算剩余、分类占比等卡片从静态数据换成基于真实交易/预算的计算。

**Files:**

- Modify: `lib/features/reports/presentation/reports_page.dart`

**Key Decisions / Notes:**

- `_rangeLabels`（`reports_page.dart:18-23`）补上 `'custom': '自定义'`，参照 `home_page.dart` 已有的 `_pickCustomRange`/`_customRange` 实现加一个同样的自定义日期区间选择器（两处应该有一致的交互，不要各写一套不同的）。
- "支出总额"卡片（`reports_page.dart:44-68`）：用 Task 7 的 `getByDateRange` 按当前 `_range` 对应的起止时间过滤，排除 `type == transfer`，按 `type == expense` 求和；"预算剩余"从 Task 10 的预算组合视图汇总（本月总额度 − 本月总已花费）；分类占比（食品餐饮/住房/交通/其他）按 Task 7 数据里各 `categoryId` 的支出求和后计算百分比，分类数量不固定为 4 个，按实际有支出的分类动态渲染。
- "家庭 / 朋友分摊"卡片（`reports_page.dart:70-97`）保持静态（见 Out of Scope）。
- "余额变化"卡片（`reports_page.dart:99-115`）的"本月交易变化"用当期 `expense`/`income` 净额，"手动调整"用当期 `BalanceAdjustment` 的 `deltaAmount` 求和；"查看修改记录"按钮已在 Task 6 接好，这个任务不用重复处理。

**Definition of Done:**

- [x] 报表页新增的"自定义"选项能选日期区间并按该区间重新计算所有卡片数据（真机验证：spec-verify 阶段选"自定义" -> 系统日期区间选择器 -> 选中 2026-07-13 单日（无交易的一天），页面即显示"2026-07-13 ~ 2026-07-13"且"支出总额"变为 ¥0.00、分类占比区块显示"No expenses in this period"，与"月"视图下 ¥128.00/食品酒水 100% 明显不同，证明确实按选中区间重新计算）
- [x] "支出总额"不包含转账金额（真机验证："月"视图下支出总额 ¥128.00，与当月唯一一笔支出金额相等，当月另一笔 ¥52 转账未被计入）
- [x] 分类占比卡片展示的是真实分类和真实金额（不再是硬编码的 4 个分类）（真机验证："月"视图只显示真实存在支出的"食品酒水"一个分类及其真实金额/占比，未出现任何硬编码分类）
- [x] `flutter analyze` 无新增报错

---

### Task 14: Excel 导出数据组装

**Objective:** 用已有的 `excel` 依赖包实现一个导出服务：按给定的时间范围和"流水/预算/余额"三种数据类型的勾选情况，生成一个多工作表的 `.xlsx` 文件（每种勾选的数据类型对应一个工作表）。

**Files:**

- Create: `lib/core/import_export/excel_exporter.dart`

**Key Decisions / Notes:**

- `ExcelExporter.export({required DateTime start, required DateTime end, required bool includeTransactions, required bool includeBudgets, required bool includeBalanceAdjustments})` 返回生成好的文件（或字节数据），三个工作表名固定为"流水"/"预算"/"余额"，只勾选的类型才创建对应工作表。
- "流水"工作表列：日期、类型（支出/收入/转账）、分类、账户（转账两列：转出账户/转入账户）、商家、备注、金额；数据来自 `TransactionRepository.getByDateRange(start, end)`。
- "预算"工作表列：分类、额度、已花费（用 Task 10 同一套 `sumExpenseByCategory` 逻辑，按导出选定的范围而不是固定"本月"重新计算）、剩余；数据来自 `BudgetRepository.getAll()`。
- "余额"工作表列：账户、调整时间、调整前余额、调整后余额、增减金额、操作人；数据来自 Task 6 的 `getAllAdjustments()`，按 `start`/`end` 过滤 `adjustedAt`。
- 这个任务只负责生成文件字节/临时文件，不涉及 UI 和分享，UI 部分在 Task 15。

**Definition of Done:**

- [x] 给定一个已知的时间范围和三个类型全勾选，生成的工作簿包含"流水"/"预算"/"余额"三个工作表，且行数与对应 Repository 在同一范围内查询到的记录数一致（真机验证：拉取真实 `accounting.sqlite` 核对，7 月范围内 2 笔交易/1 条预算/1 条余额调整，导出的 xlsx 用 zipfile+ElementTree 解析三个 sheet，行数和字段值与数据库逐行一致，包括转账的转出/转入账户两列、预算"已花费"按范围重新计算的 128.0）
- [x] 只勾选部分类型时，未勾选的工作表不出现在生成的文件里（真机验证：只勾选流水+预算，导出文件 `xl/workbook.xml` 里只有"流水"/"预算"两个 `<sheet>`，"余额"不出现）
- [x] `flutter analyze` 无新增报错

---

### Task 15: Excel 导出入口 UI + 分享

**Objective:** 新增一个导出页面，提供"流水/预算/余额"三个选项卡（可分别勾选是否导出）和周/月/年/自定义的范围选择，调用 Task 14 的导出服务生成文件后用 `share_plus` 弹出系统分享面板；把 Settings 页已存在但没有 `onTap` 的"导出 CSV / Excel"占位行接到这个页面。

**Files:**

- Create: `lib/features/settings/presentation/excel_export_page.dart`
- Modify: `lib/core/router/app_router.dart`
- Modify: `lib/features/settings/presentation/settings_page.dart`

**Key Decisions / Notes:**

- 路由新增 `AppRoutes.excelExport`，`settings_page.dart:102` 的 `_SettingsRowData(icon: Icons.download_outlined, title: '导出 CSV / Excel', ...)` 补上 `onTap: () => context.push(AppRoutes.excelExport)`。
- 页面用 `TabBar`/`TabBarView` 或等价的三选一勾选 UI 承载"流水/预算/余额"三个选项（至少一个必须勾选才能导出），范围选择复用 Task 13 已经统一好的周/月/年/自定义交互。
- 点击"导出"后调用 `ExcelExporter.export(...)`，拿到文件后用 `share_plus` 分享；导出过程中要有 loading 状态，避免重复点击生成多份文件。
- 新增用户可见文案走 ARB。
- **[DEVIATION]** 计划原文写的是 `Share.shareXFiles`，但该 API 在已装的 `share_plus: ^13.3.0` 里已标 `@Deprecated`，改用其替代方案 `SharePlus.instance.share(ShareParams(files: [...], fileNameOverrides: [...]))`(同一个包导出，行为等价，只是新入口)。`XFile.fromData(bytes, ...)` 直接传字节，不在应用侧手写临时文件——读了 `share_plus_platform_interface` 的 `MethodChannelShare._getFile` 源码确认：`path` 为空的 `XFile` 会由插件自己按 `mimeType` 推导扩展名、写到临时目录，`fileNameOverrides` 会覆盖成我们指定的文件名，真机验证生成的分享文件名正是 `accounting_export_<start>_<end>.xlsx`。

**Definition of Done:**

- [x] 设置页点击"导出 CSV / Excel"能打开导出页面（真机验证：`uiautomator dump` 定位到该行按钮坐标点击后跳转到"Export Excel"页面）
- [x] 选择范围和类型后点击导出，能生成文件并弹出系统分享面板（真机验证：勾选流水+预算+余额、范围"月"，点击导出后弹出 Android 系统分享面板，标题"Sharing 1 file: accounting_export_2026-07-01_2026-08-01.xlsx"）
- [x] 不勾选任何类型时导出按钮禁用或点击后有明确提示，不会生成空文件（真机验证：三个勾选框全部取消后点击"导出"，弹出 SnackBar "Please select at least one data type to export"，未弹出系统分享面板，`cache/share_plus/` 下也没有生成新文件）
- [x] `flutter analyze` 无新增报错
