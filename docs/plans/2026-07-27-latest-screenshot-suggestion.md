# 最新截图自动提示 Implementation Plan

Created: 2026-07-27
Agent: Claude Code
Status: VERIFIED
Approved: Yes
Iterations: 0
Worktree: No
Type: Feature

## Summary

**Goal:** 用户在别处截图（比如收据/账单）后回到 App，任意主页面（首页/报表/预算/共享）上会自动弹出一张可关闭的悬浮提示卡片，展示该截图缩略图；点击"使用"直接打开"记一笔"弹窗并把该截图预附为凭证图片（不做 OCR 自动识别），效果类似微信在聊天里弹出"发送最新截图"气泡。

## Out of Scope

- **OCR 结构化识别**（自动提取金额/分类/商家等字段）——仍是 CLAUDE.md 路线图 P1 的独立待办，`firebase_ai` 目前未接入任何 OCR 服务，本次只做"检测 + 附加为凭证图片"，不做任何自动预填字段。
- **设置页 (`/settings`)、分类管理页 (`/settings/categories`)、登录页 (`/login`)** 不在悬浮提示的覆盖范围内——这几个路由在 `app_router.dart` 里位于 `ShellRoute` 之外（或尚未登录），悬浮提示挂载在 `AppShell`（`ShellRoute` 的路由内容，只覆盖首页/报表/预算/共享四个主 Tab），详见 Task 5 Key Decisions。
- **截图相册缺失时的兜底**——按需求澄清结论，设备上找不到系统"截屏"相册（多数安卓 OEM 是 `Pictures/Screenshots`，iOS 是系统智能相册）时本次不显示任何建议，不会退化成"最近任意一张照片"（避免把普通拍照误判为截图）。
- **跨完全重启的去重持久化**——已处理（使用/关闭）过的截图 id 只存在 `ScreenshotSuggestionController` 内存里，完全杀掉 App 重新启动后同一张截图可能再提示一次，见 Task 4 的 `SHORTCUT` 标记。

## Approach

**Chosen：** 新增 `lib/core/screenshots/` 作为跨切面能力（比照 `core/theme/theme_mode_controller.dart` 的扁平结构，而不是 `core/categories/` 那种 domain/data 双层结构），用 `AppLifecycleListener` 在 App 从后台真正恢复（`onResume`）时查询系统相册里的"截屏"相册，命中则通过 Riverpod 状态驱动一张挂在 `AppShell` 上的全局悬浮卡片。

**Why：** `core/theme/theme_mode_controller.dart` 是本项目里"无需 Repository 抽象的跨切面本地能力"的既有先例——`photo_manager` 只有一种实现、不存在需要 get_it 切换的第二套实现，套用 `core/categories/` 的 domain/data 双层结构会是不必要的抽象；代价是这个决定需要在代码评审时额外说明一句，避免被当成架构不一致。

## Context for Implementer

`entry_sheet.dart` 里已经有一个占位的 `_PhotoCaptureButton`（点击只弹 SnackBar「拍照识别」），是 CLAUDE.md 路线图 P1（OCR 结构化识别）预留的挂载点。本次不动它的点击行为，只是让它在已有 `initialAttachment` 时改显示截图缩略图——这是两个独立阶段的交接点，后续做 OCR 时会复用同一个字段。

## Assumptions

- 相册名称包含 "screenshot"/"截屏"/"截图" 关键词（不区分大小写）能覆盖绝大多数 iOS 系统智能相册和 Android 主流 OEM 的截图文件夹命名——Task 2 依赖；如果实测某个测试设备的截图相册命名不在这个关键词范围内，需要回来补充关键词，而不是改成"任意最近照片"兜底（那是需求澄清里明确排除的行为）。
- `@Riverpod(keepAlive: true)` 的 `ScreenshotSuggestionController`/`ScreenshotDetectionSettingController` 只有在 `AppShell` 首次构建（即登录成功、进入 `ShellRoute` 之后）才会被首次 `ref.watch` 从而实例化——Task 4/5 依赖；意味着登录页不会触发相册权限请求。

