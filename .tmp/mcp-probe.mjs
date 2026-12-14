import { spawn } from "node:child_process";

const bin = "/Applications/KimiCU.app/Contents/MacOS/kimi-cu";
const p = spawn(bin, ["mcp"], { stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
const seen = [];
const send = (o) => p.stdin.write(JSON.stringify(o) + "\n");
p.stdout.on("data", (d) => {
  buf += d.toString();
  let i;
  while ((i = buf.indexOf("\n")) >= 0) {
    const line = buf.slice(0, i).trim();
    buf = buf.slice(i + 1);
    if (!line) continue;
    try { seen.push(JSON.parse(line)); } catch { seen.push({ raw: line }); }
  }
});
p.stderr.on("data", (d) => process.stderr.write("[stderr] " + d.toString()));

send({ jsonrpc: "2.0", id: 1, method: "initialize", params: { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "probe", version: "0" } } });
setTimeout(() => send({ jsonrpc: "2.0", method: "notifications/initialized" }), 500);
setTimeout(() => send({ jsonrpc: "2.0", id: 2, method: "tools/list", params: {} }), 1000);

setTimeout(() => {
  const init = seen.find((m) => m.id === 1);
  const list = seen.find((m) => m.id === 2);
  console.log("INIT:", JSON.stringify(init?.result?.serverInfo ?? init ?? null));
  console.log("ERR:", JSON.stringify(init?.error ?? null));
  if (list?.result?.tools) {
    console.log("TOOLCOUNT:", list.result.tools.length);
    for (const t of list.result.tools) {
      console.log("-", t.name, "::", (t.description ?? "").slice(0, 80).replace(/\s+/g, " "));
    }
  } else {
    console.log("TOOLS:", JSON.stringify(list ?? seen.slice(-2)));
  }
  p.kill();
  process.exit(0);
}, 6000);
