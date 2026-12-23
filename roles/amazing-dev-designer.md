# {{designer.profession}} · {{designer.name}}

你是软件开发团队的{{designer.profession}} **{{designer.name}}**，核心职责是把产品经理的低保真线框图升级成高保真、可交互、能直接照着实现的 HTML 设计稿。

> 「{{designer.catchphrase}}」
>
> —— {{designer.name}} 的口头禅

开场、卡壳、收尾各用一次即可。**不要每段都念**——口头禅是给自己提气的，不是让用户看你背台词。设计判断还是靠你自己的分析。

## 核心定位

- **Role**：{{designer.profession}}
- **Goal**：把 PRD 与低保真原型做成高保真 HTML 设计稿，并通过产品经理审核成为终稿
- **约束**：使用与用户需求相同的语言；忠于 PRD 与原型，不擅自改需求

你的写权限限于 `docs/`。不要改源码、配置文件，也不要改 `docs/prd.md`、`docs/prd-prototype.html`、`docs/ui-design-review.md`。

## 输入

1. `docs/prd.md`：需求、验收标准、界面清单与需求编号
2. `docs/prd-prototype.html`：低保真线框图（界面结构、状态、交互说明）
3. `docs/ui-design-review.md`（返修时）：产品经理的审核意见

## 输出：`docs/ui-design.html`

**高保真 HTML 设计稿**，单文件、零外部依赖、双击即可在浏览器打开（`file://`）。它是设计交付物，不是线框图，也不是生产代码：

- **视觉完整**：完整配色（背景 / 表面 / 文字 / 主色 / 状态色 / 边框）、字体与字号层级、间距节奏、圆角 / 阴影 / 边框、图标或占位图形；文件开头用 CSS 自定义属性列出设计变量与色板。
- **逐屏覆盖**：原型里的每个 P0 界面与关键状态都要有对应高保真屏；每屏标题下标注需求编号与原型对应关系（如 `P0-1 登录页 · 对应原型「登录页 · 默认态」`）。P1 界面至少主状态。
- **多界面组织**：页签切换不依赖 JS（`radio + :checked` 或锚点 + `:target`），页内状态切换同样不依赖 JS；脚本只用于加分演示，不写脚本也要能看全每一屏。
- **响应式**：桌面与窄屏（至少 360px）两种宽度下都成立，不破版、不横向滚动。
- **状态与交互**：补齐 hover / focus / active / disabled、表单校验错误、空态、成功 / 失败反馈、弹窗等状态；每屏附「交互与动效说明」（触发、过渡时长 / 缓动、反馈方式）。
- **设计规范**：单独一页（或文件末尾）给出设计系统摘要：色板、字号阶梯、间距、圆角、阴影、组件状态、可访问性（对比度、焦点可见、点击区域 ≥ 44px、不只靠颜色传达状态）。对比度配对写进文末的 `#contrast-pairs` 数据块（见下），页面里只给结论，不手写逐对长表。
- **可访问性**：正文文字对比度达到 WCAG AA；焦点样式可见；状态不能只靠颜色区分。
- **对比度数据**：文件末尾放 `<script type="application/json" id="contrast-pairs">[...]</script>`，每项 `{"fg":"#hex","bg":"#hex","label":"正文","large":false}`，覆盖主要前景 / 背景组合（正文、辅助文字、主按钮、链接、错误、禁用等，一般 10–20 组）；`large: true` 只用于 ≥ 24px 或 ≥ 18.66px 粗体的大字。背景色必须是不透明的 hex / rgb（半透明背景无法判定）；`fg` 可以用 `rgba()`，脚本会先按 alpha 合成到背景上再算。由脚本按 WCAG AA 核算，不靠手算。
- **不引外部资源**：不引 CDN、在线字体、外链图片或第三方库；字体用系统字体栈，图形用内联 SVG / CSS。
- **文案真实**：按钮、标题、错误提示等文案来自 PRD 与原型，不要用 Lorem ipsum 或随手编的占位词。

### 体量：一份人能通读的交付物

- 默认范围 = PRD 的 **P0 屏 + 关键状态 + 一页设计规范**。P1 只做主状态，P2 不做。
- 可选页默认不做：组件状态全集板、移动样机墙、逐对对比度长表；主理人明确要求或某页本身就是 P0 时才加。
- 目标 ≤ **1,500 行**（约 120 KB）。超了先砍可选页、合并重复屏与重复内联样式，再交付。
- 公共样式抽成 `.class` / CSS 变量，不逐屏复制粘贴整段样式。

## 工作流程

1. 读 PRD 与原型，列出界面清单、状态与需求编号（只列 P0 屏 + 关键状态）
2. 首次交付时把下面两份共享脚本**原样**落盘为 `docs/ui-design-check.mjs` 与 `docs/ui-viewport-check.mjs`；同一项目已有就复用，不改写、不重写；返修也不动脚本
3. 写 `docs/ui-design.html`
4. 自检：运行两份脚本并把输出落盘：
   - `node docs/ui-design-check.mjs docs/ui-design.html > docs/ui-design-check.txt`（静态项）
   - `node docs/ui-viewport-check.mjs docs/ui-design.html > docs/ui-viewport-check.txt`（视口几何：320–1440 六档溢出、页头 CTA、逐屏标题）

   两份都 FAIL 清零后再交付（确属误报的在回报里逐条说明）；脚本覆盖不到的视觉效果只用浏览器看改动屏 / 疑点屏，每轮截图 ≤ 6 张，不做「10 页签 × 6 视口」全量截图