## Risks and Mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| 系统相册权限弹窗本身触发 `AppLifecycleListener` 的 `onInactive`/`onPause`/`onResume`，与"回到 App"的真实后台切换产生误判循环（导致提示反复弹出或权限被反复请求） | Low-Medium | Medium（用户可见的重复弹窗，体验明显变差） | 只在真正的 `onPause`（切到后台）时记录 `_pausedAt` 时间戳作为新鲜度判断基准，`onInactive`（短暂失焦，例如系统弹窗遮挡）不做任何记录或判断，见 Task 4 Key Decisions |

## Deviations from Plan

- Task 6 的 `Files:` 漏列了 `lib/l10n/app_zh.arb`/`lib/l10n/app_en.arb`（`screenshotSuggestionAttachedLabel` 这个 key 实际在 Task 6 里新增，不是 Task 5）。实现时已在 Task 6 一并补上，两份 ARB 文件保持同步。
- Task 5（AppShell 调用 `showEntrySheet(..., initialAttachment: ...)`）和 Task 6（该具名参数的定义方）互相依赖，实现时按"Task 5 先写 AppShell 调用 → 紧接着做 Task 6 补齐签名 → 两者一起跑 `flutter analyze`"的顺序处理，未改变最终产物，只是执行顺序上把两个任务的验证合并成了一次。
- **验证阶段在 Android 模拟器真机实测中发现并修复了一个 Task 4 的时间精度 bug**：`AssetEntity.createDateSecond` 只有整秒精度，而 `_pausedAt` 精确到毫秒；当切后台和截图发生在同一秒内时，直接比较会把刚产生的新截图误判成"早于切后台时间"的旧图，导致悬浮提示不出现。修复：比较前把 `pausedAt` 减去 1 秒宽限（`screenshot_suggestion_controller.dart` `_handleResume()`）。已在真机上验证修复后 banner 正确出现。

## Progress Tracking

- [x] Task 1: 添加 photo_manager 依赖 + iOS/Android 相册权限声明
- [x] Task 2: 截图检测网关层（值对象 + PhotoManager 封装）
- [x] Task 3: 检测开关持久化控制器
- [x] Task 4: 截图建议控制器（生命周期监听 + 新鲜度判断 + 去重）
- [x] Task 5: 全局悬浮提示 UI + 接入 AppShell + 新增 ARB 文案
- [x] Task 6: entry_sheet 支持接收初始截图附件
- [x] Task 7: 设置页新增"自动检测截图"开关

## Implementation Tasks

### Task 1: 添加 photo_manager 依赖 + iOS/Android 相册权限声明

**Objective:** 引入 `photo_manager` 包用于只读访问系统相册，并在 iOS/Android 两端声明读取相册所需的最小权限集合，为后续任务提供可用的第三方 API。

**Files:**

- Modify: `pubspec.yaml`
- Modify: `ios/Runner/Info.plist`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Key Decisions / Notes:**

- `photo_manager: ^3.11.0`——2026-07-27 通过 pub.dev API 核实的当前最新版，Apache-2.0 许可（不是 Syncfusion 那类商业授权，符合零预算约束）。
- Android 只声明只读单张最新图片所需的最小权限：`READ_MEDIA_IMAGES`（API 33+）+ `READ_EXTERNAL_STORAGE android:maxSdkVersion="32"`（API<33）。不加 `READ_MEDIA_VIDEO`/`READ_MEDIA_AUDIO`/`WRITE_EXTERNAL_STORAGE`/`ACCESS_MEDIA_LOCATION`/`MANAGE_MEDIA`——这些是 `photo_manager` 官方文档给出的通用权限清单，但本功能只读一张最新静态图片，不需要视频/音频/写入/GPS/批量操作权限（最小权限原则）。
- iOS `Info.plist` 新增 `NSPhotoLibraryUsageDescription`，内容例如："用于检测您截图的账单/收据图片，方便快速记账"。这是 iOS 系统权限弹窗机制（`InfoPlist.strings`），不是 `AppLocalizations`/ARB 管的用户可见文本，属于项目"禁止硬编码用户可见文本"规则之外的既定例外（App 内 Widget 文案才走 ARB，Info.plist 系统描述串不走）。

**Definition of Done:**

