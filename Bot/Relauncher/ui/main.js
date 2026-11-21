const { invoke } = window.__TAURI__.core;
const { listen } = window.__TAURI__.event;

const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const dur = s => s == null ? "—" : s < 60 ? `${s}s` : s < 3600 ? `${Math.floor(s / 60)}m ${String(s % 60).padStart(2, "0")}s` : `${Math.floor(s / 3600)}h ${String(Math.floor(s % 3600 / 60)).padStart(2, "0")}m`;

const formatMemory = bytes => bytes == null ? "—" : bytes >= 1024 ** 3 ? `${(bytes / 1024 ** 3).toFixed(1)} GB` : `${Math.round(bytes / 1024 ** 2)} MB`;

const I18N = {
  en: {
    language: "Language", accounts: "Accounts", settings: "Settings", addAccount: "Add account", start: "Start", stop: "Stop", relaunch: "Relaunch", remove: "Remove",
    filter: "Filter by name or ID", account: "Account", status: "Status", uptime: "Uptime", heartbeat: "Heartbeat", inGame: "In game", restarts: "Restarts",
    noAccounts: "No accounts yet.", emptyHint: "Use Add account to sign in through Roblox or paste a cookie.", selectAccount: "Select an account to see details.",
    launchTarget: "Launch target", alias: "Alias", optional: "Optional", defaultFromSettings: "Default from settings", anyServer: "Any server", privateServerCode: "Private server code", none: "None", startWhenAppOpens: "Start when the app opens", saveChanges: "Save changes", activity: "Activity", console: "Console", jobId: "Job ID",
    settingsHint: "Applies to every account unless the account overrides it.", launching: "Launching", defaultPlaceId: "Default Place ID", usedWhenNoPlace: "Used when an account has none.", launchGap: "Gap between launches", launchGapHint: "Seconds. Too short and Roblox rate-limits.", launchTimeout: "Launch timeout", launchTimeoutHint: "Seconds to wait for the first heartbeat.", monitoring: "Monitoring", heartbeatTimeout: "Heartbeat timeout", heartbeatTimeoutHint: "Seconds of silence before relaunching.", retryBackoff: "Retry backoff", retryBackoffHint: "Seconds between retries, one per failure in a row.", discordWebhook: "Discord webhook", webhookHint: "Crash and connection alerts.", advanced: "Advanced", restartToApply: "· restart the app to apply", heartbeatPort: "Heartbeat port", heartbeatPortHint: "Must match the URL in heartbeat.lua.", singletonMutex: "Windows singleton mutex", singletonMutexHint: "Held so several clients can run at once.", singletonEvent: "Windows singleton event", singletonEventHint: "Closed inside running Roblox clients before each launch so the new one does not close them.", saveSettings: "Save settings",
    preferences: "Preferences", appliesToAll: "Applies to all accounts", gameStartup: "Game startup", gameStartupHint: "Choose where accounts join and how launches are paced.", defaultGame: "Default game Place ID", defaultGameHint: "Used unless an account has its own Place ID.", launchSpacing: "Launch spacing", launchSpacingHint: "Delay between starting accounts.", seconds: "seconds", recovery: "Recovery", recoveryHint: "Relauncher keeps each account running.", crashRecoveryHint: "Crashes, disconnects, and lost heartbeats restart immediately.", heartbeatWait: "Heartbeat timeout", heartbeatWaitHint: "How long to wait with no signal before restarting.", failedLaunchRetry: "Failed start retries", failedLaunchRetryHint: "Wait times between failed launch attempts. Crashes skip this wait.", startupTimeout: "Startup timeout", startupTimeoutHint: "How long to wait for the game to open.", notifications: "Notifications", notificationsHint: "Get a message when an account needs attention.", advancedSettings: "Advanced settings", advancedSettingsHint: "Connection details; most people can leave these as they are.", saveHint: "Changes apply to all accounts unless overridden on an account.",
    signInWithRoblox: "Sign in with Roblox", pasteCookie: "Paste cookie", loginHelp: "A private Roblox window opens. Sign in and finish any verification yourself. The window closes once the session is saved.", cancel: "Cancel", openSignIn: "Open sign-in window", cookieHelp: "Paste as many as you like, in any format. They are split automatically.",
    running: "running", starting: "starting", failing: "failing", queued: "Queued", launchingStatus: "Launching", retrying: "Retrying", error: "Error", stopped: "Stopped", retryIn: "in {time}", ago: "{time} ago", process: "Process", place: "Place", server: "Server", nothingYet: "Nothing yet.", showWindow: "Show window",
    selected: "{count} selected", addedOne: "Added {name}", addedMany: "Added {count} accounts", found: "{count} found", noneFound: "none found", add: "Add", addCount: "Add {count}", adding: "Adding {current}/{total}…", addedFailed: "Added {added}, {failed} failed ({reasons}). Failed cookies kept below.", banned: "{count} banned", other: "{count} other",
    signedIn: "Signed in as {name}", signInFailed: "Sign-in failed: {error}", signInOnRoblox: "Sign in on the Roblox window", settingsSaved: "Settings saved", saved: "Saved", copied: "Copied", tickAccounts: "Tick some accounts first", removeConfirm: "Remove {count} account(s)? The saved cookie is deleted.", failsInRow: "{count} in a row",
    settingsOverview: "Set the default behavior. Each account can override it.", settingsScopeLabel: "Defaults for all accounts", advancedRestartNote: "Restart the app for these changes to take effect.", placeIdPlaceholder: "Place ID",
    memory: "Memory", memorySummary: "Roblox {roblox} · available {available}", memoryTooltip: "Working-set RAM in use by Roblox and memory currently available to Windows.", trimRam: "Trim RAM", trimRamHint: "Trim unused resident pages from running Roblox clients. May briefly stutter; does not reduce memory reserved by the game.", trimWindowsOnly: "RAM trimming is available only in the Windows build.", noRunningClients: "No running Roblox clients found.", trimComplete: "Trimmed working sets for {count} Roblox client(s). Windows will reuse the pages as needed.",
  },
  th: {
    language: "ภาษา", accounts: "บัญชี", settings: "ตั้งค่า", addAccount: "เพิ่มบัญชี", start: "เริ่ม", stop: "หยุด", relaunch: "เปิดใหม่", remove: "ลบ",
    filter: "ค้นหาด้วยชื่อหรือ ID", account: "บัญชี", status: "สถานะ", uptime: "เวลาใช้งาน", heartbeat: "Heartbeat", inGame: "ในเกม", restarts: "รีสตาร์ต",
    noAccounts: "ยังไม่มีบัญชี", emptyHint: "กดเพิ่มบัญชีเพื่อลงชื่อเข้าใช้ Roblox หรือวางคุกกี้", selectAccount: "เลือกบัญชีเพื่อดูรายละเอียด",
    launchTarget: "ปลายทางเกม", alias: "ชื่อเรียก", optional: "ไม่บังคับ", defaultFromSettings: "ใช้ค่าเริ่มต้นจากการตั้งค่า", anyServer: "เซิร์ฟเวอร์ใดก็ได้", privateServerCode: "รหัสเซิร์ฟเวอร์ส่วนตัว", none: "ไม่มี", startWhenAppOpens: "เริ่มเมื่อเปิดแอป", saveChanges: "บันทึกการเปลี่ยนแปลง", activity: "กิจกรรม", console: "บันทึกระบบ", jobId: "Job ID",
    settingsHint: "ใช้กับทุกบัญชี เว้นแต่บัญชีนั้นจะตั้งค่าไว้เอง", launching: "การเปิดเกม", defaultPlaceId: "Place ID เริ่มต้น", usedWhenNoPlace: "ใช้เมื่อบัญชีไม่ได้ระบุไว้", launchGap: "ช่วงห่างระหว่างการเปิด", launchGapHint: "วินาที หากสั้นเกินไป Roblox อาจจำกัดคำขอ", launchTimeout: "เวลารอเปิดเกม", launchTimeoutHint: "จำนวนวินาทีที่รอ heartbeat แรก", monitoring: "การติดตาม", heartbeatTimeout: "เวลารอ Heartbeat", heartbeatTimeoutHint: "จำนวนวินาทีที่ไม่มีสัญญาณก่อนเปิดเกมใหม่", retryBackoff: "ช่วงรอก่อนลองใหม่", retryBackoffHint: "จำนวนวินาทีระหว่างการลองแต่ละครั้ง", discordWebhook: "Discord webhook", webhookHint: "แจ้งเตือนเมื่อเกมหลุดหรือการเชื่อมต่อขัดข้อง", advanced: "ขั้นสูง", restartToApply: "· รีสตาร์ตแอปเพื่อให้มีผล", heartbeatPort: "พอร์ต Heartbeat", heartbeatPortHint: "ต้องตรงกับ URL ใน heartbeat.lua", singletonMutex: "Windows singleton mutex", singletonMutexHint: "ใช้เปิด Roblox หลายหน้าต่างพร้อมกัน", singletonEvent: "Windows singleton event", singletonEventHint: "ปิดในเกมที่เปิดอยู่ก่อนเปิดจอใหม่ทุกครั้ง จอใหม่จะได้ไม่สั่งปิดจอเก่า", saveSettings: "บันทึกการตั้งค่า",
    preferences: "การตั้งค่า", appliesToAll: "ใช้กับทุกบัญชี", gameStartup: "การเข้าเกม", gameStartupHint: "กำหนดเกมเริ่มต้นและจังหวะการเปิดแต่ละบัญชี", defaultGame: "Place ID เริ่มต้น", defaultGameHint: "ใช้เมื่อบัญชีไม่ได้กำหนด Place ID ของตัวเอง", launchSpacing: "เว้นระยะการเปิดบัญชี", launchSpacingHint: "เวลารอระหว่างการเริ่มแต่ละบัญชี", seconds: "วินาที", recovery: "การกู้คืนเกม", recoveryHint: "ให้ Relauncher ช่วยเปิดเกมกลับมาเมื่อมีปัญหา", crashRecoveryHint: "เกมแครช, หลุด หรือ heartbeat หาย จะเปิดใหม่ทันที", heartbeatWait: "เวลารอ Heartbeat", heartbeatWaitHint: "รอนานเท่าใดโดยไม่มีสัญญาณก่อนเริ่มเกมใหม่", failedLaunchRetry: "ช่วงรอเมื่อลองเปิดไม่สำเร็จ", failedLaunchRetryHint: "เวลารอก่อนลองเปิดใหม่ เกมแครชจะไม่รอค่านี้", startupTimeout: "เวลารอเริ่มเกม", startupTimeoutHint: "รอนานเท่าใดให้เกมเปิดและส่ง heartbeat แรก", notifications: "การแจ้งเตือน", notificationsHint: "รับข้อความเมื่อบัญชีต้องการให้ตรวจสอบ", advancedSettings: "การตั้งค่าขั้นสูง", advancedSettingsHint: "รายละเอียดการเชื่อมต่อ ส่วนใหญ่ไม่จำเป็นต้องเปลี่ยน", saveHint: "ค่าจะใช้กับทุกบัญชี เว้นแต่จะตั้งค่าแยกไว้ในบัญชีนั้น",
    signInWithRoblox: "ลงชื่อเข้าใช้ Roblox", pasteCookie: "วางคุกกี้", loginHelp: "แอปจะเปิดหน้าต่าง Roblox แบบส่วนตัว โปรดลงชื่อเข้าใช้และยืนยันตัวตนด้วยตนเอง หน้าต่างจะปิดเมื่อบันทึกเซสชันแล้ว", cancel: "ยกเลิก", openSignIn: "เปิดหน้าต่างลงชื่อเข้าใช้", cookieHelp: "วางคุกกี้ได้หลายรายการและหลายรูปแบบ ระบบจะแยกให้อัตโนมัติ",
    running: "กำลังทำงาน", starting: "กำลังเริ่ม", failing: "มีปัญหา", queued: "รอคิว", launchingStatus: "กำลังเปิด", retrying: "กำลังลองใหม่", error: "ผิดพลาด", stopped: "หยุดแล้ว", retryIn: "ลองใหม่ใน {time}", ago: "{time} ที่แล้ว", process: "โปรเซส", place: "Place", server: "เซิร์ฟเวอร์", nothingYet: "ยังไม่มีกิจกรรม", showWindow: "แสดงหน้าต่าง",
    selected: "เลือก {count} รายการ", addedOne: "เพิ่ม {name} แล้ว", addedMany: "เพิ่ม {count} บัญชีแล้ว", found: "พบ {count} รายการ", noneFound: "ไม่พบ", add: "เพิ่ม", addCount: "เพิ่ม {count} รายการ", adding: "กำลังเพิ่ม {current}/{total}…", addedFailed: "เพิ่มสำเร็จ {added} รายการ ล้มเหลว {failed} รายการ ({reasons}) คุกกี้ที่ล้มเหลวยังคงอยู่ด้านล่าง", banned: "ถูกแบน {count}", other: "อื่น ๆ {count}",
    signedIn: "ลงชื่อเข้าใช้เป็น {name} แล้ว", signInFailed: "ลงชื่อเข้าใช้ไม่สำเร็จ: {error}", signInOnRoblox: "ลงชื่อเข้าใช้ในหน้าต่าง Roblox", settingsSaved: "บันทึกการตั้งค่าแล้ว", saved: "บันทึกแล้ว", copied: "คัดลอกแล้ว", tickAccounts: "เลือกบัญชีก่อน", removeConfirm: "ลบ {count} บัญชีหรือไม่? คุกกี้ที่บันทึกไว้จะถูกลบ", failsInRow: "ติดกัน {count} ครั้ง",
    settingsOverview: "กำหนดค่าเริ่มต้นที่นี่ และปรับแยกเป็นรายบัญชีได้", settingsScopeLabel: "ค่าเริ่มต้นสำหรับทุกบัญชี", advancedRestartNote: "รีสตาร์ตแอปเพื่อให้การเปลี่ยนแปลงมีผล", placeIdPlaceholder: "Place ID",
    memory: "RAM", memorySummary: "Roblox {roblox} · ว่าง {available}", memoryTooltip: "RAM ที่ Roblox ใช้อยู่และหน่วยความจำที่ Windows ยังพร้อมใช้งาน", trimRam: "คืน RAM", trimRamHint: "คืนหน้า RAM ที่ไม่ใช้งานจากเกม Roblox ที่เปิดอยู่ อาจกระตุกชั่วคราว และไม่ลดหน่วยความจำที่เกมจองไว้", trimWindowsOnly: "ฟังก์ชันคืน RAM ใช้ได้เฉพาะแอปเวอร์ชัน Windows", noRunningClients: "ไม่พบเกม Roblox ที่กำลังเปิดอยู่", trimComplete: "สั่งคืน working set ให้ Roblox {count} หน้าต่างแล้ว Windows จะนำหน้าเหล่านั้นไปใช้ใหม่ตามต้องการ",
  },
};
let locale = localStorage.getItem("valkyrie-locale") === "th" ? "th" : "en";
const t = (key, values = {}) => (I18N[locale][key] || I18N.en[key] || key).replace(/\{(\w+)\}/g, (_, name) => values[name] ?? "");

