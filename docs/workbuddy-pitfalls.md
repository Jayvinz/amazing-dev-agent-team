# WorkBuddy 专家包踩坑记录

[English](workbuddy-pitfalls.en.md) · 中文

> 2026-12-13。这份文档只记一件事：**包明明写对了，WorkBuddy 的专家中心为什么不显示它。**
> 每条都标了「现象 → 根因 → 判据 → 修法」，判据都是能直接跑的命令，不是猜。

> 正常装机步骤（装、自检、重启、第一次对话）在 [WorkBuddy 专家团：安装与初始化](workbuddy-setup.md)。这份文档只处理装完之后仍然不对的情况。

WorkBuddy 和 CodeBuddy 同内核（`TeamCreate` / `Agent` / `SendMessage` / `TaskList`），但在装包这一步它比另外五个平台都挑剔：**别人只认文件，它认一套带索引的市场结构。** 前面五个平台装错了顶多某个 agent 不出现，WorkBuddy 装错了是整个专家中心空白。

---

## 零、先看这个决策树

专家中心看不到「惊奇开发团队」时，按顺序判断，不要靠改东西试：

```bash
grep '\[CustomExpertRepo\]' ~/.workbuddy/logs/daemon.log | tail -3
```

| 日志 | 含义 | 去看 |
|---|---|---|
| `done experts=0 hits=0` | 索引里没有条目，或索引文件不存在 | [第 2 节](#二索引文件不在市场根目录) |
| `experts=1 hits=0 misses=1` | 有条目，但目录/清单解析失败 | [第 3 节](#三清单字段不一致会静默不加载) |
| `experts=1 hits=1` | 包已被发现并解析成功 | [第 4 节](#四hits1-却还是看不到) |
| 完全没有这一行 | app 还没扫描过 | 重启 WorkBuddy |

三个数字的意思：`experts` 是索引里的条目数，`hits` 是解析成功的，`misses` 是解析失败的。**先看这行，再决定动什么**，能省掉大部分弯路。

---

## 一、包必须放 `my-experts`，不是 `experts`

**现象**：包结构完整、官方校验器 `✅ valid`，专家中心依然空。

**根因**：`~/.workbuddy/plugins/marketplaces/` 下面有两个名字很像的市场，作用完全不同：

| 目录 | 谁在用 | 放什么 |
|---|---|---|
| `experts` | 内置 / 官方专家（`source=builtin`、带 `marketExpertId`） | app 自己下载的专家 |
| `my-experts` | 用户自定义专家（`CustomExpertRepo`） | 我们自己写的包 |

自定义专家仓库**不走** `known_marketplaces.json` 那张注册表，它直接读 `my-experts/.codebuddy-plugin/marketplace.json` 的 `plugins[]` 逐条枚举。所以：

- 放 `experts/` → 被当成官方市场的包处理，我们没那套身份字段，**被忽略**；
- 放 `my-experts/` 但索引里没条目 → `scanCustomExperts` 读到空数组直接返回，**扫不到**；
- 两个都对了 → 才 `hits=1`。

**判据**：app 源码里 `CustomExpertRepo.scanCustomExperts()` 的第一句就是取 `marketplace.json` 的 `plugins`，`!Array.isArray(o) || o.length === 0` 立刻 `return []`。**它不遍历目录。** 目录里有包、索引里没条目，等于没装。

**修法**：落点固定在

```
~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/
```

### 陷阱：别信 `known_marketplaces.json`

`~/.workbuddy/plugins/known_marketplaces.json` 里只有 `experts`（`type: directory`），**没有 `my-experts`**。看到这个很容易得出"那就放 experts 吧"的结论——我这么做过一次，结果比原来更糟：原来至少 `hits=1`，挪过去直接扫不到。

`my-experts` 不在注册表里是**正常的**，它走的是另一条通道。**不要手改 `known_marketplaces.json`。**

---

## 二、索引文件不在市场根目录

**现象**：手工往 `~/.workbuddy/plugins/marketplaces/my-experts/marketplace.json` 写了条目，重启还是空。

**根因**：路径差一层。真实位置是

```
~/.workbuddy/plugins/marketplaces/my-experts/.codebuddy-plugin/marketplace.json
                                        ^^^^^^^^^^^^^^^^^
```

和包内的 `.codebuddy-plugin/plugin.json` 是对称的。

**条目格式**（`source` 相对于市场根，不是相对于 `.codebuddy-plugin/`）：

```json
{
  "name": "my-experts",
  "description": "my-experts marketplace (auto-generated)",
  "plugins": [
    {
      "name": "amazing-dev-team",
      "source": "./plugins/amazing-dev-team",
      "description": "A multi-role software delivery team: PRD, architecture, code, tests. Lead orchestrates only.",
      "version": "1.0.0"
    }
  ]
}
```

**修法**：安装脚本在索引缺失时按上面的格式新建（`register_workbuddy_marketplace`）。这条不能省——没有 `marketplace.json` 时 app 报 `experts=0`，界面就是空的，而且**不报错**，只在日志里留一行。

### 陷阱：空数组插条目会留尾逗号

往 `"plugins": []` 里插第一条时，尾部多一个 `,` 就是非法 JSON，整个市场读不出来。app 有 `repairJsonTrailingCommas` 兜底，但别依赖它——脚本里先判断数组是否为空再决定加不加逗号。

---

## 三、清单字段不一致会静默不加载

**现象**：`hits=0 misses=1`，日志里只有一行 warn，界面无反馈。

**根因**：`plugin.json` 是 v2.0 结构，字段之间有强约束。三处必须指向同一个 agent ID：

```
plugin.json  agents[] 里的路径           → agents/amazing-dev-lead.md
plugin.json  agentName / teamInfo.leadAgent → amazing-dev-lead
settings.json 的 agent                    → amazing-dev-lead
lead MD frontmatter 的 name               → amazing-dev-lead
```

任何一处不一致，包就不加载。

### 校验器会直接报错的几条

| 规则 | 说明 |
|---|---|
| team 的 `profession` **必须等于** `displayName` | 两者都是团队名；岗位只出现在 `members[]` 上 |
| `members[]` 必须含 `role: "lead"` | 主理人也要出现在 members 里 |
| `teamInfo.memberAgents` **不能**含主理人 | 含了是 error，不是 warning |
| `settings.json` 的 `agent` 必须等于 `plugin.json` 的 `agentName` | 团队类型必需 `settings.json` |
| `agents[]` 里每个路径都要真实存在 | 空数组或路径错都是 error |

### 不报错但会让你排查很久的几条

- `tags` 固定 3 个、`quickPrompts` 固定 3 个，`defaultInitPrompt` 要与 `quickPrompts` 第一条一致；
- `categoryId` 用 `02-Engineering` 这种带序号前缀的形式，写错不报错但归类会丢；
- **成员头像不是硬要求**。`validate_expert.py` 只检查顶层 `avatar`（有值但文件缺失才 warn），`members[].avatar` 根本不校验，缺了 app 回落默认图。所以"头像没配"不会导致专家中心空白——别往这个方向查。
- **聊天头部显示的是 `profession`，不是 `displayName`**。app 的身份快照规则是
  `name = profession ?? displayName`（非团队成员身份），所以花名只写在 `displayName` 里，
  对话头部就只剩"交付总监（Lead）"。要显示花名，得把它并进 `members[0].profession`，
  写成 `乔峰 · 交付总监（Lead）`。见下面那条陷阱。

**修法**：用官方校验器，别自己肉眼比对：

```bash
# 校验器要求 Windows 路径，且别把 ~ 展开后的 /c/... 直接喂给 python
cd ~/.workbuddy/plugins/cache/workbuddy-builtin/skill-expert-manager
V=$(ls -d */ | tail -1)          # 取最新版本；别用通配符，会展开成多个脚本参数
python "$V/scripts/validate_expert.py" \
  "$(cygpath -w ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team)"
```

它会同时检查"是否在 `my-experts/plugins` 下"——这条正好和日志互相印证：校验器报路径错、日志报 `experts=0`，是同一个问题。

做隔离测试时用 `WORKBUDDY_CONFIG_DIR` 指向临时目录，不要拿真实配置反复试。

### 陷阱：花名配上去了，对话头部还是只有职位

**现象**：专家卡里成员是「乔峰」，一开聊，头部标签却是「交付总监（Lead）」。

**根因**：app 的身份快照函数是这么算的（`app.asar` 里 `buildExpertAssistantDisplaySnapshot`）：

```js
_e = (identityVariant === 'team-member' || expertSource === 'enterprise')
       ? (name ?? profession)
       : (profession ?? name)          // ← 普通专家（含主理人）走这条
```

也就是说：**主理人这一侧，`profession` 优先于 `displayName`**；只有被 spawn 的团队成员
（`identityVariant === 'team-member'`）才反过来用花名。官方「软件开发团队」也是同样表现
——它的头部一直是「交付总监」，不是它不想显示名字，是它没有名字。

**判据**（不用猜，直接看落盘快照）：

```bash
python -c "
import json,glob,os
for f in sorted(glob.glob(os.path.expanduser('~/.workbuddy/assistant-display/*.json')),
                key=os.path.getmtime)[-3:]:
    d=json.load(open(f,encoding='utf-8'))['snapshots'][-1]['assistantDisplay']
    print(os.path.basename(f)[:8], '|', d.get('name'), '|', d.get('profession'), '|', d.get('expertId'))
"
```

`name` 和 `profession` 一模一样，就说明走的是 `profession ?? name` 那条路。

**修法**：把花名并进 `members[0].profession`（`乔峰 · 交付总监（Lead）`）。
不要动 `displayName`——它管着专家卡和成员列表，改了那里没用。
另外注意 `plain` 那套的花名本身就是职位（「交付总监」），拼接会变成
「交付总监 · 交付总监（Lead）」，所以安装脚本里加了前缀判定：**profession 已经以花名开头就不拼**。

改完只有**新会话**会生效：旧会话的快照已经落盘，`canUpgradeAssistantDisplaySnapshot`
要求 `expertId` 一致且新快照 `resolution=resolved` 才升级，provisional 的旧值会一直留着。

#### 但这样做会付出一点代价（必须知道）

同一个身份在 app 里有**两条解析路径**，取值规则相反：

| 路径 | 用在 | name 取值 |
|---|---|---|
| `buildExpertAssistantDisplaySnapshot`（落盘快照） | 对话头部，单标签 | `profession ?? displayName` |
| `toConversationAssistantDisplay`（实时） | 成员任务行、子 agent 对话，双标签 | name 与 profession 各自独立 |

所以：
- 花名只写在 `displayName` 里 → 成员行「交付总监（Lead） 乔峰」好看，对话头部只有职位；
- 花名并进 `profession` → 对话头部「乔峰 · 交付总监（Lead）」好看，成员行会变成「乔峰 · 交付总监（Lead） 乔峰」，重复一次。

**两个界面没法同时干净**，这不是包的问题，是两条路径打架。仓库默认选前者（`LEAD_TITLE_WITH_NAME=1`，
头部能看到人）；更在意成员行干净就在 `adapters/workbuddy/meta.env` 里把它改成 `0`，重装即可，
头部退回只显示职位。

---

## 四、`hits=1` 却还是看不到

日志显示 `experts=1 hits=1 misses=0`，说明包已经被发现并解析成功。这时候问题不在包，按可能性排：

1. **扫描时机**。扫描是**启动时**做，外加会话结束等事件触发，**不是文件监听**。装完不重启，日志里连新行都不会有。判断方法：看那行日志的时间戳是不是你装完之后。
2. **看的位置**。自定义专家和官方专家不在同一个列表里；如果版本分了「全部 / 我的」，自定义包在「我的」那栏。
3. 极端情况是 UI 缓存，重启一次即可。

---

## 五、头像：N+1 是建议，不是校验

规范建议 Team 型配 N+1 张（团队 + 每个成员），512×512、单张 ≤500KB。但如第 3 节所说，成员头像缺失不报错。

七套体系 × 七张 = 49 张，维护不起，所以本项目分两层：

- `avatars/*.png` 七个**按职位设计、体系无关**的图标（团队枢纽 / 编排树 / PRD 文档 / 设计笔尖 / 分层架构 / 齿轮 / 放大镜）；
- `avatars/<persona>/amazing-dev-lead.png` 只覆盖主理人——六个有人物的体系各一张肖像，`plain` 没有人物就用图标。

安装时先拷图标，再按文件名覆盖，**缺哪张自动落回图标**。所以往后补齐剩下五个成员不用改一行代码，把 `<agent-id>.png` 放进对应体系目录即可。

头像不参与 `{{...}}` 渲染，七套共用同一份 `plugin.json`。

---

## 六、Windows 脚本层

这些和专家包无关，但每次都会绊一下：

| 现象 | 原因 | 修法 |
|---|---|---|
| `cmd.exe` 解析 `if(...)` 块出错 | `.cmd` 被 git 存成 LF | `.gitattributes` 里 `*.cmd -text`（保持 CRLF） |
| PowerShell 5.1 读中文乱码 | `.ps1` 丢了 UTF-8 BOM | `*.ps1 text eol=crlf` + 写文件时带 BOM |
| 加了 gitattributes 却不生效 | **后匹配者生效**，通用 `* text=auto` 写在具体规则后面会覆盖它 | 通用规则写在前面，具体规则写在后面 |
| 脚本里替换中文变成乱码 | bash 下按 GBK 双重转码 | 用 `\u` 转义或改用 python 处理字节 |
| `git push` 报 schannel handshake 失败 | Windows 默认 TLS 后端 | `git -c http.sslBackend=openssl push` |

另外 `git push -q -c k=v` 是错的——`-c` 是 git 的选项，必须在子命令之前：`git -c k=v push`。

---

## 七、平台语义上的两个硬约束

- **主理人"不代写"只能靠提示词**。opencode 能用 `permissions` 拒绝 write/edit，WorkBuddy / CodeBuddy / Claude 没有等价机制，只能在主理人的 MD 里写清楚并指望模型遵守。这是能力差异，不是实现偷懒。
- **没有 project scope**。WorkBuddy 的专家包只能装在用户级，`-s project` 必须报错而不是悄悄落到项目根目录——否则文件会散落到仓库里。

---

## 附：一次完整的自检

一次跑完，全部用 python 处理路径——Git Bash 下的 `~` 会展开成 `/c/...`，直接喂给 python 会报文件不存在：

```bash
python - <<'PY'
import json, io, os
base = os.path.expanduser('~/.workbuddy/plugins')
pkg  = os.path.join(base, 'marketplaces/my-experts/plugins/amazing-dev-team')
idx  = os.path.join(base, 'marketplaces/my-experts/.codebuddy-plugin/marketplace.json')

print('1. 包内文件 :', sorted(os.listdir(pkg)))
print('2. 索 引     :', [x['name'] for x in json.load(io.open(idx, encoding='utf-8'))['plugins']])

pj = json.load(io.open(os.path.join(pkg, '.codebuddy-plugin/plugin.json'), encoding='utf-8'))
st = json.load(io.open(os.path.join(pkg, 'settings.json'), encoding='utf-8'))
print('3. 三处 ID   :', pj['agentName'], '/', pj['teamInfo']['leadAgent'], '/', st['agent'])
print('4. 头像      :', sorted(os.listdir(os.path.join(pkg, 'avatars'))))
PY
```

正常输出（唯一正确的样子）：

```
1. 包内文件 : ['.codebuddy-plugin', 'README.md', 'agents', 'avatars', 'settings.json']
2. 索 引     : ['amazing-dev-team']
3. 三处 ID   : amazing-dev-lead / amazing-dev-lead / amazing-dev-lead
4. 头像      : ['amazing-dev-architect.png', ..., 'team.png']
```

三处 ID 必须**完全一致**，任何一个不同就是[第三节](#三清单字段不一致会静默不加载)那个问题。

再跑官方校验和 app 侧确认：

```bash
cd ~/.workbuddy/plugins/cache/workbuddy-builtin/skill-expert-manager
V=$(ls -d */ | tail -1)
python "$V/scripts/validate_expert.py" \
  "$(cygpath -w ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team)"
# 期望：✅ Expert package is valid!

# 重启 WorkBuddy 之后再看这行
grep '\[CustomExpertRepo\]' ~/.workbuddy/logs/daemon.log | tail -2
# 期望：scanCustomExperts: done experts=1 hits=1 misses=0
```
