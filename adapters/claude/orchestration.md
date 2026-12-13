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

- **先定隔离档**：L0 共享目录不起服务；L1 再分端口；L2 才开 worktree。要 L2 的是有人改
  lockfile / 装依赖、跑全量格式化或代码生成、要各自的提交历史、不敢赌执行力的保险需求
- **脏工作区**：L2 建树前看 `git status --porcelain`，有输出就先问用户——收成一个提交
  （推荐，`git reset --soft HEAD~1` 可还原）或 `git stash -u`。L0 / L1 不用收住，
  但派活前先 `git status --porcelain > .team/baseline-status.txt`，而且**先**把 `.team/`
  写进 `.git/info/exclude`（否则基线文件自己会出现在 status 里）——不然用户原有的改动
  会在对账时被当成越界。禁止用 `checkout .` / `reset --hard` / `clean -fd` 清理
- **建树**（仅 L2）：`git worktree add ../wt-<项目>-T03 -b task/T03 <基线commit>`，
  显式写死基线；一任务一棵一分支；绝对路径写进任务说明
- **成员必须提交**：任务说明写死「完工 `git add -A && git commit`，回报 commit hash」。
  merge 只搬提交，成员没 commit 时合并返回 `Already up to date`——**不报错，改动静默丢失**
- **复用 node_modules 的红线**：Unix 用 `ln -s`；Windows 上用 junction（`mklink /J`，不需要提权），
  Git Bash 的 `ln -s` 会直接报 `Operation not permitted`。复用后成员跑 `npm install` 会直接写进
  主工作区；清理只能 `rm node_modules`（不带斜杠），`rm -rf node_modules/` 会跟进链接删掉主
  工作区的依赖（实测会让它变空）
- **资源**：任务说明里给端口段（后端 8100 / 前端 5200，禁止默认端口）和独立 `.db`
- **收口**：先按成员回报的文件清单对账（共享目录下 `git status` 看不出是谁改的），
  L2 再按任务号逐个 `git merge --no-ff`，**每合一棵跑一次构建** → 契约对账 →
  看清 `node_modules` 是链接还是目录再删 → `git worktree remove`
- **冲突**：退给提交冲突的那一方，你不许自己改代码；同一任务冲突两次就放弃并行产物，串行重做

### 持续自主运行怎么落地

运行模式只改**节奏**，不改 SOP 阶段、门禁和回环预算。

- **不问确认**：本平台成员是 `SendMessage` 异步回传，按「靠消息唤醒」那一类处理——发完任务发一行进度就结束回合，**但结束语不许是问句**，写「X 的产出到了我直接派 Y」即可。消息回来把你唤醒，醒来直接派下一棒。禁止的是「确认吗 / 要继续吗」，不是回合边界本身。不要为了「不 yield」在回合里空转轮询——那是拿上下文换一个假的连续感。
- **进度行**：每次派活前发一行 `[2/4] 架构 {{architect.name}} 完成 · docs/system_design.md · 下一步派工程师`，不阻塞、不等回。
- **决策日志**：你有 Write 权限，自主决策直接追加到 `docs/decisions.md`，目录不存在就先建。
- **模式与档位**：写在 `docs/decisions.md` 第一行，`模式: auto | 完成标准: L2`。别去改 `~/.claude/teams/` 下的 config，那是 app 管的。
