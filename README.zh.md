# 惊奇开发团队 · Amazing Dev Team

[English](README.md) · 中文

> 一支装进 coding agent 的软件开发团队：一个 agent team，六个角色，一条 SOP。

**卖点是「团队」，不是一堆提示词模板。** 主理人负责调度，产品经理写 PRD，设计师把低保真原型做成高保真设计稿，产品经理审核通过后架构师拆解任务，工程师写码，QA 做验收——整条 SOP（**需求 → PRD → 高保真设计 → 设计审核 → 架构 → 编码 → 测试**，设计与审核只在涉及界面时介入）里每个角色都有明确的落盘产物和验收条件，模型再会演也交不出假的测试报告。同一支团队可以装进 CodeBuddy、Claude Code、opencode、Codex、omp、WorkBuddy 六个平台，成员称呼还能整套换掉：想要正经的就用「直白」，想要好玩的就用「武侠」或「水浒」，想要模型最听话的就用「传奇」。

```
┌──────────────────────────────────────────────────────────────┐
│  roles/         六份角色方法论，与平台和名字都无关           │
│  personas/      七套命名体系，只换名字不换职责               │
│  adapters/      六平台适配层，只写真正不同的那部分           │
│  bin/install.sh 渲染器：persona × platform → agent 文件      │
└──────────────────────────────────────────────────────────────┘
```

## 七套命名体系

| 体系 | 主理人 | 产品经理 | 设计师 | 架构师 | 工程师 | QA |
|------|--------|----------|-----------|--------|--------|-----|
| `plain` 直白 | 交付总监 | 产品经理 | 设计师 | 架构师 | 工程师 | 测试工程师 |
| `wuxia` 武侠 **(默认)** | 乔峰 | 黄蓉 | 阿朱 | 张三丰 | 郭靖 | 扫地僧 |
| `legend` 传奇 | 比尔·盖茨 | 史蒂夫·乔布斯 | 苏珊·凯尔 | 约翰·冯·诺依曼 | 林纳斯·托瓦兹 | 艾伦·图灵 |
| `sanguo` 三国 | 刘备 | 诸葛亮 | 貂蝉 | 周瑜 | 赵云 | 华佗 |
| `shuihu` 水浒 | 宋江 | 燕青 | 扈三娘 | 吴用 | 林冲 | 鲁智深 |
| `xiyou` 西游 | 唐僧 | 观音菩萨 | 嫦娥 | 如来佛祖 | 孙悟空 | 谛听 |
| `honglou` 红楼 | 贾母 | 王熙凤 | 薛宝钗 | 探春 | 晴雯 | 宝玉 |

每个角色的花名都不是随手配的，`personas/*.yml` 里写了「为什么是他」：

- **乔峰** 每一掌都夯到底，所以管交付：一掌一个节点，不留半成品
- **扫地僧** 扫了四十年地，一眼点破两位高手的暗伤，所以管 QA
- **比尔·盖茨** 早就不写代码了，只问「值不值得做、来不来得及」，所以管交付
- **约翰·冯·诺依曼** 把计算机拆成五部分，八十年后所有人还在这个骨架里填东西，所以管架构
- **林纳斯·托瓦兹** 说「空谈无益，把代码拿来」，交能跑的东西才算数，所以管实现
- **艾伦·图灵** 认定系统行不行只能看外部行为、不听它内部怎么解释，所以管黑盒验收
- **华佗** 先望闻问切再动刀，刮骨疗毒不伤手臂，所以管 QA——顺便，他的《青囊书》被烧了，这就是测试用例不落盘的下场
- **宝玉** 不读正经书，却第一个察觉谁的诗是代笔、谁在说场面话，所以也管得了 QA
- **谛听** 伏地一听就知道谁是真悟空，所以负责分辨「代码错」还是「测试错」
- **阿朱** 易容术差一分都不像，所以管高保真设计：配色、间距、状态都要对得上 PRD 和原型
- **苏珊·凯尔** 给初代 Macintosh 画了 Happy Mac、垃圾桶和 Command 键的「⌘」，说「好图标像路标，不像插画」，所以管高保真设计

**推荐 `legend`**：这六位在中文技术圈大多叫得上名字，而且每人的成名事由天然对应岗位，模型对这些人物有先验，角色行为最稳。`plain` 最保险，`wuxia` / `sanguo` / `shuihu` / `xiyou` / `honglou` 最好玩。安装器默认用 **`wuxia`**；想要职位原名就加 `-P plain`。

## 口头禅

每个人物都配了一句口头禅，渲染后写在角色正文的开头，像这样：

```markdown
> 「孤之有孔明，犹鱼之有水也。」
>
> —— 刘备 的口头禅

开场、卡壳、收尾各用一次即可。**不要每段都念**——口头禅是给自己提气的，不是让用户看你背台词。
```

几个例子：

