# 项目性能与工具宪法

## CodeGraph 与 RTK（Claude / Codex 强制）

- Claude Code 和 Codex CLI 在本项目工作时，必须使用 CodeGraph 进行代码结构探索。
- 需要定位符号、调用链、调用者、被调用者、影响范围或功能全貌时，先使用 CodeGraph；禁止用 `grep`/`find` 替代结构探索。
- CodeGraph 命令：`codegraph explore "问题或符号"`、`codegraph impact "符号"`、`codegraph status`。
- 仅在 CodeGraph 未索引、索引落后或需要完整文件内容时，才回退到文件读取和精确文本搜索。
- 修改代码后必须确认 CodeGraph 索引已同步；必要时运行 `codegraph sync .`。
- Claude Code 和 Codex CLI 执行 shell 命令时，必须优先使用 RTK 包装命令，减少无关输出：`rtk <command>`。
- RTK 不支持的命令或需要原始完整输出时，允许使用 `rtk proxy <command>`，并说明原因。
- 工具不可用时不得伪造结果；报告失败原因，并使用最小范围的直接命令继续工作。

## 测试用例规则（用户明确要求前暂停）

- 当前阶段所有新功能、功能修改和重构，默认不新增测试用例。
- 只有用户明确要求写测试、补测试或恢复测试策略后，才新增测试文件或测试代码。
- 不删除、不修改已有测试；必要的 `flutter analyze`、构建和人工运行验证仍可执行。
- 本规则优先于项目文档中关于“必须补测试”或测试覆盖率的默认建议，直到用户明确解除。
