#!/usr/bin/env node
/**
 * Dex_Mcp - MCP server bridging Claude to a running Dex++ instance.
 *
 * Two faces:
 *   1. MCP stdio (JSON-RPC, newline delimited)  <- Claude talks here
 *   2. Local HTTP listener on 127.0.0.1:PORT    <- DexBridge.lua talks here
 *
 * Zero npm dependencies. Node 18+.
 *
 * IMPORTANT: stdout is the JSON-RPC channel. All logging goes to stderr.
 */

const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const nodePath = path; // the HTTP handler shadows `path` with the request path

const PORT = Number(process.env.DEX_MCP_PORT || 8790);
const HOLD_MS = Number(process.env.DEX_MCP_HOLD_MS || 1000);
const TIMEOUT_MS = Number(process.env.DEX_MCP_TIMEOUT_MS || 20000);
// A rejoin, a teleport or an executor re-inject takes the in-game half away for a few
// seconds. TIMEOUT_MS is the budget for a bridge that is present and not answering; this is
// the separate, much longer budget for one that is between sessions and expected back.
const OFFLINE_GRACE_MS = Number(process.env.DEX_MCP_OFFLINE_GRACE_MS || 120000);
const TOKEN = process.env.DEX_MCP_TOKEN || "";

// where a relative `file` argument to dex_inject is resolved from
const ROOT = path.resolve(process.env.DEX_MCP_ROOT || process.cwd());
// a source bigger than this is almost certainly a mistake (out.lua itself is ~1 MB)
const MAX_INJECT_BYTES = Number(process.env.DEX_MCP_MAX_INJECT || 4 * 1024 * 1024);
// Daemon mode: the process is started once, by hand or at login, and outlives every Claude
// session. Claude then reaches it over POST /mcp instead of owning it as a child.
const DAEMON = process.argv.includes("--daemon") || process.env.DEX_MCP_DAEMON === "1";
const SERVER_NAME = "dex-mcp";
const SERVER_VERSION = "1.0.0";

const log = (...a) => console.error("[dex-mcp]", ...a);

// ---------------------------------------------------------------------------
// Command queue shared between the MCP side and the HTTP bridge side
// ---------------------------------------------------------------------------

let nextCmdId = 1;
const queue = []; // commands not yet handed to the bridge
const pending = new Map(); // id -> { resolve, reject, timer }
const waiters = []; // long-poll GET /cmd requests parked here
let lastSeen = 0; // last time the bridge touched us
let bridgeSession = null; // ?s= id of the bridge Lua state currently polling

const isConnected = () => Date.now() - lastSeen < 5000;

function flush() {
  while (queue.length && waiters.length) {
    const w = waiters.shift();
    clearTimeout(w.timer);
    if (w.res.writableEnded) continue;
    const cmd = queue.shift();
    w.res.writeHead(200, { "Content-Type": "application/json" });
    w.res.end(JSON.stringify(cmd));
  }
}

const TICK_MS = 500;

function dispatch(op, args) {
  return new Promise((resolve, reject) => {
    const id = nextCmdId++;
    const startedAt = Date.now();
    // Only time spent with the bridge actually connected counts against TIMEOUT_MS, so a
    // command issued in the middle of a rejoin waits for the new session instead of failing
    // against the old one. The wall-clock cap stops it waiting forever.
    let activeMs = 0;

    const timer = setInterval(() => {
      if (isConnected()) activeMs += TICK_MS;

      const waited = Date.now() - startedAt;
      const stalled = activeMs >= TIMEOUT_MS;
      const givenUp = waited >= OFFLINE_GRACE_MS;

      if (!stalled && !givenUp) return;

      clearInterval(timer);
      pending.delete(id);

      const i = queue.findIndex((c) => c.id === id);
      if (i >= 0) queue.splice(i, 1);

      reject(
        new Error(
          stalled
            ? `timeout after ${TIMEOUT_MS}ms of connected time waiting for Dex bridge (op=${op}). ` +
              `The bridge is answering polls but did not return a result.`
            : `gave up after ${Math.round(waited / 1000)}s waiting for the Dex bridge to come back (op=${op}). ` +
              `bridge connected: ${isConnected()}. ` +
              `Is DexBridge.lua running inside your executor?`
        )
      );
    }, TICK_MS);

    pending.set(id, { resolve, reject, timer });
    queue.push({ id, op, args: args || {} });
    flush();
  });
}

// ---------------------------------------------------------------------------
// HTTP bridge
// ---------------------------------------------------------------------------

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on("data", (c) => {
      size += c.length;
      if (size > 32 * 1024 * 1024) {
        reject(new Error("body too large"));
        req.destroy();
        return;
      }
      chunks.push(c);
    });
    req.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
    req.on("error", reject);
  });
}

