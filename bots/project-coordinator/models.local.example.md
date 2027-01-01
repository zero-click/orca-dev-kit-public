# 本地模型映射示例

复制到本仓库同目录的 `bots/project-coordinator/models.local.md`（不是仓库根目录），按本机 `orca agent installed --json`、`orca agent models --agent <agent-id>` 与 `orca orchestration worker-start --help` 核实 Agent、模型 ID、effort 参数和实际额度。此文件不入库；表内仅为格式示例，不能当作当前机器的授权或可用性证明。只有单一模型时可用不同受支持 effort 分别承担角色，独审仍须全新只读会话。

| 角色/能力 | 首选 Agent / 模型 / effort | 同级备选 | 备注 |
| --- | --- | --- | --- |
| Fast | `<agent>` / `<model>` / `<supported-effort>` | `<可选>` | 状态、T0 |
| T1 实现 Standard | `<agent>` / `<model>` / `<supported-effort>` | `<可选>` | 不与 T2/T3 合并填写 |
| T1 额外独审 Standard | `<other-agent>` / `<model>` / `<supported-effort>` | `<可选>` | 仓库/本次要求才启用；可与 T2 独审共用映射，仍为独立会话 |
| T2 实现 Standard | `<agent>` / `<model>` / `<supported-effort>` | `<可选>` | 常规实现 |
| T2 独审 Standard | `<other-agent>` / `<model>` / `<supported-effort>` | `<可选>` | 独立会话 |
| T3 设计 Deep | `<agent>` / `<model>` / `<supported-effort>` | `<可选>` | 先于实现 |
| T3 核心实现 Deep | `<agent>` / `<model>` / `<supported-effort>` | `<可选>` | 普通部分可用 Standard |
| T3 独审 Deep | `<other-agent>` / `<model>` / `<supported-effort>` | `<可选>` | 实跑关键命令 |

Pi 接入示例：按实际模型目录填写 `<agent-id>`、`<model-id>` 和受支持的 `<effort>`；Antigravity 或 Codex 下的同名模型也要逐 Agent 核对。不要把模型 ID 当 Agent ID，也不要因为示例包含某模型就推定订阅或额度存在。实现首选和审查首选可不同；同一个用户偏好只覆盖其明确指定的角色与任务。

可另记共享额度与重置条件，但不写密钥、个人白名单或账号信息到仓库。合并权限见单独的 `local-policy.local.md`。
