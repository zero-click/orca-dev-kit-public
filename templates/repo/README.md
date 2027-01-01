# 仓库级确定性护栏与 Issue 模板

把容易反复出现的错误写进仓库的确定性机制，供团队复查。

## 文件说明

1. **`AGENTS.md.template`**：瘦身版业务仓库规则模板。
   - 只写仓库地图、校验命令、高危红线和棘轮规则；能交给 TypeScript / ESLint / Formatter / 单测自动拦住的规范不写进文档。
2. **`issue-agent-ready.md`**：最小 `agent-ready` Issue 模板。
   - 必填「触及范围（硬边界）」「新增机制声明」「逐条可观察验收标准」，供实现 Worker 与 Reviewer 机械核对 Diff。
3. **`check-changed.sh`**：秒级定向快检脚本模板（macOS Bash 3.2+ 兼容）。
   - 自动切到仓库根目录，严格校验 `--base` 与合并冲突，完整收集 `base...HEAD` + 暂存区 + 工作区 + 未跟踪 + 删除文件。
   - 完整日志落唯一临时文件，**stdout 只输出通过状态、匹配到的错误行 + 尾部 20 行摘要与日志路径**，防止刷爆上下文。

## 接入到业务仓库的步骤

1. 复制 `templates/repo/check-changed.sh` 到目标仓库的 `scripts/check-changed.sh`，`chmod +x scripts/check-changed.sh`，按语言取消注释对应的 typecheck / lint / 定向单测命令。
2. 对照 `templates/repo/AGENTS.md.template` 精简目标仓库的 `AGENTS.md`，将 `./scripts/check-changed.sh` 标为 Worker 交付前默认快检入口。
3. 以后每次 `evidence-review` 或线上抓到共性坑，优先补 1 条自动检查/单测进仓库，不再往 `SOUL.md` 叠口头提醒。