// One JSON-RPC message in, one response out. Notifications get no response, matching stdio.
function handleHttpRpc(msg) {
  return new Promise((resolve) => {
    let answered = false;
    const send = (out) => {
      if (!answered) {
        answered = true;
        resolve(out);
      }
    };
    handleMessage(msg, send)
      .then(() => send(null))
      .catch((e) => {
        log("http handler crashed:", e.stack || e.message);
        send(
          msg && msg.id !== undefined && msg.id !== null
            ? { jsonrpc: "2.0", id: msg.id, error: { code: -32603, message: String(e.message || e) } }
            : null
        );
      });
  });
}

const httpServer = http.createServer(async (req, res) => {
  const path = (req.url || "").split("?")[0];
  const isMcp = path === "/mcp";

  // The bridge authenticates with X-Dex-Token; an MCP client has no such header and sends
  // Authorization: Bearer instead, so both spellings are accepted.
  if (TOKEN) {
    const bearer = String(req.headers["authorization"] || "").replace(/^Bearer /i, "");
    if (req.headers["x-dex-token"] !== TOKEN && bearer !== TOKEN) {
      res.writeHead(401, { "Content-Type": "text/plain" });
      res.end("bad token");
      return;
    }
  }

  if (isMcp) {
    // Claude talking is not evidence the game-side bridge is alive, so /mcp must not touch
    // lastSeen -- doing so would make every command look connected and time out short.
    if (req.method === "POST") {
      let body;
      try {
        body = JSON.parse(await readBody(req));
      } catch (e) {
        res.writeHead(400, { "Content-Type": "application/json" });
        res.end(JSON.stringify({ jsonrpc: "2.0", error: { code: -32700, message: "parse error: " + e.message } }));
        return;
      }

      const batch = Array.isArray(body);
      const msgs = batch ? body : [body];
      const out = [];
      for (const m of msgs) {
        const r = await handleHttpRpc(m);
        if (r) out.push(r);
      }

      if (!out.length) {
        res.writeHead(202);
        res.end();
        return;
      }
      res.writeHead(200, { "Content-Type": "application/json" });
      res.end(JSON.stringify(batch ? out : out[0]));
      return;
    }

    // No server-initiated stream and no session state to tear down.
    res.writeHead(req.method === "DELETE" ? 200 : 405, { "Content-Type": "text/plain" });
    res.end(req.method === "DELETE" ? "ok" : "method not allowed");
    return;
  }

  // autoexec / queue_on_teleport fetch the bridge from here, so the executor always runs the
  // repo copy -- nothing to keep in sync inside the executor workspace. Read fresh every time.
  // Served before lastSeen: fetching the file is not proof the bridge is polling yet.
  if (req.method === "GET" && path === "/bridge.lua") {
    fs.readFile(nodePath.join(__dirname, "DexBridge.lua"), "utf8", (err, src) => {
      if (err) {
        res.writeHead(500, { "Content-Type": "text/plain" });
        res.end("-- DexBridge.lua unreadable: " + err.message);
        return;
      }
      res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8", "Cache-Control": "no-store" });
      res.end(src);
    });
    return;
  }

  lastSeen = Date.now();

  if (req.method === "GET" && path === "/cmd") {
    // A new bridge session (rejoin, teleport, another place) has new scripts, so the
    // decompile cache from the old one is dropped. Bridges without ?s= never clear it.
    const session = new URLSearchParams((req.url || "").split("?")[1] || "").get("s");
    if (session && session !== bridgeSession) {
      if (bridgeSession) clearSourceCache();
      bridgeSession = session;
    }

    if (queue.length) {
      const cmd = queue.shift();
      res.writeHead(200, { "Content-Type": "application/json" });
      res.end(JSON.stringify(cmd));
      return;
    }
    const waiter = { res, timer: null };
    waiter.timer = setTimeout(() => {
      const i = waiters.indexOf(waiter);
      if (i >= 0) waiters.splice(i, 1);
      if (!res.writableEnded) {
        res.writeHead(204);
        res.end();
      }
    }, HOLD_MS);
    req.on("close", () => {
      const i = waiters.indexOf(waiter);
      if (i >= 0) waiters.splice(i, 1);
      clearTimeout(waiter.timer);
    });
    waiters.push(waiter);
    return;
  }

  if (req.method === "POST" && path === "/result") {
    let payload;
    try {
      payload = JSON.parse(await readBody(req));
    } catch (e) {
      res.writeHead(400, { "Content-Type": "text/plain" });
      res.end("bad json: " + e.message);
      return;
    }
    const entry = pending.get(payload.id);
    if (entry) {
      pending.delete(payload.id);
      clearInterval(entry.timer);
      if (payload.ok) entry.resolve(payload.data);
      else entry.reject(new Error(String(payload.data)));
    } else {
      log("result for unknown/expired command id", payload.id);
    }
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end('{"ok":true}');
    return;
  }

  if (path === "/ping") {
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ ok: true, server: SERVER_NAME, version: SERVER_VERSION }));
    return;
  }

  res.writeHead(404, { "Content-Type": "text/plain" });
  res.end("not found");
});

