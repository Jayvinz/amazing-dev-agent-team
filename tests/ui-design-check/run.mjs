// 回归测试：从 roles/amazing-dev-designer.md 抽出内嵌的 ui-design-check 脚本，
// 对 good / nopairs / bad 三份样例跑一遍并断言结果。用法: node tests/ui-design-check/run.mjs
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const here = dirname(fileURLToPath(import.meta.url));
const roleFile = join(here, "..", "..", "roles", "amazing-dev-designer.md");
const md = readFileSync(roleFile, "utf8");
const marker = "// ui-design-check.mjs —";
const at = md.indexOf(marker);
const start = at < 0 ? -1 : md.lastIndexOf("```js\n", at);
const end = at < 0 ? -1 : md.indexOf("\n```", at);
if (start < 0 || end < 0) {
  console.error("FAIL: 找不到 roles/amazing-dev-designer.md 里的 ui-design-check 脚本块");
  process.exit(1);
}
const work = mkdtempSync(join(tmpdir(), "ui-design-check-"));
const checker = join(work, "ui-design-check.mjs");
writeFileSync(checker, md.slice(start + 6, end) + "\n");

const run = (fixture) => {
  const res = spawnSync(process.execPath, [checker, join(here, fixture)], { encoding: "utf8" });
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

const good = run("good.html");
expect("good.html 退出码 0", good.code === 0, good.out + good.err);
expect("good.html RESULT: PASS", good.out.includes("RESULT: PASS"), good.out);
expect("good.html 5 组对比度全部核验（含半透明前景合成与百分比 alpha）", good.out.includes("对照表 5 组"), good.out);
expect("good.html data-id 不误报重复 id", !good.out.includes("重复 id"), good.out);

const nopairs = run("nopairs.html");
expect("nopairs.html 退出码 1", nopairs.code === 1, nopairs.out + nopairs.err);
expect("nopairs.html 报未核验对比度", nopairs.out.includes("没有任何前景/背景组合被核验"), nopairs.out);
expect("nopairs.html RESULT: FAIL", nopairs.out.includes("RESULT: FAIL"), nopairs.out);

const bad = run("bad.html");
expect("bad.html 退出码 1", bad.code === 1, bad.out + bad.err);
const want = [
  ["协议相对脚本算外部请求", "//cdn.example.com/x.js"],
  ["https 样式表算外部请求", "https://cdn.example.com/a.css"],
  ["标题跳级", "标题跳级"],
  ["重复 id", "重复 id"],
  ["悬空 href", "href → missing"],
  ["悬空 label for", "for → nope"],
  ["半透明前景按合成后 3.98 判不达标", "对比度不足 3.98 < 4.5"],
  ["rgba 百分比 alpha 按 0.5 合成后 3.98 判不达标", "对比度不足 3.98 < 4.5: 百分比 alpha"],
  ["现代语法 rgb(0 0 0 / 30%) 按 2.11 判不达标", "对比度不足 2.11 < 4.5: 现代语法百分比 alpha"],
  ["large 写成字符串不放松到 3.0", "对比度不足 3.03 < 4.5"],
  ["无法解析颜色记 FAIL", "对比度: 无法解析颜色"],
  ["半透明背景记 FAIL", "对比度: 背景色半透明"],
  ["RESULT: FAIL", "RESULT: FAIL"],
];
for (const [name, needle] of want) expect("bad.html " + name, bad.out.includes(needle), bad.out);
expect("bad.html 百分比颜色不再输出 NaN", !bad.out.includes("NaN"), bad.out);

rmSync(work, { recursive: true, force: true });
if (failed) {
  console.error(failed + " 项断言失败");
  process.exit(1);
}
console.log("all passed");
