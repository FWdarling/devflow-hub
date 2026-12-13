# 专项指南：存量老项目无损接入与规则收编 (Brownfield Onboarding)

当把 DevFlow 工作流首次引入一个**已有代码、已有文档甚至已有 AI 规则文件（`AGENTS.md` / `CLAUDE.md` / `GEMINI.md` / `.cursorrules`）的存量项目**时，执行本指南。

---

## 核心原则：只融合、不覆盖、零指令冲突

1. **绝不丢失原有资产**：项目原有的业务背景、编码规范、目录说明、禁止事项必须 100% 保留。
2. **消除双重流程打架**：如果原有规则里写过旧的工作流指令（例如“收到需求直接改代码并自动 commit”），必须识别出来与用户确认如何融合，绝不能让后续模型看到前后矛盾的两套指令。

---

## 标准收编四步法

### Step 1：全盘扫描存量入口与工程配置
检查项目根目录下是否存在以下文件并读取：
* **AI 引导/规则文件**：`AGENTS.md`、`CLAUDE.md`、`GEMINI.md`、`.cursorrules`、`.cursor/rules/*`、`.github/copilot-instructions.md`
* **工程与构建配置**：`README.md`、`Makefile`、`package.json`、`pyproject.toml`、`Cargo.toml`、`go.mod`、`pom.xml`、`.github/workflows/*` 等
* **已有架构/规范文档**：`docs/`、`ARCHITECTURE.md`、`CONTRIBUTING.md`

### Step 2：自动提炼并合并 `docs/devflow/project-profile.md`
1. 若 `docs/devflow/project-profile.md` 不存在，读取母库的 `../templates/project-profile.template.md` 创建；若已存在，则在保留已有有效内容的基础上补充合并。
2. 将从工程配置和原文档中实锤确认的信息填入（**没把握的标为 `待确认`，禁止瞎编命令**）：
   * 语言、核心框架与包管理器版本；
   * 核心源码目录拓扑与模块职责简表；
   * **确定性硬门禁命令**：构建（Build）、类型检查（Typecheck）、代码检查（Lint）、单元/集成测试运行命令（Test）；
   * **Git 分支与交付策略**：检测当前主干分支名（如 `main` / `master`）及远端协作形态，填入 `base_branch`、`delivery_mode`（单人默认 `local-merge`，多人协作填 `pull-request`）及 `merge_strategy`（默认 `squash`）；
   * 项目特有的红线规范（例如：禁止改动某遗留目录、必须使用某日志库等）。

### Step 3：审查并融合根目录 `AGENTS.md` 与 `CLAUDE.md`
检查项目根目录的引导文件状态：
1. **若尚未运行过接入脚本**：在原文件末尾（完全保留原文的前提下）用 `<!-- DEVFLOW-HUB:START --> ... <!-- DEVFLOW-HUB:END -->` 锚点包裹注入标准 DevFlow 身份路由块；若项目已有长篇 `CLAUDE.md` 而无 `AGENTS.md`（或反之），确保两侧通过 `@AGENTS.md` / `@CLAUDE.md` 互相引用或对齐，避免不同客户端看到的底座规则不一致。
2. **语义冲突检测（关键！）**：审视锚点块**以外**的原文件正文：
   * 若原文中仅有“项目介绍、技术栈、代码风格”，与 DevFlow 完全正交互补 → **无需改动原文**；
   * 若原文中包含**同作用的旧开发流程、旧角色定义或与“先确认规格再改代码”相冲突的指令** → **禁止静默删除或覆盖**！必须向用户列出冲突段落与建议合并后的文本预览，获用户批准后再做原位融合去重。

### Step 4：汇报收编结果
向用户输出简明收编报告：① 已识别并填入 `project-profile.md` 的技术栈与测试命令清单（请用户扫一眼有无偏差）；② `AGENTS.md` / `CLAUDE.md` 的合并状态；③ 提示现已可直接发送 `身份：Analyst` 开启首个正式需求。
