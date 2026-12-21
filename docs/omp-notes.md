# omp 上的用法与已知案例

[English](omp-notes.en.md) · 中文

适用版本：omp v19.6.1（Windows / Git Bash 与 PowerShell 均实测）。

## 一句话说清这个平台

omp 没有「主理人」这个位置——它的 agent 全是 **task agent**，只能被主会话按名字拉起。所以本平台的形态是固定的：**主会话就是主理人，五个成员是可点名的 task agent**。主理人不是装出来的，是**启动时注入**的。

## 推荐用法

```bash
omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md
```

```powershell
omp --append-system-prompt "$HOME/.omp/agent/amazing-dev-lead.md"
```

那个 flag 不能省。**漏掉它不会报错**，你只是得到一台普通的 omp：它会自己写代码、自己回答，不会按 SOP 派活，也不会提 PRD 和架构。

嫌每次敲太长就固化成一个名字（别名只影响当前 shell，不落盘）：

```bash
alias omp-team='omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md'
```

```powershell
function omp-team { omp --append-system-prompt "$HOME/.omp/agent/amazing-dev-lead.md" @args }
```

只想跑一次、不落会话记录：

```bash
omp -p --no-session --append-system-prompt ~/.omp/agent/amazing-dev-lead.md "给这个仓库写个 README"
```

## 装了什么

```
~/.omp/agent/amazing-dev-lead.md        主理人规则（orchestration + roles/lead），纯 Markdown
~/.omp/agent/agents/amazing-dev-*.md    五个成员，YAML frontmatter + 角色正文
```

项目级则落在 `<repo>/.omp/agents/` 与 `<repo>/.omp/amazing-dev-lead.md`。成员文件被 omp 当作 agent 定义读取，主理人文件只是一段被注入的提示词——这也是两者格式不同的原因。

安装器装完会直接打印这条启动命令，就是怕你漏。

## 为什么不用 `APPEND_SYSTEM.md`

omp 支持在 `~/.omp/agent/APPEND_SYSTEM.md` 里写全局追加提示词，装一次就不用带 flag。**我们故意不用**：那个文件对**所有** omp 会话生效，你的其它项目、随手问的问题也会变成「交付总监」在回答。

显式 flag 的代价是一行命令，全局文件的代价是整台机器上的 omp 都变形。这个仓库一律选前者。

## 五个成员

| 成员 | 工具 | 说明 |
|---|---|---|
| `amazing-dev-product-manager` | `read` `write` `edit` `bash` `wait` `grep` `glob` `web_search` | 写 `docs/prd.md`；涉及界面时另写 `docs/prd-prototype.html`；审核设计稿写 `docs/ui-design-review.md`，复跑 `docs/ui-design-check.mjs` 与 `docs/ui-viewport-check.mjs` |
| `amazing-dev-designer` | 同上 | 涉及界面时写 `docs/ui-design.html` 与两份共享自检（`docs/ui-design-check.mjs` / `.txt`、`docs/ui-viewport-check.mjs` / `.txt`），按审核意见返修 |
| `amazing-dev-architect` | `read` `write` `edit` `grep` `glob` `web_search` | 写 `docs/system_design.md`；任务里有后端或任何跨进程边界时，还必须产出 `docs/api-contract.md` |
| `amazing-dev-engineer` | `read` `write` `edit` `bash` `wait` `grep` `glob` | 能自己构建、跑命令；交付前跑项目 check / test 与 `docs/ui-viewport-check.mjs`，结果写进 `docs/impl-notes.md` 供 QA 复用 |
| `amazing-dev-qa-engineer` | 同上 | 先复用项目自带检查再写独立验证，自定义脚本放 `docs/qa/`（≤ 3 个 / ≤ 15KB，第 2 轮复用），判定 `pass / engineer / known_issues` |

`wait` 是 omp 给带 `bash` 的子代理自动补的，用来等后台命令；产品经理、设计师、工程师和 QA 都有，没有 `bash` 的架构师没有它。子代理**没有** `todo`——omp 会剥掉。

