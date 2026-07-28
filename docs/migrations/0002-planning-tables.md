# 数据库迁移 0002：记账模板与现金流计划

## 正向迁移

数据库 schema 从版本 1 升级到版本 2 时创建：

- `transaction_templates`：保存可重复使用的记账预填模板；
- `cash_flow_rules`：保存一次性、每周、每月和每年的未来现金流规则。

Drift 在 `AppDatabase.migration.onUpgrade` 中执行建表。规则只参与预测，不会自动生成正式交易。

## 回滚

回滚会永久删除所有模板和现金流计划。执行前应先在 App 内导出完整结构化备份。

```sql
PRAGMA foreign_keys = OFF;
BEGIN IMMEDIATE;
DROP TABLE IF EXISTS cash_flow_rules;
DROP TABLE IF EXISTS transaction_templates;
PRAGMA user_version = 1;
COMMIT;
PRAGMA foreign_keys = ON;
```

回滚后必须使用 schema 版本 1 的应用程序打开数据库；版本 2 的应用再次启动时会重新创建两张表。
