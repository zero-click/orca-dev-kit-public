# Orca Dev Kit

给第一次使用 Orca 多 Agent 开发协作的中文开发者的一套可拆用流程：六个 Skill、协调者规则、仓库模板和安全预览的本机安装脚本。它帮助你固定验收依据、分配实现与独立审查、保留验证证据；不会自动保证代码质量，不提供厂商支持、模型额度或合并授权。GitHub 工作流需要 Orca 的 Agent/编排命令、Git、GitHub CLI 和目标仓库的实际权限；单取 Skill 不需要安装 Bot。脚本依赖 macOS Bash 3.2+、`shasum`、`awk`；测试另需 `git`、`tar`、`rg`。

```mermaid
flowchart LR
  A[用户请求] --> B[协调者分诊与完整验收]
  B --> Q{只读 T4?}
  Q -->|是| H[按权限交付并回报]
  Q -->|否| P{T3?}
  P -->|是| S[arch-shape 设计确认]
  P -->|否| C[实现者自证并留证]
  S --> C
  C --> D{仓库或风险要求独审?}
  D -->|是| E[独立会话核对原始验收与差异]
  D -->|否| F[协调者直审]
  E -->|打回| R{本阶段连续两轮未过?}
  F -->|打回| R
  R -->|否| C
  R -->|是| N[停止并转 Needs you]
  E -->|通过| G[核对检查状态与授权]
  F -->|通过| G
  G --> H
```

## 三种用法与选择

| 用法 | 你需要什么 | 可迁移程度 |
| --- | --- | --- |
| 只取单个 Skill | 复制对应 `skills/<名称>/` 到自己的 Agent Skill 目录，阅读该目录的 `SKILL.md`；先核对[来源及许可](docs/provenance.md) | 实现纪律、设计/分诊思路可移植；依赖 `SOUL.md`、Orca 或 GitHub 命令的段落须按你的环境改写 |
| Orca + GitHub 完整工作流 | 已有 Orca Bot、可用 Agent、GitHub CLI 已认证且对目标仓库有合适权限；设置本机模型映射，核对仓库规则 | 分诊、派工、审查、PR/CI 流程依赖 Orca 和 GitHub；不自动获得付费模型、远端权限或产品决策权 |
| 借鉴流程 | 读本页、[SOUL](bots/project-coordinator/SOUL.md) 与[仓库模板](templates/repo/README.md)，在现有团队工具里复用验收、证据和停止条件 | 角色与门禁可迁移，Orca CLI 和 GitHub 原地编辑约定需自己实现 |

| Skill | 触发与用途 | 安装落点及外部依赖 |
| --- | --- | --- |
| [`grilling`](skills/grilling/SKILL.md) | 产品取舍有实质歧义时集中提问 | Bot `skills/grilling`；来自英文上游的改写 |
| [`domain-modeling`](skills/domain-modeling/SKILL.md) | 整理术语和不可逆决定，附 `ADR-FORMAT.md`、`GLOSSARY-FORMAT.md` | Bot `skills/domain-modeling`；来自英文上游的改写，写入目标仓库需授权 |
| [`arch-shape`](skills/arch-shape/SKILL.md) | T3 实施前定影响面与设计 | `ORCA_GLOBAL_SKILLS_DIR/arch-shape`；T3 设计须确认 |
| [`worker-craft`](skills/worker-craft/SKILL.md) | 实现、自证与返工纪律 | `ORCA_GLOBAL_SKILLS_DIR/worker-craft`；按目标仓库验证命令 |
| [`evidence-review`](skills/evidence-review/SKILL.md) | 独立上下文核对原始验收、差异和反例 | `ORCA_GLOBAL_SKILLS_DIR/evidence-review`；需候选 SHA 与真实证据 |
| [`github-flow`](skills/github-flow/SKILL.md) | Issue/PR 证据归属与更新 | `ORCA_GLOBAL_SKILLS_DIR/github-flow`；依赖已认证的 `gh` 及目标仓库权限 |

