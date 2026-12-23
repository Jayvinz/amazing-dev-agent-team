// 安装器回归测试：对 bin/install.sh 与 bin/install.ps1 做端到端冒烟。
// 用法: node tests/install/run.mjs
// 只写临时目录（临时 HOME / 临时项目 / 临时 -d 目标），不会碰真实安装目录。
import {
  mkdtempSync, rmSync, readFileSync, writeFileSync, existsSync, mkdirSync,
  cpSync, readdirSync, statSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, "..", "..");
const isWin = process.platform === "win32";
const work = mkdtempSync(join(tmpdir(), "ast-install-test-"));

const winPath = (p) => p.replace(/\\/g, "/");

function findBash() {
  const candidates = [process.env.AST_BASH, "bash"];
  if (isWin) {
    candidates.push("C:/Program Files/Git/bin/bash.exe", "C:/Program Files/Git/usr/bin/bash.exe");
  }
  for (const exe of candidates.filter(Boolean)) {
    const r = spawnSync(exe, ["--version"], { encoding: "utf8" });
    if (!r.error && r.status === 0) return exe;
  }
  return null;
}

function findPowerShell() {
  if (!isWin) return null;
  for (const exe of ["powershell.exe", "pwsh.exe", "pwsh"]) {
    const r = spawnSync(exe, ["-NoProfile", "-Command", "$PSVersionTable.PSVersion.Major"], { encoding: "utf8" });
    if (!r.error && r.status === 0) return exe;
  }
  return null;
}

const bashExe = findBash();
const psExe = findPowerShell();
if (!bashExe) {
  console.log("SKIP 本机找不到 bash，跳过安装器回归");
  rmSync(work, { recursive: true, force: true });
  process.exit(0);
}

const runBash = (args, { env = {}, cwd = repo } = {}) => {
  const r = spawnSync(bashExe, [join(repo, "bin", "install.sh"), ...args], {
    encoding: "utf8",
    cwd,
    env: { ...process.env, ...env },
    timeout: 180000,
  });
  return { code: r.status, out: (r.stdout || "") + (r.stderr || ""), error: r.error };
};

