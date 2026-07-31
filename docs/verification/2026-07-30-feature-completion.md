# P0/P1 功能补全验收记录

日期：2026-07-30（第二轮补全：2026-07-31）

## 本轮完成内容

- 为 Drift Web 数据库补齐 `sqlite3.wasm`、专用 Worker 及启动配置，Web 不再退化为仅内存数据库。
- 修正宽屏 Web 使用 `flutter_screenutil` 宽度倍率放大字体的问题，字体缩放改为
  `scaleText`，记账弹层在桌面视口中完整可用。
- 修复 Web 远程事务提交后没有刷新 IndexedDB、整页刷新会丢失新交易的问题；
  Web 顶层事务提交后显式触发 Drift 刷新待写块。
- 新增项目维护的 Web Service Worker，预缓存 Flutter、CanvasKit、Drift 和字体
  运行时资产，支持断网或静态服务器不可达后的整页重载。
- 移除 Web 页面与安装清单中的 Flutter 模板占位描述
  `A new Flutter project.`。
- 删除设置页中的 OCR/PDF 临时测试入口、临时页面和已失去生产用途的 PDF 渲染服务，同时移除 `pdfrx` 依赖。
- 移除 Android ML Kit、iOS Vision、Web PaddleOCR 和 JS Bridge 临时链路；生产入口
  统一使用架构指定的 Firebase AI，不再保留与“三端统一、零本地 OCR 分叉”冲突的
  运行时代码。
- 补齐首页及报表的真实收入/支出汇总和筛选标签；转账、余额调整及待结算交易不进入
  正式收支。首页交易列表改为 `SliverList.builder` 惰性构建。
- 增加 App Lock 后台锁定超时设置（立即、30 秒、1 分钟、5 分钟）及持久化；本地
  离线账本在设置页明确提示卸载、清数据、换机的恢复边界，并可直达完整备份。
- 在正式记账表单增加 PDF 系统文件选择入口；图片/PDF 共用 Firebase AI 预填、
  低置信度复核、原文件留存说明和删除入口。多附件识别只更新第一份附件的 OCR
  候选，不再误删后续附件。
- 结构化备份 v3 增加导入批次摘要和稳定映射规则；CSV、Excel 及备份 JSON 的大文件
  解码均进入后台计算，恢复仍需校验、预览和人工确认。
- 所有本轮触达页面改用安全的本地化错误文案，内部异常只写调试日志，不再显示给
  用户。
- 为首页“记一笔”悬浮按钮补充本地化无障碍标签。
- 为旧版本本地数据库补充逐列迁移恢复：启动时检查并补齐缺失列，避免已有安装因
  schema 演进无法打开。
- 修复余额调整、现金流计划和交易状态变更后的响应式刷新；现金流预测统一按日期
  起点计算，避免当天时间分量导致首期遗漏。
- 将截图附件、OCR 成功、配置缺失和识别失败反馈直接显示在记账弹层内，避免
  SnackBar 被 Modal Bottom Sheet 遮挡。
- 为 Android 14+ 截图检测和 Android 15+ 录屏检测声明系统权限；安装包中的两项
  权限均已由测试设备授予。
- 修复 Excel 自导出再导入时的重复识别：导出保留完整 ISO-8601 时间，重复查询按
  Drift 实际的秒级时间存储构造闭区间，并将指纹时间归一到秒。
- 同步 README、架构文档和产品需求文档中的 Web 数据库、收支汇总、锁屏超时、
  PDF 入口和结构化备份状态。
- Android Release 构建不再回退到 debug key；项目现按 Flutter 官方
  `key.properties` 约定读取私有 upload keystore，并在凭据缺失时于
  `preReleaseBuild` 明确失败，避免生成不可发布却容易被误认作正式包的产物。
- 使用独立临时目录安装 Rules 测试 SDK，在本地 Emulator 对 Firestore/Storage
  执行 17 项真实允许/拒绝请求；诊断结束后已关闭 Emulator 并删除全部临时依赖和
  日志，没有向仓库新增测试文件。
- 报表页把每次 `build()` 内的多轮筛选、分币种扫描和分类汇总改为单次 O(n)
  聚合，并按 Drift/Riverpod 发出的列表实例缓存；主题、语言或无关状态重建不再
  重复计算，交易或预算更新仍会生成新实例并立即重算。