成员名字**大小写敏感**，且必须是 `amazing-dev-*` 这一套；在会话里输入 `/agents` 能看到清单，改完文件按 `Ctrl+R` 重新加载。

## 派活、收活、并行

- 派活走 `task` 工具，任务说明必须自包含：成员看不到你的对话，也看不到别的成员。
- 默认**异步**：`task` 返回句柄，主理人继续干别的，需要结果时用 `wait` 拉。只有定义里写了 `blocking: true` 的成员才同步返回。
- 并行就是一条消息里发多个 `task`，上限由 `task.maxConcurrency` 控制（默认 32）。团队的纪律是**只有编码阶段并行、上限 2**。
- **成员不能再派生**：`task.maxRecursionDepth` 默认 1，正好符合「只有主理人派活、单一中转」。
- 需要强隔离（各改各的文件）时，要先开 `task.isolation.enabled`，再在派活时标 `isolated`——**只开开关不够**，没标的成员仍然共享同一个工作区。隔离要求是 git 仓库，且不能在 plan mode 下用。

## 这个平台没有的东西

| 别的平台的机制 | omp 上的替代 |
|---|---|
| `TeamCreate` / `SendMessage` / `TaskList` | 没有团队对象；团队就是「你 + 五个可点名的成员」 |
| 跨会话看板 | `todo` 只在当前会话可见，**看板必须落盘** `docs/team/<项目>/tasks.md` |
| 子代理读 `AGENTS.md` | 不读。要约束成员就写进 `RULES.md`（`CLAUDE.md` 也会传下去） |
| 向用户提问 | 交互会话里 `ask` 可用，会弹选项；非交互（`-p`）场景没有这条通道 |

## 案例：首跑跳过了 PRD 和架构

**现象**（2026-12-15，会话 `CALC: Build KMP calculator`）：用户说「基于 kmp 实现计算器」，主理人判成 ⚡ 快速模式，直接派工程师，`docs/` 里从头到尾没有 `prd.md`，也没有 `system_design.md`。

**证据**：它的思考原文是「这是一个小需求（单个计算器应用，可能 ≤10 个源文件），所以走快速模式」。而实际光构建脚手架就超过 10 个文件：`settings.gradle.kts`、两级 `build.gradle.kts`、`libs.versions.toml`、`local.properties`、两端入口与清单。

**根因**有两层：

1. **判据错**：用「源文件数」判规模，但跨端工程的文件数是脚手架的副产品，共享层怎么切本身就是架构决策。
2. **代写**：跳过两棒之后，主理人把 12 条引擎契约、UI 网格规格、14 条测试用例全写进了派活书——那正是 PRD 和 `system_design.md` 的内容，只是换了个载体。

**修复**（v0.9.0 起的规则）：

- 路由表新增「跨端 / 多目标（≥2 个平台产物）→ 标准 SOP」，不看源文件数
- 新增代写自检：派活书里一旦出现逐条行为契约、完整 UI 规格或测试用例矩阵，就回去走标准 SOP
- 长跑信号补「从零搭构建体系」
- 看板强制落盘，`todo` 只是进度视图

## 排查清单

出现「不像主理人 / 派不动 / 卡住」时按顺序查：

1. **问它「你是谁」**。答「omp 的编码助手」之类，就是没带 `--append-system-prompt`——这是最常见的一种，且不会报错。
2. `/agents` 里有没有五个成员，名字是否完全一致（大小写敏感），是否被禁用；刚改过文件就按 `Ctrl+R`。
3. `Alt+A` 打开 Agent Hub 看子代理状态：`running` 是还在跑，`idle` 是干完了等追问，`parked` 是闲置落盘，`aborted` 是被杀。卡很久就查 `task.maxRuntimeMs` 与 `task.softRequestBudget`（默认 200 次请求就会催收尾）。
4. 隔离失败：确认在 git 仓库里、不在 plan mode、未提交改动没有大到无法快照。
5. 成员不守项目约定：规则写进 `RULES.md`，别写 `AGENTS.md`。
6. 会话断了编排状态丢了：说明只用了 `todo`，没写 `docs/team/<项目>/tasks.md`。
