# 来源、署名与干净快照

标准 [MIT](../LICENSE) 的适用范围为贡献者有权许可的本项目原创内容；根 LICENSE 保留标准许可原文，不把上游版权声明改署给项目贡献者。`grilling` 和 `domain-modeling` 使用上游的 MIT 许可，保留 Matt Pocock 的 2026 年版权声明：[grilling 许可](../skills/grilling/LICENSE)、[domain-modeling 许可](../skills/domain-modeling/LICENSE)。目录中的本项目改动仍受上游许可与署名条件约束；不是把上游作品改署为本项目原创。发现其他上游内容时继续核对作者、许可和再分发要求。

| Skill | 本项目内容说明 | 可核实上游与处理 |
| --- | --- | --- |
| `arch-shape`、`worker-craft`、`evidence-review` | 本项目编写并持续修订的流程规则 | 本项目原创流程稿采用项目贡献者 MIT；未发现单独上游来源 |
| `github-flow` | 本项目编写并持续修订的 GitHub 协作规则 | 本项目原创流程稿采用项目贡献者 MIT；未发现单独上游来源 |
| `grilling` | 引入上游 Skill 后作本项目适配；旧包装未纳入此发行快照 | 上游 [mattpocock/skills 的 grilling](https://github.com/mattpocock/skills/tree/main/skills/productivity/grilling)，早期文本可与上游公开历史提交 `5f1b898d6b` 核对；上游根 [MIT 许可证](https://github.com/mattpocock/skills/blob/main/LICENSE) 署 Matt Pocock，目录保留原许可 |
| `domain-modeling` | 引入上游 Skill、ADR/术语模板与 Agent 配置后作本项目适配 | 上游 [mattpocock/skills 的 domain-modeling](https://github.com/mattpocock/skills/tree/main/skills/engineering/domain-modeling)，上游公开历史提交 `9ea1c1c10c` 的文本可核对；同一上游 MIT 许可，目录保留原许可和模板署名边界 |

来源核对方式：阅读本仓库各 Skill、目录许可证和上游公开仓库对应文件及许可；需要核对早期文本时，可在上游公开仓库查看上述上游提交。本发行快照不含来源仓库的 `.git` 历史，无法通过本仓库的 Git 历史追溯此前修改。Git 作者字段不能替代上游署名；本项目新增稿的授权依赖贡献者对原创内容拥有相应权利。

## 干净快照清单

1. 从**已审查的确切提交**生成隔离目录：`mkdir -p "$snapshot" && git archive <审查通过的提交SHA> | tar -x -C "$snapshot"`。它只包含该提交跟踪文件，不含 `.git`、未跟踪文件、被忽略的本机配置、原仓库 Issue/PR。不要直接复制整个工作目录。
2. 核对快照文件清单、`LICENSE`、两个 Skill 的许可原件和来源说明；执行 `rg --files --hidden --no-ignore "$snapshot"` 查普通文件，另用 `find "$snapshot" -type l -print` 查文件、目录及断链软链（`rg --files` 不显示软链）。在无 `.git` 的快照内检索内部项目名、真实机器路径、授权清单和凭证等实际隐私特征；不要把私密匹配结果输出进报告。新引入外部素材要按原许可留署名，不可自动套用根 MIT。
3. 在该快照的独立临时 HOME/Bot/Skill 目录执行 `bash scripts/test-link.sh`、逐文件运行 `bash -n scripts/link.sh && bash -n scripts/test-link.sh && bash -n templates/repo/check-changed.sh`、文档链接核验，并检查安装后可发现的普通副本。工作树和快照差异需重新核对；快照当前内容合格也不代表历史干净。
4. **历史残留风险**：来源仓库的 `.git` 历史、Issue 和 PR 不在本快照中，不能据此认定来源历史适合公开。分发时应只使用已核对的快照文件，另核对新仓库的提交、引用及可见性。