- Android 真机补齐 CSV/Excel 系统分享验收：两种格式都成功生成文件并打开系统
  分享面板；微信未配置/未安装时显示明确降级提示，不伪造发送成功。
- Android 真机补齐相机收据入口验收，并修复相机照片被误标成“已附截图”的文案；
  图片、截图和 PDF 现在统一显示来源无关的“已附凭证 / Receipt attached”。

本轮遵循项目约束，没有新增或修改测试用例。

## P0/P1 逐项完成审计

“实现”只表示仓库代码及当前可执行环境证据齐全，不等同于生产发布完成。凡依赖真实
Firebase、微信、系统凭据或发布证书的项目均单独标记，不用源码或模拟器冒充验收。

| 需求 | 状态 | 本轮权威证据 |
|---|---|---|
| P0-01 离线起步与身份 | 本地闭环已实现；云身份待真实 Firebase | Android/iOS 更新安装后原账本仍在；Web 停服后可离线整页重载；中英文设置页均显示换机/卸载恢复警告并直达备份 |
| P0-02 多账户与余额 | 已实现并复验 | Android 保留现金、活期、信用卡三类数据；余额修改与审计即时联动，归档后历史仍可恢复 |
| P0-03 手动交易 | 已实现并复验 | 支出、转账、pending→settled、编辑、删除的余额影响已在 Android 完成；转账不进入首页/报表收支 |
| P0-04 分类与月度预算 | 已实现并复验 | 分类管理和 `¥100` 预算与真实 `¥12.34` 已用金额联动；既有 Widget 测试覆盖分类新增/删除 |
| P0-05 首页与报表 | 已实现并三端复验 | Android/iOS/Web 均显示按币种的本期收入/支出；Android 报表显示收入总额、支出总额；日期筛选实际点击 Month/月→Week/周并重新快照 |
| P0-06 CSV 导入导出与回滚 | 已实现并复验 | CSV 预览、重复/错误定位、原子提交和批次撤销已完成；Excel 自导出回导识别 2/2 重复 |
| P0-07 本地安全 | 源码完成；系统凭据真机验收受阻 | App Lock 已持久化可配置超时；RASP 状态页可达。当前 Android 测试设备没有系统锁屏凭据，未把无法执行的认证冒充为通过 |
| P0-08 家庭账户归属基础 | 已实现并复验 | 个人/共同账户归属可编辑；混合范围转账受拒；共享页及账户级筛选使用真实数据 |
| P1-01 最新截图辅助 | 已实现并 Android 复验 | 截图提示可关闭、可点击附到正式记账表单；Android 14+/15+ 检测权限为 granted |
| P1-02 图片/PDF OCR 预填 | 生产链路已实现；真实 AI 待 Firebase | Android 点击 PDF 入口后系统选择器仅启用 PDF；选中后显示识别、移除及留存说明；点击识别显示 Firebase 未配置且明确只预填、不自动保存 |
| P1-03 Excel 导入导出 | 已实现并复验 | 复用 CSV 校验/批次语义；流水、预算、余额审计工作表可选；自导出再导入字段兼容 |
| P1-04 模板与周期规则 | 已实现并复验 | Android 模板可创建并预填表单；一次性/周/月/年规则可创建、编辑、启停 |
| P1-05 现金流预测 | 已实现并复验 | 30 天预测按币种使用真实余额与计划，显示规则来源；新增/启停后响应式更新 |
| P1-06 完整数据包、分享与迁移 | 本地闭环及系统分享已真机验证；微信待外部配置 | v3 备份覆盖业务表、附件、OCR 候选、导入批次和映射规则；大 JSON 后台解码；预览确认后原子恢复；CSV/XLSX 均能打开 Android 系统分享面板 |
| P1-07 多语言 | 已实现并双语复验 | Android 中文、iOS/Web 英文均显示新增文案；用户可见字符串扫描只剩安全的本地化拼接 |
| P1-08 云同步与家庭邀请 | 本地规则行为已验证；真实项目待配置 | outbox/revision/冲突选择、家庭邀请和默认拒绝 Rules 在仓库中；Functions 类型检查通过；Firestore/Storage Emulator 17/17 权限请求符合预期 |

## 自动化验证