const STATUS = {
  running:   { led: "bg-ok",                 text: "text-ok",    label: "running" },
  launching: { led: "bg-info animate-pulse", text: "text-info",  label: "launchingStatus" },
  queued:    { led: "bg-info/40",            text: "text-muted", label: "queued" },
  backoff:   { led: "bg-bad",                text: "text-bad",   label: "retrying" },
  error:     { led: "bg-bad",                text: "text-bad",   label: "error" },
  stopped:   { led: "bg-faint/50",           text: "text-faint", label: "stopped" },
};
const status = p => { const s = STATUS[p] || STATUS.stopped; return { ...s, label: t(s.label) }; };

function applyLocale() {
  document.documentElement.lang = locale;
  $$('[data-i18n]').forEach(el => { el.textContent = t(el.dataset.i18n); });
  $$('[data-i18n-placeholder]').forEach(el => { el.placeholder = t(el.dataset.i18nPlaceholder); });
  $$('[data-i18n-aria]').forEach(el => { el.setAttribute('aria-label', t(el.dataset.i18nAria)); });
  $$('[data-i18n-title]').forEach(el => { el.title = t(el.dataset.i18nTitle); });
  $$('[data-lang]').forEach(el => el.setAttribute('aria-pressed', String(el.dataset.lang === locale)));
  renderStats();
  renderRows();
  renderInspector();
  renderConsole();
  if (typeof updateCookieCount === "function") updateCookieCount();
}
$$('[data-lang]').forEach(button => button.addEventListener('click', () => {
  locale = button.dataset.lang;
  localStorage.setItem('valkyrie-locale', locale);
  applyLocale();
}));

