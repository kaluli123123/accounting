# P0/P1 非真机验证报告

日期：2026-07-28
范围：PRD P0、P1 本地能力与 P1 云端协作源码
结论：非真机验证通过；本轮按约定未连接真机、模拟器或浏览器，尚未执行真实 Firebase 项目部署与第三方平台联调。

## 验证结果

| 验证项 | 命令 | 结果 |
|---|---|---|
| 中英文本地化生成 | `flutter gen-l10n` | 通过 |
| Drift/Riverpod 代码生成 | `dart run build_runner build --delete-conflicting-outputs` | 通过 |
| Functions 依赖锁定安装 | `npm --prefix functions ci` | 通过；安装 299 个包，审计 0 个漏洞 |
| Functions TypeScript 检查 | `npm --prefix functions run check` | 通过 |
| Functions 生产依赖审计 | `npm audit --prefix functions --omit=dev --audit-level=moderate` | 通过；0 个漏洞 |
| 匿名身份升级与账号冲突 | `dart run tool/spec_diagnostics/auth_sync_diagnostic.dart --scenario auth-upgrade` | `AUTH_UPGRADE_DIAGNOSTIC_PASS` |
| outbox、revision 与冲突留痕 | `dart run tool/spec_diagnostics/auth_sync_diagnostic.dart --scenario outbox-revision-conflict` | `OUTBOX_REVISION_CONFLICT_DIAGNOSTIC_PASS` |
| 同步状态机 | `flutter test -r compact tool/spec_diagnostics/sync_status_diagnostic_test.dart` | 通过；覆盖 idle、queued、error、retry、conflict |
| 家庭邀请与成员权限 | `npx firebase-tools emulators:exec --project demo-accounting --only auth,firestore,storage "node tool/spec_diagnostics/firebase_emulator_diagnostic.mjs --scenario household-invites"` | `HOUSEHOLD_INVITES_DIAGNOSTIC_PASS` |
| Firestore/Storage Rules 与微信 Function | `WECHAT_APP_ID=diagnostic-app-id WECHAT_APP_SECRET=diagnostic-secret WECHAT_OAUTH_ENDPOINT=http://127.0.0.1:18080 npx firebase-tools emulators:exec --project demo-accounting --only auth,firestore,storage,functions "node tool/spec_diagnostics/firebase_emulator_diagnostic.mjs --scenario rules-storage-wechat"` | `RULES_STORAGE_WECHAT_DIAGNOSTIC_PASS` |
| 家庭 scope 引用隔离 | `SKIP_STORAGE=1 npx firebase-tools emulators:exec --project demo-accounting --only auth,firestore,storage "node /tmp/accounting_rules_scope_diagnostic.mjs"` | `HOUSEHOLD_SCOPE_RULES_DIAGNOSTIC_PASS`；共同账户/交易/附件放行，私有账户引用、个人预算和未绑定附件拒绝 |
| Storage 附件绑定 | `npx firebase-tools emulators:exec --project demo-accounting --only firestore,storage "node /tmp/accounting-rules-harness/storage-diagnostic.mjs"` | `STORAGE_SCOPE_RULES_DIAGNOSTIC_PASS`；SDK 上传仅允许 metadata、路径、共同交易三者一致 |
| Dart 静态分析 | `flutter analyze` | 通过；No issues found |
| 现有完整测试 | `flutter test -r compact` | 通过；11 项测试，0 失败 |
| 现有测试覆盖率诊断 | `flutter test --coverage -r compact` | 通过；行覆盖 500/15979（3.1%），不作为数值门槛；本轮关键同步/权限路径由临时诊断和 Emulator 场景补充 |
| Android 非真机构建 | `flutter build apk --debug` | 通过；产物 `build/app/outputs/flutter-apk/app-debug.apk` |
| iOS 无签名构建 | `flutter build ios --debug --no-codesign` | 通过；产物 `build/ios/iphoneos/Runner.app` |
| Diff 空白错误 | `git diff --check` | 通过 |
| 新增 UI 设计反模式检测 | `impeccable detect --json <本轮改动 UI 文件>` | 通过；结果 `[]` |
| 未实现占位扫描 | `rg -n 'TODO\|FIXME\|UnimplementedError\|throw UnsupportedError\|coming soon\|敬请期待\|暂未实现\|尚未实现' lib functions/src firestore.rules storage.rules` | 无命中 |

临时诊断仅用于本计划的可审计验证，结果写入本报告后已从交付源码中删除，不作为永久测试用例保留。

## 关键场景证据

### 离线优先与真实同步状态

- Drift 仍是本地事实源；Firebase 未配置、无云端 UID、离线或上传失败时，本地记账、CSV/Excel 导入导出、结构化备份与恢复不依赖云端成功。
- 同步状态明确区分未配置、仅本地、离线、待上传、同步中、冲突、错误和已同步；本地保存成功不会显示成云同步成功。
- outbox 保留失败原因与重试次数；失败后可恢复为待上传，冲突优先于一般错误展示。

### 幂等与冲突

- 本地业务写入和 outbox 追加位于同一 Drift 事务。
- 服务端提交使用 `baseRevision` 前置检查；重复快照按 revision 去重。
- revision 不一致时同时保存本地与远端 payload，不自动覆盖；用户选择一方后生成新的可追溯 revision。

### 家庭隐私