| 检查 | 结果 |
|---|---|
| `flutter gen-l10n` | 通过 |
| `dart run build_runner build` | 通过 |
| `flutter analyze` | 通过，0 issue |
| `flutter test -r compact` | 通过，15/15 |
| `flutter build web --release` | 通过 |
| `flutter build apk --debug` | 通过；正式签名改造后重新构建成功，产物为 `build/app/outputs/flutter-apk/app-debug.apk` |
| `flutter build appbundle --release`（无私有签名） | 预期拒绝；`:app:preReleaseBuild` 明确报告需配置 `android/key.properties`，没有回退 debug key |
| `flutter build ios --debug --no-codesign` | 通过，产物为 `build/ios/iphoneos/Runner.app` |
| `flutter build ios --simulator --debug` | 通过，270.9 秒，产物为 `build/ios/iphonesimulator/Runner.app` |
| `npm --prefix functions run check` | 通过，`tsc --noEmit && tsc` 退出码 0 |
| Firestore/Storage Emulator 规则加载 | 通过，`demo-accounting` 项目下两组规则均成功启动并退出 |
| Firestore/Storage Emulator 权限行为 | 通过，17/17：个人/家庭读取隔离、账户归属、交易引用、revision 递增、物理删除、默认拒绝及附件归属/类型/交易绑定均符合预期 |
| `impeccable detect --json` | 源码扫描返回 `[]`；最终报表 URL 扫描返回 2 条 Flutter 运行时 DOM advisory（无源码行），非本轮组件样式 |
| 本轮变更 Dart 文件格式检查 | 通过，33 个文件、0 个需改动 |
| `git diff --check` | 通过 |

Web Release 构建产物与源码资产的 SHA-256 一致：

- `sqlite3.wasm`：`41cf968998241465d8b1dfffb1eb60dd10c35de5022a3647e14174ea3af84143`
- `drift_worker.dart.js`：`50ff60c532cf1256a52fc229d76c4cc3836befea6809de7f4b8832a159f71777`
- `service_worker.js`：`84e069ae05374190b7fbbc125c422e11326106946669b0535aeee1289e27fc7a`

本地 Web Server 返回：

- `GET /sqlite3.wasm`：HTTP 200，748424 bytes
- `GET /drift_worker.dart.js`：HTTP 200，381424 bytes

## Android 真机交互验收

设备：Pixel 9 Pro XL，Android 16，设备 ID `47171FDAS0089F`。

1. 安装最新 Debug APK 并冷启动，保留已有本地访客数据。
2. 首页 UI 树将中心悬浮按钮识别为 `Button "记一笔"`，确认无障碍标签已生效。
3. 点击该按钮后重新抓取 UI 树，页面显示正式记账表单，包括支出/收入/转账、金额、分类、账户、日期、交易状态、备注、商家和凭证入口。
4. 修正 Web 字体解析器后重新构建并安装 APK，再次点击“记一笔”；截图和 UI 树
   显示移动端字号、布局和键盘均保持正常，没有被宽屏适配回归影响。
5. 设置页生产 OCR 入口可打开“图片/PDF 结构化预填”说明；临时 OCR/PDF 测试入口已不存在。
6. 设置页仍明确显示“银行账户同步 / 本产品不提供此功能 / 不提供”。
7. 新增 `¥12.34` 支出和 `¥5.00` 转账；首页余额同时反映两笔资金变动，报表只将
   支出计入收支，不把转账误算为收入或支出。
8. 编辑现金余额后立即显示新余额和余额调整审计；创建餐饮预算后显示已用
   `¥12.34`、剩余 `¥87.66`，并完成月/周报表切换。
9. CSV 导入预览正确区分重复和失败行；提交后可按 `importBatchId` 整批撤销。
   JSON 结构化备份预览显示 3 个账户、2 笔交易、1 个预算和 3 条余额审计，
   覆盖恢复后账户与余额一致。
10. Excel 自导出再导入最终显示“可导入 0 · 重复 2 · 失败 0”，确认按钮禁用，
    证明两笔原交易均被识别为重复。
11. 现金流计划创建后立即出现，可切换启停；模板创建后可直接预填记账表单；
    账户个人/共享归属可往返切换。
12. 待入账交易不影响余额，编辑为已入账后余额立即变化，删除后恢复；归档账户不再
    出现在常用账户列表，结构化备份恢复可还原该账户。
13. 截图权限提示出现后，点击“使用”可把系统截图附到记账表单；继续点击
    “识别并预填”会在弹层内显示 Firebase 未配置提示，并明确识别只预填、必须手动
    保存，没有自动写入财务数据。