function toast(msg, tone = "") {
  const el = document.createElement("div");
  const toneCls = tone === "err" ? "border-bad/50 text-bad" : tone === "ok" ? "border-ok/50" : "border-line-strong";
  el.className = `pointer-events-auto max-w-[420px] rounded-[6px] border bg-surface px-3 py-2 shadow-lg ${toneCls}`;
  el.textContent = msg;
  $("#toasts").append(el);
  setTimeout(() => el.remove(), 4000);
}
async function call(cmd, args) {
  try { return await invoke(cmd, args); }
  catch (e) { toast(String(e), "err"); throw e; }
}

// ---- state
let state = { slots: [], log: [], settings: {}, memory: null };
const checked = new Set();
let current = null;
let filter = "";

const label = s => s.alias || s.display_name || s.username;
const visible = () => state.slots.filter(s =>
  !filter || [s.alias, s.username, s.display_name, String(s.user_id)].some(v => (v || "").toLowerCase().includes(filter)));

// ---- views
$$("[data-view]").forEach(b => b.addEventListener("click", () => {
  $$("[data-view]").forEach(x => x.setAttribute("aria-selected", x === b));
  $("#view-accounts").classList.toggle("hidden", b.dataset.view !== "accounts");
  $("#view-accounts").classList.toggle("flex", b.dataset.view === "accounts");
  $("#view-settings").classList.toggle("hidden", b.dataset.view !== "settings");
  if (b.dataset.view === "settings") fillSettings();
}));

