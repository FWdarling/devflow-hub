# DevFlow Hub 演进日志 (CHANGELOG)

所有通过 `Evolver（进化官）` 或手动对工作流准则、模板、专项包进行的调整均记录于此，便于回溯与多机同步。

## [v1.3.0] - 2026-12-08
### 新增用户验收清单与证据追溯闭环
* **验收标准前置冻结**：`L1` 由 Architect 在 `02-architecture.md` 起草 `3~5` 条 AC，`L2/L3` 由 Planner 在 `phase-XX-spec.md` 起草完整 AC，均与原方案同次确认，不新增独立门禁。
* **三分类与测试映射**：新增 `playbooks/acceptance-checklist.md`，定义 `AUTO / MANUAL / HYBRID`、可观察行为写法及好/坏示例；Builder 为 `AUTO/HYBRID` 回填有判别力的测试映射，不得擅改冻结 AC。
* **Auditor 追溯矩阵**：`phase-review.template.md` 与验收简报新增 AC 逐条追溯，统一使用 🟢实跑 / 🟡静态 / 🔵手动证据等级；未实跑须提醒用户复跑，后补 AC 须经用户确认。
* **状态留痕与兼容边界**：`00-state.template.md` 登记 AC 冻结版本、测试映射和未覆盖原因；机制仅适用于 `v1.3.0` 起新冻结的方案，历史无 AC 阶段不回溯、不追认。

## [v1.2.0] - 2026-12-06
### 内外文档职责分离与对外 `README.md` 随码演进机制
* **明确内外文档读者边界（`PROTOCOL.md`）**：确立内部开发规范/任务档案归口 `AGENTS.md` 与 `docs/devflow/`，项目根目录 `README.md` 专职面向人类使用者与部署者（聚焦功能特性、快速上手、配置与使用指南），严禁超前编写未实现的“期货命令”。
* **规划—实现—审查三环闭环**：
  * `Planner`（`03-planner.md` & `phase-spec.template.md`）及 `L1` 下的 `Architect`（`02-architect.md`）：凡当期涉及安装启动、配置项、交互/CLI 指令或部署等用户可感知变更，强制将 `README.md` 纳入变更清单（0→1 首期脚手架落地时完成从立项大纲向用户说明书的切换）。
  * `Builder`（`04-builder.md`）：要求对照当期真实跑通的代码同步更新对外文档，杜绝参数脱节与超前虚构。
  * `Auditor`（`05-auditor.md`）：在维度 A 新增对外文档与真实代码 100% 一致性核验（Doc-Code Sync）。

## [v1.1.0] - 2026-12-06
### 新增全生命周期 Git 分支隔离与双模交付管理
* **独立分支开发与脏工作区守卫**：新增专项指南 `playbooks/git-delivery.md`。除新仓库 0→1 立项基线豁免外，所有需求从 `Analyst` 评审起即切独立分支（切分支前强制检查工作区残留改动）；首行握手回执新增 `分支：<active> -> <base>` 状态栏。
* **`L3` 分支拓扑与节点快照**：支持 `trunk-phased`（默认：每个 Phase 独立分支、验收一期合入一期）与 `epic-branch`（多人协作长周期集成母分支）双模式；规范规格锁定、移交审查前、返工修复后的本地 Checkpoint Commit，便于 `Auditor` 基于 `<base>...HEAD` 精准审增量。
* **可配置本地合并与多人 PR 兼容**：在 `project-profile.md` 新增 Git 交付策略配置项——支持 `local-merge`（`merge_strategy` 可配，默认 `squash` 压缩单条提交，可选 `no-ff`）与 `pull-request`（自动 `fetch` 远端主干预检冲突并重跑硬门禁后推送、生成结构化 PR 描述），验收后统一由 `Builder` 收尾执行。

## [v1.0.1] - 2026-12-06
### 消除绝对路径与工作区内聚改造
* **零绝对路径协议挂载**：移除 `AGENTS.md` / `CLAUDE.md` 中对本机外部母库绝对路径的引用，改为通过 `init-devflow.ps1` / `init-devflow.sh` 将轻量准则包同步至目标项目内的 `.devflow/` 目录，所有文档统一使用 `.devflow/...` 纯项目内相对路径，彻底解决跨机器断链、公开仓库路径泄露与客户端沙盒越界拦截问题。
* **公开仓库与克隆兼容**：初始化脚本默认将 `/.devflow/` 幂等追加至目标项目 `.gitignore`（新增 `-TrackInGit` / `--track-in-git` 可选开关支持随仓库提交），并在 `AGENTS.md` 增加未挂载 `.devflow/` 时的优雅降级提示；在 `06-evolver.md` 新增严禁写入本机绝对路径的红线。

## [v1.0.0] - 2026-12-06
### 初始基线发布
* **核心架构**：建立跨客户端、跨模型中立的多智能体岗位契约体系（`PROTOCOL.md`）。
* **核心机制**：
  * 后置人工任务分级（需求与架构明确后由用户拍板 `L1 / L2 / L3`）；
  * `L3` 逐阶段滚动规划（基于上一阶段真实代码与 `As-Built Delta` 偏差账本确认 `Phase N+1` 边界）；
  * 冷/热会话三级上下文按需装载与跨需求防串味隔离墙；
  * 零聊天历史防断层三件套（首行握手回执、否决项留痕 `Rejected Options`、自动生成下一棒口令）。
* **初始组件**：6 大标准身份准则（`Analyst`, `Architect`, `Planner`, `Builder`, `Auditor`, `Evolver`）、存量老项目无损接入指南（`playbooks/brownfield-onboard.md`）、7 份标准文档模板及双平台幂等合并初始化脚本（`.ps1` / `.sh`）。