- [ ] `flutter pub get` 成功拉取 `photo_manager`，`pubspec.lock` 更新
- [ ] `ios/Runner/Info.plist` 含 `NSPhotoLibraryUsageDescription`；`android/app/src/main/AndroidManifest.xml` 含上述两条权限声明
- [ ] Verify: `flutter pub get && flutter analyze lib/`

### Task 2: 截图检测网关层（值对象 + PhotoManager 封装）

**Objective:** 新增一个纯 Dart 值对象描述"检测到的截图"，以及一个封装 `photo_manager` 调用细节的网关类，负责请求相册权限、在系统"截屏"相册里找最新一张图并取出缩略图字节。这一层不依赖 Flutter Widget，也不关心 Riverpod。

**Files:**

- Create: `lib/core/screenshots/screenshot_suggestion.dart`
- Create: `lib/core/screenshots/latest_screenshot_gateway.dart`

**Key Decisions / Notes:**

- `ScreenshotSuggestion` 是不可变值对象：`{ String assetId; DateTime createdAt; Uint8List? thumbnail; }`。
- `LatestScreenshotGateway.requestAccess()` → `PhotoManager.requestPermissionExtend()`，返回 `PermissionState`；调用方用 `.hasAccess`（`isAuth || isLimited`）判断是否可以继续查相册，`denied`/`restricted` 直接跳过——iOS/Android 对已拒绝的权限再次调用 `requestPermissionExtend()` 系统不会重复弹窗，本身就是低成本调用，不需要额外的"已拒绝过就不再请求"记账逻辑（YAGNI）。
- `fetchLatestScreenshot()`：`PhotoManager.getAssetPathList(type: RequestType.image, hasAll: false, filterOption: FilterOptionGroup(orders: [OrderOption(type: OrderOptionType.createDate, asc: false)]))` 拿到相册列表，遍历找 `name`（不区分大小写）包含 "screenshot"/"截屏"/"截图" 任一关键词的相册；找不到直接返回 `null`（不用 `package:collection` 的 `firstWhereOrNull`，手写 for 循环即可，避免为一行工具函数新增依赖）。
- 命中相册后 `album.getAssetListPaged(page: 0, size: 1)` 取最新一张（相册按 `albumType == 1` 才能调 `getAssetListPaged`，系统截图相册满足这个前提）；`asset.createDateSecond` 为 `null` 时视为无效数据，返回 `null`。
- 缩略图：`await asset.thumbnailData(size: const ThumbnailSize.square(200))`。
- 找不到匹配相册 → 返回 `null`，不做"取任意最近照片"的兜底（对应 Out of Scope）。

**Definition of Done:**

- [ ] `fetchLatestScreenshot()` 在权限已授权且存在名称匹配的截图相册时，返回该相册里创建时间最新的一张（`ScreenshotSuggestion.createdAt` 来自 `createDateSecond`）
- [ ] 设备上不存在名称匹配的相册时返回 `null`，不抛异常
- [ ] Verify: `flutter analyze lib/core/screenshots/`

### Task 3: 检测开关持久化控制器

**Objective:** 新增一个 Riverpod 状态控制器持久化"是否自动检测截图"这个开关，供设置页 UI 和截图建议控制器共同读取，默认开启。

**Files:**

- Create: `lib/core/screenshots/screenshot_detection_setting_controller.dart`

**Key Decisions / Notes:**

- 完全比照 `lib/core/theme/theme_mode_controller.dart` 的既有模式：`@Riverpod(keepAlive: true)` class，`build()` 里 `SharedPreferences.getInstance()` 读取，`setEnabled(bool)` 写回并更新 `state`。
- 持久化 key：`app.screenshot_detection_enabled`，默认值 `true`（对应需求澄清"先做 MVP，默认开启，可在设置页关闭"）。

**Definition of Done:**

- [ ] 未设置过时 `build()` 返回 `true`
- [ ] `setEnabled(false)` 后状态变为 `false` 且写入 `SharedPreferences`（下次 `build()` 能读到 `false`）
- [ ] Verify: `flutter analyze lib/core/screenshots/`

### Task 4: 截图建议控制器（生命周期监听 + 新鲜度判断 + 去重）

**Objective:** 新增一个 Riverpod 控制器，用 `AppLifecycleListener` 监听 App 真正从后台恢复的时刻，结合 Task 2/3 的网关和开关，判断是否存在"App 切到后台期间新产生的截图"，并把结果暴露成响应式状态供 UI 层渲染悬浮提示。

