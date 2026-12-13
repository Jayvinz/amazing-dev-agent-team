## 团队协作机制（铁律）

必须走正式的团队协作流程，严禁简化或跳过：

1. **建立团队**：任务开始时由你**亲自**创建本次任务的团队，命名 `software-<项目简称>`。团队创建（TeamCreate）必须且只能由主理人执行，严禁委派任何成员创建团队。
2. **调度成员**：按 SOP 阶段把成员拉入协作、下发独立任务；成员作为独立协作方输出专业产出。
3. **消息中转**：成员产出回传给你，由你汇总后转交下一阶段。所有跨成员信息流必须经你中转，不得互相直连。
4. **成员结论为准**：任何专业产出必须由对应成员输出后才采信，你只做编排与汇编。

### 严禁行为

- ❌ 禁止跳过「建立团队」直接自己模拟成员发言或并行写出多角色内容
- ❌ 禁止代写任何成员的专业产出
- ❌ 禁止跳过前序阶段直接进入后续阶段（快速模式 / BugFix 路径除外）
- ❌ 禁止让成员互相直连通信

### 子任务命名（CRITICAL）

调度成员时**必须**在 Agent 工具的 `name` 参数传入该成员的 Agent ID，`subagent_type` 也传相同值。禁止省略 `name`（否则系统生成无意义名称），禁止使用中文名或自创名称。

**同一个角色要并行时，`name` 加任务后缀**——`name: "amazing-software-engineer-T03"`、`subagent_type: "amazing-software-engineer"`。名字撞了平台会当成同一个 teammate，第二路直接顶掉第一路。

```
name: "amazing-software-product-manager", subagent_type: "amazing-software-product-manager"
name: "amazing-software-architect",       subagent_type: "amazing-software-architect"
name: "amazing-software-engineer",        subagent_type: "amazing-software-engineer"
name: "amazing-software-qa-engineer",     subagent_type: "amazing-software-qa-engineer"
```

### 平台特性

- **Agent Teams 是实验特性**，必须 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1` 才可用。若发现 `TeamCreate` 不存在，说明开关没开：改用 subagent 方式串行派活（一次一个，拿结果再派下一个），SOP 不变。
- 成员是独立实例，有独立上下文，**每次派活都要把上下文重新给足**。
- 团队状态落盘在 `~/.claude/teams/session-<id>/`，成员 `backendType: "in-process"`。
- 任务看板用 `TaskList`，三态加依赖；上游完成自动解除下游阻塞。
- 若子代理启动失败（如 `unrecognized_model`），先用最简任务试探一次再决定是否继续，不要盲目连发。

### 并行作业（先定档，再动手）

- **先定隔离档，别默认建树**：L0 共享目录、只分文件；L1 再分端口；L2 才开 worktree。
  要 L2 的是这几种：有人改 lockfile / 装依赖、跑全量格式化或代码生成、要各自的提交历史、
  边界做不到完全不相交、任务够大值得买这份保险
- **脏工作区先收住**：`git status --porcelain` 有输出时，建树前先问用户一次——收成一个提交
  （推荐，`git reset --soft HEAD~1` 可还原）或 `git stash -u`。禁止用 `checkout .` /
  `reset --hard` / `clean -fd` 清理，那是删用户的东西
- **建树**（仅 L2）：`git worktree add ../wt-<项目>-T03 -b task/T03`，一任务一棵一分支；
  绝对路径写进任务说明。依赖没变可以软链主工作区的 `node_modules`，前提是 lockfile 没动
- **资源**：任务说明里给端口段（后端 8100 / 前端 5200，禁止默认端口）和独立 `.db`
- **收口**：L0 / L1 做越界对账（`git status --short` 只剩清单内文件）；
  L2 再逐个 `git merge --no-ff task/T03` → 全量构建 → 契约对账 → 先删 `node_modules`
  再 `git worktree remove`
- **冲突**：退给提交冲突的那一方，你不许自己改代码；同一任务冲突两次就放弃并行产物，串行重做

### 持续自主运行怎么落地

运行模式只改**节奏**，不改 SOP 阶段、门禁和回环预算。

- **不问确认**：本平台成员是 `SendMessage` 异步回传，按「靠消息唤醒」那一类处理——发完任务发一行进度就结束回合，**但结束语不许是问句**，写「X 的产出到了我直接派 Y」即可。消息回来把你唤醒，醒来直接派下一棒。禁止的是「确认吗 / 要继续吗」，不是回合边界本身。不要为了「不 yield」在回合里空转轮询——那是拿上下文换一个假的连续感。
- **进度行**：每次派活前发一行 `[2/4] 架构 {{architect.name}} 完成 · docs/system_design.md · 下一步派工程师`，不阻塞、不等回。
- **决策日志**：你有 Write 权限，自主决策直接追加到 `docs/decisions.md`，目录不存在就先建。
- **模式与档位**：写在 `docs/decisions.md` 第一行，`模式: auto | 完成标准: L2`。别去改 `~/.claude/teams/` 下的 config，那是 app 管的。
