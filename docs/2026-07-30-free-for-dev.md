# free-for-dev 适配清单

- 调研日期：2026-07-30
- 筛选来源：[ripienaar/free-for-dev](https://github.com/ripienaar/free-for-dev)
- 筛选边界：现有 Flutter 客户端、Firebase 为既定后端、零预算优先；不新增自建服务、不做银行同步。

`free-for-dev` 用于发现候选服务，不是价格合同。下列额度以调研日的官方页面为准；启用前必须再核对价格页，并在控制台配置用量告警或硬上限。

## 建议采用

| 优先级 | 服务 | 能解决什么 | 免费层与限制 | 本项目采用边界 |
| --- | --- | --- | --- | --- |
| P0 工程 | [Codemagic](https://codemagic.io/) | Flutter 的 Android/iOS 构建、签名后分发与 CI/CD。 | 个人免费计划：每月 500 分钟 Mac mini M2、1 位成员、1 个并发构建、单次最多 120 分钟、构建记录/产物保留 30 天、每次构建缓存最多 3 GB；超额按分钟收费。 | 当前没有 CI 工作流时优先建立最小 `flutter analyze` + Android 构建。iOS 构建只在 500 分钟预算内跑发布候选；不要与另一套移动 CI 并行维护。 |
| P0 上线前 | [Sentry](https://sentry.io/) | Flutter 三端的未捕获异常、错误聚合、版本回归定位与性能追踪。 | Developer 免费计划长期可用；`free-for-dev` 收录为每月 5,000 个错误、1 名用户。错误、trace、replay、日志分别计量，超额或套餐细节可能调整。 | 只上传异常栈、app 版本、匿名安装 ID 和非敏感运行环境。禁止上传交易金额、账户/分类名称、附件、OCR 原文、邮箱、登录 token；默认关闭 Session Replay。 |
| P1 产品验证 | [PostHog](https://posthog.com/) | 匿名化漏斗/功能使用分析；以后可做远程 feature flag 和实验。 | 无卡免费层：每月 100 万分析事件、100 万 feature-flag 请求、10 万异常、5,000 条 Web 回放或 2,500 条移动端回放；免费账户 1 个项目、1 年数据保留。超过免费额后为按量收费，可设置各产品的账单上限。 | 仅记录不含财务内容的聚合事件，例如 `entry_sheet_opened`、`csv_import_confirmed`、`sync_conflict_resolved`。不启用自动采集、用户画像、回放；先完成隐私告知和事件字典，再接 SDK。 |
| P2 商业化 | [RevenueCat](https://www.revenuecat.com/) | 统一 iOS/Android IAP 收据状态、entitlement、订阅事件与付费墙配置，减少自行维护平台收据校验的工作。 | 每月追踪收入（MTR）不超过 2,500 美元免费；超过后按追踪收入的 1% 收费。 | 仅在商品 ID、定价、权益边界确认后接入 `purchases_flutter`。它不替代 App Store/Google Play 商品配置，也不应读取或发送账本数据。 |

## 地域与数据驻留限制

以下是 2026-07-30 对官方文档的复核。服务可注册、用户能否访问、数据实际处理位置、以及应用商店能否在某国销售是四件不同的事；未公开国家准入名单的服务不得据此宣称“全球无地域限制”。

| 服务 | 已核实的地域限制 | 本项目边界 |
| --- | --- | --- |
| Codemagic | 所有构建服务器在美国（Milwaukee、Phoenix、Las Vegas）。本次未找到官方国家准入名单。 | 源码、构建配置和签名流程会经过美国基础设施；若代码或签名材料不得跨境，不能采用。 |
| Sentry | 事件等数据可选美国 Iowa 或欧盟 Frankfurt，创建组织后不能迁移；即使选欧盟，账号、token、组织配置等元数据仍会存于美国。 | 欧洲市场可选 EU 组织，但不能表述为“全部数据留欧”；没有已核实的中国数据驻留选项。默认禁止发送账本、附件和 OCR 内容。 |
| PostHog | Flutter SDK 支持 iOS、Android、Web；已确认有 `eu.posthog.com` 的 EU 数据区入口。本次未找到官方国家准入名单或完整的数据驻留承诺。 | 只把它当作 US/EU 跨境分析服务，不作为数据本地化方案；不启用自动采集、用户画像或回放，也不传财务内容。 |
| RevenueCat | 隐私政策说明其收集的个人数据存于美国 AWS，并可能跨境传输；终端用户信息可包含设备信息、Apple receipt、Google purchase token 与可选用户 ID。 | P2 可用，但不适合“数据必须本地化”的市场；只传 IAP 必需信息，绝不传账本数据。 |
| Firebase | Firestore 按实例选区域、Storage 按 bucket 选区域、Cloud Functions 未指定时默认 `us-central1`；Gemini Developer API 无法选区域，始终是全球端点。 | 配置真实项目之前必须确定首批市场与资源区域。若数据驻留是硬约束，AI/OCR 路径需要单独评估，不能假设可本地部署。 |

应用商店覆盖与 RevenueCat 无关：Google Play 需要按其[官方国家/地区可用性表](https://support.google.com/googleplay/android-developer/answer/10532353?hl=en)逐项确认。发布到某个国家前，还应对当地网络可达性、数据出境与隐私告知进行独立验收；本表不是法律或合规结论。

## 必须先处理的现有约束

### Firebase Storage 与“仅 Spark 免费层”不兼容

项目已有 `firebase_storage`，并将收据/PDF 附件同步列为 P1；但 Firebase 现行规则要求 Cloud Storage 项目使用按量付费的 Blaze 计划。Spark 项目没有任何 Storage bucket 访问权，客户端调用会收到 `402` 或 `403`。

Blaze 仍有免付费用量，但需要绑定 Cloud Billing，不能再表述为“仅 Spark、绝不产生付费”。在执行 `flutterfire configure` 前，必须二选一：

1. 接受 Blaze，并在 Billing 中设置预算、告警和附件大小/类型/上传次数的客户端限制；或
2. 在 P1 前暂不启用云附件同步，保留本地附件与导出恢复，不配置 `firebase_storage`。

这不是可用 free-for-dev 服务能绕开的限制。用 Supabase、Back4App、Nhost 等替换 Storage 会破坏当前 Firebase、Rules、outbox/revision 的既定架构，故不建议。

## 不纳入当前项目

| 候选类别/服务 | 不采用原因 | 何时重新评估 |
| --- | --- | --- |
| Supabase、Back4App、Nhost 等 BaaS | 与既定 Firebase 数据模型、Security Rules 和同步实现重复；迁移成本远大于免费额度收益。 | 只有用户明确决定重做后端时。 |
| OneSignal、Pusher、PubNub 等推送/实时服务 | 当前没有推送需求；Firebase 已是既定平台，额外服务会增加账号、隐私和运维面。 | 确认需要提醒通知且 FCM 无法满足时。 |
| Resend、Brevo、Mailgun 等邮件 API | 当前家庭邀请不依赖邮件；邮件发送需要服务器侧安全持有密钥，不符合“仅 Flutter 客户端”的边界。 | 确认邮件邀请/通知需求，并明确允许新增受控 Cloud Function 后。 |
| Currencyapi、ExchangeRate 等汇率 API | 产品目前按币种独立汇总，故没有权威汇率需求；引入实时汇率会制造财务口径与审计问题。 | 明确汇率来源、刷新规则、历史锁定策略和免责声明后。 |
| FlutterFlow、FlutLab | 已有 Flutter 代码库和分层架构；生成器/在线 IDE 不解决当前交付问题，反而增加代码来源。 | 仅用于独立的临时原型，不写回生产代码。 |
| Codecov、Coveralls 等覆盖率 SaaS | 项目约定默认不新增测试，且现阶段优先真实 Firebase/真机验收；覆盖率数字不能替代该验收。 | 恢复测试策略且建立稳定 CI 后。 |

## 启用顺序

1. 先确定 Firebase Storage 的 Blaze 边界，再配置真实 Firebase 项目。
2. 添加 Codemagic 的最小构建流水线；不上传密钥到仓库。
3. 首次对外测试前接 Sentry，并按上表完成脱敏验证。
4. 有可用版本和隐私事件字典后再接 PostHog。
5. 商业化方案获确认后才接 RevenueCat。

## 来源

- [free-for-dev：候选条目](https://github.com/ripienaar/free-for-dev)（Codemagic、Sentry、PostHog、RevenueCat 的初筛来源）
- [Codemagic Pricing](https://codemagic.io/pricing/)
- [Sentry Pricing](https://sentry.io/pricing/)；[Sentry 配额说明](https://docs.sentry.io/pricing/quotas/)
- [PostHog Pricing](https://posthog.com/pricing)
- [RevenueCat Pricing](https://www.revenuecat.com/pricing/)
- [Firebase Storage 的 Billing 要求](https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024)
- [Codemagic 构建服务器位置](https://docs.codemagic.io/getting-started/faq/)
- [Sentry 数据存储位置](https://docs.sentry.io/organization/data-storage-location/)
- [PostHog Flutter SDK](https://posthog.com/docs/libraries/flutter)；[PostHog EU 数据区入口](https://eu.posthog.com/login)
- [RevenueCat 隐私与跨境传输](https://www.revenuecat.com/privacy/)
- [Firebase 产品与资源位置](https://firebase.google.com/docs/projects/locations)
