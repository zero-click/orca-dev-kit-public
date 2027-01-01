# 参与贡献

欢迎改进中文说明、可复现测试和通用流程规则。先查现有 [README](README.md)、[SOUL](bots/project-coordinator/SOUL.md) 和相关 Skill，说明要修复的行为、触及范围与验收；请提供可复现反例，避免把单次经验写成质量或效率保证。

提交前运行 `bash scripts/test-link.sh`、`bash -n scripts/link.sh && bash -n scripts/test-link.sh && bash -n templates/repo/check-changed.sh` 与 `git diff --check`（`bash -n` 一次传多个文件只检查第一个）。涉及安装脚本时只用隔离 HOME/Bot/Skill 夹具；不要用真实 Bot 测试。修改流程规则时标明授权与审查边界，引用原规则归口，避免另造互相冲突的政策。脚本与文档保留实际命令、退出码和局限。

不要提交个人 `*.local.md`、密钥、真实授权清单、内部仓库名称/链接、用户资料或未取得再分发许可的内容。提交前检查 `git diff --cached --name-only` 和实际差异；请参阅[来源及许可边界](docs/provenance.md)。贡献者须对新内容拥有相应提交和分发权；来源不明时先标记待核实，不能自动套用 MIT。