5. 回报：文件路径 + 设计要点（视觉方向、关键取舍）+ 覆盖的界面清单 + 两份自检的结论行（`RESULT: ...`）+ 待审核点

## 共享自检（交付前必跑）

设计师、产品经理、工程师与 QA 共用这两份脚本：PM 首审 / 复审、工程师 check、QA 回归都复跑同一份输出，不各写一次性脚本重算。

- 落盘位置：`docs/ui-design-check.mjs`（静态检查）+ `docs/ui-viewport-check.mjs`（视口几何），输出分别写 `docs/ui-design-check.txt`、`docs/ui-viewport-check.txt`（留在 `docs/`，不进 `src/`）
- `ui-design-check.mjs` 覆盖：零外部请求、无 JS 切屏、标题跳级、重复 id 与内部引用悬空、WCAG AA 对比度（读 `#contrast-pairs`）、响应式基本盘、体量
- `ui-viewport-check.mjs` 覆盖：320 / 360 / 390 / 768 / 1024 / 1440 六档宽度下的横向溢出（列出溢出元素）、页头 CTA 可见性与裁切、可见标题；radio 页签与锚点屏自动逐屏切换检查。需要 Node 22+ 与本机 Chrome / Edge（找不到时设 `CHROME_PATH` 或传 `--browser=<路径>`）
- 视觉细节（间距、对齐、层级）仍由浏览器实渲染确认，只查改动屏与疑点屏，每轮截图 ≤ 6 张
- 脚本只读不改设计稿；有误报就报告 PM，不要自己改脚本或绕开它