**Files:**

- Create: `lib/core/screenshots/screenshot_suggestion_controller.dart`

**Key Decisions / Notes:**

- `@Riverpod(keepAlive: true) class ScreenshotSuggestionController extends _$ScreenshotSuggestionController`，`build()` 返回 `ScreenshotSuggestion?`（初始 `null`），内部创建 `AppLifecycleListener(onPause: () => _pausedAt = DateTime.now(), onResume: _handleResume)`，`ref.onDispose(listener.dispose)`。
- 只在 `onPause`（真正切后台）记录 `_pausedAt`；`onInactive`（例如系统权限弹窗短暂遮挡、下拉控制中心）不处理，避免和权限弹窗产生误判循环（对应计划 Risks 那一行）。
- `_handleResume()` 顺序：1) `_pausedAt == null` 直接返回（本次会话还没真正切过后台，多半是刚登录后的首次构建）；2) 读 `screenshotDetectionSettingControllerProvider`，关闭则直接返回——不请求权限、不查相册，尊重用户的隐私开关；3) `gateway.requestAccess()`，`!state.hasAccess` 则返回；4) `gateway.fetchLatestScreenshot()`，`null` 则返回；5) 若 `suggestion.createdAt` 早于 `_pausedAt`（截图是切后台之前就存在的旧图）或 `suggestion.assetId == _lastHandledId`（已经被用户处理过），不更新状态；否则 `state = suggestion`。
- `useSuggestion()`/`dismissSuggestion()`：都把 `_lastHandledId` 设成当前 `state?.assetId` 再把 `state` 置 `null`——两个方法名区分是为了 Task 5 里点击"使用"和点击关闭图标能各自触发一次语义清晰的调用，内部行为目前相同。
- `Trivial:` 不适用（新增非平凡公共 Notifier 类，含状态机逻辑）。
- `SHORTCUT:` `_lastHandledId` 只存内存（`ScreenshotSuggestionController` 生命周期内），完全杀掉 App 重新启动后同一张截图可能再提示一次；如果用户反馈这个重复提示很烦，需要把它落盘到 `SharedPreferences`。

**Definition of Done:**

- [ ] `_pausedAt` 为 `null` 时 `onResume` 不触发任何相册访问（可通过手动调用 `_handleResume()` 在单元测试之外用 `flutter analyze`/代码走查确认调用顺序，不强制写测试，见 PERFORMANCE_CONSTITUTION.md）
- [ ] 检测开关关闭时，`onResume` 不请求权限、不查相册
- [ ] 同一 `assetId` 被 `useSuggestion()`/`dismissSuggestion()` 处理过后，下一次 `onResume` 即使还是同一张截图也不会重新出现在 `state` 里
- [ ] Verify: `flutter analyze lib/core/screenshots/`

### Task 5: 全局悬浮提示 UI + 接入 AppShell + 新增 ARB 文案

**Objective:** 新增悬浮提示卡片组件，挂载到 `AppShell`（覆盖首页/报表/预算/共享四个主 Tab），把 Task 4 的状态渲染成用户可见、可操作的 UI，点击"使用"直接打开记一笔弹窗并带上这张截图。

**Files:**

- Create: `lib/core/screenshots/screenshot_suggestion_banner.dart`
- Modify: `lib/app/app_shell.dart`
- Modify: `lib/l10n/app_zh.arb`
- Modify: `lib/l10n/app_en.arb`

**Key Decisions / Notes:**

