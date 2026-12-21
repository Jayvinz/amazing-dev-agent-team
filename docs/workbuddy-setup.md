# WorkBuddy 专家团：安装与初始化

[English](workbuddy-setup.en.md) · 中文

这份文档只管「怎么装好、怎么开起来」。装完看不到、装完不生效这类故障，看 [专家包踩坑记录](workbuddy-pitfalls.md)。

WorkBuddy 和别的平台不一样：它不是往 `agents/` 丢几个 `.md` 就完事，而是要求一个**专家包**——清单、设置、头像、六个 agent 文件，外加一条市场索引条目。缺一样，专家中心就是空的。

## 前置条件

| 项 | 要求 |
|---|---|
| WorkBuddy | 桌面版，已能正常打开专家中心 |
| 安装范围 | **只能用户级**。专家包没有项目级落点，`-s project` 会直接报错，这是 app 的规则 |
| Shell | macOS / Linux 用 bash；Windows 用 Git Bash 或 PowerShell 都行 |

## 一、安装

```bash
./bin/install.sh -p workbuddy
```

```powershell
.\bin\install.ps1 -Platform workbuddy
```

默认命名体系是 **武侠**（`wuxia`）。想换一套就加 `-P legend` / `-P plain` 等，七套见 README。

装完会打印落点（路径由 shell 展开，下面统一用 `~` 表示家目录）：

```
[workbuddy] persona=wuxia scope=user -> ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/agents
  wrote .../agents/amazing-dev-lead.md
  wrote .../agents/amazing-dev-product-manager.md
  ...
  wrote .../.codebuddy-plugin/plugin.json
  wrote .../settings.json
  wrote .../avatars/ (7 icons + 1 persona override(s))
  wrote .../README.md
  marketplace: already registered      # 首次安装是 "created my-experts index with amazing-dev-team"
```

### 它到底写了什么

```
~/.workbuddy/plugins/marketplaces/my-experts/
├── .codebuddy-plugin/marketplace.json          ← 市场索引，必须有 amazing-dev-team 这一条
└── plugins/amazing-dev-team/
    ├── .codebuddy-plugin/plugin.json           ← 清单：六个 agent、团队关系、显示名、快捷提示
    ├── settings.json                           ← {"agent": "amazing-dev-lead"}
    ├── agents/                                 ← 主理人 + 五个成员，渲染后的提示词
    ├── avatars/                                ← 团队图 + 六个职位图标，主理人可被体系头像覆盖
    └── README.md                               ← 包内说明，专家详情页会展示
```

两个容易搞错的点，先说在前面：

- **落点必须是 `my-experts`**，不能是 `experts`。后者是官方专家的位置，我们的包没有那套身份字段，放进去会被静默忽略。
- **索引里必须有条目**。app 只遍历 `marketplace.json` 的 `plugins[]`，**不扫目录**。包在、索引没条目，等于没装。

## 二、装完先自检，再去开

三步，全在终端里，不依赖界面：

```bash
# 1. 包内文件应该是这 5 项（-A 必须加，.codebuddy-plugin 是隐藏目录）
ls -A ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/

# 2. 索引里应该有 amazing-dev-team
python -c "import json,os;print([p['name'] for p in json.load(open(os.path.expanduser('~/.workbuddy/plugins/marketplaces/my-experts/.codebuddy-plugin/marketplace.json'),encoding='utf-8'))['plugins']])"

# 3. 三处 ID 必须完全一致
python -c "
import json,os
b=os.path.expanduser('~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team')
pj=json.load(open(os.path.join(b,'.codebuddy-plugin/plugin.json'),encoding='utf-8'))
st=json.load(open(os.path.join(b,'settings.json'),encoding='utf-8'))
print(pj['agentName'],'/',pj['teamInfo']['leadAgent'],'/',st['agent'])"
```

期望：

```
.codebuddy-plugin
README.md
agents
avatars
settings.json
['amazing-dev-team']
amazing-dev-lead / amazing-dev-lead / amazing-dev-lead
```

第 3 步只要有一个不是 `amazing-dev-lead`，界面就会出各种怪事（成员挂不上、点开是空的），去踩坑文档第三节。

## 三、初始化：让 app 认识它

**装完立刻打开专家中心可能还看不到：列表要等 app 下一次扫描。** 重启会立刻触发一次扫描，是最快的办法；不重启也行，app 运行中会周期性重扫（本机实测间隔多在 5–10 分钟）。装的时候不必先退出 app，写完文件等扫描或重启都可以。

扫描完成后确认它真被扫到了：

```bash
grep '\[CustomExpertRepo\].*done' ~/.workbuddy/logs/daemon.log | tail -1
# 期望：scanCustomExperts: done experts=1 hits=1 misses=0
```

三个数字：`experts` 是索引条目数，`hits` 是解析成功的，`misses` 是失败的。不是 `hits=1` 就别去界面里找了，按踩坑文档的决策树查。

然后打开界面：

1. 左侧 **「专家」**（专家中心）
2. 分类 **Engineering** 下找 **惊奇开发团队**
3. 卡片上应该能看到主理人的花名和五个成员
4. **从卡片进入**：已经在进行的其它会话不会自动换角色，要新开一个

### 第一次对话怎么开