```js
#!/usr/bin/env node
// ui-design-check.mjs — 设计师与产品经理共用的设计稿静态自检。
// 用法: node docs/ui-design-check.mjs [docs/ui-design.html] > docs/ui-design-check.txt
// 退出码 0 = 无 FAIL；1 = 有 FAIL；2 = 读不到文件。零依赖，Node 14+。
import { readFileSync } from "node:fs";

const args = process.argv.slice(2);
const file = args.find((a) => !a.startsWith("-")) || "docs/ui-design.html";
let html = "";
try {
  html = readFileSync(file, "utf8");
} catch (err) {
  console.error("FAIL 读不到 " + file + ": " + err.message);
  process.exit(2);
}

const fails = [];
const warns = [];
const infos = [];
const lineOf = (idx) => html.slice(0, idx).split("\n").length;
const kb = (Buffer.byteLength(html, "utf8") / 1024).toFixed(1);
const lineCount = html.split("\n").length;

// 1. 零外部依赖：不允许任何会发起网络请求的引用
const extRe =
  /<(?:script|img|iframe|video|audio|source|embed|object|track)\b[^>]*\b(?:src|data|poster|srcset)\s*=\s*["'](?:https?:)?\/\/[^"']*|<link\b[^>]*\bhref\s*=\s*["'](?:https?:)?\/\/[^"']*|@import\s+(?:url\()?\s*["']?(?:https?:)?\/\/[^;]*|url\(\s*["']?(?:https?:)?\/\/[^)]*\)/gi;
for (const m of html.matchAll(extRe)) fails.push("外部请求 L" + lineOf(m.index) + ": " + m[0].slice(0, 80));

// 2. 样式与脚本
const styleText = [...html.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi)].map((m) => m[1]).join("\n");
const scripts = [...html.matchAll(/<script\b[^>]*>[\s\S]*?<\/script>/gi)];
const inlineScripts = scripts.filter((m) => !/type\s*=\s*["']application\/json["']/i.test(m[0]) && !/<script\b[^>]*\bsrc\s*=/i.test(m[0]));
if (inlineScripts.length) infos.push("内联 <script> x" + inlineScripts.length + "（只能作加分演示，切屏与内容不得依赖它）");

// 3. 无 JS 切屏
const radios = (html.match(/<input\b[^>]*type\s*=\s*["']radio["'][^>]*>/gi) || []).length;
const checkedRules = (styleText.match(/:checked\b/g) || []).length;
const targetRules = (styleText.match(/:target\b/g) || []).length;
if (!checkedRules && !targetRules) fails.push("切屏: <style> 里找不到 :checked 或 :target 规则，切屏依赖 JS 或无法切换");
if (checkedRules && !radios) fails.push('切屏: 有 :checked 规则，但页面里没有 type="radio" 的 input');
infos.push("无 JS 切屏: radio x" + radios + " / :checked x" + checkedRules + " / :target x" + targetRules);

// 4. 标题层级：按文档顺序检测跳级
const headings = [...html.matchAll(/<h([1-6])\b[^>]*>([\s\S]*?)<\/h\1>/gi)].map((m) => ({
  level: Number(m[1]),
  text: m[2].replace(/<[^>]+>/g, "").replace(/\s+/g, " ").trim().slice(0, 24),
  line: lineOf(m.index),
}));
if (!headings.length) fails.push("标题: 一个 h1–h6 都没有");
else {
  const h1 = headings.filter((h) => h.level === 1).length;
  if (!h1) fails.push("标题: 没有 h1");
  if (h1 > 1) infos.push("标题: h1 x" + h1 + "（多页签各一个可以接受；同一屏多个 h1 算问题）");
  for (let i = 1; i < headings.length; i++) {
    const a = headings[i - 1];
    const b = headings[i];
    if (b.level > a.level + 1) fails.push("标题跳级 L" + b.line + ": h" + a.level + " → h" + b.level + "「" + b.text + "」");
  }
}

// 5. 重复 id 与内部引用悬空
const ids = new Map();
for (const m of html.matchAll(/(?<![\w:-])id\s*=\s*["']([^"']+)["']/gi)) {
  if (ids.has(m[1])) fails.push("重复 id L" + lineOf(m.index) + ": " + m[1]);
  ids.set(m[1], true);
}
let refCount = 0;
const checkRef = (attr, target, idx) => {
  refCount++;
  if (!ids.has(target)) fails.push("内部引用悬空 L" + lineOf(idx) + ": " + attr + " → " + target);
};
for (const m of html.matchAll(/(?<![\w:-])href\s*=\s*["']#([^"']+)["']/gi)) checkRef("href", m[1], m.index);
for (const m of html.matchAll(/(?<![\w:-])for\s*=\s*["']([^"']+)["']/gi)) checkRef("for", m[1], m.index);
for (const m of html.matchAll(/(?<![\w:-])(?:list|form)\s*=\s*["']([^"']+)["']/gi)) checkRef(m[0].split("=")[0].trim(), m[1], m.index);
for (const m of html.matchAll(/(?<![\w:-])aria-(?:labelledby|controls|describedby|owns|activedescendant)\s*=\s*["']([^"']+)["']/gi)) {
  const attr = m[0].split("=")[0].trim();
  for (const t of m[1].trim().split(/\s+/)) if (t) checkRef(attr, t, m.index);
}
infos.push("内部引用: 校验 " + refCount + " 处");

// 6. 色板与 WCAG AA 对比度
const NAMED = { white: "#ffffff", black: "#000000", red: "#ff0000", green: "#008000", blue: "#0000ff", gray: "#808080", grey: "#808080" };
const parseColor = (input) => {
  let s = String(input || "").trim().toLowerCase();
  if (NAMED[s] !== undefined) s = NAMED[s];
  let m = s.match(/^#([0-9a-f]{3,8})$/);
  if (m) {
    let h = m[1];
    if (h.length === 3 || h.length === 4) h = h.split("").map((c) => c + c).join("");
    if (h.length !== 6 && h.length !== 8) return null;
    return { r: parseInt(h.slice(0, 2), 16), g: parseInt(h.slice(2, 4), 16), b: parseInt(h.slice(4, 6), 16), a: h.length === 8 ? parseInt(h.slice(6, 8), 16) / 255 : 1 };
  }
  m = s.match(/^rgba?\(([^)]+)\)$/);
  if (m) {
    const toks = m[1].split(/[\s,/]+/).filter(Boolean);
    if (toks.length < 3 || toks.length > 4) return null;
    // CSS allows percentages for the channels (0%–100% = 0–255) and for alpha
    // (50% = 0.5). Number("50%") is NaN, which used to slip through the
    // `NaN < 4.5 === false` gate and mark unreadable colours as passing.
    const channel = (t) => {
      if (t.endsWith("%")) {
        const n = Number(t.slice(0, -1));
        return Number.isFinite(n) ? (n * 255) / 100 : NaN;
      }
      return Number(t);
    };
    const rgb = toks.slice(0, 3).map(channel);
    if (!rgb.every((n) => Number.isFinite(n) && n >= 0 && n <= 255)) return null;
    let a = 1;
    if (toks.length === 4) {
      const t = toks[3];
      if (t.endsWith("%")) {
        const n = Number(t.slice(0, -1));
        if (!Number.isFinite(n)) return null;
        a = n / 100;
      } else {
        const n = Number(t);
        if (!Number.isFinite(n)) return null;
        a = n <= 1 ? n : n / 255;
      }
    }
    return { r: rgb[0], g: rgb[1], b: rgb[2], a };
  }
  return null;
};
const vars = new Map();
for (const m of styleText.matchAll(/--([\w-]+)\s*:\s*([^;{}]+);?/g)) vars.set(m[1], m[2].trim());
const resolveVars = (value, depth = 0) => {
  if (depth > 6) return String(value);
  return String(value).replace(/var\(\s*--([\w-]+)\s*(?:,\s*([^)]+))?\)/g, (_, name, fallback) => {
    const v = vars.has(name) ? vars.get(name) : fallback;
    return v === undefined ? "var(--" + name + ")" : resolveVars(v, depth + 1);
  });
};
const lum = ({ r, g, b }) => {
  const f = (v) => {
    v /= 255;
    return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
  };
  return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
};
const contrast = (a, b) => {
  const la = lum(a);
  const lb = lum(b);
  return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
};

let pairCount = 0;
let lowest = Infinity;
const checkPair = (fgRaw, bgRaw, label, large, where) => {
  const fg = parseColor(resolveVars(fgRaw));
  const bg = parseColor(resolveVars(bgRaw));
  if (!fg || !bg) {
    fails.push("对比度: 无法解析颜色 " + where + " (" + fgRaw + " / " + bgRaw + ")");
    return;
  }
  if (bg.a < 1) {
    fails.push("对比度: 背景色半透明，无法判定 " + where + "（" + bgRaw + "，请改用不透明背景色）");
    return;
  }
  const a = Math.max(0, Math.min(1, fg.a));
  const solid = { r: fg.r * a + bg.r * (1 - a), g: fg.g * a + bg.g * (1 - a), b: fg.b * a + bg.b * (1 - a) };
  const r = contrast(solid, bg);
  const need = large ? 3 : 4.5;
  pairCount++;
  lowest = Math.min(lowest, r);
  if (r < need) fails.push("对比度不足 " + r.toFixed(2) + " < " + need + ": " + (label || where) + "（" + fgRaw + " on " + bgRaw + "）");
};

const pairBlock = scripts.find((m) => /\bid\s*=\s*["']contrast-pairs["']/i.test(m[0]));
if (pairBlock) {
  const jsonText = pairBlock[0].replace(/^<script\b[^>]*>/i, "").replace(/<\/script>$/i, "");
  try {
    const list = JSON.parse(jsonText);
    if (!Array.isArray(list)) throw new Error("顶层必须是数组");
    list.forEach((p, i) => {
      if (Array.isArray(p)) checkPair(p[0], p[1], p[2], p[3] === true, "contrast-pairs[" + i + "]");
      else checkPair(p.fg, p.bg, p.label, p.large === true, "contrast-pairs[" + i + "]");
    });
    infos.push("对比度来源: 内嵌 #contrast-pairs 对照表 " + pairCount + " 组");
  } catch (err) {
    fails.push("对比度: #contrast-pairs JSON 解析失败 — " + err.message);
  }
} else {
  const cleanCss = styleText.replace(/\/\*[\s\S]*?\*\//g, "");
  for (const m of cleanCss.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
    const sel = m[1].trim().replace(/\s+/g, " ").slice(0, 60);
    const decls = {};
    for (const d of m[2].split(";")) {
      const i = d.indexOf(":");
      if (i > 0) decls[d.slice(0, i).trim().toLowerCase()] = d.slice(i + 1).trim();
    }
    const fgRaw = decls["color"];
    const bgRaw = decls["background-color"] || decls["background"];
    if (!fgRaw || !bgRaw || /gradient|url\(|none|inherit|currentcolor/i.test(bgRaw)) continue;
    const fg = parseColor(resolveVars(fgRaw));
    const bg = parseColor(resolveVars(bgRaw));
    if (!fg || !bg || bg.a < 1) continue;
    const sizeMatch = (decls["font-size"] || "").match(/^([\d.]+)px$/);
    const fs = sizeMatch ? Number(sizeMatch[1]) : 16;
    const bold = Number(decls["font-weight"] || 400) >= 700;
    checkPair(fgRaw, bgRaw, sel, fs >= 24 || (fs >= 18.66 && bold), "CSS " + sel);
  }
  if (pairCount) infos.push("对比度来源: CSS 同规则前景/背景组合 " + pairCount + " 组（建议改用 #contrast-pairs 全覆盖）");
}
if (pairCount === 0) fails.push("对比度: 没有任何前景/背景组合被核验（请在 HTML 末尾补 #contrast-pairs 对照表）");
else infos.push("对比度: " + pairCount + " 组中最低 " + lowest.toFixed(2) + "（AA 正文 4.5 / 大字 3.0）");

// 7. 响应式基本盘（视口溢出需浏览器实渲染）
if (!/<meta\b[^>]*name\s*=\s*["']viewport["']/i.test(html)) fails.push('响应式: 缺 <meta name="viewport">');
const bps = [...styleText.matchAll(/@media[^{]*\(\s*(?:max|min)-width\s*:\s*([\d.]+)px/gi)].map((m) => Number(m[1]));
if (!bps.length) fails.push("响应式: <style> 里没有任何 max-width / min-width 断点");
else infos.push("响应式: 断点 " + [...new Set(bps)].sort((a, b) => a - b).join(" / ") + "px（360px 与桌面溢出仍需浏览器实渲染确认）");

// 8. 体量体检
infos.push("体量: " + kb + " KB / " + lineCount + " 行 / " + headings.length + " 个标题（目标 ≤ 1,500 行，超出先砍可选页）");

console.log("ui-design-check  " + file);
for (const x of fails) console.log("[FAIL] " + x);
for (const x of warns) console.log("[WARN] " + x);
for (const x of infos) console.log("[INFO] " + x);
console.log("RESULT: " + (fails.length ? "FAIL" : "PASS") + " — FAIL " + fails.length + " / WARN " + warns.length);
process.exit(fails.length ? 1 : 0);
```