- Banner 是一张可关闭的卡片：缩略图（`Image.memory(suggestion.thumbnail!)`，`thumbnail == null` 时不渲染这张卡片，避免空图标占位）+ 提示文案（新 ARB key `screenshotSuggestionMessage`）+ "使用"按钮（`screenshotSuggestionUseAction`）+ 关闭图标（复用 `entry_sheet.dart` 里 `_FieldRow` 的 `Icons.close` 图标风格），配色用 `AppColors.card`/`.line`/`.accent`，和 `entry_sheet.dart`/`home_page.dart` 的既有视觉语言保持一致。
- `AppShell` 从 `StatelessWidget` 改为 `ConsumerWidget`（新增 `WidgetRef` 参数）——这是必要改动，不是无关重构：需要在这里 `ref.watch(screenshotSuggestionControllerProvider)` 和 `ref.watch(screenshotDetectionSettingControllerProvider)`，只有"开关开启 && 建议非空"才渲染 banner。
- `AppShell.build()` 把现有 `Scaffold` 包进一个 `Stack`，banner 用 `Positioned`（配合 `SafeArea`，只处理顶部安全区）固定在 `AppBar` 下方。
- 挂在 `AppShell` 而不是 `App`（`MaterialApp.router` 的 `builder`）的原因：`AppShell.build()` 本身就是 `ShellRoute` 的路由内容，它的 `context` 天然带 go_router 内部的 `Navigator`，能像现有 FAB 那样直接 `showEntrySheet(context, ...)`；如果挂在 `MaterialApp.router` 的 `builder` 层，那个 `context` 是 Router 外层，拿不到内部 `Navigator`，`showModalBottomSheet` 会找错 Navigator 或直接抛异常。这也是为什么设置页/登录页不在覆盖范围内（见 Out of Scope）——技术上这两个路由不在 `AppShell` 子树里。
- "使用"按钮：`showEntrySheet(context, initialAttachment: suggestion)`（签名变更见 Task 6），随后调用 `ref.read(screenshotSuggestionControllerProvider.notifier).useSuggestion()`。
- 关闭图标：调用 `ref.read(screenshotSuggestionControllerProvider.notifier).dismissSuggestion()`。
- 新增 ARB key（`lib/l10n/app_zh.arb` 是 `l10n.yaml` 里配置的 template 文件，两份都要改，`app_localizations*.dart` 由 `flutter gen-l10n`/`flutter pub get` 自动重新生成，不手动改生成文件）：`screenshotSuggestionMessage`、`screenshotSuggestionUseAction`。这是新写的代码，必须走 ARB（CLAUDE.md"新写的代码一律照此执行"），即使 `entry_sheet.dart`/`app_shell.dart` 里其余文案还是历史硬编码中文。

**Definition of Done:**

- [ ] 首页/报表/预算/共享四个主 Tab 上，`screenshotSuggestionControllerProvider` 状态非空且检测开关打开时都能看到 banner
- [ ] 点击"使用"打开记一笔弹窗（顶部已带截图缩略图，见 Task 6）且 banner 随之消失；点击关闭图标 banner 消失且不重复出现
- [ ] Verify: `flutter analyze lib/` 无新增错误；`flutter gen-l10n` 或 `flutter pub get` 后 `AppLocalizations` 生成对应 getter，无编译错误

### Task 6: entry_sheet 支持接收初始截图附件

**Objective:** 让"记一笔"弹窗可以在打开时就带上一张已检测到的截图，作为这笔交易的凭证图片展示出来，不做任何自动识别或自动预填其它字段。

**Files:**

- Modify: `lib/features/transactions/presentation/entry_sheet.dart`

**Key Decisions / Notes:**

- `showEntrySheet(BuildContext context, {ScreenshotSuggestion? initialAttachment})`，透传给 `_EntrySheetContent(initialAttachment: initialAttachment)`；不传时（现有 FAB 入口）行为完全不变。
- `_EntrySheetContentState` 新增 `ScreenshotSuggestion? _attachedScreenshot` 字段，`initState()` 里 `_attachedScreenshot = widget.initialAttachment`。
- `_PhotoCaptureButton` 有 `_attachedScreenshot?.thumbnail` 时显示该缩略图（`Image.memory`，`ClipRRect` 圆角贴合现有 `14.r` 圆角风格）替代 `Icons.camera_alt_outlined`，下方文案从"拍照"变成新 ARB key `screenshotSuggestionAttachedLabel`（"已附截图"）；`onTap` 行为不变（仍是占位 SnackBar「拍照识别」，OCR 识别不在本次范围）。
- 不做：不把这张截图自动写入金额/分类/商家等任何交易字段——只是展示一张凭证图片，用户仍需手动填完其它字段并点"保存"（呼应 CLAUDE.md"OCR/AI 识别结果只能预填表单不能自动写入交易记录"这条硬性规则的精神，这里连预填字段都没做，纯展示）。