// ---- header stats
function renderStats() {
  const n = p => state.slots.filter(s => p.includes(s.phase)).length;
  const items = [
    ["bg-ok", n(["running"]), "running"],
    ["bg-info", n(["queued", "launching"]), "starting"],
    ["bg-bad", n(["backoff", "error"]), "failing"],
  ];
  $("#stats").innerHTML = items.map(([led, c, key]) =>
    `<span class="flex items-center gap-1.5"><i class="led ${c ? led : "bg-line-strong"}"></i><span class="font-semibold tabular-nums ${c ? "text-fg" : "text-muted"}">${c}</span><span class="font-normal text-muted">${t(key)}</span></span>`).join("")
    + `<span class="border-l border-line pl-4 font-mono text-[11px] font-normal text-faint">:${state.settings.port ?? ""}</span>`;
  renderMemory();
}

function renderMemory() {
  const memory = state.memory;
  if (!memory) return;
  $("#memory-summary-text").textContent = t("memorySummary", {
    roblox: formatMemory(memory.roblox_bytes),
    available: formatMemory(memory.available_bytes),
  });
  $("#trim-memory").disabled = !memory.trim_supported;
  $("#trim-memory").title = t(memory.trim_supported ? "trimRamHint" : "trimWindowsOnly");
}

// ---- table
function renderRows() {
  const list = visible();
  $("#rows").innerHTML = list.map(s => {
    const st = status(s.phase);
    const isCur = s.user_id === current;
    const rowTone = isCur ? "bg-raised" : "hover:bg-raised/60";
    return `
    <tr data-id="${s.user_id}" class="${rowTone} [&>td]:h-10 [&>td]:border-b [&>td]:border-line [&>td]:px-3">
      <td class="!pr-0 ${isCur ? "shadow-[inset_2px_0_0_var(--fg)]" : ""}"><input type="checkbox" data-ck ${checked.has(s.user_id) ? "checked" : ""}></td>
      <td>
        <div class="flex min-w-0 items-center gap-2.5">
          ${s.avatar ? `<img src="${esc(s.avatar)}" alt="" class="size-6 shrink-0 rounded-[4px] bg-raised">` : `<span class="size-6 shrink-0 rounded-[4px] bg-raised"></span>`}
          <span class="truncate font-medium">${esc(label(s))}</span>
          <span class="truncate text-faint">${esc(s.username)}</span>
        </div>
      </td>
      <td><span class="flex items-center gap-2 ${st.text}"><i class="led ${st.led}"></i>${st.label}</span></td>
      <td class="text-right font-mono text-[12px] text-muted">${s.phase === "backoff" ? `<span class="text-bad">${esc(t("retryIn", { time: dur(s.retry_in) }))}</span>` : dur(s.phase_age)}</td>
      <td class="text-right font-mono text-[12px] ${s.hb_age != null && s.hb_age > 20 ? "text-warn" : "text-muted"}">${s.hb_age == null ? "—" : esc(t("ago", { time: dur(s.hb_age) }))}</td>
      <td class="font-mono text-[12px] text-muted">${s.cur_place || "—"}</td>
      <td class="text-right font-mono text-[12px] text-muted">${formatMemory(s.memory_bytes)}</td>
      <td class="text-right font-mono text-[12px] ${s.fails ? "text-bad" : "text-muted"}">${s.restarts}</td>
    </tr>`;
  }).join("");
  $("#empty").classList.toggle("hidden", state.slots.length > 0);
  const all = list.length > 0 && list.every(s => checked.has(s.user_id));
  $("#check-all").checked = all;
  $("#check-all").indeterminate = !all && list.some(s => checked.has(s.user_id));
  $("#sel-count").textContent = checked.size ? t("selected", { count: checked.size }) : "";
}