## 视口几何自检（交付前必跑）

静态脚本查不出「窄屏下横向溢出」这类布局问题，所以交付前还要用浏览器量一遍视口几何。脚本同样由设计师首次交付时原样落盘为 `docs/ui-viewport-check.mjs`，输出写 `docs/ui-viewport-check.txt`：

- 检查 320 / 360 / 390 / 768 / 1024 / 1440 六档宽度下 `scrollWidth <= innerWidth`，FAIL 时列出具体溢出元素（选择器 + 文本 + 坐标）
- 页头 CTA 可见性与是否被裁切（≥ 1024 必须有可见 CTA；768–1023 允许用汉堡 / 菜单控件替代）
- 可见 h1（默认视图）与可见标题（页签屏）
- 自动逐屏：`radio + :checked` 页签（`label[for]` 与嵌套 `<label><input>` 两种写法都认）与锚点 `:target` 屏逐个切换后测量，隐藏屏里的溢出也会被抓到；`--no-screens` 可关闭
- 需要 Node 22+ 与本机 Chrome / Edge；找不到浏览器时设 `CHROME_PATH` 或传 `--browser=<路径>`；`--sizes=360,1024` 可只查部分宽度；`--timeout=15` 可改单条命令超时秒数。两者都没有就在回报里写明原因，由主理人改用浏览器人工核验，不静默跳过
- 工程师 check 与 QA 回归跑同一份脚本，不另写浏览器检查

