#!/usr/bin/env node
// 安装 godot-mcp 并生成本机的 DSH bundle 配置（可提交的一键脚本）。
// 用法：node tools/mcp/godot-mcp/setup.mjs [--godot /path/to/Godot]
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../../..");
const mcpDir = path.join(root, ".mcp", "godot");
const bundleDir = path.join(root, ".mcp", "bundle-godot");

function findGodot() {
  const argIdx = process.argv.indexOf("--godot");
  if (argIdx > 0 && process.argv[argIdx + 1]) return process.argv[argIdx + 1];
  if (process.env.GODOT_PATH) return process.env.GODOT_PATH;
  const candidates = [
    "/Applications/Godot.app/Contents/MacOS/Godot",
    "C:/Program Files/Godot/Godot.exe",
    "/usr/bin/godot",
    "/usr/local/bin/godot",
  ];
  for (const p of candidates) if (fs.existsSync(p)) return p;
  return "godot";
}

const godotPath = findGodot();
fs.mkdirSync(mcpDir, { recursive: true });
if (!fs.existsSync(path.join(mcpDir, "package.json"))) {
  fs.writeFileSync(
    path.join(mcpDir, "package.json"),
    JSON.stringify({ name: "godot-mcp", private: true, type: "module" }, null, 2),
  );
}
console.log("安装 @nghialxx/godot-mcp 到", mcpDir);
const res = spawnSync("pnpm", ["add", "@nghialxx/godot-mcp@0.2.0"], {
  cwd: mcpDir,
  stdio: "inherit",
  shell: process.platform === "win32",
});
if (res.status !== 0) {
  console.error("pnpm add 失败，检查 pnpm 是否可用");
  process.exit(res.status ?? 1);
}

const entry = path.join(mcpDir, "node_modules", "@nghialxx", "godot-mcp", "build", "index.js");
if (!fs.existsSync(entry)) {
  console.error("找不到入口文件：", entry);
  process.exit(1);
}
fs.mkdirSync(bundleDir, { recursive: true });
fs.writeFileSync(
  path.join(bundleDir, "package.json"),
  JSON.stringify(
    { name: "bundle-godot", version: "0.0.1", dsh: { bundle: "cordis.patch.yml" }, private: true },
    null,
    2,
  ),
);
const yml = `- insert:
    - id: godot-mcp
      name: '@deepseek-ai/dsh-mcp-client'
      config:
        serverName: godot
        transport: stdio
        command: ${process.execPath}
        args:
          - ${entry}
        cwd: ${root}
        env:
          GODOT_PATH: ${godotPath}
        failOnStartupError: false
`;
fs.writeFileSync(path.join(bundleDir, "cordis.patch.yml"), yml);
console.log("已写入", path.join(bundleDir, "cordis.patch.yml"));
console.log("Godot:", godotPath);
console.log("\n下一步：在 DSH 里执行 plugin_manager install_bundle target=" + bundleDir + "，然后重启 DSH。");