// ---- inspector
function actionButtons(s) {
  const b = (act, text, cls = "") => `<button class="btn ${cls}" data-act="${act}">${text}</button>`;
  const out = [];
  if (["stopped", "error", "backoff"].includes(s.phase)) out.push(b("start", t("start"), "btn-solid"));
  else out.push(b("stop", t("stop")));
  if (s.phase !== "stopped") out.push(b("relaunch", t("relaunch")));
  if (s.pid) out.push(b("focus", t("showWindow")));
  return out.join("");
}

function lineTone(line) {
  if (/fail|error|rejected|unavailable|invalid/i.test(line)) return "text-bad";
  if (/verification|relaunch in|timeout|exited|disconnected/i.test(line)) return "text-warn";
  if (/in game|added|updated/i.test(line)) return "text-ok";
  return "text-muted";
}
function logLine(line) {
  const ts = line.slice(0, 8), rest = line.slice(9);
  return `<span class="text-faint">${esc(ts)}</span>  <span class="${lineTone(rest)}">${esc(rest)}</span>`;
}

function renderInspector() {
  const s = state.slots.find(x => x.user_id === current);
  $("#insp").classList.toggle("hidden", !s);
  $("#insp-empty").classList.toggle("hidden", !!s);
  if (!s) return;
  const st = status(s.phase);
  $("#i-avatar").src = s.avatar || "logo.png";
  $("#i-name").textContent = label(s);
  $("#i-user").textContent = `${s.username} · ${s.user_id}`;
  $("#i-status").innerHTML = `<i class="led ${st.led}"></i><span class="${st.text}">${st.label}</span><span class="font-mono text-[12px] font-normal text-faint">${s.phase === "backoff" ? esc(t("retryIn", { time: dur(s.retry_in) })) : dur(s.phase_age)}</span>`;
  $("#i-note").textContent = s.note || "";
  $("#i-actions").innerHTML = actionButtons(s);
  const row = (k, v, copy) => `<dt>${k}</dt><dd ${copy ? `data-copy="${esc(copy)}" class="cursor-copy hover:underline" title="Click to copy"` : ""}>${v}</dd>`;
  $("#i-runtime").innerHTML =
    row(t("heartbeat"), s.hb_age == null ? "—" : esc(t("ago", { time: dur(s.hb_age) }))) +
    row(t("process"), s.pid ?? "—") +
    row(t("place"), s.cur_place || "—", s.cur_place ? String(s.cur_place) : "") +
    row(t("server"), esc(s.cur_job) || "—", s.cur_job) +
    row(t("restarts"), `${s.restarts}${s.fails ? ` <span class="text-bad">(${t("failsInRow", { count: s.fails })})</span>` : ""}`);
  const mine = state.log.filter(l => l.includes(` ${label(s)}:`) || l.includes(` ${s.username}:`)).slice(-30).reverse();
  $("#i-activity").innerHTML = mine.length ? mine.map(l => `<li>${logLine(l)}</li>`).join("") : `<li class="text-faint">${t("nothingYet")}</li>`;
}