httpServer.on("error", (e) => {
  log("HTTP listener error:", e.message);
  if (e.code === "EADDRINUSE") {
    log(`port ${PORT} already in use. Set DEX_MCP_PORT to something else.`);
    process.exit(1);
  }
});

httpServer.listen(PORT, "127.0.0.1", () => {
  log(`bridge listening on http://127.0.0.1:${PORT} (hold=${HOLD_MS}ms, timeout=${TIMEOUT_MS}ms)`);
});

// ---------------------------------------------------------------------------
// Tool definitions
// ---------------------------------------------------------------------------

const TOOLS = [
  {
    name: "dex_status",
    description:
      "Check whether the Dex++ bridge inside Roblox is currently connected, and report game/place info. Call this first if other tools time out.",
    inputSchema: { type: "object", properties: {}, additionalProperties: false },
  },
  {
    name: "dex_tree",
    description:
      "Walk the Roblox instance tree from a path. Returns an indented `Name [Class]` outline; `+N` = unexpanded children. Depth max 5, 2000 nodes.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description:
            'Dot path, e.g. "game.Workspace" or "Workspace.Baseplate". Omit or use "game" for the root. If a name contains a dot, pass path_parts instead.',
        },
        path_parts: {
          type: "array",
          items: { type: "string" },
          description: 'Unambiguous path as segments, e.g. ["Workspace","My.Weird.Name"].',
        },
        depth: { type: "number", description: "How many levels of children to expand. Default 2, max 5." },
        max_children: { type: "number", description: "Children shown per node. Default 30, max 500." },
        class_filter: {
          type: "string",
          description: 'Only nodes that are this class (IsA, or class name substring) and their ancestors, e.g. "RemoteEvent".',
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "dex_props",
    description:
      "Read every property of one instance, using the Roblox API dump Dex++ already loaded. Includes inherited properties. Values are serialized to JSON-safe forms.",
    inputSchema: {
      type: "object",
      properties: {
        path: { type: "string", description: 'Dot path to the instance, e.g. "Workspace.Baseplate".' },
        path_parts: { type: "array", items: { type: "string" } },
        filter: { type: "string", description: "Only return properties whose name contains this substring (case-insensitive)." },
        include_hidden: { type: "boolean", description: "Include hidden / deprecated / non-scriptable properties. Default false." },
      },
      additionalProperties: false,
    },
  },
  {
    name: "dex_decompile",
    description:
      "Decompile a LocalScript / ModuleScript / Script with Dex++'s decompiler and return a line range. " +
      "The source is cached per session, so reading further ranges or grepping it again is instant. Find lines first with dex_grep.",
    inputSchema: {
      type: "object",
      properties: {
        path: { type: "string", description: 'Dot path to the script instance.' },
        path_parts: { type: "array", items: { type: "string" } },
        start_line: { type: "number", description: "First line, default 1." },
        end_line: { type: "number", description: "Last line, default end of script." },
        max_lines: { type: "number", description: "Lines per call. Default 300, max 3000 (max_chars also stops it at a line boundary)." },
        refresh: { type: "boolean", description: "Decompile again instead of using the cache." },
      },
      additionalProperties: false,
    },
  },
  {
    name: "dex_grep",
    description:
      "Search the decompiled source of every client script under a path (LocalScript, ModuleScript, client RunContext Script). " +
      "Returns matching lines with line numbers and context, grouped by script. Sources are cached, so a rerun is instant and continues past the time budget.",
    inputSchema: {
      type: "object",
      properties: {
        pattern: { type: "string", description: "Text to find (literal unless regex=true)." },
        path: { type: "string", description: 'Script or container to search, e.g. "ReplicatedStorage.Modules". Default "game".' },
        path_parts: { type: "array", items: { type: "string" } },
        regex: { type: "boolean", description: "Treat pattern as a JavaScript regex. Default false." },
        case_sensitive: { type: "boolean", description: "Default false." },
        context: { type: "number", description: "Lines of context around each match. Default 1, max 5." },
        limit: { type: "number", description: "Total matches returned. Default 30, max 200." },
        max_per_script: { type: "number", description: "Matches per script. Default 5, max 50." },
        max_scripts: { type: "number", description: "Scripts scanned. Default 200, max 2000." },
        time_budget_ms: { type: "number", description: "Stop decompiling new scripts after this long. Default 40000, max 110000." },
      },
      required: ["pattern"],
      additionalProperties: false,
    },
  },
  {
    name: "dex_exec",
    description:
      "Run a chunk of Luau inside the game client and return whatever it returns. Runs with the executor's full permissions. Return a value to get it back; runtime errors come back as a tool error.",
    inputSchema: {
      type: "object",
      properties: { code: { type: "string", description: "Luau source. Use `return ...` to send data back." } },
      required: ["code"],
      additionalProperties: false,
    },
  },
  {
    name: "dex_select",
    description:
      "Scroll the Dex++ explorer window to an instance and expand its ancestors so a human can see it. Note: Dex++ exposes no public selection setter, so this reveals the node rather than highlighting it.",
    inputSchema: {
      type: "object",
      properties: {
        path: { type: "string" },
        path_parts: { type: "array", items: { type: "string" } },
      },
      additionalProperties: false,
    },
  },
  {
    name: "dex_inject",
    description:
      "Inject a whole Luau script into the running game client the way an executor would, from a local file, a URL, or inline source. " +
      "Unlike dex_exec this runs the chunk on its own thread (so a script that yields forever is fine), tears down the previous injection first, " +
      "and streams back whatever the script printed or errored during the capture window. Use it to test an edit to a script in this repo without leaving the chat.",
    inputSchema: {
      type: "object",
      properties: {
        file: {
          type: "string",
          description: `Path to a .lua/.luau file. Relative paths resolve from ${ROOT}. Exactly one of file / url / code is required.`,
        },
        url: { type: "string", description: "Fetch the source from this URL (raw text) and inject it." },
        code: { type: "string", description: "Inline Luau source." },
        chunk_name: {
          type: "string",
          description: "Name shown in error tracebacks. Defaults to the file name, or DexMcpInject.",
        },
        capture_ms: {
          type: "number",
          description: "How long to collect console output after starting the script. Default 1500, max 10000.",
        },
        cleanup: {
          type: "string",
          description:
            'Name of a getgenv() function to call before injecting, so re-injecting does not stack two copies. Default "ValkyrieCleanup". Pass "" to skip.',
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "dex_spy",
    description:
      "Remote spy: record every FireServer / InvokeServer this client makes, from any script, with the calling script named. " +
      "Use it when something happens server-side (a kick, a refusal, a silent failure) and you need to know what actually left the client, " +
      "including calls made by the game's own scripts rather than yours. Optionally also records server -> client RemoteEvent traffic. " +
      'Call with action "start", let the game run, then action "read".',
    inputSchema: {
      type: "object",
      properties: {
        action: {
          type: "string",
          enum: ["start", "stop", "read", "clear", "status"],
          description:
            'start = install hooks and begin recording (clears the buffer); read = return recorded calls (default); stop = keep the hooks but stop recording; clear = empty the buffer; status = what the spy is doing.',
        },
        incoming: {
          type: "boolean",
          description:
            "start only: also record server -> client RemoteEvent traffic. Every RemoteEvent under ReplicatedStorage, ReplicatedFirst, Workspace and Lighting is listened to, whatever the folder is called, and remotes the game creates later are picked up as they appear. Noisy; default false.",
        },
        max: { type: "number", description: "start only: how many calls to keep in the ring buffer. Default 600, min 50, max 2000." },
        limit: { type: "number", description: "read only: how many calls to return, newest last. Default 50, max 300." },
        direction: {
          type: "string",
          enum: ["out", "in", "both"],
          description: 'read only: "out" = calls this client made, "in" = events the server sent. Default both.',
        },
        filter: { type: "string", description: "read only: only calls whose remote name, arguments or calling script contain this substring (case-insensitive)." },
        since: { type: "number", description: "read only: only calls with a sequence number above this. Pass the Latest value from a previous read to poll for new traffic." },
      },
      additionalProperties: false,
    },
  },
  {
    name: "dex_console",
    description:
      "Read the Roblox client console backlog (LogService history): prints, warnings and errors from every script, not only injected ones. Call it after dex_inject when an error landed after the capture window closed.",
    inputSchema: {
      type: "object",
      properties: {
        count: { type: "number", description: "How many of the most recent lines to return. Default 50, max 300." },
        filter: { type: "string", description: "Only lines containing this substring (case-insensitive)." },
        errors_only: { type: "boolean", description: "Only warnings and errors. Default false." },
      },
      additionalProperties: false,
    },
  },
];

const TOOL_OPS = {
  dex_status: "status",
  dex_tree: "tree",
  dex_props: "props",
  dex_decompile: "decompile",
  dex_exec: "exec",
  dex_select: "select",
  dex_inject: "inject",
  dex_spy: "spy",
  dex_console: "console",
};

// ---------------------------------------------------------------------------
// Output shaping: every result is capped, and tree / decompile / grep are turned
// into plain text here so the model reads lines, not nested JSON.
// ---------------------------------------------------------------------------

const DEFAULT_MAX_CHARS = 6000;
const HARD_MAX_CHARS = 32000;

for (const tool of TOOLS) {
  if (tool.name === "dex_status") continue;
  tool.inputSchema.properties.max_chars = {
    type: "number",
    description: "Output cap in characters. Default 6000, max 32000.",
  };
}

const CAP_HINTS = {
  dex_tree: "Lower depth or max_children, add class_filter, or tree a deeper path.",
  dex_props: "Pass filter to pick properties.",
  dex_decompile: "Read a smaller start_line/end_line range.",
  dex_grep: "Narrow the pattern or path, or lower limit/context.",
  dex_exec: "Return less data.",
  dex_select: "",
  dex_inject: "Read the rest with dex_console.",
  dex_spy: "Pass filter, since or a lower limit.",
  dex_console: "Pass filter, errors_only or a lower count.",
};

function clampInt(value, fallback, min, max) {
  const n = Math.floor(Number(value));
  if (!Number.isFinite(n)) return fallback;
  return Math.min(max, Math.max(min, n));
}

function capText(text, maxChars, hint) {
  text = text === undefined ? "null" : String(text);
  if (text.length <= maxChars) return text;
  return `${text.slice(0, maxChars)}\n... [cut at ${maxChars} of ${text.length} chars. ${hint || ""} Or raise max_chars.]`;
}

const clipLine = (s, n = 240) => (s.length > n ? `${s.slice(0, n)}…(+${s.length - n})` : s);

// ---- dex_tree -------------------------------------------------------------

function formatTree(data, maxChildren) {
  const head = [`${data.Path} depth=${data.Depth}`];
  if (data.Filter) head.push(`class_filter=${data.Filter}`);
  if (data.Truncated) head.push("(node cap hit: tree a deeper path)");
  const lines = [head.join(" ")];

  const walk = (node, indent) => {
    const pad = "  ".repeat(indent);
    let kids = node.Children;
    let more = node.More || 0;
    // a bridge older than max_children sends every child: trim here instead
    if (kids && data.MaxChildren === undefined && kids.length > maxChildren) {
      more += kids.length - maxChildren;
      kids = kids.slice(0, maxChildren);
    }
    const unexpanded = !kids && node.ChildCount > 0 ? ` +${node.ChildCount}` : "";
    lines.push(`${pad}${node.Name} [${node.Class}]${unexpanded}`);
    if (kids) for (const child of kids) walk(child, indent + 1);
    if (more > 0) lines.push(`${pad}  ... +${more} more (raise max_children)`);
  };
  walk(data.Root, 0);
  return lines.join("\n");
}

async function runTree(args) {
  const maxChildren = clampInt(args.max_children, 30, 1, 500);
  const data = await dispatch("tree", { ...args, max_children: maxChildren });
  let text = formatTree(data, maxChildren);
  if (args.class_filter && !data.Filter) text += "\n(bridge too old for class_filter: re-run DexBridge.lua)";
  return text;
}

// ---- decompile cache --------------------------------------------------------

const SOURCE_CACHE_MAX_BYTES = 64 * 1024 * 1024;
const sourceCache = new Map(); // key -> { path, cls, source }, oldest first
let sourceCacheBytes = 0;

function clearSourceCache() {
  sourceCache.clear();
  sourceCacheBytes = 0;
}

function pathParts(args) {
  const parts = Array.isArray(args.path_parts)
    ? args.path_parts.map(String)
    : String(args.path || "").split(".").filter((p) => p !== "");
  if (parts[0] === "game" || parts[0] === "Game") parts.shift();
  return parts;
}

async function getSource(parts, refresh) {
  const key = parts.join("\u0001");
  const hit = sourceCache.get(key);
  if (hit && !refresh) {
    sourceCache.delete(key);
    sourceCache.set(key, hit);
    return { ...hit, cached: true };
  }

  const data = await dispatch("decompile", { path_parts: parts });
  const entry = { path: data.Path, cls: data.Class, source: String(data.Source || "") };

  if (hit) {
    sourceCache.delete(key);
    sourceCacheBytes -= hit.source.length;
  }
  sourceCache.set(key, entry);
  sourceCacheBytes += entry.source.length;
  for (const [k, v] of sourceCache) {
    if (sourceCacheBytes <= SOURCE_CACHE_MAX_BYTES) break;
    sourceCache.delete(k);
    sourceCacheBytes -= v.source.length;
  }
  return { ...entry, cached: false };
}

const splitLines = (source) => source.split(/\r?\n/);

// ---- dex_decompile ----------------------------------------------------------

async function runDecompile(args, maxChars) {
  const entry = await getSource(pathParts(args), args.refresh === true);
  const lines = splitLines(entry.source);
  const total = lines.length;
  const start = clampInt(args.start_line, 1, 1, total);
  const wantEnd = args.end_line === undefined ? total : clampInt(args.end_line, total, start, total);
  const lineBudget = clampInt(args.max_lines, 300, 1, 3000);
  const charBudget = maxChars - 200; // room for the header and footer

  const body = [];
  let used = 0;
  let end = start - 1;
  while (end < wantEnd && body.length < lineBudget) {
    const line = lines[end];
    if (body.length > 0 && used + line.length + 1 > charBudget) break;
    body.push(line);
    used += line.length + 1;
    end++;
  }

  const head = `-- ${entry.path} [${entry.cls}] lines ${start}-${end} of ${total}${entry.cached ? " (cached)" : ""}`;
  const foot = end < wantEnd ? `\n-- more: start_line=${end + 1}` : "";
  return `${head}\n${body.join("\n")}${foot}`;
}

// ---- dex_grep ---------------------------------------------------------------

// Runs through the plain exec op, so it works with any bridge version. The list comes back
// as <=3500-char string chunks because the bridge clamps strings at 4000 and tables at 200.
function scriptListCode(parts) {
  const json = JSON.stringify(parts);
  let eq = "";
  while (json.includes(`]${eq}]`)) eq += "=";
  return `
local H = game:GetService("HttpService")
local parts = H:JSONDecode([${eq}[${json} ]${eq}])
local cur = game
for _, n in ipairs(parts) do
	local nx = cur:FindFirstChild(n)
	if not nx and cur == game then
		local ok, s = pcall(game.GetService, game, n)
		if ok then nx = s end
	end
	if not nx then error(("path not found: %q under %s"):format(n, cur:GetFullName()), 0) end
	cur = nx
end
local skip = { CoreGui = true, CorePackages = true, RobloxReplicatedStorage = true }
local out = {}
local function want(d)
	if d:IsA("LocalScript") or d:IsA("ModuleScript") then return true end
	if d.ClassName == "Script" then
		local ok, rc = pcall(function() return d.RunContext end)
		return ok and rc == Enum.RunContext.Client
	end
	return false
end
local function add(d)
	local p, x = {}, d
	while x and x ~= game do
		table.insert(p, 1, x.Name)
		x = x.Parent
	end
	if x == game then out[#out + 1] = p end
end
local function scan(root)
	local ok, list = pcall(root.GetDescendants, root)
	if not ok then return end
	for _, d in ipairs(list) do
		if want(d) then add(d) end
	end
end
if cur == game then
	for _, svc in ipairs(game:GetChildren()) do
		if not skip[svc.ClassName] and not skip[svc.Name] then scan(svc) end
	end
else
	if want(cur) then add(cur) end
	scan(cur)
end
local s = H:JSONEncode(out)
local chunks = {}
for i = 1, #s, 3500 do chunks[#chunks + 1] = s:sub(i, i + 3499) end
return chunks
`;
}

async function listScripts(parts) {
  const data = await dispatch("exec", { code: scriptListCode(parts) });
  const chunks = (data && data.Returned && data.Returned[0]) || {};
  const json = Array.isArray(chunks)
    ? chunks.join("")
    : Object.keys(chunks)
        .sort((a, b) => Number(a) - Number(b))
        .map((k) => chunks[k])
        .join("");
  return json ? JSON.parse(json) : [];
}

async function runGrep(args) {
  if (typeof args.pattern !== "string" || args.pattern === "") throw new Error("dex_grep needs a pattern");

  const flags = args.case_sensitive === true ? "" : "i";
  let re;
  try {
    re = args.regex === true
      ? new RegExp(args.pattern, flags)
      : new RegExp(args.pattern.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), flags);
  } catch (e) {
    throw new Error(`bad regex: ${e.message}`);
  }

  const context = clampInt(args.context, 1, 0, 5);
  const limit = clampInt(args.limit, 30, 1, 200);
  const perScript = clampInt(args.max_per_script, 5, 1, 50);
  const maxScripts = clampInt(args.max_scripts, 200, 1, 2000);
  const budgetMs = clampInt(args.time_budget_ms, 40000, 2000, 110000);

  const rootParts = pathParts(args);
  const all = await listScripts(rootParts);
  const keyOf = (p) => p.join("\u0001");
  // cached scripts first: a rerun after a time-budget stop picks up where it ended
  const ordered = all
    .map((p, i) => ({ p, i, cached: sourceCache.has(keyOf(p)) }))
    .sort((a, b) => (a.cached === b.cached ? a.i - b.i : a.cached ? -1 : 1))
    .slice(0, maxScripts)
    .map((x) => x.p);

  const startedAt = Date.now();
  const groups = [];
  let total = 0;
  let scanned = 0;
  let hitScripts = 0;
  let failed = 0;
  let outOfTime = false;
  let limited = false;

  for (const parts of ordered) {
    if (total >= limit) {
      limited = true;
      break;
    }
    if (!sourceCache.has(keyOf(parts)) && Date.now() - startedAt > budgetMs) {
      outOfTime = true;
      break;
    }

    let entry;
    try {
      entry = await getSource(parts, false);
    } catch {
      failed++;
      scanned++;
      continue;
    }
    scanned++;

    const lines = splitLines(entry.source);
    const hits = [];
    let scriptTotal = 0;
    for (let i = 0; i < lines.length; i++) {
      if (!re.test(lines[i])) continue;
      scriptTotal++;
      if (hits.length < perScript && total < limit) {
        hits.push(i);
        total++;
      }
    }
    if (!hits.length) continue;
    hitScripts++;

    const out = [`== ${entry.path} [${entry.cls}] ${scriptTotal} match${scriptTotal === 1 ? "" : "es"}`];
    const isHit = new Set(hits);
    let last = -2;
    for (const h of hits) {
      const from = Math.max(0, h - context);
      const to = Math.min(lines.length - 1, h + context);
      if (last >= 0 && from > last + 1) out.push("  --");
      for (let i = Math.max(from, last + 1); i <= to; i++) {
        out.push(`  ${i + 1}${isHit.has(i) ? ":" : "-"} ${clipLine(lines[i].trim())}`);
      }
      last = Math.max(last, to);
    }
    if (scriptTotal > hits.length) out.push(`  ... +${scriptTotal - hits.length} more in this script`);
    groups.push(out.join("\n"));
  }

  const where = rootParts.length ? rootParts.join(".") : "game";
  const head = [`grep ${JSON.stringify(args.pattern)} in ${where}: ${total} shown in ${hitScripts} scripts, scanned ${scanned}/${all.length}`];
  if (failed) head.push(`${failed} failed to decompile`);
  if (all.length > maxScripts) head.push(`max_scripts=${maxScripts} skipped ${all.length - maxScripts}`);
  if (limited) head.push("limit reached");
  if (outOfTime) head.push("time budget hit: rerun to continue (scanned scripts are cached)");
  return [head.join("; "), ...groups].join("\n");
}

const SHAPED_TOOLS = {
  dex_tree: runTree,
  dex_decompile: runDecompile,
  dex_grep: runGrep,
};

// ---------------------------------------------------------------------------
// dex_inject: the source is resolved here, on the Node side, so the game never
// needs filesystem access to the repo and the bridge only ever sees plain text.
// ---------------------------------------------------------------------------

async function prepareInject(args) {
  const given = ["file", "url", "code"].filter((k) => typeof args[k] === "string" && args[k] !== "");
  if (given.length !== 1) {
    throw new Error(`dex_inject needs exactly one of file / url / code (got ${given.length ? given.join(" + ") : "none"})`);
  }

  let source;
  let origin;
  let name = args.chunk_name;

  if (args.file) {
    const full = path.resolve(ROOT, args.file);
    if (!fs.existsSync(full)) throw new Error(`file not found: ${full}`);
    source = fs.readFileSync(full, "utf8");
    origin = full;
    name = name || path.basename(full);
  } else if (args.url) {
    const res = await fetch(args.url);
    if (!res.ok) throw new Error(`fetch ${args.url} failed: HTTP ${res.status}`);
    source = await res.text();
    origin = args.url;
    name = name || args.url.split("/").pop();
  } else {
    source = args.code;
    origin = "inline";
  }

  const bytes = Buffer.byteLength(source, "utf8");
  if (bytes > MAX_INJECT_BYTES) {
    throw new Error(`source is ${bytes} bytes, over the ${MAX_INJECT_BYTES} byte cap (raise DEX_MCP_MAX_INJECT if intended)`);
  }
  if (!source.trim()) throw new Error(`source from ${origin} is empty`);

  return {
    info: { Origin: origin, Bytes: bytes },
    args: {
      source,
      chunk_name: name || "DexMcpInject",
      capture_ms: Math.min(Math.max(Number(args.capture_ms) || 1500, 0), 10000),
      cleanup: args.cleanup === undefined ? "ValkyrieCleanup" : String(args.cleanup),
    },
  };
}

// ---------------------------------------------------------------------------
// MCP stdio (JSON-RPC 2.0, newline delimited)
// ---------------------------------------------------------------------------

// Two transports carry the same JSON-RPC: stdio (Claude spawns us as a child) and
// POST /mcp (Claude connects to a server that was already running). The second one is the
// reason this split exists -- a stdio child dies with the Claude session, taking the bridge
// listener with it, so Dex reports Failed the moment the session closes.
const stdioSend = (msg) => process.stdout.write(JSON.stringify(msg) + "\n");

// Compact JSON: indentation alone made results ~2.7x bigger.
function toolText(obj) {
  const text = typeof obj === "string" ? obj : JSON.stringify(obj);
  return { content: [{ type: "text", text }] };
}

async function handleMessage(msg, send) {
  const reply = (id, result) => send({ jsonrpc: "2.0", id, result });
  const replyError = (id, code, message) =>
    send({ jsonrpc: "2.0", id, error: { code, message } });

  const { id, method, params } = msg;
  const isNotification = id === undefined || id === null;

  switch (method) {
    case "initialize":
      reply(id, {
        protocolVersion: (params && params.protocolVersion) || "2024-11-05",
        capabilities: { tools: {} },
        serverInfo: { name: SERVER_NAME, version: SERVER_VERSION },
      });
      return;

    case "notifications/initialized":
    case "initialized":
      return; // notification, no response

    case "ping":
      if (!isNotification) reply(id, {});
      return;

    case "tools/list":
      reply(id, { tools: TOOLS });
      return;

    case "tools/call": {
      const name = params && params.name;
      const op = TOOL_OPS[name];
      const shaper = SHAPED_TOOLS[name];
      if (!op && !shaper) {
        replyError(id, -32602, `unknown tool: ${name}`);
        return;
      }
      try {
        let callArgs = { ...((params && params.arguments) || {}) };
        const maxChars = clampInt(callArgs.max_chars, DEFAULT_MAX_CHARS, 200, HARD_MAX_CHARS);
        delete callArgs.max_chars;

        if (shaper) {
          const text = await shaper(callArgs, maxChars);
          reply(id, toolText(capText(text, maxChars, CAP_HINTS[name])));
          return;
        }

        let info = null;

        if (name === "dex_inject") {
          const prepared = await prepareInject(callArgs);
          callArgs = prepared.args;
          info = prepared.info;
        }

        const data = await dispatch(op, callArgs);
        const merged = info && data && typeof data === "object" ? { ...info, ...data } : data;
        const text = typeof merged === "string" ? merged : JSON.stringify(merged);
        reply(id, toolText(capText(text, maxChars, CAP_HINTS[name])));
      } catch (e) {
        reply(id, { content: [{ type: "text", text: `ERROR: ${e.message}` }], isError: true });
      }
      return;
    }

    default:
      if (!isNotification) replyError(id, -32601, `method not found: ${method}`);
  }
}

// In daemon mode nobody speaks JSON-RPC on stdin, and stdin reaching EOF must not be read
// as "the client hung up, exit".
if (DAEMON) {
  log(`daemon mode: stdio JSON-RPC disabled, MCP served at http://127.0.0.1:${PORT}/mcp`);
} else {

let stdinBuffer = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", (chunk) => {
  stdinBuffer += chunk;
  let nl;
  while ((nl = stdinBuffer.indexOf("\n")) >= 0) {
    const line = stdinBuffer.slice(0, nl).trim();
    stdinBuffer = stdinBuffer.slice(nl + 1);
    if (!line) continue;
    let msg;
    try {
      msg = JSON.parse(line);
    } catch (e) {
      log("bad JSON-RPC line:", e.message);
      continue;
    }
    handleMessage(msg, stdioSend).catch((e) => log("handler crashed:", e.stack || e.message));
  }
});

process.stdin.on("end", () => {
  log("stdin closed, exiting");
  process.exit(0);
});

}