14. 安装包请求的 `DETECT_SCREEN_CAPTURE` 与 `DETECT_SCREEN_RECORDING`
    均显示 `granted=true`；RASP 风险页可打开。测试设备没有系统锁屏密码，
    因此外部条件不足，生物识别解锁未冒充为已验收。
15. 安装最终 Debug APK 后，首页快照显示本期 `收入 ¥0.00 / 支出 ¥12.34`；
    点击月份下拉并选择“周”后重新快照，筛选值和收支卡同步更新。进入报表后显示
    `收入总额 ¥0.00 / 支出总额 ¥12.34`，转账仍未计入收支。
16. 设置页显示“当前账本只保存在这台设备”及卸载、清数据、换机恢复边界；点击该
    主操作后重新快照，进入数据迁移页并看到包含“导入批次与映射规则”的完整备份
    描述和可操作按钮。
17. 点击正式记账表单的“选择 PDF 凭证”后，Android 系统文件选择器将 CSV、APK、
    TXT、PNG 等条目标记为不可选，只允许 PDF。选择一份 23.06 kB PDF 后表单显示
    “识别并预填”“移除凭证”和原文件留存/删除策略。
18. 点击该 PDF 的“识别并预填”后，弹层内显示 Firebase 未配置提示，并明确 OCR
    只预填、需人工检查并手动保存；没有新增正式交易。
19. 在“数据导入 / 导出”页面点击“导出并分享 CSV”，系统分享面板显示
    `accounting_2026-07-01_2026-08-01.csv`；进入 Excel 导出页，保持流水、预算、
    余额三项勾选并点击“导出”，系统分享面板显示
    `accounting_export_2026-07-01_2026-08-01.xlsx`。两次均显示“正在分享 1 个
    文件”及可用目标应用。
20. 点击 Excel 的“发送文件到微信”，页面明确提示“微信尚未配置、SDK 注册失败
    或设备未安装微信，请继续使用系统分享”，没有显示虚假发送成功状态。
21. 从正式记账表单点击“添加凭证”，在图片选择页点击相机入口；首次授权
    `CAMERA` 后进入系统相机，点击“拍照”并在预览页点击“完成”，照片返回表单，
    显示缩略图、“已附凭证”“识别并预填”和“移除凭证”。修复前同一路径错误显示
    “已附截图”，覆盖安装最新 APK 后重新执行完整拍摄流程已确认该误标消失。

## Web 浏览器交互验收

Live-Target Probe：

1. Tier 1：`curl http://127.0.0.1:7360/` 退出码 7，确认没有可复用服务。
2. Tier 2：按仓库命令启动
   `flutter run -d web-server --release --web-port 7360`，健康检查退出码 0。
3. Tier 3 不执行：Tier 2 已提供可交互 Live Target，无需创建外部预览部署。

使用 Chrome 浏览器自动化对最终 Release 构建执行真实交互：

1. 登录页截图后点击 `Use offline`，重新截图进入首页；页面显示
   `Income and expenses in this period`，没有静态演示数字。
2. 点击 `Transaction period / Month`，重新截图看到 Week、Month、Quarter、
   Year、Custom；再点击 Week 后截图确认筛选值变为 Week，收支卡仍随同一区间渲染。
3. 点击中央 `+` 主操作后重新截图，正式表单显示图片凭证入口；向下滚动后可见
   独立 PDF 图标入口，移动端已完成该入口的文件选择与回填交互验证。
4. 关闭表单，停止 Web Server 后执行整页重载；页面仍以
   `http://127.0.0.1:7360/#/home` 启动并恢复 IndexedDB 账本，收支卡和交易空态
   正常显示，浏览器控制台为 0 error。
5. 最终 `service_worker.js` 的构建产物与源码 SHA-256 一致，缓存名已升级为
   `accounting-app-shell-v2`。
6. 第二轮性能补全后重新启动最终 Release Web：从首页点击 Reports 并重新快照，
   空数据路径正常；随后通过正式表单保存 `¥1.00` 已结算支出，月报显示
   `收入 ¥0.00 / 支出 ¥1.00 / 餐饮 ¥1.00 · 100%`，余额变化显示 `-¥1.00`。
   点击报表周期并切换到 Week 后再次快照，同一交易仍按周区间显示相同汇总，
   证明新数据和筛选范围都会使缓存重算；浏览器没有应用 error。