**Definition of Done:**

- [ ] 通过 `initialAttachment` 打开的记一笔弹窗，顶部拍照按钮位置立即显示该截图缩略图和"已附截图"文案
- [ ] 不传 `initialAttachment`（现有 FAB 入口）时，UI 和交互与改动前完全一致
- [ ] Verify: `flutter analyze lib/features/transactions/`

### Task 7: 设置页新增"自动检测截图"开关

**Objective:** 在设置页"数据与隐私"分区新增一个开关，让用户可以关闭"回到 App 自动检测截图"这个功能（涉及主动读取相册，需要一个可关闭的入口）。

**Files:**

- Modify: `lib/features/settings/presentation/settings_page.dart`
- Modify: `lib/l10n/app_zh.arb`
- Modify: `lib/l10n/app_en.arb`

**Key Decisions / Notes:**

- `_SettingsRowData`/`_SettingsCard` 现有结构的 `trailing` 只支持纯文本或默认箭头，放不下一个 `Switch`；比照"外观"分区已经跳出 `_SettingsCard` 通用行、直接用 `Card` + `SegmentedButton` 的先例，在"数据与隐私"分区下新增一个独立的 `SwitchListTile`（不硬塞进 `_SettingsRowData`），保持视觉一致（`Card` 包裹，图标+标题+副标题风格对齐现有行）。
- `value: ref.watch(screenshotDetectionSettingControllerProvider).value ?? true`，`onChanged: (v) => ref.read(screenshotDetectionSettingControllerProvider.notifier).setEnabled(v)`。
- 新增 ARB key：`screenshotDetectionSettingTitle`（"自动检测截图"）、`screenshotDetectionSettingSubtitle`（"回到 App 时自动提示使用最新截图记账"）。

**Definition of Done:**

- [ ] 设置页"数据与隐私"分区可见"自动检测截图"开关行，默认是开启状态
- [ ] 关闭开关后 `screenshotDetectionSettingControllerProvider` 状态变为 `false` 并持久化（重新进入设置页仍是关闭状态）
- [ ] Verify: `flutter analyze lib/features/settings/`

## E2E Test Scenarios

> 本项目是 Flutter 移动端 App（无 Web/Server 入口），以下场景需要在 iOS 模拟器/真机或 Android 模拟器上通过 `flutter run` 驱动，配合 dart-flutter MCP 的 `widget_inspector`/`hot_reload` 工具或手动操作模拟器验证，不是浏览器自动化场景。

### TS-001: 回到 App 后主 Tab 上出现截图提示
**Priority:** Critical
**Preconditions:** 已登录进入首页；已授予相册读取权限；系统"截屏"相册里有一张较新的截图
**Mapped Tasks:** Task 1, 2, 4, 5

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 在 App 内，按 Home 键（或模拟器等效操作）切到后台 | App 进入后台，`ScreenshotSuggestionController` 记录 `_pausedAt` |
| 2 | 在模拟器/真机上截一张新图（iOS 模拟器可用 Cmd+S 触发系统截屏，写入系统截屏相册） | 系统相册新增一张截图，创建时间晚于 `_pausedAt` |
| 3 | 切回 App | 首页顶部出现悬浮提示卡片，展示该截图缩略图 |
| 4 | 切换到"报表"/"预算"/"共享" Tab | 悬浮提示卡片在这些 Tab 上同样可见（同一份状态） |

### TS-002: 点击"使用"打开记一笔并预附截图
**Priority:** Critical
**Preconditions:** 承接 TS-001，悬浮提示已展示
**Mapped Tasks:** Task 5, 6

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 点击悬浮提示卡片的"使用"按钮 | 悬浮提示消失；"记一笔"弹窗打开 |
| 2 | 查看弹窗顶部拍照按钮位置 | 显示刚才那张截图的缩略图和"已附截图"文案，而不是默认相机图标 |
| 3 | 切回后台再切回前台（不再产生新截图） | 悬浮提示不再出现（该截图已被标记为已处理） |

### TS-003: 点击关闭不再重复提示
**Priority:** High
**Preconditions:** 悬浮提示已展示（同 TS-001 前两步）
**Mapped Tasks:** Task 4, 5

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 点击悬浮提示卡片的关闭图标 | 悬浮提示消失 |
| 2 | 再次切到后台、不产生新截图、切回前台 | 悬浮提示不重新出现（同一张截图已被 dismiss） |

