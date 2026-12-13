# 项目工程底座档案 (Project Profile)

> 本文件供本项目内所有 DevFlow 任务共享（冷启动必读，热启动增量核验）。首次接入存量项目时由 Agent 扫描工程配置提炼生成，后续随架构大演进按需更新。

## 1. 项目定位与技术栈概览
* **项目简述**：`<一句话说明项目核心用途>`
* **核心语言与运行时**：`<例如 Python 3.12 / Node 22 / Go 1.23 / Rust>`
* **核心框架与关键库**：`<Web 框架、ORM、状态管理、测试框架等>`
* **包管理与环境工具**：`<例如 pnpm / uv / poetry / cargo>`

## 2. 目录拓扑与核心模块边界
| 目录 / 核心路径 | 职责说明 | 修改注意事项 |
| :--- | :--- | :--- |
| `<src/...>` | `<核心业务逻辑>` | `<例如：严禁直接引用外层 UI>` |
| `<tests/...>` | `<单元与集成测试>` | `<命名与组织约定>` |

## 3. 确定性硬门禁命令 (`Builder` 完工前必跑)
* **构建 / 编译 (Build)**：`<command 或 N/A>`
* **类型检查 (Typecheck)**：`<command 或 N/A>`
* **代码规范检查 (Lint)**：`<command 或 N/A>`
* **自动化测试 (Test)**：`<运行全量或单模块测试的标准命令>`

## 4. 项目特有工程红线与约定
* `<编码风格、错误处理、日志规范、禁止触碰的遗留目录或环境变量安全要求等>`

## 5. Git 分支与交付策略 (Git & Delivery Policy)
* **主干基线分支 (`base_branch`)**：`main` *(或 `master` / `develop`)*
* **验收交付模式 (`delivery_mode`)**：`local-merge` *(可选：`local-merge` 单人本地合并 | `pull-request` 多人协作推送远端提 PR/MR)*
* **本地合并策略 (`merge_strategy`)**：`squash` *(默认 `squash` 压缩为单条干净提交 | 可选 `no-ff` 保留分支历史节点；仅 `local-merge` 模式生效)*
* **`L3` 多阶段分支拓扑 (`l3_branch_mode`)**：`trunk-phased` *(默认 `trunk-phased` 逐期独立分支合入主干 | 可选 `epic-branch` 挂集成母分支)*
* **已合并本地分支清理 (`delete_merged_branch`)**：`ask` *(默认 `ask` 询问用户后删除 | 可选 `auto` / `keep`)*
