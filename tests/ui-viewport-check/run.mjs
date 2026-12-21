// 回归测试：从 roles/amazing-dev-designer.md 抽出内嵌的 ui-viewport-check 脚本，
// 用本机 Chrome / Edge 对 good / bad / hash-tabs / noh1 四份样例跑一遍并断言结果。
// 用法: node tests/ui-viewport-check/run.mjs
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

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

const run = (fixture, extra = []) => {
  const res = spawnSync(process.execPath, [checker, join(here, fixture), ...extra], { encoding: "utf8", timeout: 90000 });
  return { code: res.status, out: res.stdout || "", err: res.stderr || "" };
};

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

const hash = run("hash-tabs.html", ["--sizes=320,1024"]);
expect("hash-tabs.html 退出码 1", hash.code === 1, hash.out + hash.err);
expect("hash-tabs 抓到锚点屏 B 的溢出", hash.out.includes("320px 屏「B 屏」 横向溢出"), hash.out);
expect("hash-tabs 1024px 通过", hash.out.includes("1024px 通过"), hash.out);

const noh1 = run("noh1.html", ["--sizes=360"]);
expect("noh1.html 退出码 1", noh1.code === 1, noh1.out + noh1.err);
expect("noh1.html 报缺少可见 h1", noh1.out.includes("缺少可见 h1"), noh1.out);

const missing = spawnSync(process.execPath, [checker, join(work, "nope.html")], { encoding: "utf8" });
expect("不存在的文件退出码 2", missing.status === 2, (missing.stdout || "") + (missing.stderr || ""));

rmSync(work, { recursive: true, force: true });
if (failed) {
  console.error(failed + " 项断言失败");
  process.exit(1);
}
console.log("all passed");