function select(id) {
  current = id;
  const s = state.slots.find(x => x.user_id === id);
  if (s) {
    const f = $("#i-form");
    f.alias.value = s.alias;
    f.place_id.value = s.place_id || "";
    f.job_id.value = s.job_id;
    f.link_code.value = s.link_code;
    f.autostart.checked = s.autostart;
    $("#i-save").disabled = true;
  }
  renderRows();
  renderInspector();
}

// ---- console
let consoleOpen = true;
function renderConsole() {
  const el = $("#console-log");
  const atBottom = el.scrollTop + el.clientHeight >= el.scrollHeight - 6;
  el.innerHTML = state.log.map(logLine).join("\n");
  if (atBottom) el.scrollTop = el.scrollHeight;
  const last = state.log[state.log.length - 1];
  $("#console-last").textContent = consoleOpen || !last ? "" : last;
}
$("#console-toggle").addEventListener("click", () => {
  consoleOpen = !consoleOpen;
  $("#console-log").classList.toggle("hidden", !consoleOpen);
  $("#console-chev").classList.toggle("rotate-180", !consoleOpen);
  renderConsole();
});

// ---- refresh loop
async function refresh() {
  try { state = await invoke("get_state"); } catch { return; }
  for (const id of [...checked]) if (!state.slots.some(s => s.user_id === id)) checked.delete(id);
  if (current != null && !state.slots.some(s => s.user_id === current)) current = null;
  renderStats();
  renderRows();
  renderInspector();
  renderConsole();
}