7. 对该最终报表 URL 运行 `impeccable detect --json`，得到
   `wide-tracking` 与 `layout-transition` 两条 warning；片段分别为 Flutter
   运行时生成的 `letter-spacing: 624.94em` 和 `transition: height`，两项均为
   URL 行 0、没有项目源码定位，因此作为框架 DOM advisory 记录，不阻塞验收。

该链路满足“快照 → 点击主操作 → 重新快照”的 UI E2E 门禁，同时验证了
最终构建的日期筛选、IndexedDB 恢复和离线应用外壳，没有用 HTTP 请求或静态源码
替代浏览器交互。更早一轮同源验收还完成了保存交易、在线刷新、第二标签读取和停服
后的交易保留，本轮未重复制造冗余财务数据。

## iOS 模拟器交互验收

设备：iPhone 17 Pro Max 模拟器，iOS 26.5，设备 ID
`F5010346-0E20-4299-A8B0-B1F05A60274E`。

1. 安装最新 Debug Runner 后以调试模式启动，登录页完整显示邮箱、密码、第三方
   登录和 `Use offline`。
2. 点击 `Use offline` 后重新抓取 UI 树，进入空账本首页；再点击 `Add entry`，
   输入 `¥1.00`，选择 `Food and drink > Meals` 与 `Cash wallet (CNY)`，
   点击 `Save`。
3. 保存后重新抓取 UI 树，余额显示 `CNY -¥1.00`，交易列表显示
   `Expense · Today · Food and drink · -¥1.00`，并出现 `Entry saved`。
4. 完全结束进程后重新以调试模式启动；重新抓取 UI 树仍显示相同余额和交易，
   证明 iOS 本地离线数据跨进程持久化。
5. 构建并安装最终 Simulator Runner 后冷启动，原 `-¥1.00` 离线交易继续存在；
   首页新增 `Income and expenses in this period / Income ¥0.00 / Expenses ¥1.00`。
6. 点击 `Transaction period`，从 Month 切换为 Week 后重新抓取 UI 树，筛选值与
   收支卡保持一致。
7. 点击 Settings 后重新抓取 UI 树，英文恢复边界完整显示：
   `This ledger exists only on this device`，并说明卸载、清数据、换机前应导出备份
   或启用云身份。

## 已知验证差距

- 全仓 `dart format --output=none --set-exit-if-changed lib test web/drift_worker.dart`
  报告 7 个本轮之前已存在的格式差异：4 个生产文件、3 个测试文件。本轮变更文件单独格式检查通过；按“暂不修改测试”和变更血缘约束，没有顺带格式化这些文件。
- Android 构建提示部分 Firebase、freeRASP、图片和第三方登录插件仍应用旧式 Kotlin
  Gradle Plugin；当前构建成功，但未来 Flutter 版本会要求插件上游迁移到
  Built-in Kotlin。
- iOS 构建仍提示 `freerasp` 尚不支持 Swift Package Manager；当前构建成功，这是上游兼容性预警。
- Android 正式签名接线和缺失凭据闸门已完成，但当前环境没有私有 upload
  keystore；iOS 验证产物仍使用 `--no-codesign`，且没有发布证书和 provisioning
  profile。因此本报告不宣称已经生成可提交商店的正式签名产物。
- 现有 `SHORTCUT:` 账本有三项：`freerasp 8.0.0` 的 Android Consumer ProGuard
  上游补丁；截图建议只保存在内存，应用被完全终止后同一截图可能再次提示；
  Web 顶层事务提交后用无副作用语句刷新 IndexedDB。三处注释均包含移除或升级
  触发条件。
- Rules 行为诊断已在本地 Emulator 中重新执行，但微信 Custom Token Function
  仍无法做真实端到端验收：本机未登录目标 Firebase 项目，也没有用户提供的微信
  AppID/App Secret；本报告没有用 demo 项目或模拟凭据冒充该外部链路。

## 仍需外部输入

- 真实 Firebase 登录、App Check、Firebase AI、云同步和家庭邀请需要目标 Firebase 项目配置及部署权限。
- 微信登录/分享需要微信 AppID、iOS Universal Link、App Secret 和已部署的 Custom Token Function。
- Android 正式发布仍需把私有 upload keystore 配入已完成的
  `android/key.properties` 接线；iOS 仍需发布证书和 provisioning profile。
  这些敏感凭据不得写入仓库，也不能由实现侧臆造。
- P2 商业化不能在未知业务约束下实现；需要先确认 IAP/entitlement 方案、商品 ID、定价和权益边界。
