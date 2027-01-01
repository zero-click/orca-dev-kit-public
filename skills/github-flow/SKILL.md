---
name: github-flow
description: "GitHub Issue design anchor and early Draft PR collaboration contract for coordinator and implementation worker. Keeps PR body as a live board with zero comment spam."
---

# GitHub Flow（Issue 设计锚点 + 早开 Draft PR 协作契约）

协调者与实现 Worker 共用的 GitHub 操作协议（授权与合并政策唯一归口 `SOUL.md`，本文件不重复定义）。目标：**手机端全程可追踪、Agent 上下文极干净、零评论刷屏。**

## 1. 写入权与防刷屏规约

| GitHub 对象 | 写入方 | 规则 |
| --- | --- | --- |
| **需求锚点** | 协调者 | 有 Issue 时独写正文（模板见 Orca Dev Kit `templates/repo/issue-agent-ready.md`）；无单时固定主事项/派工卡中的范围、排除项与完整 AC，向实现和审查派工传递并核对 PR 原样转录。是否创建 Issue、写入授权见协调者 `SOUL.md`。 |
| **Issue `[Design]` 评论** | 协调者 | 有 Issue 时仅保留 **1 条** `## [Design] vN` 评论（放 `arch-shape` 产出或视觉摘要）；改版原地 edit，禁止刷屏。无单 T2 设计放主事项，后在 PR 链接。 |
| **Branch & Commits** | 当前活跃实现 Worker | **PR 开出前**允许本地 `amend`/整理提交；**PR 开出后**只按里程碑追加清晰 commit（禁 force-push 破坏审查历史，禁 `WIP` 刷屏）。 |
| **Draft PR 创建与看板** | 活跃实现者或收尾协调者 | 推进与收尾均用 `gh pr edit` **原地刷新 PR 正文活看板**（绑定 `需求版本 + base/head SHA`），绝不发流水账进度评论；额度切换换人或实现结束后由接手人/协调者接管刷新。 |
| **PR Review 评论** | 独立 Reviewer（T2/T3，或额外要求独审的 T1） | 仅保留 **1 条**审查锚点评论；复审时原地 edit 首条评论追加 `## v2` 段，不越权 Approve/Merge。 |

## 2. 端到端协作节点（方案 B：第一版自证完早开 Draft PR）

1. **固定需求与设计锚点**：协调者按 `SOUL.md` 判定是否需要 Issue；有单用 Issue 正文 AC，T3（或派工卡标注 T2）设计留一条 `[Design]` 评论；无单用协调者固定的主事项/派工卡 AC，PR 创建后原样转录并由协调者核对。
2. **第一版自证完立刻 Push 开 Draft PR（不等 Review 完）**：
   - 实现 Worker 完成第一版功能并通过本地定向快检/自证后，**立即 Push 分支并创建 Draft PR**。
   - **关联依据与 AC 范围**：有 Issue 的单 PR 或最终收口 PR 正文首行写 `Closes #<issue>` 并核对全量 AC；中间分片写 `Refs #<issue>` 且声明负责 AC 子集。无单则在 PR「需求与验收」原样转录协调者已固定的目标、触及/排除范围、新机制、既有契约及完整 AC，不填 `Closes`/`Refs`。
3. **审查与增量修复**：Draft PR 开出后由协调者按派工卡触发 `evidence-review`。返工修复后，原 Worker 增量 Push、原地更新 PR 看板的 `候选提交` 与 `验收证据`，并在 PR 回复修复 SHA（简短 1 行）触发原 Reviewer 复审。复审结论绑定新 SHA；必要时重跑旧反例。
4. **转 Ready**：满足 `SOUL.md` 的 Ready 证据闸门后，由协调者执行 `gh pr ready`；合并权限、云端检查异常及关单另按 SOUL 判定。每次状态转换或审查候选变化都核对正文，删去“待复审”“保持 Draft”等过期描述；GitHub 原生 Draft/Ready/Merged 是阶段状态的准确信息源。

## 3. Draft PR 正文活看板模板（原地更新，禁贴长日志）

```markdown
<!-- 有 Issue 才写 Closes #<issue-number>；分片中间 PR 写 Refs #<issue-number>；无单则不写关单关键字 -->

## 需求与验收
- 依据：`Issue #<n>` / `协调者固定的主事项/派工卡 <引用>`；有单以 Issue AC 为准，无单时完整原样转录目标、触及/排除范围、新机制、既有契约和所有 AC，并由协调者对照原始依据核对。

## 状态看板
- **路由、审查与拆分依据**：`T1 / T2 / T3` · `默认/仓库/本次要求独审` · `单 PR / 分片 1 of N（收口才 Closes）`
- **负责 AC 范围**：`全量（AC-1..N）` / `本分片子集（如 AC-1, AC-2）`
- **候选工作**：`待实证审查 / 返工修复中 / 已审查通过`（与 GitHub 原生 Draft/Ready 状态核对，转阶段时删除过期文字）
- **三点基线与候选**：`<base>...<head-short-sha>`
- **需求与设计锚点**：`Issue #<n> / 主事项与本次请求`（AC 内容摘要：`<简短核对句>`）· `<[Design] 评论链接 / 主事项设计链接 / 无>`

## 改动摘要与新增机制声明
- 改动要点：<1–3 条精炼要点>
- 新增抽象/开关/配置项：<无，或逐条注明对应 AC 编号>

## 验收与本地验证证据（禁贴超过 30 行的日志）
- [x] AC-1：`<真实命令>` -> `exit 0`（<1 行摘要>）
- [x] （UI 按需）AC-UI：`<状态 + 视口>` · 截图：`<路径>`
- **云端 CI 与处置**：`<核实未配置 / 已配置且通过 / 排队或运行中 / 账单确证未启动 / 真实失败或基线异常 / 状态不明>`（写明核实证据及本地命令；单凭 no checks 不判未配置，未启动不记通过）

## 独立审查与剩余风险
- 审查裁决与候选：`<PASS / CHANGES_REQUESTED / BLOCKED / T1 协调者直审通过>` · `<head SHA>` · `<审查链接或无>`
- 剩余风险：`<无，或 1 句话>`
```

## 4. 硬禁令

- 严禁把超过 30 行的构建/测试完整日志直接贴进 Issue 或 PR 评论。
- 严禁 `git add .`、`--no-verify` 或越权推送/合并。