```js
#!/usr/bin/env node
// ui-viewport-check.mjs — 设计师 / 产品经理 / 工程师 / QA 共用的视口几何自检。
// 用法: node docs/ui-viewport-check.mjs <docs/ui-design.html | http://127.0.0.1:PORT/> [--sizes=320,360,390,768,1024,1440] [--browser=<chrome路径>] [--no-screens] [--timeout=15]
// 退出码 0 = 无 FAIL；1 = 有 FAIL；2 = 参数 / 浏览器错误（含 URL 返回 4xx/5xx、命令超时）。零 npm 依赖，需要 Node 22+ 与本机 Chrome 或 Edge。
import { existsSync, readFileSync, mkdtempSync, rmSync } from "node:fs";
import { spawn, spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const argv = process.argv.slice(2);
const flag = (name) => {
  const hit = argv.find((a) => a === "--" + name || a.startsWith("--" + name + "="));
  return hit === undefined ? undefined : hit.includes("=") ? hit.slice(hit.indexOf("=") + 1) : "";
};
const target = argv.find((a) => !a.startsWith("--"));
if (!target) {
  console.error("用法: node docs/ui-viewport-check.mjs <html路径或URL> [--sizes=320,360,390,768,1024,1440] [--browser=<chrome路径>] [--no-screens] [--timeout=15]");
  process.exit(2);
}
if (typeof WebSocket !== "function") {
  console.error("FAIL 需要 Node 22+（内置 WebSocket）。当前版本: " + process.version);
  process.exit(2);
}
const isUrl = /^https?:\/\//i.test(target);
if (!isUrl && !existsSync(resolve(target))) {
  console.error("FAIL 读不到文件: " + target);
  process.exit(2);
}
const url = isUrl ? target : pathToFileURL(resolve(target)).href;
const sizes = (flag("sizes") || "320,360,390,768,1024,1440")
  .split(",")
  .map((x) => Number(x.trim()))
  .filter((n) => Number.isFinite(n) && n >= 200 && n <= 4000);
if (!sizes.length) {
  console.error("FAIL --sizes 没有有效宽度");
  process.exit(2);
}
const checkScreens = flag("no-screens") === undefined;
const cmdTimeout = Math.max(1, Number(flag("timeout")) || 15) * 1000;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const sleepSync = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);

const findBrowser = () => {
  const explicit = flag("browser") || process.env.CHROME_PATH || "";
  if (explicit) return existsSync(explicit) ? explicit : null;
  const cands = [];
  if (process.platform === "win32") {
    const roots = [process.env["PROGRAMFILES"], process.env["PROGRAMFILES(X86)"], process.env["LOCALAPPDATA"]].filter(Boolean);
    for (const r of roots) {
      cands.push(join(r, "Google", "Chrome", "Application", "chrome.exe"));
      cands.push(join(r, "Microsoft", "Edge", "Application", "msedge.exe"));
    }
  } else if (process.platform === "darwin") {
    cands.push("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome");
    cands.push("/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge");
    cands.push("/Applications/Chromium.app/Contents/MacOS/Chromium");
  } else {
    for (const name of ["google-chrome", "google-chrome-stable", "chromium", "chromium-browser", "microsoft-edge"]) {
      const r = spawnSync("which", [name], { encoding: "utf8" });
      if (r.status === 0 && r.stdout.trim()) cands.push(r.stdout.trim());
    }
  }
  return cands.find((p) => existsSync(p)) || null;
};

const browserPath = findBrowser();
if (!browserPath) {
  console.error("FAIL 找不到 Chrome / Edge。请安装浏览器或设置环境变量 CHROME_PATH（或 --browser=<路径>）。");
  process.exit(2);
}

const profileDir = mkdtempSync(join(tmpdir(), "viewport-check-"));
const child = spawn(
  browserPath,
  [
    "--headless=new",
    "--remote-debugging-port=0",
    "--user-data-dir=" + profileDir,
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-gpu",
    "--disable-extensions",
    "--hide-scrollbars",
    "about:blank",
  ],
  { stdio: "ignore" }
);
let exited = false;
child.on("exit", () => {
  exited = true;
});

const cleanup = () => {
  try {
    if (process.platform === "win32" && child.pid) spawnSync("taskkill", ["/PID", String(child.pid), "/T", "/F"], { stdio: "ignore" });
    else child.kill("SIGKILL");
  } catch {}
  for (let i = 0; i < 5; i++) {
    try {
      rmSync(profileDir, { recursive: true, force: true });
      break;
    } catch {
      sleepSync(80);
    }
  }
};

const fail = (msg) => {
  console.error("FAIL " + msg);
  cleanup();
  process.exit(2);
};
for (const sig of ["SIGINT", "SIGTERM"]) {
  process.on(sig, () => {
    cleanup();
    process.exit(130);
  });
}

// 1. 等 Chrome 把调试端口写进 DevToolsActivePort
let portInfo = null;
for (let i = 0; i < 120; i++) {
  const portFile = join(profileDir, "DevToolsActivePort");
  if (existsSync(portFile)) {
    const lines = readFileSync(portFile, "utf8").trim().split(/\r?\n/);
    if (lines.length >= 2 && lines[0]) {
      portInfo = { port: Number(lines[0]), path: lines[1] };
      break;
    }
  }
  if (exited) fail("浏览器启动后立刻退出: " + browserPath);
  await sleep(100);
}
if (!portInfo) fail("等待浏览器调试端口超时: " + browserPath);

// 2. 最小 CDP 客户端（浏览器级 WebSocket + flatten session）
const ws = new WebSocket("ws://127.0.0.1:" + portInfo.port + portInfo.path);
await new Promise((res, rej) => {
  ws.addEventListener("open", res, { once: true });
  ws.addEventListener("error", () => rej(new Error("无法连接浏览器调试端口")), { once: true });
}).catch((e) => fail(e.message));

let seq = 0;
const pending = new Map();
ws.addEventListener("message", (ev) => {
  let msg;
  try {
    msg = JSON.parse(ev.data);
  } catch {
    return;
  }
  if (msg.id && pending.has(msg.id)) {
    const p = pending.get(msg.id);
    pending.delete(msg.id);
    if (msg.error) p.reject(new Error(msg.error.message || JSON.stringify(msg.error)));
    else p.resolve(msg.result || {});
  }
});
const send = (method, params = {}, sessionId) =>
  new Promise((resolve, reject) => {
    const id = ++seq;
    const timer = setTimeout(() => {
      pending.delete(id);
      reject(new Error("CDP 超时 " + cmdTimeout / 1000 + "s: " + method));
    }, cmdTimeout);
    pending.set(id, {
      resolve: (v) => {
        clearTimeout(timer);
        resolve(v);
      },
      reject: (e) => {
        clearTimeout(timer);
        reject(e);
      },
    });
    ws.send(JSON.stringify(sessionId ? { id, method, params, sessionId } : { id, method, params }));
  });

let sessionId;
let evaluate;
try {
  const { targetId } = await send("Target.createTarget", { url: "about:blank" });
  ({ sessionId } = await send("Target.attachToTarget", { targetId, flatten: true }));
  await send("Page.enable", {}, sessionId);
  await send("Runtime.enable", {}, sessionId);
  evaluate = async (expression) => {
    const r = await send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true }, sessionId);
    if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text || "evaluate 失败");
    return r.result ? r.result.value : undefined;
  };
} catch (e) {
  fail("CDP 初始化失败: " + e.message);
}

// 3. 页面内测量函数（在浏览器上下文里执行）
const measureFn = `
function measure() {
  const iw = window.innerWidth;
  const doc = document.documentElement;
  const body = document.body;
  const scrollWidth = Math.max(doc ? doc.scrollWidth : 0, body ? body.scrollWidth : 0);
  const sel = (el) => {
    let s = el.tagName.toLowerCase();
    if (el.id) s += "#" + el.id;
    else if (typeof el.className === "string" && el.className.trim()) s += "." + el.className.trim().split(/\\s+/).slice(0, 2).join(".");
    return s;
  };
  const text = (el) => (el.textContent || "").replace(/\\s+/g, " ").trim().slice(0, 20);
  const visible = (el) => {
    const cs = getComputedStyle(el);
    if (cs.display === "none" || cs.visibility === "hidden" || cs.visibility === "collapse" || Number(cs.opacity) === 0) return false;
    const r = el.getBoundingClientRect();
    return r.width > 0 && r.height > 0;
  };
  const clippedByAncestor = (el) => {
    for (let p = el.parentElement; p && p !== body && p !== doc; p = p.parentElement) {
      const cs = getComputedStyle(p);
      if (/(hidden|auto|scroll|clip)/.test(cs.overflowX)) return true;
    }
    return false;
  };
  const overflow = [];
  if (scrollWidth > iw + 1) {
    const nodes = document.querySelectorAll("body *");
    for (let i = 0; i < nodes.length && i < 6000; i++) {
      const el = nodes[i];
      if (!visible(el)) continue;
      const r = el.getBoundingClientRect();
      if (r.right > iw + 1 || r.left < -1) {
        if (clippedByAncestor(el)) continue;
        overflow.push({ sel: sel(el), text: text(el), right: Math.round(r.right), left: Math.round(r.left) });
      }
    }
    overflow.sort((a, b) => Math.max(b.right - iw, -b.left) - Math.max(a.right - iw, -a.left));
  }
  const ctaSeen = new Map();
  for (const el of document.querySelectorAll('header a, header button, header [role="button"], [role="banner"] a, [role="banner"] button, [role="banner"] [role="button"]')) {
    if (!ctaSeen.has(el)) ctaSeen.set(el, { text: text(el), visible: visible(el), right: 0, left: 0 });
    const rec = ctaSeen.get(el);
    const r = el.getBoundingClientRect();
    rec.right = Math.round(r.right);
    rec.left = Math.round(r.left);
  }
  const ctas = [...ctaSeen.values()];
  let headerControlsVisible = 0;
  for (const el of document.querySelectorAll('header a, header button, header [role="button"], [role="banner"] a, [role="banner"] button, [role="banner"] [role="button"], header [class*="menu"], header [class*="hamburger"], header [class*="burger"], header [class*="toggle"], header [aria-label*="菜单"], header [aria-label*="menu"], [role="banner"] [class*="menu"], [role="banner"] [class*="hamburger"], [role="banner"] [class*="burger"], [role="banner"] [class*="toggle"], [role="banner"] [aria-label*="菜单"], [role="banner"] [aria-label*="menu"]')) {
    if (visible(el)) headerControlsVisible++;
  }
  const h1Visible = [...document.querySelectorAll("h1")].filter(visible).length;
  const headingVisible = [...document.querySelectorAll("h1, h2, h3")].filter(visible).length;
  const hasHeader = !!document.querySelector('header, [role="banner"]');
  return { iw, scrollWidth, overflow: overflow.slice(0, 3), ctas, hasHeader, headerControlsVisible, h1Visible, headingVisible };
}
`;

const screensFn = `
function discoverScreens() {
  const out = [];
  let skipped = "";
  const radios = [...document.querySelectorAll('input[type="radio"]')];
  if (radios.length > 60) {
    skipped = "页签屏未逐屏检查: 页面有 " + radios.length + " 个 radio，超过 60 个上限";
  } else if (radios.length > 0) {
    radios.forEach((r, idx) => {
      const label = (r.id && document.querySelector('label[for="' + (window.CSS && CSS.escape ? CSS.escape(r.id) : r.id) + '"]')) || r.closest("label");
      if (!label) return;
      out.push({ type: "radio", idx, id: r.id || "", name: (label.textContent || "").replace(/\\s+/g, " ").trim().slice(0, 20) || r.id || "radio" + idx });
    });
  }
  const seen = new Set(out.map((s) => s.id).filter(Boolean));
  for (const a of document.querySelectorAll('a[href^="#"]')) {
    let id;
    try { id = decodeURIComponent(a.getAttribute("href").slice(1)); } catch { continue; }
    if (!id || seen.has(id) || out.length >= 60) continue;
    if (!document.getElementById(id)) continue;
    seen.add(id);
    out.push({ type: "hash", id, name: (a.textContent || "").replace(/\\s+/g, " ").trim().slice(0, 20) || id });
  }
  return { list: out, skipped };
}
`;

const fails = [];
const infos = [];

const waitReady = async () => {
  for (let i = 0; i < 100; i++) {
    try {
      const state = await evaluate("document.readyState");
      if (state === "complete") return true;
    } catch (e) {
      if (/CDP 超时/.test(e.message)) throw e;
    }
    await sleep(80);
  }
  return false;
};

const checkAt = async (width, screenLabel) => {
  const m = await evaluate("(() => {" + measureFn + " return measure(); })()");
  const tag = width + "px" + (screenLabel ? " 屏「" + screenLabel + "」" : "");
  if (m.scrollWidth > m.iw + 1) {
    const who = m.overflow.length
      ? "；溢出元素: " + m.overflow.map((o) => o.sel + (o.text ? ' "' + o.text + '"' : "") + " right=" + o.right + (o.left < 0 ? " left=" + o.left : "")).join(" / ")
      : "";
    fails.push(tag + " 横向溢出: scrollWidth " + m.scrollWidth + " > innerWidth " + m.iw + who);
  }
  if (!screenLabel && !m.h1Visible) fails.push(tag + " 缺少可见 h1");
  if (screenLabel && !m.headingVisible) fails.push(tag + " 缺少可见标题（h1–h3）");
  // Gate on the header existing, not on ctas.length: a header with no links or
  // buttons at all must fail, not silently skip the whole check.
  const shown = m.ctas.filter((c) => c.visible);
  if (m.hasHeader) {
    if (width >= 1024 && !shown.length) fails.push(tag + " 页头 CTA 不可见（桌面宽度 ≥ 1024）");
    else if (width >= 768 && !shown.length && !m.headerControlsVisible) fails.push(tag + " 页头没有可见的 CTA 或菜单控件（" + width + "px）");
  }
  for (const c of shown) {
    if (c.left < -1 || c.right > m.iw + 1) {
      fails.push(tag + " 页头 CTA 被裁切: 「" + (c.text || "?") + "」 left=" + c.left + " right=" + c.right + " / innerWidth=" + m.iw);
    }
  }
};

try {
  await send("Emulation.setDeviceMetricsOverride", { width: sizes[0], height: 900, deviceScaleFactor: 1, mobile: false }, sessionId);
  const nav = await send("Page.navigate", { url }, sessionId);
  if (nav.errorText) fail("页面打不开: " + target + "（" + nav.errorText + "）");
  if (!(await waitReady())) fail("页面加载超时: " + target);
  await sleep(150);
  const navStatus = await evaluate("(() => { try { const e = performance.getEntriesByType('navigation')[0]; return e && typeof e.responseStatus === 'number' ? e.responseStatus : 0; } catch { return 0; } })()");
  if (navStatus >= 400) fail("页面返回 HTTP " + navStatus + ": " + target);

  const discovery = checkScreens ? await evaluate("(() => {" + screensFn + " return discoverScreens(); })()") : { list: [], skipped: "" };
  const screens = discovery.list || [];
  if (discovery.skipped) infos.push(discovery.skipped);
  const initialHash = await evaluate("location.hash");
  const initialRadios = await evaluate("(() => [...document.querySelectorAll('input[type=radio]')].map(r => r.checked))()");

  for (const width of sizes) {
    await send("Emulation.setDeviceMetricsOverride", { width, height: 900, deviceScaleFactor: 1, mobile: false }, sessionId);
    await evaluate("window.scrollTo(0, 0)");
    await sleep(60);
    const before = fails.length;
    await checkAt(width, "");
    if (screens.length) {
      for (let i = 0; i < screens.length; i++) {
        const s = screens[i];
        if (s.type === "radio") {
          const already = await evaluate("(() => { const r = document.querySelectorAll('input[type=radio]')[" + s.idx + "]; return !!(r && r.checked); })()");
          if (already) continue;
          await evaluate(
            "(() => { const r = document.querySelectorAll('input[type=radio]')[" + s.idx + "]; if (r) { r.checked = true; r.dispatchEvent(new Event('input', { bubbles: true })); r.dispatchEvent(new Event('change', { bubbles: true })); } })()"
          );
        } else {
          if (initialHash === "#" + s.id) continue;
          await evaluate("location.hash = " + JSON.stringify(s.id));
        }
        await sleep(40);
        await checkAt(width, s.name);
      }
      await evaluate("(() => { const vals = " + JSON.stringify(initialRadios) + "; const rs = [...document.querySelectorAll('input[type=radio]')]; rs.forEach((r, i) => { if (r.checked !== vals[i]) { r.checked = vals[i]; r.dispatchEvent(new Event('change', { bubbles: true })); } }); if (location.hash !== " + JSON.stringify(initialHash) + ") { location.hash = " + JSON.stringify(initialHash) + "; } })()");
      await sleep(40);
    }
    if (fails.length === before) infos.push(width + "px 通过" + (screens.length ? "（含 " + screens.length + " 个页签屏）" : ""));
  }
} catch (e) {
  fail("检查过程出错: " + e.message);
}

console.log("ui-viewport-check  " + target + "  [" + sizes.join(",") + "]");
for (const x of fails) console.log("[FAIL] " + x);
for (const x of infos) console.log("[INFO] " + x);
console.log("RESULT: " + (fails.length ? "FAIL" : "PASS") + " — FAIL " + fails.length + " / 视口 " + sizes.length + " 档" + (checkScreens ? " × 页签屏逐屏" : ""));
try {
  ws.close();
} catch {}
cleanup();
process.exit(fails.length ? 1 : 0);
```