// ---- table events
$("#rows").addEventListener("click", e => {
  const tr = e.target.closest("tr[data-id]");
  if (!tr) return;
  const id = Number(tr.dataset.id);
  if (e.target.matches("[data-ck]")) {
    e.target.checked ? checked.add(id) : checked.delete(id);
    return renderRows();
  }
  select(id);
});
$("#check-all").addEventListener("change", e => {
  visible().forEach(s => e.target.checked ? checked.add(s.user_id) : checked.delete(s.user_id));
  renderRows();
});
$("#filter").addEventListener("input", e => { filter = e.target.value.trim().toLowerCase(); renderRows(); });

document.addEventListener("keydown", e => {
  if (e.key === "Escape") return closeSheet();
  if (e.target.closest("input, textarea") || $("#view-accounts").classList.contains("hidden")) return;
  const list = visible();
  if (!list.length) return;
  const i = list.findIndex(s => s.user_id === current);
  if (e.key === "ArrowDown" || e.key === "ArrowUp") {
    e.preventDefault();
    const next = e.key === "ArrowDown" ? Math.min(i + 1, list.length - 1) : Math.max(i - 1, 0);
    select(list[next].user_id);
    $(`tr[data-id="${list[next].user_id}"]`)?.scrollIntoView({ block: "nearest" });
  } else if (e.key === " " && current != null) {
    e.preventDefault();
    checked.has(current) ? checked.delete(current) : checked.add(current);
    renderRows();
  }
});

// ---- inspector events
$("#i-actions").addEventListener("click", async e => {
  const b = e.target.closest("[data-act]");
  if (!b || current == null) return;
  const errs = await call("action", { ids: [current], act: b.dataset.act });
  errs.forEach(m => toast(m, "err"));
  refresh();
});
$("#i-runtime").addEventListener("click", async e => {
  const el = e.target.closest("[data-copy]");
  if (!el || !el.dataset.copy) return;
  try { await navigator.clipboard.writeText(el.dataset.copy); toast(t("copied")); } catch {}
});
$("#i-form").addEventListener("input", () => { $("#i-save").disabled = false; });
$("#i-form").addEventListener("submit", async e => {
  e.preventDefault();
  const f = e.target;
  // struct fields stay snake_case (serde); only top-level command args are camelCased
  const patch = {
    alias: f.alias.value,
    place_id: Number(f.place_id.value) || 0,
    job_id: f.job_id.value,
    link_code: f.link_code.value,
    autostart: f.autostart.checked,
  };
  await call("update_account", { id: current, patch });
  $("#i-save").disabled = true;
  toast(t("saved"), "ok");
  refresh();
});

// ---- bulk
document.querySelectorAll("[data-bulk]").forEach(b => b.addEventListener("click", async () => {
  const ids = checked.size ? [...checked] : current != null ? [current] : [];
  if (!ids.length) return toast(t("tickAccounts"));
  const errs = await call("action", { ids, act: b.dataset.bulk });
  errs.forEach(m => toast(m, "err"));
  refresh();
}));
$("#trim-memory").addEventListener("click", async () => {
  const ids = checked.size
    ? [...checked]
    : state.slots.filter(slot => slot.pid != null).map(slot => slot.user_id);
  if (!ids.length) return toast(t("noRunningClients"));
  const count = await call("trim_memory", { ids });
  toast(t("trimComplete", { count }), "ok");
  refresh();
});
$("#remove").addEventListener("click", async () => {
  const ids = checked.size ? [...checked] : current != null ? [current] : [];
  if (!ids.length) return toast(t("tickAccounts"));
  if (!confirm(t("removeConfirm", { count: ids.length }))) return;
  await call("remove_accounts", { ids });
  ids.forEach(id => checked.delete(id));
  refresh();
});

