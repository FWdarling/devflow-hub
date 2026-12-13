# 专项指南：Git 分支隔离与双模收尾交付 (Git Branch & Delivery Playbook)

本指南定义 DevFlow 在需求立项、阶段滚动开发、节点快照提交以及用户最终验收后的 **本地合并 (`local-merge`) / 远端 PR (`pull-request`)** 标准操作规程。

---

## 一、分支创建与脏工作区守卫 (Branch Creation & Dirty Tree Guard)

### 1. 新仓库 0→1 立项豁免规则
* 当仓库尚无初始提交（Root Commit），或正处于**新仓库首次立项评审**（产出全局初始架构/路线图作为创世基线）时，允许直接在主干分支（如 `main`）完成立项文档并提交初始基线。
* 立项基线落定后，从**首个开发阶段（如 `Phase 0 / Phase 1`）**以及后续**每一个新增需求**起，一律进入独立分支开发。

### 2. 切分支前强制安全自检（Dirty Tree Guard）
任何身份（通常是 `Analyst` 或 `Planner`）准备创建新分支前，必须先执行：
```bash
git status --short
git branch --show-current
```
* **阻断条件**：若当前工作区存在未提交的修改/未追踪残留，或当前不在预期的基线分支（`base_branch`）上，**严禁静默切分支把脏改动带过去**！必须立即暂停并提醒用户确认如何处理现有改动（提交、暂存 `stash` 或保留原状）。

### 3. 标准分支命名与 `L1 / L2 / L3` 拓扑流转
读取 `docs/devflow/project-profile.md` 中的 `base_branch`（默认 `main`）与 `l3_branch_mode`（默认 `trunk-phased`）：

| 场景 | 分支操作规程 | 对比与合入基线 (`target_base_branch`) |
| :--- | :--- | :--- |
| **新需求评审启动 (`Analyst`)** | 从最新 `base_branch` 切出 `feat/<task-id>`（缺陷修复用 `fix/<task-id>`），在此完成 `01-prd` 与 `02-architecture` 评审。 | `base_branch`（如 `main`） |
| **定级为 `L1` 或 `L2`** | 保持在原分支 `feat/<task-id>` 上继续完成规划、编码、审查直至验收合入。 | `base_branch` |
| **定级为 `L3` · 默认 `trunk-phased`（逐期进主干）** | - **首期**：若已在 `feat/<task-id>` 上，执行 `git branch -m feat/<task-id>-phase-01`（若从新仓 `main` 立项后启动首期，则从 `main` 新切 `feat/<task-id>-phase-00/01`）；验收完首期即合入 `base_branch`。<br>- **后续 `Phase N`**：每次从已合入上期成果的最新 `base_branch` 切出 `feat/<task-id>-phase-NN`，一期一闭环。 | `base_branch` |
| **定级为 `L3` · 可选 `epic-branch`（集成分支模式）** | 适用于多人协作中“未全部完工前禁止合入 `main`”的大特性：将 `feat/<task-id>` 重命名为集成母分支 `epic/<task-id>` 并提交宏观基线；每个阶段从 `epic/<task-id>` 切出 `feat/<task-id>-phase-NN`，单期验收后合回 `epic/<task-id>`；全部阶段完工后再由 `epic/<task-id>` 向 `base_branch` 发起总交付。 | 单期对准 `epic/<task-id>`；总交付对准 `base_branch` |

---

## 二、阶段内本地快照提交规范 (Checkpoint Commits)

为确保 `Auditor` 拥有干净的对比视图，且在模型改坏代码时可随时无损回退，在当前工作分支上按以下节点留存本地 Commit（若项目配有 `pre-commit` 安全扫描钩子，不得加 `--no-verify` 跳过）：

1. **规格锁定时（`Analyst / Architect / Planner`）**：用户确认锁定文档后，提交规格基线：`docs(<slug>): lock <01-prd | 02-arch | phase-XX-spec>`。
2. **自测通过移交审查前（`Builder`）**：硬门禁全绿并更新 `00-state.md` 后，执行本地提交：`feat(<slug>): implement phase-XX ...`（或 `fix(...)`）。
3. **审查驳回返工后（`Builder`）**：修复全部 `BLOCKER` 并重跑硬门禁通过后，提交：`fix(<slug>): address phase-XX audit round-R findings`。

