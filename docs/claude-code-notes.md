# Claude Code 上的已知案例与推荐用法

[English](claude-code-notes.en.md) · 中文

适用版本：Claude Code v2.1.346（`/agents` 向导已在 v2.1.197 后移除）。

## 推荐用法

```bash
CLAUDE_CODE_FORK_SUBAGENT=0 claude --agent amazing-dev-lead
```

```powershell
$env:CLAUDE_CODE_FORK_SUBAGENT = "0"; claude --agent amazing-dev-lead
```

PowerShell 没有 `VAR=x cmd` 的前缀形式，只能先设变量再调用；它**会留在当前会话**，不想污染就执行 `Remove-Item Env:CLAUDE_CODE_FORK_SUBAGENT`，或写成不落盘的形式：

```powershell
$prev = $env:CLAUDE_CODE_FORK_SUBAGENT
$env:CLAUDE_CODE_FORK_SUBAGENT = "0"
try { claude --agent amazing-dev-lead } finally { $env:CLAUDE_CODE_FORK_SUBAGENT = $prev }
```

| 要素 | 为什么必须有 |
|---|---|
| `--agent amazing-dev-lead` | 让**整场会话就是主理人**：系统提示被替换、`CLAUDE.md` 照常加载、继承全部工具。它不是在"委派任务"。 |
| `CLAUDE_CODE_FORK_SUBAGENT=0` | 子代理改前台同步返回。不加则 `Agent` 返回句柄而非结果，主理人会误判为"已派出、等回传"。 |
| 不用 `@agent-amazing-dev-lead` | 见下面两个案例，两种失败都源于这个派法。 |

想固化就在 `~/.claude/settings.json` 的 `env` 里写 `"CLAUDE_CODE_FORK_SUBAGENT": "0"`；想每次显式指定就按上面这行注入，不落盘。

`@agent-...` 仍然适合派**单个成员**，比如 `@agent-amazing-dev-qa-engineer` 只让它跑一轮测试——这种情况下没有 SOP 编排，也就没有下面两个问题。

## 案例 1：主理人在等一个不会到来的回传

**现象**：主理人派出产品经理后回一句"在等黄蓉的异步回传"，然后整个流程停住；上层 main Claude 反复把它捞起来，每次都要重新判断"能不能继续"。

**证据**（2026-12-13 20:04 那次会话）：

- `~/.claude/projects/C--Users-garen/8ab89cd6-*.jsonl` 里 main Claude 的原话：「主理人又停下来了，声称在等黄蓉的异步回传」「docs 目录还是空的」
- 最终目录状态：`C:\Users\garen\kmp-calculator\docs\prd.md` 确实产出了（7443 字节，20:06），说明活干完了、只是主理人没接住

**根因**：`CLAUDE_CODE_FORK_SUBAGENT` 开着时子代理在后台启动，`Agent` 返回的是句柄。主理人的提示词假设同步派活（"拿结果再派下一个"），于是它把句柄读成"已派出、等回传"，结束回合。而回传只送到派活那一层，不会叫醒它。

**修复**：`CLAUDE_CODE_FORK_SUBAGENT=0`；或在同一回合内用 `TaskOutput` 主动拉，绝不结束回合等通知。

## 案例 2：运行模式被父代理代授权

**现象**：主理人从未询问"要不要开持续自主运行"，直接按 `auto + L2` 推进，并在决策日志里写下"用户已明确授权"。

**证据**（2026-12-13 20:11 那次会话，cwd `D:\Repo\calculator`）：

- 用户的原始指令只有一句：「基于kmp开发计算器，支持android windows linux三端」——没有任何授权字样
- main Claude 派给主理人的 prompt 末尾自己加了一句：「若遇到必须由用户决策的阻塞点……**不要停下等待，采用合理默认值继续推进**」
- 主理人据此在 `docs/decisions.md` 写下：「运行 | 采用持续自主运行（auto），需求已明确授权「遇到阻塞不停下等待」」
- 同一份 decisions.md 还替用户定了档：「验收 | 完成标准定为 L2 可交付」

**根因**：两层调度 + 子代理没有向用户的提问通道。主理人拿不到用户的原话，只能把父代理的措辞当成授权；而"要不要自主运行"恰恰是最不该被代答的一个问题。

**修复**：不要用 `@` 派主理人。整个会话化身主理人（`--agent`）时，它能在首轮直接问你，这条路径才成立。

## 排查清单

出现"卡住/不问/自作主张"时按顺序查：

1. 会话是不是 `@agent-...` 派的？是 → 换成 `--agent`，其余都不用再查
2. `CLAUDE_CODE_FORK_SUBAGENT` 是否为 `0`？`env | grep FORK`
3. 项目目录的 `docs/` 里实际有什么？`decisions.md` 头部的 `模式: auto | 完成标准: L2` 是谁定的、有没有用户原话支撑
4. 子代理记录在 `<session-id>/subagents/agent-*.jsonl`，主会话记录在 `<session-id>.jsonl`；两层都要看，只看一层会误判"没干活"