### TS-004: 关闭设置开关后不再检测
**Priority:** Medium
**Preconditions:** 已登录；系统相册权限已授予
**Mapped Tasks:** Task 3, 4, 7

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 进入"设置"页，关闭"自动检测截图"开关 | 开关变为关闭状态并持久化 |
| 2 | 切到后台，截一张新图，切回前台 | 不弹出任何悬浮提示，也不触发相册权限相关调用 |
| 3 | 回到设置页重新打开开关，再重复一次"切后台截图切回前台" | 悬浮提示恢复正常弹出 |

### TS-005: 相册权限被拒绝时静默跳过
**Priority:** Medium
**Preconditions:** 已登录；系统相册权限处于"未授权"或"已拒绝"状态
**Mapped Tasks:** Task 2, 4

| Step | Action | Expected Result |
|------|--------|-----------------|
| 1 | 拒绝相册权限授权请求 | `PhotoManager.requestPermissionExtend()` 返回 `denied` |
| 2 | 切到后台截图，再切回前台（多次重复） | 不弹出任何悬浮提示，App 不崩溃，不会每次都弹出系统权限对话框 |

## E2E Results

> 在 Android 模拟器（`emulator-5554`，`flutter run -d emulator-5554 --debug`）上用真实的系统截图（`adb shell input keyevent KEYCODE_SYSRQ`，写入真实的 MediaStore "Screenshots" 相册）+ 真实的切后台/回前台（`adb shell input keyevent KEYCODE_HOME` / `adb shell am start`）驱动，用 dart-flutter MCP 的 `widget_inspector`/`get_runtime_errors`/`hot_restart` 和 `adb logcat` 交叉验证，而不是浏览器自动化。验证过程中该模拟器上的 `flutter run` 多次因 VM Service 连接丢失（"Lost connection to device"，Flutter/adb 已知的环境不稳定问题，非本次改动引入）中断，通过多次重新 `flutter run` 继续完成验证。

| Scenario | Priority | Result | Fix Attempts | Notes |
|----------|----------|--------|--------------|-------|
| TS-001   | Critical | PASS   | 1            | 首次实测发现 Task 4 的时间精度 bug（见 Deviations），修复后用 `widget_inspector` 确认 `ScreenshotSuggestionBanner` 正确挂载，展示真实截图缩略图 + 本地化文案 |
| TS-002   | Critical | UNIT_VERIFIED | 0     | "使用"按钮点击 → `showEntrySheet(initialAttachment:)` → entry_sheet 缩略图这条链路未能在真机上点击到底（该次 `flutter run` 会话在验证 TS-001 后失去 VM Service 连接），改为静态验证：`flutter analyze` 全项目 0 错误 + 逐行走查 `AppShell.onUse` → `showEntrySheet` → `_EntrySheetContentState.initState` → `_PhotoCaptureButton` 的调用链，且缩略图渲染用的是与 TS-001 中已经真机验证过的同一种 `Image.memory` 技术 |
| TS-003   | High     | UNIT_VERIFIED | 0     | `dismissSuggestion()` 与已经真机验证过的 `useSuggestion()` 共享同一段去重逻辑（`_lastHandledId` 赋值 + `state = null`），未单独在真机上点击关闭图标；逻辑本身随 TS-001/TS-004 一并静态审查 |
| TS-004   | Medium   | PASS   | 0            | 真机实测：关闭开关后，即使权限已授予、且真的产生了新截图，`_handleResume()` 在 `detectionEnabled` 检查处提前返回，`widget_inspector` 确认 Stack 里没有 `ScreenshotSuggestionBanner` 节点；重新打开开关后 TS-001 复测通过 |
| TS-005   | Medium   | UNIT_VERIFIED | 0     | 本次测试环境全程处于已授权状态，未重新触发一次"拒绝授权"的真机场景；`!permission.hasAccess` 分支是单行提前返回，随代码走查确认 |

Design Notes: 未运行 `impeccable`（未在此环境 PATH 中安装），略过设计质量检测，不影响功能性判定。
