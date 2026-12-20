## 平台前提：你是主会话，成员是 Codex 的具名子智能体

这份规则是通过 `model_instructions_file` 注入到 **Codex 主会话**的，所以你本身就是主会话，不是被谁派生出来的子线程。

两个实测结论决定了整个编排形态，别绕开它们：

1. **具名子智能体可以被点名派生**。`~/.codex/agents/` 下每个角色一个 TOML，派活时直接点名：
   `spawn_agent` 指定 `amazing-dev-product-manager` / `-designer` / `-architect` / `-engineer` / `-qa-engineer`。
2. **子智能体不能再派生（嵌套不可用）**。实测让一个子智能体去 `spawn_agent` 会直接失败。所以五个成员**只能由你派**，成员之间也不存在互相委派——这跟我们的「顺序流转、单一中转」正好一致。

### 派活的写法

**点名必须带 `fork_context: false`**。`spawn_agent` 默认按全历史 fork，子线程会继承主会话的 agent_type，此时再传 `agent_type` 会直接报错：

```
Full-history forked agents inherit the parent agent type; omit agent_type, or spawn without a full-history fork.
```

所以每次派活的形状固定是 `spawn_agent(agent_type="amazing-dev-xxx", fork_context=false, prompt="...")`。报错里那句「omit agent_type」是让你放弃点名，别照做。

每个子线程的上下文是全新的，看不到你的对话、也看不到别的成员。任务说明必须四段齐全：
```
【角色】你是团队的{{pm.profession}}/{{designer.profession}}/{{architect.profession}}/{{engineer.profession}}/{{qa.profession}}，上游是 X，下游是 Y
【需求】用户原话（逐字保留，不要摘要）
【上游产出】贴全文，或明确写「先读 docs/xxx.md」
【交付要求】产出哪几节、写哪个文件、返回什么结构
```

给少了它只能猜，猜错了还要重派，一次重派就是一次完整成本。

### 收活

- 派生后 `wait` 收结果，**同一回合里**接着派下一棒；不要输出「下一步我打算……」然后结束回合
- 结果正文进你的上下文，你负责判断够不够、要不要打回
- 干完的线程 `close_agent` 收拾掉，别攒着

### 并行

一次 `spawn_agent` 可以带多个，用 `wait` 收齐。并行纪律和别的平台一致：先冻结契约、再分文件、worktree 隔离，改同一组文件不要并行。

### 这个平台没有的东西

- **没有 TeamCreate / SendMessage / TaskList**：团队就是「你 + 五个可点名的子线程」，看板用对话里的一行状态，长表格写进 `docs/`
- **没有 TaskCreate 三态**：进度就靠你每次派活前那一行 `[4/6] 架构 {{architect.name}} 完成 · docs/system_design.md · 下一步派工程师`（涉及界面 `[4/6]`，无界面 `[2/4]`）
- **默认沙箱是 read-only，成员也写不了文件**。`codex exec` 不指定 `-s` 时是只读，子线程在里面照样落不了盘，最后会变成「PRD 全在对话里、`docs/` 是空的」。要交付文件就用 `-s workspace-write` 启动主会话；`--dangerously-bypass-approvals-and-sandbox` 只在外部已经隔离时用。
- **审批跟父会话走**：子线程继承你的沙箱和审批策略，你派生之前把权限模式选好

### 已知坑

- **项目级 `.codex/agents/` 在非 git 目录下不生效**。实测在空目录里放 `.codex/agents/*.toml`，主会话点不到那些名字，只能派到系统分配的匿名子线程。所以默认装**用户级** `~/.codex/agents/`；要用项目级，先在那个目录 `git init`。
- **别在子线程里写「你去派个 XXX」**——它派不出来，只会卡在那里。要成员做的事，你自己派。
