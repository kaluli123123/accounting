# accounting

个人/家庭记账软件 —— Flutter 客户端（iOS / Android / Web），后端为 Firebase（Spark 免费层，无自建服务器）。

- 完整技术架构、选型理由、版本号：[`docs/architecture.md`](docs/architecture.md)
- AI 编码助手/开发须知（硬性约束、已知坑）：[`CLAUDE.md`](CLAUDE.md)（Claude Code）/ [`AGENTS.md`](AGENTS.md)（Codex 等）
- UI 设计参考：`~/Downloads/记账软件调研/`

## 项目状态

开发已暂停，公开供参考，请勿直接用于记录真实账目。已知问题：

- 云同步和家庭协作从未在真实 Firebase 项目中跑通；代码审查发现多设备同步可能覆盖或丢失数据，切换账号可能混入上一个账号的账目。
- 记账时选择的二级分类不会保存。
- 金额使用浮点数存储，累计后可能有误差。
- freeRASP 告警邮箱默认是占位地址，自行构建时用 `--dart-define=TALSEC_WATCHER_MAIL=...` 设置。

## 快速开始

```
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Firebase 尚未配置，运行前需要 `firebase login` + `flutterfire configure` 生成 `firebase_options.dart`（见 `CLAUDE.md`"尚未完成"一节）。

## Android 正式签名

Debug 构建不需要私有签名配置。正式 APK/AAB 不再回退使用 debug key；缺少生产
签名时会明确失败，避免把不可发布的产物误认为正式包。

1. 复制 `android/key.properties.example` 为 `android/key.properties`。
2. 填入私有 upload keystore 的密码、alias 和路径。
3. 运行 `flutter build appbundle --release`。

`android/key.properties`、`*.jks` 和 `*.keystore` 已被 Git 忽略，不得提交或写入
文档、日志和验收报告。

## Web 本地持久化

Web 端本地账本使用仓库内的 `web/sqlite3.wasm` 与
`web/drift_worker.dart.js` 持久化；更新 Drift 版本时要用锁定版本重新生成这两个
运行时文件，不能混用其他版本的产物。Worker 源码保存在
`web/drift_worker.dart`，发布产物使用以下命令生成：

```bash
dart compile js -O2 --no-source-maps -o web/drift_worker.dart.js web/drift_worker.dart
```

Web 发布构建还会复制仓库内的 `web/flutter_bootstrap.js` 和
`web/service_worker.js`。前者在启动 Flutter 前注册离线缓存，后者以网络优先、
缓存兜底的方式保存应用外壳，因此已经加载过一次的 Web 客户端在断网或本地服务
停止后仍可整页重载。新增 Web 运行时资产时，需要同步加入
`web/service_worker.js` 的 `CORE_ASSETS`；改变缓存内容时递增
`CACHE_NAME`。
