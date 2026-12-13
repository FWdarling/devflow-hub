# 任务状态看板：`{{TASK_ID}}`

> 本文件是跨客户端、跨模型流转的**唯一进度事实源**。每棒身份结束工作前必须同步更新本文件。

## 1. 核心状态速览
* **任务名称**：`{{TASK_TITLE}}`
* **当前工作分支 (`active_branch`)**：`feat/{{TASK_ID}}` *(新仓库 0→1 首次立项豁免时填 `main (立项基线)`)*
* **目标合入基线 (`target_base_branch`)**：`main` *(或 `epic/{{TASK_ID}}`)*
* **当前阶段状态**：`DRAFTING_PRD` *(可选值参考：`DRAFTING_PRD` / `PRD_LOCKED` / `ARCH_LOCKED_TRIAGED` / `PHASE_XX_SPEC_LOCKED` / `PHASE_XX_READY_FOR_AUDIT` / `PHASE_XX_REWORK_REQUIRED` / `PHASE_XX_AWAITING_USER_ACCEPTANCE` / `PHASE_XX_ACCEPTED` / `COMPLETED` / `ESCALATED_BLOCKED`)*
* **人工拍板任务级别**：`待定 (将在 02-architecture 确认时由用户指定 L1 / L2 / L3)`
* **当前推进阶段**：`Phase - / 共 - 期`（当前阶段返工轮次：`0`）
* **最近更新身份与时间**：`{{ROLE}} @ {{YYYY-MM-DD HH:mm}}`

## 2. 已冻结基线文档索引
* [ ] 需求文档：`01-prd.md`（状态：未锁定）
* [ ] 架构文档：`02-architecture.md`（状态：未锁定）
* [ ] 宏观路线图：`03-roadmap.md`（仅 `L3` 适用）
* [ ] 当期施工方案：`phases/phase-01-spec.md`（仅 `L2/L3` 适用）

## 3. 当期用户验收清单状态 (Acceptance Checklist)
* **冻结来源与版本**：`<02-architecture.md（L1）或 phases/phase-XX-spec.md；锁定日期或提交>`
* **AC ↔ 测试映射状态**：`<未开始 / 部分回填 / 已回填；详见上述基线>`
* **未覆盖项与原因**：`<无 / AC 编号 + 原因 + 后续验证方式>`
* **后补 AC**：`<无 / 候选编号 + 用户确认状态>`

> `v1.3.0` 前已冻结且无正式 AC 的历史阶段填“不适用”，不得倒补。

## 4. 实际落地偏差账本 (As-Built Delta)
> 由 `Builder` 在每期编码自测后如实填写，供 `Auditor` 审查及下一期 `Planner` 滚动校准边界使用。若完全一致请写“零偏差”。

* **Phase 1**：`<尚未执行>`

## 5. 阻断事项 / 待人工裁决记录 (Open Escalations)
* 无

## 6. 最新一棒交接备忘
* **下一棒目标身份**：`{{NEXT_ROLE}}`
* **本棒交接摘要**：`<一句话说明刚完成了什么、下一棒重点关注什么>`