卡片上有现成的示例需求（`plugin.json` 里的 `defaultInitPrompt` 与 `quickPrompts`，比如「帮我做一个带登录的任务管理小工具」），可以直接改成你的需求。**把工作区切到你的项目目录再发**，否则产出会落在默认空间里。

三件事决定了第一次对话能不能顺利：

| 做法 | 为什么 |
|---|---|
| 直接说需求，不要问「你能干什么」 | 主理人不开自我介绍模式，第一句就会被当成交付任务 |
| 一次说清范围和约束（语言、平台、要不要测试） | 它靠这句话判工作流，判错后面全错 |
| 长任务先说「要持续自主运行」或等它问 | 标准 SOP 第一轮会问你运行模式，别自己也含糊 |

### 首轮会发生什么

- **标准 SOP**（多模块 / 跨端 / 前后端联动）：主理人先判工作流，再问你运行模式与完成档位（`L1 能跑` / `L2 可交付` / `L3 可上线`），然后依次派产品经理（涉及界面时再派设计师出高保真设计稿、产品经理审核到 `REVIEW: PASS`）、架构师、工程师、QA。
- **快速模式**（单页、小工具）：不强制问模式，直接派工程师 + QA。
- 每个成员干完都会落盘：`docs/prd.md`、`docs/system_design.md`、`docs/impl-notes.md`、`docs/test-report.md`（QA 的自定义验证脚本在 `docs/qa/`，第 2 轮复用），涉及界面的需求另有 `docs/prd-prototype.html`、`docs/ui-design.html`、`docs/ui-design-check.txt`（连带 `docs/ui-design-check.mjs`）、`docs/ui-viewport-check.txt`（连带 `docs/ui-viewport-check.mjs`）与 `docs/ui-design-review.md`，编排状态在 `docs/team/<项目>/tasks.md`。

**验收看文件，不看它说了什么。** 说「已完成」但 `docs/` 是空的，就是没完成。

### 省上下文的几个开关

上下文越长，每一步模型往返越慢（实测 300k 以上单步常到 20–60 秒）。会话起步的固定开销里，MCP / 工具清单 / 技能占了大头，跑纯前端或静态站时：

- 在连接器与技能面板里关掉与当前任务无关的连接器和技能，新会话起步能少几万 tokens
- 把大范围读取交给子代理（子代理起步只有约 3 万 tokens），主会话只收摘要
- 机械验证步骤（批量截图、跑检查）可以换更快的模型或更低的推理档
- 角色侧已内置约束：主理人交接包 ≤ 120 行、QA 第 2 轮新开会话、验证脚本落 `docs/qa/` 复用、报告 ≤ 200 行

### 十分钟最小验证

不想上真项目，可以先用一句话验证链路：

> 给这个项目出一份架构设计，只落盘，不要改代码。

走的是「部分工作流」，只派架构师，产出 `docs/system_design.md`。能看到这个文件，说明专家团、成员调度、落盘三件事都通了。

## 四、换命名体系

```bash
./bin/install.sh -p workbuddy -P legend
```

重装会覆盖同名文件，头像按文件名覆盖：团队图和六个职位图标是体系无关的，主理人在有人物的体系里换成对应肖像（`avatars/legend/amazing-dev-lead.png` 之类）；`plain` 没有人物，继续用图标。

改完要等下一次扫描（或直接重启）+ **开新会话**才生效。老会话里的提示词是加载时读进上下文的，改文件不会改它。

## 五、升级

```bash
cd /path/to/amazing-dev-agent-team
git pull
./bin/install.sh -p workbuddy
```

然后等下一次扫描（或重启），再开新会话。专家包的 `version` 字段是给 app 看的，重装不做版本比对，同名文件直接覆盖，所以**升级就是重装**。

## 六、卸载

```bash
./bin/install.sh -p workbuddy -u
```

它会删掉：六个 agent、`plugin.json`、`settings.json`、`README.md`、`avatars/*.png`，再把空掉的目录一并 `rmdir`；**市场索引里那条 `amazing-dev-team` 也会被摘掉**（摘之前先备份成同目录的 `marketplace.json.bak.<时间戳>`）。

两点说明：

- 它只删自己生成的东西。你手动往包里加的文件会让目录非空，`rmdir` 就跳过，不会误删。
- 卸载不碰你的项目代码，`docs/` 里的产物一个都不动。

## 七、还是看不到？

别猜，先看这一行日志：

```bash
grep '\[CustomExpertRepo\]' ~/.workbuddy/logs/daemon.log | tail -3
```

| 日志 | 含义 | 去看 |
|---|---|---|
| 完全没有这一行 | app 还没扫过 | 重启 WorkBuddy |
| `experts=0 hits=0` | 索引没条目 | [踩坑文档 · 索引](workbuddy-pitfalls.md#二索引文件不在市场根目录) |
| `experts=1 hits=0 misses=1` | 清单解析失败 | [踩坑文档 · 清单字段](workbuddy-pitfalls.md#三清单字段不一致会静默不加载) |
| `experts=1 hits=1` 但界面没有 | 扫描成功、界面没刷新 | [踩坑文档 · hits=1](workbuddy-pitfalls.md#四hits1-却还是看不到) |