| 体系 | 角色 | 口头禅 |
|---|---|---|
| 三国 | 周瑜（架构师） | 万事俱备，只欠东风。 |
| 三国 | 华佗（QA） | 先看症候，再下方子。 |
| 武侠 | 郭靖（工程师） | 我嘴笨，做给你看。 |
| 武侠 | 扫地僧（QA） | 施主，你身上有三处暗伤。 |
| 西游 | 唐僧（主理人） | 贫僧从东土大唐而来，去往西天取经。 |
| 传奇 | 盖茨（主理人） | 人们总是高估两年能做成的事。 |
| 传奇 | 乔布斯（产品） | 专注不是说要做什么，而是不做什么。 |
| 武侠 | 阿朱（设计师） | 易容之道，差一分都不像。 |
| 传奇 | 苏珊·凯尔（设计师） | 好图标像路标，不像插画。 |
| 传奇 | 林纳斯（工程师） | 说得好听没用，把代码拿来。 |
| 红楼 | 贾母（主理人） | 不必细说，我自有道理。 |

设计上有三条约束，都是为了让口头禅**增味而不添乱**：

1. **只放在正文开头，不塞进 frontmatter 的 description**——`/agents` 列表里那一行本来就长，再塞句话会把职能描述挤没
2. **紧跟着写「不要每段都念」**——否则模型会把它当格式要求，每段都来一句，技术输出立刻变相声
3. **`catchphrase` 是必填项**，安装脚本会在渲染前检查，缺一个就报错退出，避免出现空的 `> 「」`

过半的口头禅是人物原话（乔峰的「大丈夫行事，光明磊落」、乔布斯的「专注是说不」、诸葛亮的「未出茅庐先定三分」），少数是按其人设提炼的（宋江的「小可宋江，全凭兄弟们抬举」）。讲究的是**一听就知道这人是谁**。

### 注意：`note` 不参与渲染

`personas/*.yml` 里那个讲「为什么是他」的 `note` 字段，**只给人看，不进 agent 文件**。渲染器只消费 `name` / `profession` / `catchphrase` 三项。

所以：想让模型改变行为，改 `roles/`（方法论）或 `catchphrase`（语气）；改 `note` 只影响读文档的人。

### 人设的副作用

人物越鲜明，模型越容易连**缺点**一起学走。已知的三个：

| 人物 | 岗位 | 风险 | 现有约束 |
|---|---|---|---|
| 乔布斯 | 产品 | 刻薄、否定需求、轻视调研 | 口头禅块后写死「判断需求时还是用你自己的分析」；PRD 必须交代每个需求为什么存在 |
| 林纳斯 | 工程 | 说话冲、看不起「只会开会的人」 | 「代码里不许出现口头禅式的注释」；验收只认能跑的东西 |
| 鲁智深 / 孙悟空 | QA / 工程 | 粗鲁、不服管、越界替人做主 | `collab.md` 开头就写明「不要替主理人编排其他成员」 |

真正兜底的不是提示词里那句「不要靠气势」，而是 **SOP 本身**：每个角色都有明确的落盘产物和验收条件，模型耍个性也交不出假的 `docs/test-report.md`。人设改的是语气，改不了流程。

实际跑下来如果发现某个角色跑偏，先看它的 `catchphrase`——那句话是模型唯一能直接感受到的「态度」入口。

## 六个平台

| 平台 | agent 目录 | 编排范式 | 主理人为什么不会自己写代码 |
|------|-----------|----------|--------------------------|
| CodeBuddy | `~/.codebuddy/agents/` | Team 原语（TeamCreate / Agent / SendMessage / TaskList） | 提示词约束 |
| Claude Code | `~/.claude/agents/` | Team 原语（实验，需 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`） | 提示词约束 |
| opencode | `~/.config/opencode/agents/` | primary + subagent | `permissions` 硬限制 |
| Codex | `~/.codex/agents/`（TOML）+ `~/.codex/amazing-dev-lead.md` | 主会话注入 + 具名子智能体 | 提示词约束 |
| omp | `~/.omp/agent/agents/` + `~/.omp/agent/amazing-dev-lead.md` | 主会话注入 + 具名 task agent | 提示词约束 |
| WorkBuddy | 专家包（`marketplaces/my-experts/plugins/amazing-dev-team/`） | Team 原语（与 CodeBuddy 同内核） | 提示词约束 |

## 安装

```bash
git clone https://github.com/Jayvinz/amazing-dev-agent-team.git
cd amazing-dev-agent-team