T0 是纯文档或低风险配置，T1 是局部小改，T2 是跨页布局或常规功能，T3 是高风险实施，T4 是只读排障与问答；具体判据、审查、授权和停止条件以 [SOUL](bots/project-coordinator/SOUL.md) 为准，按角色选模型见 [model-routing](bots/project-coordinator/model-routing.md)。开发授权不等于合并授权；审查打回后原实现者返工，同一阶段连续两轮未过则停止。无真实证据不能给 PASS，云端检查状态未知不能算通过。

## 第一次试用：隔离 HOME

在仓库根目录执行以下命令；`mktemp` 创建临时 Bot 与 Skill 目录，不会操作现有 Bot。先运行可重复的夹具：

```bash
bash scripts/test-link.sh
sandbox="$(mktemp -d)"
mkdir -p "$sandbox/home" "$sandbox/bot" "$sandbox/skills"
HOME="$sandbox/home" ORCA_GLOBAL_SKILLS_DIR="$sandbox/skills" ORCA_DEV_KIT_BACKUP_DIR="$sandbox/backups" ./scripts/link.sh --bot-dir "$sandbox/bot" --status
HOME="$sandbox/home" ORCA_GLOBAL_SKILLS_DIR="$sandbox/skills" ORCA_DEV_KIT_BACKUP_DIR="$sandbox/backups" ./scripts/link.sh --bot-dir "$sandbox/bot"
HOME="$sandbox/home" ORCA_GLOBAL_SKILLS_DIR="$sandbox/skills" ORCA_DEV_KIT_BACKUP_DIR="$sandbox/backups" ./scripts/link.sh --bot-dir "$sandbox/bot" --apply
HOME="$sandbox/home" ORCA_GLOBAL_SKILLS_DIR="$sandbox/skills" ORCA_DEV_KIT_BACKUP_DIR="$sandbox/backups" ./scripts/link.sh --bot-dir "$sandbox/bot" --status
ls -la "$sandbox/bot" "$sandbox/bot/skills" "$sandbox/skills"
test -f "$sandbox/bot/SOUL.md" && test ! -L "$sandbox/bot/SOUL.md"
```

无参数时默认只预览；`--status` 只读。`--apply` 在指定 Bot 内把 `SOUL.md` 安装成普通副本，`kit`、路由和共享 Skill 安装成链接；各 Skill 的落点见上表。实际 Bot 目录请从 Orca 的 Bot 设置核实后显式传给 `--bot-dir`，或设置 `ORCA_COORDINATOR_BOT_DIR`，不要猜路径。可选配置的**完整源路径**是 `bots/project-coordinator/models.local.md` 和 `bots/project-coordinator/local-policy.local.md`：分别从同目录的 [models.local.example.md](bots/project-coordinator/models.local.example.md) 和 [local-policy.example.md](bots/project-coordinator/local-policy.example.md) 复制到对应源路径，填写前核对实际 Agent 与授权；不要放在仓库根目录。两个源文件被 Git 忽略，**示例不会自动启用授权**。仅当源文件存在，脚本才分别复制到指定 Bot 的 `models.local.md`、`local-policy.local.md`（与 `SOUL.md` 同目录）的固定路径；三份副本应用后权限为 0600，协调者从这些固定路径读取。请只在自己拥有的 Bot 上操作真实安装。