- 私有实体写入 `users/{uid}/...`，共同实体写入 `households/{householdId}/...`；客户端根据账户 scope 过滤。
- Firestore 与 Storage Rules 默认拒绝，个人路径仅 owner UID 可读写，共同路径要求有效成员文档。
- 家庭 scope 只接受共同账户、引用共同账户的交易/余额审计，以及引用共同交易的附件；个人分类、预算、模板和规则不能写入家庭集合。
- Storage 上传携带 scope、附件、mutation 和交易引用 metadata；Rules 同时核对路径、家庭成员与共同交易文档，不能只凭目录前缀上传。
- Emulator 已验证：未认证访问被拒绝、家庭成员不能读取或写入他人私有账户/交易/附件、非成员不能读取共同数据、合法 owner/member 可访问共同 scope。
- 邀请为一次性高熵文档 ID；接受邀请的邀请更新和成员创建在同一原子提交中由 `getAfter` 校验。

### 微信能力边界

- 微信登录客户端使用 `fluwx` 获取授权 code，再调用唯一的 Cloud Function 铸造 Firebase custom token；App Secret 仅由 Functions Secret 注入。
- CSV/Excel 文件可直接发送到微信会话。微信 SDK 不支持把任意文件直接分享到朋友圈，因此没有伪造“朋友圈发送成功”；用户仍可使用系统分享面板选择平台支持的目标。

## 已知警告

- Functions 声明 Node.js 22，当前验证主机为 Node.js 24.16.0，因此 `npm ci` 有 `EBADENGINE` 警告；TypeScript 编译和 Functions Emulator 场景均通过。部署环境应使用声明的 Node.js 22。
- `npm ci` 报告传递依赖 `glob@10.5.0` 的弃用警告，但 npm audit 结果为 0 个漏洞；未为消除非阻断警告擅自升级锁定依赖。
- Android 构建提示 Flutter 未来版本将调整 Kotlin Gradle Plugin 应用方式；当前构建成功。
- iOS 使用 `--no-codesign`，因此只证明编译和打包成功，不证明签名、安装或启动。

## 代码审查处置

- 已修复安全阻塞项：Firestore Rules 按实体类型验证同 scope 引用，Storage Rules 要求附件 metadata 与共同交易绑定。
- 已修复错误处理项：同步页面只展示 ARB 本地化的有限错误文案，原始异常仅写入调试日志。
- 审查建议保留永久同步/家庭测试，但项目 `PERFORMANCE_CONSTITUTION.md` 和本计划明确要求暂不新增永久测试；本轮遵循项目覆盖规则，保留 11 项现有测试，并以临时诊断、Rules Emulator 和验证报告提供行为证据。
- 性能审计额外修复：Firestore snapshot 监听只串行应用 `docChanges`，不再每次变更重新读取整个 scope 集合。

## 外部配置与后续真机边界

以下项目需要真实项目、凭据或设备，未在本轮伪造：

1. 运行 `flutterfire configure` 生成真实 `firebase_options.dart`，配置 Firebase Auth、Firestore、Storage、Functions 与 App Check。
2. 在 Firebase/Apple/Google/Facebook/X/微信控制台配置正式应用标识、回调、签名和密钥，并部署 Rules、索引与 Function。
3. 使用真实网络验证 Firebase AI 图片/PDF 结构化提取、附件上传下载、断网恢复和跨设备 revision 冲突。
4. 验证 Android 生物识别、RASP、App Check provider、微信登录/文件发送及系统分享。
5. 完成 Android 真机主流程后，再按需要补充 iOS 真机验收。

## Live-target 探测与未验证项

Live-target 四层探测结果：

- Tier 1（复用本地服务）：不适用；计划与仓库未声明本地 HTTP 端口或 Web 运行目标。
- Tier 2（启动本地服务）：不适用；仓库没有 Web dev-server 启动命令，`flutter run` 需要设备、模拟器或 Web target，而这些均在本轮批准范围之外。
- Tier 3（预览部署）：执行标记扫描后得到 `NO_SUPPORTED_DEPLOY_MARKERS`；未发现 Vercel、Fly、Netlify、Cloudflare、Render、AWS、GitHub Actions、Heroku 的部署标记。
- Tier 4：采用 `UNIT_VERIFIED`/Emulator/无签名构建证据；Firebase Emulator 只验证数据与权限行为，不冒充 UI 交互验证。

| 未验证项 | 原因 |
|---|---|
| 设置、家庭、记账、导入导出和冲突页面的实际点击流程 | 用户明确要求全部功能完成并确认后再连接真机；Flutter 移动端没有可复用的浏览器运行目标 |
| Android 安装、启动、触控、后台恢复、断网恢复 | 延后到用户确认后的 Android 优先真机验收 |
| iOS 签名、安装和启动 | 本轮只执行 `--no-codesign` 构建，且 Android 为后续优先平台 |
| 真实 Firebase 项目、App Check 与第三方登录联调 | 尚未提供项目、平台配置和正式凭据 |
| 真实 Firebase AI OCR、跨设备同步与微信客户端回跳 | 需要真实网络、账号、微信客户端和至少两台设备 |

## SHORTCUT 清单

- P1 同时只激活一个家庭空间；当产品需要多家庭并行时，升级为按 household 分区的多同步 controller。
- 截图建议的最后处理 ID 只存内存；若用户反馈重启后重复提示，再升级为本地持久化。
- `android/build.gradle.kts` 临时修补 freerasp 8.0.0 的非法 consumer rule；上游发布修复版本并完成构建验证后删除钩子。