./bin/install.sh -p all -P legend        # 装到所有检测到的平台
```

Windows：

```powershell
.\bin\install.ps1 -Platform all -Persona legend
```

`-p all` 会**跳过没装过的平台**（用户级看配置目录是否存在，项目级看项目里有没有对应的平台目录），所以默认值安全。

### 参数

| 参数 | 含义 | 取值 | 默认 |
|------|------|------|------|
| `-p, --platform` | 目标平台 | `codebuddy` `claude` `opencode` `codex` `workbuddy` `omp` `all` | `all` |
| `-P, --persona` | 命名体系 | `plain` `wuxia` `legend` `sanguo` `shuihu` `xiyou` `honglou` | `wuxia` |
| `-s, --scope` | 装到用户级还是项目级 | `user` `project` | `user` |
| `-d, --dir` | 直接指定目标目录 | 任意路径 | — |
| `-n, --dry-run` | 只打印不落盘 | — | — |
| `-u, --uninstall` | 卸载 | — | — |
| `-l, --list` | 列出体系与平台 | — | — |

PowerShell 版对应 `-Platform` `-Persona` `-Scope` `-Dir` `-DryRun` `-Uninstall` `-List`。

### 环境变量

三个同名环境变量可以替代参数，适合写进 CI 或 dotfiles：

```bash
export AST_PERSONA=wuxia
export AST_PLATFORM=claude
./bin/install.sh
```

### 换一套名字

再跑一次就行，会原地覆盖：

```bash
./bin/install.sh -p all -P xiyou
```

### 只装到当前项目

```bash
cd your-project
/path/to/amazing-dev-agent-team/bin/install.sh -p opencode -s project -P shuihu
```

产物落在 `./.opencode/agents/`，跟着仓库走，队内共享，不影响全局。

`-s project` 配 `-p all` 时，**只装当前项目里已经存在的平台目录**，不会把 `.opencode/` 这些塞进一个跟它们无关的仓库。想在全新项目里初始化某个平台，就显式点名：`-p opencode`。

### 卸载

```bash
./bin/install.sh -p all -u
```

WorkBuddy 会连 `plugin.json`、空目录和市场索引条目一起清掉——只删 `agents/*.md` 会留下一个「点进去没有成员」的残破专家。索引每次改动前都留 `.bak.<时间戳>`。

## 怎么用

装完之后不是「一说话就自动组队」，得点名主理人。

| 平台 | 怎么切到主理人 | 主理人的 ID |
|------|---------------|------------|
| CodeBuddy | `/agents` 选，或 `codebuddy --agent amazing-dev-lead` | `amazing-dev-lead` |
| Claude Code | `claude --agent amazing-dev-lead`（整场会话化身主理人） | `amazing-dev-lead` |
| opencode | 底部 agent 选择器，或 `/agents`、`Shift+Tab` | **花名＋职位简称**，如 `乔峰（Lead）` |
| Codex | 启动时注入：`codex -s workspace-write -c 'model_instructions_file="<家目录>/.codex/amazing-dev-lead.md"'` | 没有 ID——主会话本身就是主理人 |
| omp | 启动时注入：`omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md` | 没有 ID——主会话本身就是主理人 |
| WorkBuddy | 左侧「专家」→「惊奇开发团队」，直接开聊（无需点名） | 卡片上的花名，如 `乔峰` |

想固定成默认：
- opencode：`opencode.json` 里加 `"default_agent": "乔峰（Lead）"`（写当前体系的主理人花名＋简称）
- CodeBuddy：项目级 `.codebuddy/settings.json` 里 `{"agent": "amazing-dev-lead"}`
- Claude Code：`~/.claude/settings.json` 里 `{"agent": "amazing-dev-lead"}`

**推荐的 Claude Code 用法**（`/agents` 向导在 v2.1.197 之后已移除，敲它只会打印一段提示）：

```bash
CLAUDE_CODE_FORK_SUBAGENT=0 claude --agent amazing-dev-lead
```

PowerShell 没有 `VAR=x cmd` 这种前缀写法，改成先设环境变量再调用（用完 `Remove-Item Env:CLAUDE_CODE_FORK_SUBAGENT` 撤销，避免污染整个会话）：

```powershell
$env:CLAUDE_CODE_FORK_SUBAGENT = "0"; claude --agent amazing-dev-lead
```

三个要点：`--agent` 让整场会话化身主理人（系统提示被替换，不是把任务委派出去）；`CLAUDE_CODE_FORK_SUBAGENT=0` 让子代理前台同步返回，否则主理人派活拿到的是句柄，它会误以为在等回传而结束回合；**别用 `@agent-amazing-dev-lead` 把主理人派给默认会话**——那会多出一层监工，而且子代理没有向用户提问的通道，「要不要开持续自主运行」这一问永远到不了你手上。踩过的坑记在 [`docs/claude-code-notes.md`](docs/claude-code-notes.md)。

### 两种运行模式：常规 / 持续自主运行

默认是**常规模式**：每完成一个阶段，主理人给出下一步建议，等你回话再往下走。适合需求还在变、你想介入每一步的场景。

复杂或需要长时间连续推进的任务，可以开**持续自主运行**（`auto`）：非严重问题主理人自己拍板并记进 `docs/decisions.md`，阶段之间不停，一路推到约定的完成标准。

| | 常规 `normal` | 自主 `auto` |
|---|---|---|
| 阶段之间 | 停下等确认 | 一行进度后接着派下一棒 |
| 技术细节 | 列选项让你选 | 自己定，写进决策日志 |
| 删文件 / push / 发布 / 装全局依赖 / 缺凭据 | 问 | **照样问** |
| 收工 | 你满意为止 | 达到约定档位才停 |

开的时候会把**完成标准**一起问掉，给三档建议，你也可以直接写自己的验收条目：

- `L1 能跑`：只保证跑得起来、主流程能走通，最快
- `L2 可交付`（默认）：再加主流程自动化测试全绿、已知问题分级写清
- `L3 可上线`：再加异常边界、配置与密钥外置、README 与部署说明、回归脚本

**主理人会主动问要不要开**，但不是每次都问 —— 只在判定为多阶段串行、需求够清楚、或者你之前为非关键问题被打断过好几次的时候提一次。快速模式和小改动它不会来烦你；你要是开口就说了「不用问我」，它会直接开，不再回头问一遍。

**小需求也一样可以开，不必等它来问**：直接说一句「开持续自主运行，推到 L2」就生效——话里带上档位，它不会再回头确认一遍。任务小的时候这是唯一入口，因为它按规则不会为小改动主动提议。

说「停」或「回到常规」随时退回；说「推到可上线」随时改档位，已做的不用重来。

### 并行：默认串行，要举证

并行是**花 token 买墙钟时间**，不是免费的效率。每个并行成员都要独立装载上下文、独立回传、独占一份工作区和端口，收工还要合并。所以默认串行，要并行得说清省下了什么。

**只有编码阶段能并行**，其余阶段（澄清、PRD、架构、QA、汇编）都是单点产出。准入三条全满足才并：

| 准入 | 门槛 |
|---|---|
| 至少两个任务同时够大 | 各 ≥ 8 个源文件或 ≥ 200 行改动（一大一小不算） |
| 彼此零耦合 | 依赖图无箭头，且不改同一批共享文件（类型、路由表、`package.json`、全局样式） |
| 边界已冻结 | 跨端要有 `docs/api-contract.md`；同端要有明确文件归属 |

并联度**上限 2**。真要三路得说明两路为什么不够。

**隔离不是必选项，分三档**，从便宜的开始试：

| 档 | 前提 | 代价 |
|---|---|---|
| **L0 共享目录，不起服务** | 准入已过；没人装依赖 / 跑全量格式化 / 写同一份构建产物；也不用起服务 | 0 |
| **L1 共享目录 + 端口分段** | 同上，但两边都要把服务跑起来 | 分端口、可能各一份 db |
| **L2 worktree** | 有人改 lockfile、跑代码生成或全量格式化、要各自提交历史、不敢赌执行力、任务够大 | 重装依赖 + 合并 + 冲突 |

准入管「能不能并」，隔离档管「并了之后兜不兜得住」——**隔离救不了边界不清**，worktree 隔的是文件系统，隔不开两个人对同一份文件的不同理解。

`node_modules` 不共享是 L2 最贵的一环，通常比建树本身贵得多；依赖没变可以复用主工作区那份：Unix 用 `ln -s`，Windows 用 junction（`mklink /J`，不用提权；Git Bash 的 `ln -s` 会报 `Operation not permitted`），都建不了就走 `npm ci --prefer-offline` 吃包缓存。复用有两个坑：成员在树里跑 `npm install` 会直接写进主工作区；清理时 `rm -rf node_modules/`（结尾带斜杠）会跟进链接把主工作区的依赖删空，只能 `rm node_modules`。

**脏工作区分两种处理**：L2 建树前必须收住——worktree 从 commit 建，未提交改动不会跟过去，所以先问用户收成一个提交（推荐，`reset --soft HEAD~1` 可还原）还是 `stash -u`；绝不用 `checkout .` / `reset --hard` 清理。L0 / L1 不用收住，但派活前要存一份 `git status --porcelain` 基线，否则用户原有的未提交改动会在对账时被当成越界。

**收口**：先按成员回报的文件清单对账（共享目录下 `git status` 看不出是谁改的，所以每人必须报「我改了哪些文件」）；L2 再按任务号逐个 `git merge --no-ff`，**每合一棵跑一次构建** → 契约对账 → 看清 `node_modules` 是链接还是目录再删。注意 L2 的分支上**必须有提交**——`merge` 只搬提交，成员只改工作区不 commit 的话会返回 `Already up to date`，改动是静默丢失的。冲突退给提交方，同一任务冲突两次就放弃并行产物、串行重做。

**平台差异**：opencode 的 shell 是 `ask`，建树会弹一次确认，属预期。

最典型也最值钱的一次并行是前后端：契约冻结后各写一端。为此架构师会多产出一份 `docs/api-contract.md`（端点、字段、错误码、鉴权、数据模型 + 版本），冻结后双方只读，改要经主理人升版。

### Codex 走注入，成员靠 TOML 点名

其余平台的「主理人」是一个 agent 文件；Codex 没有这个位置，所以主理人是**一段注入主会话的指令**：

```
~/.codex/amazing-dev-lead.md           主理人规则（orchestration + roles/lead）
~/.codex/agents/amazing-dev-*.toml     五个成员，name / description / developer_instructions
```

用法是一次性注入，不改你的全局配置：

```bash
codex -s workspace-write -c 'model_instructions_file="$HOME/.codex/amazing-dev-lead.md"'
```

五个和别的平台不一样的地方：

1. **成员是 TOML，不是 md**。Codex 的子智能体定义是 TOML，正文放在 `developer_instructions = '''...'''` 里（安装器负责包这一层，`roles/` 里不写 TOML 语法）。
2. **子智能体不能再派子智能体**（实测嵌套派生直接失败）。所以五个成员只能由主会话派，成员之间不存在互相委派——正好和「顺序流转、单一中转」一致。
3. **点名要带 `fork_context: false`**。`spawn_agent` 默认按全历史 fork，子线程会继承主会话的 agent_type，这时再指定 `agent_type` 直接报错 `Full-history forked agents inherit the parent agent type`。
4. **默认沙箱是 read-only**，不加 `-s workspace-write` 的话成员也写不了文件，最后 `docs/` 会是空的。
5. **项目级 `.codex/agents/` 在非 git 目录下不生效**。实测空目录里放 TOML，主会话点不到那些名字，只能派到匿名子线程。默认装用户级；要用项目级，先在那个目录 `git init`。

### omp 和 Codex 同构，但成员自己有 shell

omp 也没有「主理人」这个位置——它的 agent 全是 task agent，只能被主会话按名字拉起。所以主理人同样靠注入：

```
~/.omp/agent/amazing-dev-lead.md        主理人规则（orchestration + roles/lead）
~/.omp/agent/agents/amazing-dev-*.md    五个成员，YAML frontmatter + 角色正文
```

```bash
omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md
```

三处和 Codex 不一样：

1. **成员有 `bash`**。工程师和 QA 用它构建、跑测试；设计师和产品经理用它跑共享的设计自检脚本 `docs/ui-design-check.mjs` 与 `docs/ui-viewport-check.mjs`（交付自检、复审、check 复跑同一份），不用把命令交回给主理人代执行。
2. **嵌套派生默认关闭**（`task.maxRecursionDepth=1`），「只有主理人能派活」这条不需要额外配置就成立。
3. **子代理收不到 `AGENTS.md`**。官方文档写得很直白：子代理拿到 `RULES.md` 和 `CLAUDE.md`，不拿 `AGENTS.md`。项目约定要约束成员，就写进 `RULES.md`。

装完安装脚本会打印确切的启动命令：漏掉 `--append-system-prompt`，你得到的是一个普通 coding assistant，不是主理人，而且它不会报错。

完整用法、为什么不用全局 `APPEND_SYSTEM.md`、首跑跳过 PRD 的真实案例与排查清单：[omp 用法与已知案例](docs/omp-notes.md)。

### WorkBuddy 是专家包，而且必须在指定目录

其余平台装完是一堆 `.md` 落在 `agents/` 里。WorkBuddy 只认**专家包**，而且**必须**放在 `marketplaces/my-experts/plugins/` 下——放别处它扫不到，市场索引里写了也没用（这是 app 的硬规则，不是我们的选择）。

`-p workbuddy` 生成完整包：

```
~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/
├── .codebuddy-plugin/plugin.json   团队清单
├── settings.json                   指定默认 agent（team 类型必需）
├── agents/*.md                     六份角色定义
├── avatars/*.png                   团队 + 六个职位的图标（体系无关）
└── README.md                       专家详情里展示
```

安装步骤、三条自检命令、app 什么时候重扫（以及怎么强制）、第一次对话怎么开：[WorkBuddy 专家团：安装与初始化](docs/workbuddy-setup.md)。

展示分两层，这也是花名体系的落点：

| 层 | 字段 | 显示成 |
|---|---|---|
| 团队卡片 | `displayName` + `profession` | 惊奇开发团队 |
| 成员卡片 | `members[].displayName` | 乔峰 |
| 成员卡片 | `members[].profession` | 交付总监（Lead）/ 产品经理（PM）/ … |

注意团队的 `profession` 必须等于 `displayName`（都是团队名），这是 team 类型的校验规则；岗位只出现在成员上。

### 头像：图标打底，主理人按体系换人像

专家团规范建议 Team 型配 N+1 张头像（团队 + 每个成员），但它不是硬校验——`validate_expert.py` 只查顶层 `avatar`，成员缺图不报错，app 会回落默认图。也就是说"不配也能用，配了才像个团队"。

七套体系 × 七张图 = 49 张肖像，维护不起，所以这里分两层：

| 层 | 文件 | 是否随体系变 |
|---|---|---|
| 团队卡 + 六个职位 | `adapters/workbuddy/avatars/*.png` | 不变。七个图标：团队枢纽、编排树、PRD 文档、设计笔尖、分层架构、齿轮、放大镜验收 |
| 主理人 | `adapters/workbuddy/avatars/<persona>/amazing-dev-lead.png` | 变。武侠乔峰、传奇盖茨、三国刘备、水浒宋江、西游唐僧、红楼贾母 |

安装时先拷七个图标，再看有没有 `avatars/<persona>/`，有就**按文件名覆盖**。`plain` 那套本来就没有人物，直接用「交付总监」图标——这也证明了覆盖是可选的。

想给某套体系补齐剩下五张（往后大概会做）：把 `<agent-id>.png` 丢进 `avatars/<persona>/` 就行，**不用改代码**，没补的那几张自动落回图标。图标本身可重画：`python bin/make-avatar-icons.py`（PIL 4 倍超采样，不需要 SVG 工具链）。尺寸一律 512×512、单张 ≤500KB。

主理人肖像是 AI 生成的插画，生成器会在右下角叠角标、偶尔在背景留下装饰杂线；`bin/fix-avatar-artifacts.py` 用扩散修补清掉这些（幂等，可重复运行，不依赖 OpenCV）。换成自己的照片或插图时不用跑这一步。

头像不参与模板渲染（不是 `{{...}}` 占位符），所以七套体系共用同一份 `plugin.json`。

**主理人的头衔里带花名**，比如「乔峰 · 交付总监（Lead）」。对话头部取的是 `profession ?? displayName`（只有一个标签），花名只在 `displayName` 里就显示不出来；而成员任务行是两个标签独立渲染，本来就都有。两个界面没法同时干净，所以这里默认「头部能看到人」，代价是成员行会重复一次花名。不想要就在 `adapters/workbuddy/meta.env` 里把 `LEAD_TITLE_WITH_NAME` 改成 `0`。`plain` 那套花名本身就是职位，脚本判前缀，不会拼成「交付总监 · 交付总监（Lead）」。改完只对**新会话**生效。

装完**重启 WorkBuddy**——它只在启动时扫描专家市场。重启后左侧「专家」里就是「惊奇开发团队」，点进去直接派活，不用像其他平台那样点名主理人。

安装脚本会同时注册 `marketplace.json`（文件不存在时按 app 的格式新建），改动前留 `.bak.<时间戳>`。

这一块踩过的坑单独记了一份：[WorkBuddy 专家包踩坑记录](docs/workbuddy-pitfalls.md)。核心一句：**包必须放 `my-experts` 而不是 `experts`，而且索引里必须有条目——app 只按索引枚举，不遍历目录。** 界面空白时先看 `daemon.log` 里 `[CustomExpertRepo] scanCustomExperts` 那行的三个数字，比乱改快得多。

四条边界：

- **只有用户级**，没有项目级。`-s project` 直接报错，`-p all -s project` 跳过它，不会把文件撒进项目根。
- **包必须自洽**：`plugin.json` 的 `agents[]`、`settings.json` 的 `agent`、主理人 MD 的 `name` 三者必须一致，否则 app 加载不出来。脚本生成时天然一致，手改时别只改一处。
- **重启才生效**，没有热加载。
- **脚本不写 `installed_plugins.json`**。那个文件一旦写坏会影响**所有**插件的加载；自定义专家走的是市场扫描这条路径，不需要它。

### opencode 上六个角色都用「花名＋职位简称」

其余三个平台，六个角色都是 `amazing-dev-*` 这样的英文 ID。**opencode 例外**：它没有独立的显示名字段，界面上显示的就是 agent 名，而 agent 名同时就是 ID。

英文 ID 在图形界面里很难看——底部选择器显示 `amazing-dev-lead`，Subagents 面板显示 `amazing-dev-engineer: 修复首页无数据`，既不像人名也看不出是谁。

只写花名也不够：`乔峰` 是谁、干什么的，第一次用的人不知道。所以 opencode 适配层把 `name` 写成「花名＋职位简称」：

```
底部 agent 选择器：乔峰（Lead）
Subagents 面板：郭靖（Eng）: 修复首页无数据
```

六个简称：`Lead` 主理人 / `PM` 产品经理 / `Design` 设计师 / `Arch` 架构师 / `Eng` 工程师 / `QA` 测试。

代价是命令也得用完整字符串（全角括号，bash 里不需要引号）：

```bash
opencode run --agent 乔峰（Lead） "写个贪吃蛇"      # 不是 --agent amazing-dev-lead
```

三个后果，知道一下：
- 换体系后 ID 跟着变（`乔峰` → `林纳斯`），旧命令失效，重装即可
- `default_agent` 也要写花名，且换体系后要同步改
- 只有 opencode 是这样，另外三个平台仍是 `amazing-dev-*`

其余五个成员（`amazing-dev-product-manager` / `-designer` / `-architect` / `-engineer` / `-qa-engineer`）不用手动点名，主理人会派。

五个成员的显示名是「**岗位 + 人名 + 身份**」，所以 `/agents` 列表里一眼能看出谁干什么，不用记 ID：

```
惊奇开发团队 · 主理人（比尔·盖茨｜微软创始人）
惊奇开发团队 · 产品经理（史蒂夫·乔布斯｜苹果的产品定义者）
惊奇开发团队 · 设计师（苏珊·凯尔｜图标设计师）
惊奇开发团队 · 架构师（约翰·冯·诺依曼｜冯·诺依曼体系结构）
惊奇开发团队 · 工程师（林纳斯·托瓦兹｜Linux 与 Git 的作者）
惊奇开发团队 · 测试工程师（艾伦·图灵｜图灵测试的提出者）
```

换一套体系，岗位名不变，括号里的人变。

然后正常提需求。主理人会先判断走哪条路径：

```
「写个贪吃蛇」          → 快速模式：工程师 + QA，两步
「这个登录有问题」       → BugFix：工程师修 + QA 回归
「做个带登录的任务管理」 → 标准 SOP：PRD → 高保真设计 → 设计审核 → 架构 → 编码 → 测试
「只要架构评审」         → 部分工作流：只派架构师
```

**宁选快速模式**是写进提示词的：大多数需求都不该走完整 SOP。

### 涉及界面：低保真原型 → 高保真设计稿 → 产品经理审核

走标准 SOP 且需求包含用户可见的界面（Web 页面、管理后台、移动端 / H5、桌面端、小程序）时，产品经理除了 `docs/prd.md` 还会产出 `docs/prd-prototype.html`——单文件、零依赖、双击就能在浏览器打开的**低保真线框图**：

- 每个 P0 界面至少一屏，多界面用页签切换，每屏标注对应的需求编号
- 页签用纯 HTML/CSS 切换（不依赖 JS），每屏附交互说明；弹窗、表单校验等可点演示是加分项
- 灰阶占位，不做高保真视觉；只放 `docs/`，不进 `src/`，工程师只把它当参照
- 纯 CLI、库、后端接口类需求不做原型，PRD 里会明确写「本次需求不涉及 GUI」

原型交付前，产品经理还要做一遍**一致性自检**：来源数量与命名、事实归属（哪些端支持什么能力）、页头 CTA 主次等口径在 `prd.md`、`prd-prototype.html` 与相关事实文档里必须一致；判不了的冲突列进「待确认问题」，主理人抽查后才派设计师。

原型之后还有两棒：

1. **设计师**把低保真原型做成高保真 HTML 设计稿 `docs/ui-design.html`（默认范围是 P0 屏 + 关键状态 + 一页设计规范，目标 ≤ 1,500 行）：完整配色、字体层级、间距、圆角阴影、组件状态、响应式、可访问性，单文件零依赖、不靠 JS 切屏。交付前落盘两份共享自检脚本并运行：`docs/ui-design-check.mjs` → `docs/ui-design-check.txt`（标题层级、内部引用、对比度 AA、无 JS 切屏、零外部请求），`docs/ui-viewport-check.mjs` → `docs/ui-viewport-check.txt`（320 / 360 / 390 / 768 / 1024 / 1440 六档横向溢出、页头 CTA 可见性、逐屏标题；借本机 Chrome / Edge CDP，零 npm 依赖）
2. **产品经理**以 PRD 与原型为基准审核，产出 `docs/ui-design-review.md`：`REVIEW: PASS` 才算终稿；`REVIEW: CHANGES` 只列可验收的阻塞项（P2 建议单列「不阻塞本轮」、不计轮次），返修最多 2 轮。复审只在原 review 末尾追加增量结论、复跑同一份自检脚本。根因在 PRD / 原型自身的阻塞项标 `[上游]`，主理人先让产品经理改齐上游并出合并改动清单，再一次性派设计师返修。**没过审的设计稿不是终稿，不能进入架构和编码**

架构师按终稿设计稿划分页面与组件任务，工程师按终稿还原视觉与交互，QA 把终稿当作 P0 界面的验收基线；设计稿 / 原型与 PRD 冲突时以 PRD 为准。缺原型的 GUI 需求视为 PRD 未完成，缺终稿或审核未通过则卡在设计审核门禁，主理人会打回对应成员。带多个界面或路由的纯前端应用（如登录 + 列表 + 统计）也走标准 SOP，同样有这两棒；只有单屏小页面、小游戏这类快速模式需求不产出 PRD 与设计稿，也不适用这条。

### 测试与上下文：别让 QA 成为最慢的一棒

一次会话复盘发现，QA 两轮主动耗时 74 分钟、其中 89% 在等模型，连同等工程师返修共 91 分钟——单步上下文越大越慢（300k 以上单步常到 20–60 秒），而 QA 自己重写了项目已覆盖的检查、脚本用完即删、第 2 轮又带着第 1 轮全部历史重建。现在的规则把这条链压短：

- **工程师先跑**：交付前跑项目 `check` / `test` 与 `docs/ui-viewport-check.mjs`，命令与结果写进 `docs/impl-notes.md`；响应式溢出这类布局问题不再等 QA 第一次用浏览器量
- **QA 先复用再独立**：先跑一次项目自带检查并记录；只对未覆盖的风险（视口几何、HTTP 边界、配置突变、关键交互）写独立验证，自定义脚本放 `docs/qa/`，每轮 ≤ 3 个 / ≤ 15KB，第 2 轮只做 diff 更新、不重建整套 harness
- **第 2 轮回归新开会话**：主理人只给 ≤ 50 行交接摘要（改动文件、需回归的 Bug 编号、`docs/qa/` 脚本路径、验收条目），不续聊第 1 轮会话
- **预算写死**：QA 第 1 轮 ≤ 60 步 / ≤ 20 分钟 / Bash ≤ 40 次，第 2 轮 ≤ 30 步 / ≤ 12 分钟；预算将尽就收尾写「剩余风险」；截图每轮 ≤ 6 张、只截改动屏 / 疑点屏
- **报告与文档有上限**：`docs/test-report.md` ≤ 200 行、第 2 轮只在末尾追加 ≤ 40 行回归记录；PRD ≤ 300 行、`docs/system_design.md` ≤ 800 行；主理人交接包 ≤ 120 行，大文档给路径 + 章节 / 行范围，不贴全文

### 装完不生效？

先分清各平台的路径，这是最容易出错的地方：

| 平台 | 用户级 | 项目级 |
|---|---|---|
| CodeBuddy | `~/.codebuddy/agents/` | `.codebuddy/agents/` |
| Claude Code | `~/.claude/agents/` | `.claude/agents/` |
| opencode | `~/.config/opencode/agents/` | `.opencode/agents/` |
| Codex | `~/.codex/agents/`（TOML）+ `~/.codex/amazing-dev-lead.md` | `.codex/agents/`（需 `git init`） |
| omp | `~/.omp/agent/agents/` + `~/.omp/agent/amazing-dev-lead.md` | `.omp/agents/` + `.omp/amazing-dev-lead.md` |
| WorkBuddy | `~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/`（专家包，必须在 my-experts 下） | 不支持 |

opencode 有两个坑，都遇到过：

**1. 后台服务缓存了 agent 定义。** opencode 把 agent 读进常驻服务，改完文件不重启不生效，表现为「文件里是武侠，跑起来还是三国」。改完体系或换人后执行一次：

```bash
opencode service restart
```

**2. `~/.opencode/agents/` 会覆盖 `~/.config/opencode/agents/`。** 前者是项目级路径 `.opencode/agents` 落在 home 下的形态，优先级更高。如果里面还有同名文件，你改的 `~/.config/opencode/agents/` 就白改了。检查一下：

```bash
ls ~/.opencode/agents/ 2>/dev/null    # 应该为空或不存在
```

有同名 `amazing-dev-*.md` 就移走，再 `opencode service restart`。

## 仓库结构

```
personas/          七套命名体系，只定义名字与职责，不含方法论
  plain.yml
  wuxia.yml
  legend.yml
  sanguo.yml
  shuihu.yml
  xiyou.yml
  honglou.yml
roles/             六份角色方法论，与平台、名字无关
  amazing-dev-lead.md
  amazing-dev-product-manager.md
  amazing-dev-designer.md
  amazing-dev-architect.md
  amazing-dev-engineer.md
  amazing-dev-qa-engineer.md
adapters/          六平台适配层
  codebuddy/  claude/  opencode/  codex/  workbuddy/  omp/
    meta.env         目标目录（user / project）
    frontmatter.txt  六个角色的 frontmatter，### 分节
    orchestration.md 主理人的平台机制段
    collab.md        成员的回传约定
    plugin.json      仅 workbuddy：专家包清单，含成员花名与岗位
bin/
  install.sh       bash 渲染器
  install.ps1      PowerShell 渲染器
tests/
  ui-design-check/    设计稿共享静态检查脚本的回归测试（node tests/ui-design-check/run.mjs）
  ui-viewport-check/  视口几何检查脚本的回归测试（node tests/ui-viewport-check/run.mjs；需要本机 Chrome / Edge）
  install/            安装器（install.sh / install.ps1）端到端冒烟测试（node tests/install/run.mjs）
```

渲染规则：**主理人 = frontmatter + orchestration + roles/lead**，**成员 = frontmatter + roles/x + collab**。人名占位符 `{{lead.name}}` 这类在渲染时替换。

## 加一套命名体系

复制 `personas/plain.yml`，改 `id` 和六个成员的 `name` / `profession` / `note` / `catchphrase`，保存为 `personas/<新id>.yml`，然后 `./bin/install.sh -P <新id>`。不用碰 roles 和 adapters。

`catchphrase` 是必填的——安装脚本渲染前会检查六个成员是否都有，缺一个就报错退出。

## 为什么不是 6 × 7 × 6 = 252 份文件

因为那样第二天就没人敢改了。这里三层各自单一职责：

- 改方法论 → 只动 `roles/`
- 加名字体系 → 只加一个 `personas/*.yml`
- 加平台 → 只加一个 `adapters/<平台>/`

组合靠渲染，不靠复制。

## 文档

- [Claude Code 已知案例与推荐用法](docs/claude-code-notes.md)：`--agent` 与 `@agent-` 两种派法的差别、两个真实失败案例（等不到的回传、被代授权的运行模式），以及四条排查清单（[English](docs/claude-code-notes.en.md)）
- [omp 用法与已知案例](docs/omp-notes.md)：主理人靠 `--append-system-prompt` 注入、五个可点名的 task agent、为什么不用全局 `APPEND_SYSTEM.md`，以及首跑跳过 PRD 的真实案例与排查清单（[English](docs/omp-notes.en.md)）
- [WorkBuddy 专家团：安装与初始化](docs/workbuddy-setup.md)：安装命令与包内结构、三条自检命令、app 重扫时机、第一次对话怎么开、换命名体系与卸载（[English](docs/workbuddy-setup.en.md)）
- [WorkBuddy 专家包踩坑记录](docs/workbuddy-pitfalls.md)：专家中心空白的排查决策树、清单字段的强约束、头像的两层结构。每条都带可直接跑的判据（[English](docs/workbuddy-pitfalls.en.md)）
- [2026-12-12 实现审查](docs/REVIEW-2026-12-12.html)：修掉 6 个实现缺陷，七套体系逐套打分。单页 HTML，A4 可直接打印

## 免责声明

命名体系里的历史人物与虚构角色，仅作为角色标签使用，不代表其本人、家属、原著作者或任何权利方与本项目存在关联、授权或背书。`wuxia` 体系人物出自金庸先生作品，此处仅用于个人工作场景的类比称呼。

## License

MIT
