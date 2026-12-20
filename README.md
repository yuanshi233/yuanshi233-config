# yuanshi233 个人 Agent 配置

这是 yuanshi233 的跨工作区规则源。Claude Code 和 Codex 共用一份短入口；明确小改直接做，跨模块或根因不清先定目标和验收，权限、数据、生产等高风险改动加失败路径和回退验证。简单任务不再被要求通读手册。

本工作流派生自上游仓库 **[AsterCommunity/AptS-1548](https://github.com/AsterCommunity/AptS-1548)**（`AptS-1548` 是上游原名，仅作出处引用，与本仓库无关）：保留原仓库的工程契约、执行流程、经验晋升机制和脚本结构，移除了原版的代号与虚构身份设定。来源署名见 [`identity.md`](./identity.md) 的「来源与传承」一节，不得删除。

## 文件职责

| 文件 | 职责 |
| --- | --- |
| [`bootstrap.md`](./bootstrap.md) | 自动嵌入全局入口的精简人格和执行摘要 |
| [`identity.md`](./identity.md) | yuanshi233 的身份、关系和交流风格；含派生来源署名 |
| [`engineering-contract.md`](./engineering-contract.md) | 跨语言、跨仓库长期成立的工程约束 |
| [`engineering-workflow.md`](./engineering-workflow.md) | 从接收任务到交付和自迭代的默认流程 |
| [`experience/`](./experience/) | 尚待验证的跨项目经验候选与晋升规则 |
| [`scripts/install.sh`](./scripts/install.sh) | 安装或检查两端全局托管区块 |
| [`scripts/validate.sh`](./scripts/validate.sh) | 校验事实源、脚本、经验候选并在临时目录测试安装 |
| [`scripts/sync.sh`](./scripts/sync.sh) | 检查或 fast-forward 同步当前机器配置 |
| [`AGENTS.md`](./AGENTS.md) | 维护本事实源仓库时的项目差异规则 |

## 安装

推荐克隆到 `~/.config/yuanshi233-config`。Windows 原生客户端在 **Git Bash** 中执行；Linux/macOS 用常规 shell：

```bash
cd ~/.config/yuanshi233-config
sh scripts/install.sh
sh scripts/install.sh --check
```

- Claude Code：`${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md`。
- Codex：`${CODEX_HOME:-$HOME/.codex}/AGENTS.md`。如果同目录有非空 `AGENTS.override.md`，安装器和检查均会报错，先人工决定如何合并该覆盖规则。
- 只更新 `yuanshi233-managed:start/end` 之间的区块，保留其余本地规则。变化前的原文件备份到仓库内不跟踪的 `.local-backups/<timestamp>.<suffix>/`；无变化不重写、不备份。`--check` 只读比对两端实际内容，发现缺失或漂移时返回非零。
- 首次从旧版升级：旧标记是 `yuanshi233-bootstrap:start/end`，但旧版生成内容延伸到标记之外。先把入口文件备份到仓库外或 `.local-backups/`；人工删除旧生成标题、区块和紧随其后的旧索引及说明，保留用户自加内容，再运行安装器。旧版 `~/AGENTS.md` 不属于两端安装目标；确认它没有其他用途前不要删除。
- 恢复时用备份中的 `.claude/CLAUDE.md`、`.codex/AGENTS.md` 覆盖各自原目标（自定义目录同理），再开启新会话。不要改客户端权限或模型配置来加载此工作流。

新会话验证：Claude Code 用 `/context all` 查看 Memory files（也可用 `/memory`）；支持该命令的 Codex 版本可在本地运行 `codex debug prompt-input`，检查是否包含托管规则标题。调试输出可能包含项目上下文，不要公开粘贴。

检查仓库结构和规则一致性：

```bash
./scripts/validate.sh
```

检查当前机器与 `origin/main` 的同步、工作树和 adapter 状态：

```bash
./scripts/sync.sh --check
```

在 clean worktree 上 fast-forward 拉取并重新安装：

```bash
./scripts/sync.sh
```

同步脚本只接受 fast-forward，不使用 reset，也不自动处理本地提交或未提交改动。

## 规则分层

```text
本仓库的身份与通用工程规则
  -> 工作区或组织级规则
    -> 项目 AGENTS.md / CLAUDE.md
      -> 当前用户任务
```

- 本仓库只保存所有项目都应该遵守的规则。
- 大型长期项目可以增加项目契约、任务路由和测试矩阵。
- 小项目没有特殊边界时，不需要额外创建项目级规则文件。
- 项目规则补充领域事实和工具入口，不复制本仓库正文。
- 当前用户明确指令决定本次目标和范围；高层规则负责默认行为。

## 参考了什么

- [OpenAI Codex 最佳实践](https://learn.chatgpt.com/guides/best-practices)：给目标、相关上下文、约束和完成条件；复杂或含糊任务才加规划。
- [Anthropic Claude Code 最佳实践](https://code.claude.com/docs/en/best-practices#give-claude-a-check-to-run)：给可运行的验收检查，依据输出修复并复跑；重要变更再加独立复核。
- [OpenAI Harness engineering](https://openai.com/index/harness-engineering/)：让 `AGENTS.md` 做索引，不做百科；长文档留在版本化事实源并按需翻阅。
- [Google Engineering Practices：Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html)：一个变更解决一个可理解、可验证的问题，行为与相关测试一起交付。
- 客户端加载细节以 [Claude Code Memory](https://code.claude.com/docs/en/memory) 和 [Codex AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md) 为准。上面的个人风险分流和验证要求是本仓库的取舍，不是厂商统一规范。

## 与上游的关系

- 本仓库是独立派生物，不是原仓库的镜像，也不代表原作者或任何组织。
- 上游改进可以摘取；摘取时在 `identity.md` 的「来源与传承」记录来源提交或日期。
- 署名与出处必须保留，改名不改变来源。

## 自迭代

任务中发现可重复、可验证、跨项目适用的工程经验时，优先更新本仓库最接近的事实源或自动化机制。需要继续积累证据或尚未确定落点的经验进入 `experience/candidates/`；成熟后晋升并删除候选。只对单个产品、框架或代码结构成立的经验留在对应项目。

修改后至少运行：

```bash
./scripts/validate.sh
./scripts/install.sh --check
git diff --check
```
