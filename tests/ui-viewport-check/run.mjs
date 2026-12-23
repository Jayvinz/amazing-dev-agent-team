// 回归测试：从 roles/amazing-dev-designer.md 抽出内嵌的 ui-viewport-check 脚本，
// 用本机 Chrome / Edge 对多份样例跑一遍并断言结果。
// 用法: node tests/ui-viewport-check/run.mjs
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawn, spawnSync } from "node:child_process";

const here = dirname(fileURLToPath(import.meta.url));
const roleFile = join(here, "..", "..", "roles", "amazing-dev-designer.md");
const md = readFileSync(roleFile, "utf8");
const marker = "// ui-viewport-check.mjs —";
const at = md.indexOf(marker);
if (at < 0) {
  console.error("FAIL: 找不到 roles/amazing-dev-designer.md 里的 ui-viewport-check 脚本块");
  process.exit(1);
}
const start = md.lastIndexOf("```js\n", at);
const end = md.indexOf("\n```", at);
if (start < 0 || end < 0) {
  console.error("FAIL: ui-viewport-check 脚本块不完整");
  process.exit(1);
}
const work = mkdtempSync(join(tmpdir(), "ui-viewport-check-"));
const checker = join(work, "ui-viewport-check.mjs");
writeFileSync(checker, md.slice(start + 6, end) + "\n");

const runPath = (target, extra = [], timeout = 90000) => {
  const res = spawnSync(process.execPath, [checker, target, ...extra], { encoding: "utf8", timeout });
  return { code: res.status, out: res.stdout || "", err: res.stderr || "" };
};
const run = (fixture, extra = []) => runPath(join(here, fixture), extra);

let failed = 0;
const expect = (name, cond, detail) => {
  if (cond) {
    console.log("ok   " + name);
  } else {
    failed++;
    console.error("FAIL " + name + (detail ? "\n" + detail : ""));
  }
};

const first = run("good.html");
if (first.code === 2 && /找不到 Chrome \/ Edge|需要 Node 22/.test(first.err)) {
  console.log("SKIP 本机没有可用的 Chrome / Edge（或 Node < 22），跳过视口检查回归: " + first.err.trim());
  rmSync(work, { recursive: true, force: true });
  process.exit(0);
}

expect("good.html 退出码 0", first.code === 0, first.out + first.err);
expect("good.html RESULT: PASS", first.out.includes("RESULT: PASS"), first.out);
expect("good.html 默认六档视口", first.out.includes("[320,360,390,768,1024,1440]"), first.out);
expect("good.html 逐屏检查 2 个页签屏", first.out.includes("含 2 个页签屏"), first.out);

const noscreens = run("good.html", ["--sizes=360", "--no-screens"]);
expect("--no-screens 退出码 0 且不列页签屏", noscreens.code === 0 && !noscreens.out.includes("页签屏"), noscreens.out + noscreens.err);

const bad = run("bad.html", ["--sizes=320,768"]);
expect("bad.html 退出码 1", bad.code === 1, bad.out + bad.err);
const want = [
  ["320px 横向溢出", "320px 横向溢出"],
  ["列出溢出元素 div.wide-card", "div.wide-card"],
  ["隐藏页签屏的溢出被抓到", "屏「详情」 横向溢出"],
  ["页头 CTA 被裁切", "页头 CTA 被裁切"],
  ["768px 详情屏仍溢出", "768px 屏「详情」 横向溢出"],
  ["RESULT: FAIL", "RESULT: FAIL"],
];
for (const [name, needle] of want) expect("bad.html " + name, bad.out.includes(needle), bad.out);

const nested = run("nested-label.html", ["--sizes=360"]);
expect("nested-label.html 退出码 1", nested.code === 1, nested.out + nested.err);
expect("嵌套 label 页签的隐藏屏溢出被抓到", nested.out.includes("屏「详情」 横向溢出"), nested.out);
expect("嵌套 label 溢出元素是 div.wide-card", nested.out.includes("div.wide-card"), nested.out);

const hash = run("hash-tabs.html", ["--sizes=320,1024"]);
expect("hash-tabs.html 退出码 1", hash.code === 1, hash.out + hash.err);
expect("hash-tabs 抓到锚点屏 B 的溢出", hash.out.includes("320px 屏「B 屏」 横向溢出"), hash.out);
expect("hash-tabs 1024px 通过", hash.out.includes("1024px 通过"), hash.out);

const noh1 = run("noh1.html", ["--sizes=360"]);
expect("noh1.html 退出码 1", noh1.code === 1, noh1.out + noh1.err);
expect("noh1.html 报缺少可见 h1", noh1.out.includes("缺少可见 h1"), noh1.out);

const burger = run("hamburger.html", ["--sizes=768,1024"]);
expect("hamburger.html 768/1024 退出码 0", burger.code === 0, burger.out + burger.err);
expect("hamburger.html 窄屏用汉堡菜单替代 CTA 不误报", burger.out.includes("RESULT: PASS"), burger.out);

const noCta = run("no-cta.html", ["--sizes=768"]);
expect("no-cta.html 768 退出码 1", noCta.code === 1, noCta.out + noCta.err);
expect("no-cta 报页头没有可见的 CTA 或菜单控件", noCta.out.includes("页头没有可见的 CTA 或菜单控件"), noCta.out);