const runPs = (args, { env = {}, cwd = repo } = {}) => {
  const r = spawnSync(psExe, [
    "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
    "-File", join(repo, "bin", "install.ps1"), ...args,
  ], {
    encoding: "utf8",
    cwd,
    env: { ...process.env, ...env },
    timeout: 180000,
  });
  return { code: r.status, out: (r.stdout || "") + (r.stderr || ""), error: r.error };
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

const dirs = (p) => (existsSync(p) ? readdirSync(p) : []);
const textFiles = (root) => {
  const out = [];
  const walk = (d) => {
    for (const name of dirs(d)) {
      const p = join(d, name);
      if (statSync(p).isDirectory()) walk(p);
      else if (/\.(md|toml|json)$/i.test(name)) out.push(p);
    }
  };
  walk(root);
  return out;
};
const unresolved = (root) => textFiles(root).filter((p) => readFileSync(p, "utf8").includes("{{"));

const writeJson = (p, text) => {
  mkdirSync(dirname(p), { recursive: true });
  writeFileSync(p, text);
};
const marketplacePath = (home) =>
  join(home, ".workbuddy", "plugins", "marketplaces", "my-experts", ".codebuddy-plugin", "marketplace.json");
const parseMarketplace = (p) => {
  try {
    const j = JSON.parse(readFileSync(p, "utf8"));
    return { ok: true, names: (j.plugins || []).map((x) => x && x.name) };
  } catch (e) {
    return { ok: false, error: e.message, names: [] };
  }
};
const hasTmpLeftover = (dir) => dirs(dir).some((n) => n.endsWith(".tmp"));

// ---------- bash ----------

const bashAll = join(work, "bash-all");
const bashAllRes = runBash(["-p", "all", "-d", bashAll, "-P", "legend"]);
expect("bash: -p all -d 多平台预览退出码 0", bashAllRes.code === 0, bashAllRes.out);
const memberRoles = ["product-manager", "designer", "architect", "engineer", "qa-engineer"];
for (const [plat, ext] of [["codebuddy", "md"], ["claude", "md"], ["opencode", "md"], ["codex", "toml"], ["omp", "md"]]) {
  const leadExt = plat === "codex" ? "md" : ext;
  const ok = existsSync(join(bashAll, plat, `amazing-dev-lead.${leadExt}`)) &&
    memberRoles.every((role) => existsSync(join(bashAll, plat, `amazing-dev-${role}.${ext}`)));
  expect(`bash: -p all 写出 ${plat} 六个角色（成员 ${ext} / 主理人 ${leadExt}）`, ok, dirs(join(bashAll, plat)).join(", "));
}
expect("bash: -p all 的 codex 主理人留在自己的子目录内",
  existsSync(join(bashAll, "codex", "amazing-dev-lead.md")) && !existsSync(join(bashAll, "amazing-dev-lead.md")));
expect("bash: -p all 的 omp 主理人留在自己的子目录内",
  existsSync(join(bashAll, "omp", "amazing-dev-lead.md")) && !existsSync(join(bashAll, "amazing-dev-lead.md")));
expect("bash: -p all 写出 workbuddy 包文件",
  existsSync(join(bashAll, "workbuddy", ".codebuddy-plugin", "plugin.json")) &&
  existsSync(join(bashAll, "workbuddy", "agents", "amazing-dev-lead.md")));
expect("bash: -p all 产物无未解析占位符", unresolved(bashAll).length === 0, unresolved(bashAll).join("\n"));

const bashCodexParent = join(work, "bash-codex-parent");
mkdirSync(join(bashCodexParent, "out"), { recursive: true });
const bashCodexRes = runBash(["-p", "codex", "-d", join(bashCodexParent, "out"), "-P", "plain"]);
expect("bash: 单目标 codex -d 退出码 0", bashCodexRes.code === 0, bashCodexRes.out);
expect("bash: 单目标 codex -d 主理人留在目标目录内",
  existsSync(join(bashCodexParent, "out", "amazing-dev-lead.md")) &&
  !existsSync(join(bashCodexParent, "amazing-dev-lead.md")),
  dirs(bashCodexParent).join(", "));

const bashOmpParent = join(work, "bash-omp-parent");
mkdirSync(join(bashOmpParent, "out"), { recursive: true });
const bashOmpRes = runBash(["-p", "omp", "-d", join(bashOmpParent, "out"), "-P", "plain"]);
expect("bash: 单目标 omp -d 主目录不外泄",
  bashOmpRes.code === 0 &&
  existsSync(join(bashOmpParent, "out", "amazing-dev-lead.md")) &&
  !existsSync(join(bashOmpParent, "amazing-dev-lead.md")),
  bashOmpRes.out + "\nparent=" + dirs(bashOmpParent).join(","));

const bashProj = join(work, "bash-project-empty");
mkdirSync(bashProj, { recursive: true });
const bashHome = join(work, "bash-home");
mkdirSync(bashHome, { recursive: true });
const bashProjRes = runBash(["-p", "all", "-s", "project", "-P", "plain"], {
  cwd: bashProj,
  env: { HOME: bashHome },
});
expect("bash: 空项目目录 -s project -p all 不写任何平台目录", dirs(bashProj).length === 0, dirs(bashProj).join(", "));
expect("bash: 空项目目录 -s project -p all 明确报错", bashProjRes.code !== 0, bashProjRes.out);

const bashBadOpt = runBash(["-p"]);
expect("bash: 选项缺值明确报错", bashBadOpt.code !== 0 && /missing value for -p/.test(bashBadOpt.out), bashBadOpt.out);

// 渲染失败时临时目录必须清理干净（codex 产出 .toml，不能只清 *.md）
const leakRepo = join(work, "leak-repo");
for (const d of ["bin", "roles", "adapters", "personas"]) {
  cpSync(join(repo, d), join(leakRepo, d), { recursive: true });
}
writeFileSync(
  join(leakRepo, "roles", "amazing-dev-designer.md"),
  readFileSync(join(leakRepo, "roles", "amazing-dev-designer.md"), "utf8") + "\n{{bogus.placeholder}}\n"
);
const leakTmp = join(work, "leak-tmp");
mkdirSync(leakTmp, { recursive: true });
const leakOut = join(work, "leak-out");
const leakRes = spawnSync(bashExe, [join(leakRepo, "bin", "install.sh"), "-p", "codex", "-d", leakOut, "-P", "plain"], {
  encoding: "utf8",
  env: { ...process.env, TMPDIR: winPath(leakTmp) },
  timeout: 180000,
});
expect("bash: 未解析占位符导致失败退出", leakRes.status !== 0 && /unresolved/.test((leakRes.stdout || "") + (leakRes.stderr || "")),
  (leakRes.stdout || "") + (leakRes.stderr || ""));
expect("bash: 渲染失败后不写入目标目录", dirs(leakOut).length === 0, dirs(leakOut).join(", "));
expect("bash: 渲染失败后临时目录无 .toml 残留", dirs(leakTmp).length === 0, dirs(leakTmp).join(", "));

// WorkBuddy marketplace 索引：单行空数组、缺 plugins、已有其他插件、一行一个对象
{
  const home = join(work, "bash-mp-inline");
  const mf = marketplacePath(home);
  writeJson(mf, '{\n  "name": "my-experts",\n  "plugins": []\n}\n');
  const reg = runBash(["-p", "workbuddy", "-P", "plain"], { env: { HOME: home } });
  const afterReg = parseMarketplace(mf);
  expect("bash: 单行 plugins 数组注册后仍是合法 JSON 且包含团队",
    reg.code === 0 && afterReg.ok && afterReg.names.includes("amazing-dev-team"),
    reg.out + "\n" + readFileSync(mf, "utf8"));
  const un = runBash(["-p", "workbuddy", "-P", "plain", "-u"], { env: { HOME: home } });
  const afterUn = parseMarketplace(mf);
  expect("bash: 单行 plugins 数组卸载后仍是合法 JSON 且条目已移除",
    un.code === 0 && afterUn.ok && !afterUn.names.includes("amazing-dev-team"),
    un.out + "\n" + readFileSync(mf, "utf8"));
  expect("bash: 单行 plugins 数组流程无 .tmp 残留", !hasTmpLeftover(dirname(mf)), dirs(dirname(mf)).join(", "));
}

{
  const home = join(work, "bash-mp-missing");
  const mf = marketplacePath(home);
  const initial = '{\n  "name": "my-experts"\n}\n';
  writeJson(mf, initial);
  const reg = runBash(["-p", "workbuddy", "-P", "plain"], { env: { HOME: home } });
  expect("bash: 缺 plugins 数组时给警告且不中断", reg.code === 0 && /warning: could not find the plugins array/.test(reg.out), reg.out);
  expect("bash: 缺 plugins 数组时索引原样保留", readFileSync(mf, "utf8") === initial, readFileSync(mf, "utf8"));
  expect("bash: 缺 plugins 数组时无 .tmp 残留", !hasTmpLeftover(dirname(mf)), dirs(dirname(mf)).join(", "));
}

{
  const home = join(work, "bash-mp-other");
  const mf = marketplacePath(home);
  writeJson(mf, `{
  "name": "my-experts",
  "plugins": [
    {
      "name": "other-plugin",
      "source": "./plugins/other-plugin"
    }
  ]
}
`);
  const reg = runBash(["-p", "workbuddy", "-P", "plain"], { env: { HOME: home } });
  const afterReg = parseMarketplace(mf);
  expect("bash: 已有其他插件时注册成功且保留两者",
    reg.code === 0 && afterReg.ok && afterReg.names.includes("other-plugin") && afterReg.names.includes("amazing-dev-team"),
    reg.out + "\n" + readFileSync(mf, "utf8"));
  const un = runBash(["-p", "workbuddy", "-P", "plain", "-u"], { env: { HOME: home } });
  const afterUn = parseMarketplace(mf);
  expect("bash: 卸载后只剩其他插件且 JSON 合法（无尾逗号）",
    un.code === 0 && afterUn.ok && afterUn.names.length === 1 && afterUn.names[0] === "other-plugin",
    un.out + "\n" + readFileSync(mf, "utf8"));
}

{
  const home = join(work, "bash-mp-oneline");
  const mf = marketplacePath(home);
  writeJson(mf, `{
  "name": "my-experts",
  "plugins": [
    {"name": "other-plugin", "source": "./plugins/other-plugin"},
    {"name": "amazing-dev-team", "source": "./plugins/amazing-dev-team"}
  ]
}
`);
  const un = runBash(["-p", "workbuddy", "-P", "plain", "-u"], { env: { HOME: home } });
  const afterUn = parseMarketplace(mf);
  expect("bash: 一行一个对象的索引卸载后合法且不伤及其他插件",
    un.code === 0 && afterUn.ok && afterUn.names.length === 1 && afterUn.names[0] === "other-plugin",
    un.out + "\n" + readFileSync(mf, "utf8"));
}

// ---------- PowerShell ----------

if (!psExe) {
  console.log("SKIP 非 Windows（或找不到 PowerShell），跳过 install.ps1 回归");
} else {
  const psAll = join(work, "ps-all");
  const psAllRes = runPs(["-Platform", "all", "-Dir", psAll, "-Persona", "legend"]);
  expect("ps1: -Platform all -Dir 多平台预览退出码 0", psAllRes.code === 0, psAllRes.out);
  for (const [plat, ext] of [["codebuddy", "md"], ["claude", "md"], ["opencode", "md"], ["codex", "toml"], ["omp", "md"]]) {
    const leadExt = plat === "codex" ? "md" : ext;
    const ok = existsSync(join(psAll, plat, `amazing-dev-lead.${leadExt}`)) &&
      memberRoles.every((role) => existsSync(join(psAll, plat, `amazing-dev-${role}.${ext}`)));
    expect(`ps1: -Platform all 写出 ${plat} 六个角色（成员 ${ext} / 主理人 ${leadExt}）`, ok, dirs(join(psAll, plat)).join(", "));
  }
  expect("ps1: -Platform all 的 codex/omp 主理人留在各自子目录",
    existsSync(join(psAll, "codex", "amazing-dev-lead.md")) &&
    existsSync(join(psAll, "omp", "amazing-dev-lead.md")) &&
    !existsSync(join(psAll, "amazing-dev-lead.md")));
  expect("ps1: -Platform all 写出 workbuddy 包文件",
    existsSync(join(psAll, "workbuddy", ".codebuddy-plugin", "plugin.json")) &&
    existsSync(join(psAll, "workbuddy", "agents", "amazing-dev-lead.md")));
  expect("ps1: -Platform all 产物无未解析占位符", unresolved(psAll).length === 0, unresolved(psAll).join("\n"));

  const psCodexParent = join(work, "ps-codex-parent");
  mkdirSync(join(psCodexParent, "out"), { recursive: true });
  const psCodexRes = runPs(["-Platform", "codex", "-Dir", join(psCodexParent, "out"), "-Persona", "plain"]);
  expect("ps1: 单目标 codex -Dir 主理人留在目标目录内",
    psCodexRes.code === 0 &&
    existsSync(join(psCodexParent, "out", "amazing-dev-lead.md")) &&
    !existsSync(join(psCodexParent, "amazing-dev-lead.md")),
    psCodexRes.out + "\nparent=" + dirs(psCodexParent).join(","));

  const psProj = join(work, "ps-project-empty");
  mkdirSync(psProj, { recursive: true });
  const psProjRes = runPs(["-Platform", "all", "-Scope", "project", "-Persona", "plain"], { cwd: psProj });
  expect("ps1: 空项目目录 -Scope project -Platform all 不写任何平台目录", dirs(psProj).length === 0, dirs(psProj).join(", "));
  expect("ps1: 空项目目录 -Scope project -Platform all 明确报错", psProjRes.code !== 0, psProjRes.out);

  const psHome = join(work, "ps-home-inline");
  const psMf = marketplacePath(psHome);
  writeJson(psMf, '{\n  "name": "my-experts",\n  "plugins": []\n}\n');
  const psReg = runPs(["-Platform", "workbuddy", "-Persona", "plain"], { env: { USERPROFILE: psHome } });
  const psAfterReg = parseMarketplace(psMf);
  expect("ps1: 单行 plugins 数组注册后合法且包含团队",
    psReg.code === 0 && psAfterReg.ok && psAfterReg.names.includes("amazing-dev-team"),
    psReg.out + "\n" + readFileSync(psMf, "utf8"));
  const psUn = runPs(["-Platform", "workbuddy", "-Persona", "plain", "-Uninstall"], { env: { USERPROFILE: psHome } });
  const psAfterUn = parseMarketplace(psMf);
  expect("ps1: 单行 plugins 数组卸载后合法且条目已移除",
    psUn.code === 0 && psAfterUn.ok && !psAfterUn.names.includes("amazing-dev-team"),
    psUn.out + "\n" + readFileSync(psMf, "utf8"));

  const psHomeMissing = join(work, "ps-home-missing");
  const psMfMissing = marketplacePath(psHomeMissing);
  const psInitial = '{\n  "name": "my-experts"\n}\n';
  writeJson(psMfMissing, psInitial);
  const psRegMissing = runPs(["-Platform", "workbuddy", "-Persona", "plain"], { env: { USERPROFILE: psHomeMissing } });
  expect("ps1: 缺 plugins 数组时给警告而非假报成功",
    psRegMissing.code === 0 &&
    /warning: could not find the plugins array/.test(psRegMissing.out) &&
    !/marketplace: registered amazing-dev-team/.test(psRegMissing.out),
    psRegMissing.out);
  expect("ps1: 缺 plugins 数组时索引原样保留", readFileSync(psMfMissing, "utf8") === psInitial, readFileSync(psMfMissing, "utf8"));

  const psHomeOther = join(work, "ps-home-other");
  const psMfOther = marketplacePath(psHomeOther);
  writeJson(psMfOther, `{
  "name": "my-experts",
  "plugins": [
    {
      "name": "other-plugin",
      "source": "./plugins/other-plugin"
    }
  ]
}
`);
  const psRegOther = runPs(["-Platform", "workbuddy", "-Persona", "plain"], { env: { USERPROFILE: psHomeOther } });
  const psOtherAfterReg = parseMarketplace(psMfOther);
  expect("ps1: 已有其他插件时注册成功且保留两者",
    psRegOther.code === 0 && psOtherAfterReg.ok && psOtherAfterReg.names.includes("other-plugin") && psOtherAfterReg.names.includes("amazing-dev-team"),
    psRegOther.out + "\n" + readFileSync(psMfOther, "utf8"));
  const psUnOther = runPs(["-Platform", "workbuddy", "-Persona", "plain", "-Uninstall"], { env: { USERPROFILE: psHomeOther } });
  const psOtherAfterUn = parseMarketplace(psMfOther);
  expect("ps1: 卸载后只剩其他插件且 JSON 合法",
    psUnOther.code === 0 && psOtherAfterUn.ok && psOtherAfterUn.names.length === 1 && psOtherAfterUn.names[0] === "other-plugin",
    psUnOther.out + "\n" + readFileSync(psMfOther, "utf8"));

  const psHomeOneLine = join(work, "ps-home-oneline");
  const psMfOneLine = marketplacePath(psHomeOneLine);
  writeJson(psMfOneLine, `{
  "name": "my-experts",
  "plugins": [
    {"name": "other-plugin", "source": "./plugins/other-plugin"},
    {"name": "amazing-dev-team", "source": "./plugins/amazing-dev-team"}
  ]
}
`);
  const psUnOneLine = runPs(["-Platform", "workbuddy", "-Persona", "plain", "-Uninstall"], { env: { USERPROFILE: psHomeOneLine } });
  const psOneLineAfterUn = parseMarketplace(psMfOneLine);
  expect("ps1: 一行一个对象的索引卸载后合法且不伤及其他插件",
    psUnOneLine.code === 0 && psOneLineAfterUn.ok && psOneLineAfterUn.names.length === 1 && psOneLineAfterUn.names[0] === "other-plugin",
    psUnOneLine.out + "\n" + readFileSync(psMfOneLine, "utf8"));
}

rmSync(work, { recursive: true, force: true });
if (failed) {
  console.error(failed + " 项断言失败");
  process.exit(1);
}
console.log("all passed");