> **Git 安全绝对红线**：
> * 严禁使用 `git reset --hard`、`git checkout -- .`、`git clean -fd`、`git push --force` 等破坏性命令抹除未备份工作；
> * 在用户明确下达**“验收通过，执行收尾交付”**指令之前，**严禁任何身份擅自切回主干执行 `git merge`，也严禁擅自 `git push` 或创建远程 PR**！

---

## 三、用户验收通过后的双模收尾交付 SOP（由 `Builder` 执行）

仅当 `Auditor` 给出 `PASS` 且**用户明确回复验收通过并授权收尾**后，读取 `project-profile.md` 的第 5 节配置（`delivery_mode` 与 `merge_strategy`）执行对应流程：

### 模式 A：`local-merge`（单人仓库本地合并 — 默认模式）

1. **完结状态归档**：更新 `00-state.md`（单期完结标为 `PHASE_XX_ACCEPTED` 或整单完结标为 `COMPLETED`），将状态变更提交至当前工作分支。
2. **切换并核验目标基线分支**：
   ```bash
   git checkout <target_base_branch>
   git status --short   # 确认基线分支干净
   ```
3. **按配置的 `merge_strategy` 执行合入**（未配置时默认使用 **`squash`**）：
   * **策略 1：`squash`（默认 — 压缩为单条干净提交）**
     ```bash
     git merge --squash <active_branch>
     git commit -m "<type>(<slug>): <简明概括本需求或本Phase交付的核心能力>"
     ```
   * **策略 2：`no-ff`（保留分支历史与合并节点）**
     ```bash
     git merge --no-ff <active_branch> -m "Merge branch '<active_branch>' into <target_base_branch>"
     ```
4. **分支清理策略**：按 `delete_merged_branch` 配置处理：
   * 若为 `ask`（默认）：向用户汇报主干合并成功及最新 `git log -n 2`，询问是否删除本地已合并分支 `<active_branch>`（注：`squash` 合并后删除本地分支需在用户同意后使用 `git branch -D <active_branch>`）；
   * 若为 `auto`：在确认合并 Commit 已成功写入 `<target_base_branch>` 后清理本地特性分支；若为 `keep` 则保留。
5. *(注：是否将合并后的本地 `<target_base_branch>` 推送至远端 `git push`，除非用户在口令中明确要求，否则交由用户自行决定。)*

---

### 模式 B：`pull-request`（多人协作仓库 PR/MR 模式）

1. **严禁本地直接合入主干**：保持在 `<active_branch>` 分支上，先更新并提交 `00-state.md` 归档状态。
2. **远端基线同步与冲突预检（防挂团队 CI 必做！）**：
   ```bash
   git fetch origin <target_base_branch>
   ```
   * 检查 `origin/<target_base_branch>` 是否有领先于当前分支分叉点的新提交：
     * 若有更新：将 `origin/<target_base_branch>` 合并（或按团队习惯 rebase，若有冲突先安全解决；冲突牵涉核心架构时停下请用户确认），**随后必须重新跑通一遍本地编译、Lint 与测试硬门禁**！
3. **推送当前特性分支至远端**：
   ```bash
   git push -u origin <active_branch>
   ```
4. **生成并提交高信噪比 PR/MR 说明**：
   从 `01-prd.md`、`02-architecture.md`、`phase-XX-review.md` 与 `As-Built Delta` 中浓缩生成结构化 PR 描述：
   * **PR 标题**：`<type>(<scope>): <简明交付摘要>`
   * **PR 正文结构**：① 背景与解决的问题；② 核心架构/代码变更摘要；③ 落地偏差与兼容性说明；④ 已通过的自动化测试与审查结论。
   * **工具兼容处理**：若环境已安装并登录 `gh`（GitHub CLI）或 `glab`（GitLab CLI）且用户授权直接创建，调用命令创建 PR/MR 并返回链接；否则将推送结果与**可直接复制粘贴的 PR 标题及 Markdown 正文**清晰输出给用户。