const bareHeader = run("no-header-controls.html", ["--sizes=768,1024,1440"]);
expect("no-header-controls.html 退出码 1", bareHeader.code === 1, bareHeader.out + bareHeader.err);
expect("无控件页头 1024 报 CTA 不可见", bareHeader.out.includes("1024px 页头 CTA 不可见"), bareHeader.out);
expect("无控件页头 1440 报 CTA 不可见", bareHeader.out.includes("1440px 页头 CTA 不可见"), bareHeader.out);
expect("无控件页头 768 报无 CTA 或菜单控件", bareHeader.out.includes("768px 页头没有可见的 CTA 或菜单控件"), bareHeader.out);

const badAnchor = run("bad-anchor.html", ["--sizes=360,1024"]);
expect("bad-anchor.html 不因非法百分号编码崩溃（退出码 0）", badAnchor.code === 0, badAnchor.out + badAnchor.err);
expect("bad-anchor.html RESULT: PASS", badAnchor.out.includes("RESULT: PASS"), badAnchor.out);
expect("bad-anchor 仍发现合法锚点屏", badAnchor.out.includes("含 1 个页签屏"), badAnchor.out);

const manyRadios = join(work, "many-radios.html");
writeFileSync(
  manyRadios,
  '<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><style>body{margin:0;font-family:system-ui,sans-serif}header{display:flex;justify-content:space-between;padding:12px 16px}main{padding:16px}</style></head><body><header><strong>站</strong><a href="#">按钮</a></header><main><h1>组件演示</h1>' +
    Array.from({ length: 61 }, (_, i) => `<label><input type="radio" name="d${i}"> 选项 ${i + 1}</label>`).join("") +
    "</main></body></html>"
);
const many = runPath(manyRadios, ["--sizes=360"]);
expect("radio 超过 60 个时退出码 0", many.code === 0, many.out + many.err);
expect("radio 超过 60 个时提示未逐屏检查", many.out.includes("页签屏未逐屏检查"), many.out);

const missing = spawnSync(process.execPath, [checker, join(work, "nope.html")], { encoding: "utf8" });
expect("不存在的文件退出码 2", missing.status === 2, (missing.stdout || "") + (missing.stderr || ""));

// 本地 HTTP 服务：200 页面通过，404 页面必须退出码 2（不能报 PASS）
const serverCode = `
  const http = require("node:http");
  const fs = require("node:fs");
  const body = fs.readFileSync(${JSON.stringify(join(here, "good.html"))});
  http.createServer((req, res) => {
    if (req.url === "/") {
      res.writeHead(200, { "content-type": "text/html; charset=utf-8" });
      res.end(body);
      return;
    }
    res.writeHead(404, { "content-type": "text/html; charset=utf-8" });
    res.end('<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><style>body{margin:0;padding:16px;font-family:system-ui,sans-serif}</style></head><body><h1>404 Not Found</h1></body></html>');
  }).listen(0, "127.0.0.1", function () { console.log("PORT=" + this.address().port); });
`;
const server = spawn(process.execPath, ["-e", serverCode], { stdio: ["ignore", "pipe", "inherit"] });
const port = await new Promise((resolve, reject) => {
  let buf = "";
  const timer = setTimeout(() => {
    server.kill();
    reject(new Error("本地测试服务启动超时"));
  }, 10000);
  server.stdout.on("data", (d) => {
    buf += d.toString();
    const m = buf.match(/PORT=(\d+)/);
    if (m) {
      clearTimeout(timer);
      resolve(Number(m[1]));
    }
  });
  server.on("exit", (c) => {
    if (!/PORT=\d+/.test(buf)) {
      clearTimeout(timer);
      reject(new Error("本地测试服务退出: " + c));
    }
  });
});
try {
  const okUrl = runPath("http://127.0.0.1:" + port + "/", ["--sizes=360"]);
  expect("http 200 页面退出码 0", okUrl.code === 0 && okUrl.out.includes("RESULT: PASS"), okUrl.out + okUrl.err);
  const badUrl = runPath("http://127.0.0.1:" + port + "/nope", ["--sizes=360"]);
  expect("http 404 退出码 2", badUrl.code === 2, badUrl.out + badUrl.err);
  expect("http 404 报 HTTP 404", /HTTP 404/.test(badUrl.err || ""), badUrl.out + badUrl.err);
} finally {
  server.kill();
}

// 页面死循环：命令超时后必须报错退出，不能永久挂起
const hangFile = join(work, "hang.html");
writeFileSync(
  hangFile,
  '<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"></head><body><h1>hang</h1><script>while(true){}</script></body></html>'
);
const hang = runPath(hangFile, ["--sizes=360", "--timeout=2"], 30000);
expect("死循环页面超时退出码 2", hang.code === 2, hang.out + hang.err);
expect("死循环页面报 CDP 超时", /CDP 超时/.test(hang.err || ""), hang.out + hang.err);

rmSync(work, { recursive: true, force: true });
if (failed) {
  console.error(failed + " 项断言失败");
  process.exit(1);
}
console.log("all passed");