// ---- add-account sheet
function openSheet(mode = "login") {
  $("#sheet").classList.replace("hidden", "flex");
  setMode(mode);
}
function closeSheet() { $("#sheet").classList.replace("flex", "hidden"); }
function setMode(mode) {
  $$("[data-mode]").forEach(b => b.setAttribute("aria-selected", b.dataset.mode === mode));
  $$("[data-pane]").forEach(p => p.classList.toggle("hidden", p.dataset.pane !== mode));
  if (mode === "cookie") $("#cookie-form").cookie.focus();
}
$("#add-open").addEventListener("click", () => openSheet());
$$("[data-mode]").forEach(b => b.addEventListener("click", () => setMode(b.dataset.mode)));
$("#sheet").addEventListener("click", e => { if (e.target.id === "sheet" || e.target.closest("[data-close]")) closeSheet(); });
$("#login-go").addEventListener("click", async () => {
  await call("login_open");
  closeSheet();
  toast(t("signInOnRoblox"));
});
// Every Roblox cookie starts with the _|WARNING...|_ banner, so pastes can be split on it
// whether they arrive glued together, comma-separated, quoted or as user:pass:cookie lines.
const COOKIE_BODY = "A-Za-z0-9+/=_\\-.%";
const COOKIE_RE = new RegExp(`_\\|WARNING:[^|]*\\|_[${COOKIE_BODY}]+?(?=_\\|WARNING:|[^${COOKIE_BODY}]|$)`, "g");
function extractCookies(text) {
  const found = text.match(COOKIE_RE);
  const list = found?.length ? found
    : text.split(/[\s,;]+/).map(s => s.replace(/^\.ROBLOSECURITY=/, "")).filter(s => s.length > 100);
  return [...new Set(list)];
}

function updateCookieCount() {
  const f = $("#cookie-form");
  const n = extractCookies(f.cookie.value).length;
  $("#cookie-count").textContent = f.cookie.value.trim() ? (n ? t("found", { count: n }) : t("noneFound")) : "";
  $("#cookie-submit").disabled = n === 0;
  $("#cookie-submit").textContent = n > 1 ? t("addCount", { count: n }) : t("add");
}
$("#cookie-form").cookie.addEventListener("input", updateCookieCount);

$("#cookie-form").addEventListener("submit", async e => {
  e.preventDefault();
  const f = e.target;
  const cookies = extractCookies(f.cookie.value);
  if (!cookies.length) return;
  const btn = $("#cookie-submit");
  btn.disabled = true;
  f.cookie.disabled = true;
  const added = [], failed = [];
  for (const [i, c] of cookies.entries()) {
    btn.textContent = t("adding", { current: i + 1, total: cookies.length });
    try { added.push(await invoke("add_cookie", { cookie: c })); }
    catch (err) { failed.push([c, String(err)]); }
    refresh();
    if (i < cookies.length - 1) await new Promise(r => setTimeout(r, 400)); // pace to dodge rate limits
  }
  f.cookie.disabled = false;
  if (!failed.length) {
    toast(added.length === 1 ? t("addedOne", { name: added[0] }) : t("addedMany", { count: added.length }), "ok");
    f.reset();
    closeSheet();
  } else {
    const banned = failed.filter(([, m]) => /banned/i.test(m)).length;
    const reasons = [banned && t("banned", { count: banned }), failed.length - banned && t("other", { count: failed.length - banned })].filter(Boolean).join(", ");
    toast(t("addedFailed", { added: added.length, failed: failed.length, reasons }), "err");
    f.cookie.value = failed.map(([c]) => c).join("\n"); // only the failures remain, to retry or inspect
  }
  updateCookieCount();
});
listen("login-done", e => { toast(t("signedIn", { name: e.payload }), "ok"); refresh(); });
listen("login-error", e => toast(t("signInFailed", { error: e.payload }), "err"));

// ---- settings
const NUM = ["port", "heartbeat_timeout", "launch_timeout", "launch_gap", "default_place_id"];
function fillSettings() {
  const f = $("#s-form"), s = state.settings;
  for (const k of [...NUM, "webhook", "win_singleton_mutex", "win_singleton_event"]) f[k].value = s[k] ?? "";
  f.default_place_id.value = s.default_place_id || "";
  f.backoff.value = (s.backoff || []).join(", ");
}
$("#s-form").addEventListener("submit", async e => {
  e.preventDefault();
  const f = e.target, settings = {};
  for (const k of NUM) settings[k] = Number(f[k].value) || 0;
  settings.webhook = f.webhook.value.trim();
  settings.win_singleton_mutex = f.win_singleton_mutex.value.trim() || "ROBLOX_singletonMutex";
  settings.win_singleton_event = f.win_singleton_event.value.trim() || "ROBLOX_singletonEvent";
  settings.backoff = f.backoff.value.split(/[\s,]+/).map(Number).filter(n => n > 0);
  if (!settings.port) settings.port = 7963;
  await call("save_settings", { settings });
  toast(t("settingsSaved"), "ok");
  refresh();
});

applyLocale();
refresh().then(fillSettings);
setInterval(refresh, 1000);
