# accounting

个人/家庭记账软件 —— Flutter 客户端（iOS / Android / Web），后端为 Firebase（Spark 免费层，无自建服务器）。

- 完整技术架构、选型理由、版本号：[`docs/architecture.md`](docs/architecture.md)
- AI 编码助手/开发须知（硬性约束、已知坑）：[`CLAUDE.md`](CLAUDE.md)（Claude Code）/ [`AGENTS.md`](AGENTS.md)（Codex 等）
- UI 设计参考：`~/Downloads/记账软件调研/`

## 快速开始

```
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Firebase 尚未配置，运行前需要 `firebase login` + `flutterfire configure` 生成 `firebase_options.dart`（见 `CLAUDE.md`"尚未完成"一节）。