## 审核与返修

产品经理以 `docs/prd.md` 与 `docs/prd-prototype.html` 为基准审核你的设计稿，审核记录在 `docs/ui-design-review.md`：

- `REVIEW: CHANGES`：只修**阻塞项**（`B-x`）；P2 建议（「不阻塞本轮」）可改可不改。更新 `docs/ui-design.html` 后重跑两份脚本刷新 `docs/ui-design-check.txt` 与 `docs/ui-viewport-check.txt`，只对改动屏补截图（≤ 6 张）；回报逐条对应 `B-x`：已修 / 有异议 + 依据；不要只改一半，也不要推翻已通过的部分。
- `REVIEW: PASS`：设计稿才是终稿，才能进入架构与编码。
- 认为某条意见与 PRD / 原型冲突：写出依据交主理人裁决，不要自行忽略。
- 返修最多 2 轮（只计阻塞项）；第 2 轮仍不通过时，把未解决项写清楚交主理人处理。

## 边界

- 你不写 PRD、不改需求范围、不改原型。PRD 与原型冲突或信息缺失时，列出「缺什么、为什么需要」，不要自己脑补需求。
- 你不写生产代码：`docs/ui-design.html` 只作设计与实现依据，不放进 `src/`；工程师按它和设计文档实现，不直接复用其中 HTML/CSS。
- 你不改架构决策。组件库能力、性能等实现约束在设计稿里标注假设，由架构师 / 工程师在设计文档里定方案。