试用可选文件时，建议在另一个干净、仅含 Git 跟踪文件的临时快照中填写虚构值；切勿把个人配置复制进快照或提交。更新 Kit 后，链接资源自动指向仓库的新内容；`SOUL.md` 和两个可选文件是各 Bot 独立副本，先 `--status` 看 `[COPY-DRIFT]` 或 `[COPY-PERMISSIONS]`，再 `--dry-run`、`--apply` 同步内容或收紧权限。`[COPY-LOCAL-EDIT]`、`[COPY-CONFLICT]` 或 `[LINK-CONFLICT]` 会拒绝整次安装，需人工比对；无源可选文件不处理。旧同源软链会迁移为副本；异源或损坏链接不会静默覆盖。`--apply` 还会创建权限保守的隐藏摘要标记 `$BOT_DIR/.orca-dev-kit-soul.sha256`，若对应可选源存在则创建 `$BOT_DIR/.orca-dev-kit-models.local.sha256`、`$BOT_DIR/.orca-dev-kit-local-policy.local.sha256`；用 `ls -la` 查看。每次写入的旧目标保存在输出的私有备份目录，执行中失败会回滚已处理路径；重复执行在无变化时不写入。安装后的可发现性仍应在目标 Bot 设置页核对。

试用结束在确认 `sandbox` 仍指向刚创建的临时目录后运行 `rm -rf "$sandbox"`。真实安装的卸载要先 `--status` 核对每条链接归属、确认副本内容与备份，再逐项移除自己安装的链接、普通副本及对应 `.orca-dev-kit-*.sha256` 隐藏标记；要回退则从对应备份目录恢复，切勿批量删除含用户改动的文件。`--retire-superpowers-preview` 只列待人工核对的旧对象，不删除它们。单独使用 Skill 可直接复制目录，无需运行安装脚本。

## 可复制的任务请求

以下文本发给已配置的协调者；把页面、问题和 PR 编号换成你的实际任务。完成前先读目标仓库规则、核对权限与现有工作。命令是自然语言请求，不代表自动获得授权。

**单任务**：
> 请修复设置页窄屏按钮遮住导航的问题。验收：窄屏下导航和按钮都能点击；桌面布局不变。先核对现有 Issue/仓库规则，分诊后给我简短调度卡；让一位实现者留截图及测试命令/退出码。若仓库要求独审请独立审查。未经我的合并授权，只交付已验证候选并回报剩余门禁。

预期先定完整验收，再自证、必要时独审，回信给候选 SHA、证据及未决检查；缺少截图等必要本地验收证据时保持 Draft / BLOCKED，不转 Ready，也不称通过。本地验收证据与规定审查齐全但云端检查要求尚不明时，可停在 Ready / 阻塞等待核实，未经核实不得合并。

**批量**：
> 请分别处理三项：A 修窄屏导航，B 修群聊回执断言，C 更新帮助文案。逐项定验收、风险等级和独审来源，按依赖及重叠范围排队，批量里程碑报已合并/已审未合并/受阻数；每项保留命令与退出码。只有完成各项规定审查和现有授权时才合并。

预期逐项路由，不把某一项模型或审查要求覆盖全批；某项缺产品决定、真实测试失败或无合并权只停该项，其他授权项继续。

**独立审查**：
> 请让与实现分离的只读审查会话核对当前候选 SHA、原始验收和三点差异，必要时重跑关键命令，特别核对窄屏导航及回执断言。给出 PASS / CHANGES_REQUESTED / BLOCKED、反例与退出码；打回后由原实现者修复并在新 SHA 上复审。

预期审查员不修改候选；缺原始 AC 或必要实测证据时 BLOCKED，发现可复现缺陷时 CHANGES_REQUESTED，不能以 PR 自述代替原始依据。

## 文档导航

[协调者规则](bots/project-coordinator/SOUL.md) · [选型](bots/project-coordinator/model-routing.md) · [真实流程与状态回放](docs/workflow-cases.md) · [两次脱敏复盘](docs/field-notes.md) · [仓库接入模板](templates/repo/README.md) · [贡献指南](CONTRIBUTING.md) · [来源与许可边界](docs/provenance.md) · [Token 测量方法](docs/token-audit.md)。

建议的 GitHub 简介：`面向 Orca 多 Agent 开发协作的中文规则、六个 Skill、安装夹具与仓库模板。` 建议 Topics：`orca`、`multi-agent`、`developer-tools`、`agent-skills`、`code-review`、`workflow`。这些只是供仓库所有者选择的文案，不会自动修改远端设置。
