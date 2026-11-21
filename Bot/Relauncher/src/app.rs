use crate::platform;
use crate::roblox;
use crate::store::{Account, Settings, Store, StoreData};
use serde::{Deserialize, Serialize};
use std::collections::{HashSet, VecDeque};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant};
use tokio::sync::mpsc;

const STABLE_AFTER: Duration = Duration::from_secs(300);
const PID_WAIT: Duration = Duration::from_secs(45);
const LOG_CAP: usize = 300;

#[derive(Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Phase {
    Stopped,
    Queued,
    Launching,
    Running,
    Backoff,
    Error,
}

struct Slot {
    acct: Account,
    phase: Phase,
    since: Instant,
    pid: Option<u32>,
    last_hb: Option<Instant>,
    cur_place: u64,
    cur_job: String,
    fails: u32,
    restarts: u32,
    retry_at: Option<Instant>,
    note: String,
}

impl Slot {
    fn new(acct: Account) -> Self {
        Self {
            acct,
            phase: Phase::Stopped,
            since: Instant::now(),
            pid: None,
            last_hb: None,
            cur_place: 0,
            cur_job: String::new(),
            fails: 0,
            restarts: 0,
            retry_at: None,
            note: String::new(),
        }
    }

    fn set(&mut self, phase: Phase, note: impl Into<String>) {
        self.phase = phase;
        self.since = Instant::now();
        self.note = note.into();
    }

    fn kill(&mut self) {
        if let Some(p) = self.pid.take() {
            platform::kill(p);
        }
    }

    fn label(&self) -> String {
        if self.acct.alias.is_empty() {
            self.acct.username.clone()
        } else {
            self.acct.alias.clone()
        }
    }
}

#[derive(Serialize)]
pub struct SlotView {
    user_id: u64,
    username: String,
    display_name: String,
    avatar: String,
    alias: String,
    place_id: u64,
    job_id: String,
    link_code: String,
    autostart: bool,
    phase: Phase,
    phase_age: u64,
    pid: Option<u32>,
    hb_age: Option<u64>,
    memory_bytes: Option<u64>,
    cur_place: u64,
    cur_job: String,
    fails: u32,
    restarts: u32,
    retry_in: Option<u64>,
    note: String,
}

#[derive(Deserialize)]
pub struct Beat {
    pub user_id: u64,
    #[serde(default)]
    pub place_id: u64,
    #[serde(default)]
    pub job_id: String,
    #[serde(default = "d_ok")]
    pub status: String,
    #[serde(default)]
    pub detail: String,
}

fn d_ok() -> String {
    "ok".into()
}

#[derive(Deserialize)]
pub struct AccountPatch {
    pub alias: String,
    pub place_id: u64,
    pub job_id: String,
    pub link_code: String,
    pub autostart: bool,
}

pub struct App {
    settings: Mutex<Settings>,
    slots: Mutex<Vec<Slot>>,
    log: Mutex<VecDeque<String>>,
    launch_tx: mpsc::UnboundedSender<LaunchRequest>,
    rbx: roblox::Client,
    http: reqwest::Client,
    store: Store,
    denied_warned: Mutex<bool>,
}

#[derive(Clone, Copy)]
pub struct LaunchRequest {
    id: u64,
    immediate: bool,
}

pub type LaunchRx = mpsc::UnboundedReceiver<LaunchRequest>;

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

impl App {
    pub fn new(store: Store, data: StoreData) -> (Arc<Self>, LaunchRx) {
        let (tx, rx) = mpsc::unbounded_channel();
        let app = Self {
            settings: Mutex::new(data.settings),
            slots: Mutex::new(data.accounts.into_iter().map(Slot::new).collect()),
            log: Mutex::new(VecDeque::new()),
            launch_tx: tx,
            rbx: roblox::Client::new(),
            http: reqwest::Client::new(),
            store,
            denied_warned: Mutex::new(false),
        };
        (Arc::new(app), rx)
    }

    fn slots(&self) -> MutexGuard<'_, Vec<Slot>> {
        lock(&self.slots)
    }

    pub fn settings(&self) -> Settings {
        lock(&self.settings).clone()
    }

    fn persist(&self) {
        let data = StoreData {
            settings: self.settings(),
            accounts: self.slots().iter().map(|s| s.acct.clone()).collect(),
        };
        if let Err(e) = self.store.save(&data) {
            self.event(format!("save failed: {e:#}"));
        }
    }

    // ---- events

    pub fn event(&self, msg: impl Into<String>) {
        let line = format!("{} {}", chrono::Local::now().format("%H:%M:%S"), msg.into());
        println!("{line}");
        let mut log = lock(&self.log);
        log.push_back(line);
        while log.len() > LOG_CAP {
            log.pop_front();
        }
    }

    pub fn alert(&self, msg: String) {
        self.event(&msg);
        let url = self.settings().webhook;
        if url.is_empty() {
            return;
        }
        let http = self.http.clone();
        tokio::spawn(async move {
            let body = serde_json::json!({ "content": format!("**[Relauncher]** {msg}") });
            let _ = http.post(url).json(&body).send().await;
        });
    }

    /// Multi-Roblox: drop the singleton mutex/event inside running clients so the next one
    /// does not tell them to quit. Logs only when something happened or access was refused.
    pub fn release_singletons(&self) {
        let pids = platform::roblox_pids();
        if pids.is_empty() {
            return;
        }
        match platform::release_singletons(&pids, &self.settings().singleton_names()) {
            Ok(r) => {
                if r.closed > 0 {
                    self.event(format!("multi-roblox: released {} singleton handle(s) in running clients", r.closed));
                }
                if !r.denied.is_empty() {
                    let list: Vec<String> = r.denied.iter().map(|p| p.to_string()).collect();
                    let mut warned = lock(&self.denied_warned);
                    if !*warned {
                        *warned = true;
                        self.alert(format!(
                            "multi-roblox: Windows refused access to Roblox pid {} - run Valkyrie Relauncher as administrator, otherwise the new client closes the old one",
                            list.join(", ")
                        ));
                    }
                }
            }
            Err(e) => self.event(format!("multi-roblox: {e:#}")),
        }
    }

    pub fn logs(&self) -> Vec<String> {
        lock(&self.log).iter().cloned().collect()
    }

    pub fn dashboard(&self) -> (Vec<SlotView>, platform::MemorySnapshot) {
        let memory = platform::memory_snapshot();
        let now = Instant::now();
        let views = self.slots()
            .iter()
            .map(|s| SlotView {
                user_id: s.acct.user_id,
                username: s.acct.username.clone(),
                display_name: s.acct.display_name.clone(),
                avatar: s.acct.avatar.clone(),
                alias: s.acct.alias.clone(),
                place_id: s.acct.place_id,
                job_id: s.acct.job_id.clone(),
                link_code: s.acct.link_code.clone(),
                autostart: s.acct.autostart,
                phase: s.phase,
                phase_age: now.duration_since(s.since).as_secs(),
                pid: s.pid,
                hb_age: s.last_hb.map(|t| now.duration_since(t).as_secs()),
                memory_bytes: s.pid.and_then(|pid| memory.process_bytes(pid)),
                cur_place: s.cur_place,
                cur_job: s.cur_job.clone(),
                fails: s.fails,
                restarts: s.restarts,
                retry_in: s.retry_at.map(|t| t.saturating_duration_since(now).as_secs()),
                note: s.note.clone(),
            })
            .collect();
        (views, memory)
    }

    pub fn trim_memory(&self, ids: &[u64]) -> Result<usize, String> {
        let running = platform::roblox_pids();
        let pids: Vec<u32> = self
            .slots()
            .iter()
            .filter(|slot| ids.contains(&slot.acct.user_id))
            .filter_map(|slot| slot.pid.filter(|pid| running.contains(pid)))
            .collect();
        if pids.is_empty() {
            return Err("no running Roblox processes selected".into());
        }

        let mut trimmed = 0;
        let mut failures = Vec::new();
        for pid in pids {
            match platform::trim_working_set(pid) {
                Ok(()) => trimmed += 1,
                Err(error) => failures.push(format!("PID {pid}: {error}")),
            }
        }
        if trimmed == 0 {
            return Err(failures.join("; "));
        }
        self.event(format!("trimmed Roblox working set for {trimmed} process(es)"));
        Ok(trimmed)
    }

    // ---- accounts

    /// Checks a cookie, retrying through Roblox rate limits with a growing pause.
    async fn resolve_user(&self, cookie: &str) -> Result<roblox::AuthedUser, String> {
        let mut delay = 2u64;
        for attempt in 0..4 {
            match self.rbx.authed_user(cookie).await {
                Ok(u) => return Ok(u),
                Err(e) if e.retryable() && attempt < 3 => {
                    tokio::time::sleep(Duration::from_secs(delay)).await;
                    delay = (delay * 2).min(10);
                }
                Err(e) => return Err(e.message()),
            }
        }
        Err("rate limited by Roblox (try fewer at once)".into())
    }

    /// Validates the cookie and adds (or refreshes) the account. Returns the username.
    pub async fn add_cookie(&self, cookie: &str) -> anyhow::Result<String> {
        let cookie = cookie.trim().trim_start_matches(".ROBLOSECURITY=").to_string();
        anyhow::ensure!(!cookie.is_empty(), "empty cookie");
        let user = self.resolve_user(&cookie).await.map_err(|e| anyhow::anyhow!(e))?;
        let avatar = self.rbx.headshot(user.id).await.unwrap_or_default();
        let existed = {
            let mut slots = self.slots();
            if let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == user.id) {
                s.acct.cookie = cookie;
                s.acct.username = user.name.clone();
                s.acct.display_name = user.display_name.clone();
                if !avatar.is_empty() {
                    s.acct.avatar = avatar;
                }
                if s.phase == Phase::Error {
                    s.set(Phase::Stopped, "cookie updated");
                }
                true
            } else {
                slots.push(Slot::new(Account {
                    user_id: user.id,
                    username: user.name.clone(),
                    display_name: user.display_name.clone(),
                    avatar,
                    cookie,
                    added_at: chrono::Local::now().timestamp(),
                    ..Default::default()
                }));
                false
            }
        };
        self.persist();
        self.event(format!("{}: {}", user.name, if existed { "cookie updated" } else { "account added" }));
        Ok(user.name)
    }

    /// Re-checks every saved cookie in the background; expired ones go to Error.
    pub async fn verify_all(&self) {
        let accts: Vec<(u64, String)> = self.slots().iter().map(|s| (s.acct.user_id, s.acct.cookie.clone())).collect();
        for (id, cookie) in accts {
            let res = self.rbx.authed_user(&cookie).await;
            let avatar = self.rbx.headshot(id).await;
            let mut slots = self.slots();
            let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == id) else { continue };
            if let Some(a) = avatar {
                s.acct.avatar = a;
            }
            match res {
                Ok(u) if u.id == id => {
                    s.acct.username = u.name;
                    s.acct.display_name = u.display_name;
                }
                Ok(_) => s.set(Phase::Error, "cookie belongs to another user"),
                Err(e) => {
                    // Only a bad cookie/banned account is proof it's dead;
                    // rate limits and network blips are not.
                    use roblox::AuthError::*;
                    if s.phase == Phase::Stopped && matches!(e, Invalid | Moderated(_)) {
                        s.set(Phase::Error, e.message());
                    }
                }
            }
        }
        self.persist();
    }

    pub fn remove(&self, ids: &[u64]) {
        let removed: Vec<String> = {
            let mut slots = self.slots();
            let mut out = Vec::new();
            slots.retain_mut(|s| {
                if ids.contains(&s.acct.user_id) {
                    s.kill();
                    out.push(s.label());
                    false
                } else {
                    true
                }
            });
            out
        };
        self.persist();
        for n in removed {
            self.event(format!("{n}: removed"));
        }
    }

    pub fn update(&self, id: u64, p: AccountPatch) -> Result<(), String> {
        {
            let mut slots = self.slots();
            let s = slots.iter_mut().find(|s| s.acct.user_id == id).ok_or("unknown account")?;
            s.acct.alias = p.alias.trim().to_string();
            s.acct.place_id = p.place_id;
            s.acct.job_id = p.job_id.trim().to_string();
            s.acct.link_code = p.link_code.trim().to_string();
            s.acct.autostart = p.autostart;
        }
        self.persist();
        Ok(())
    }

    pub fn save_settings(&self, s: Settings) {
        *lock(&self.settings) = s;
        self.persist();
        self.event("settings saved");
    }

    pub fn autostart(&self) {
        let ids: Vec<u64> = self
            .slots()
            .iter()
            .filter(|s| s.acct.autostart && s.phase == Phase::Stopped)
            .map(|s| s.acct.user_id)
            .collect();
        for id in ids {
            self.enqueue(id);
        }
    }

    // ---- state transitions

    fn enqueue(&self, id: u64) {
        {
            let mut slots = self.slots();
            let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == id) else { return };
            s.retry_at = None;
            s.set(Phase::Queued, "waiting for launch slot");
        }
        let _ = self.launch_tx.send(LaunchRequest { id, immediate: false });
    }

    fn relaunch_now(&self, id: u64, reason: String) {
        let name = {
            let mut slots = self.slots();
            let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == id) else { return };
            s.kill();
            s.fails += 1;
            s.restarts += 1;
            s.retry_at = None;
            s.set(Phase::Queued, format!("{reason}; relaunching now"));
            s.label()
        };
        self.alert(format!("{name}: {reason} → relaunching now"));
        let _ = self.launch_tx.send(LaunchRequest { id, immediate: true });
    }

    fn fail(&self, id: u64, reason: String) {
        let backoff = self.settings();
        let (name, delay) = {
            let mut slots = self.slots();
            let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == id) else { return };
            s.kill();
            s.fails += 1;
            s.restarts += 1;
            let delay = backoff.backoff_for(s.fails);
            s.retry_at = Some(Instant::now() + Duration::from_secs(delay));
            s.set(Phase::Backoff, reason.clone());
            (s.label(), delay)
        };
        self.alert(format!("{name}: {reason} → relaunch in {delay}s"));
    }

    pub fn beat(&self, b: Beat) -> bool {
        enum Then {
            Nothing,
            Event(String),
            RelaunchNow(String),
        }
        let then = {
            let mut slots = self.slots();
            let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == b.user_id) else {
                return false;
            };
            s.last_hb = Some(Instant::now());
            if b.place_id != 0 {
                s.cur_place = b.place_id;
            }
            if !b.job_id.is_empty() {
                s.cur_job = b.job_id.clone();
            }
            let name = s.label();
            match (b.status.as_str(), s.phase) {
                ("disconnected", Phase::Launching | Phase::Running) => {
                    Then::RelaunchNow(format!("disconnected: {}", b.detail))
                }
                ("ok", Phase::Launching) => {
                    s.set(Phase::Running, "in game");
                    Then::Event(format!("{name}: in game (place {})", s.cur_place))
                }
                _ => Then::Nothing,
            }
        };
        match then {
            Then::Nothing => {}
            Then::Event(m) => self.event(m),
            Then::RelaunchNow(r) => self.relaunch_now(b.user_id, r),
        }
        true
    }

    pub fn action(&self, id: u64, act: &str) -> Result<(), String> {
        let mut requeue = false;
        let mut focus = None;
        let name;
        {
            let mut slots = self.slots();
            let s = slots.iter_mut().find(|s| s.acct.user_id == id).ok_or("unknown account")?;
            name = s.label();
            match act {
                "start" => {
                    if matches!(s.phase, Phase::Queued | Phase::Launching | Phase::Running) {
                        return Err(format!("{name}: already running"));
                    }
                    s.fails = 0;
                    requeue = true;
                }
                "stop" => {
                    s.kill();
                    s.retry_at = None;
                    s.set(Phase::Stopped, "stopped by user");
                }
                "relaunch" => {
                    s.kill();
                    requeue = true;
                }
                "focus" => focus = Some(s.pid.ok_or(format!("{name}: no process"))?),
                _ => return Err("unknown action".into()),
            }
        }
        if let Some(p) = focus {
            platform::focus(p);
            return Ok(());
        }
        self.event(format!("{name}: {act}"));
        if requeue {
            self.enqueue(id);
        }
        Ok(())
    }

    // ---- loops

    fn tick(&self) {
        let pids = platform::roblox_pids();
        let now = Instant::now();
        let cfg = self.settings();
        let hb_to = Duration::from_secs(cfg.heartbeat_timeout);
        let launch_to = Duration::from_secs(cfg.launch_timeout);
        let mut fails = Vec::new();
        let mut queue = Vec::new();
        let mut relaunch_now = Vec::new();
        {
            let mut slots = self.slots();
            for s in slots.iter_mut() {
                let id = s.acct.user_id;
                let dead = s.pid.is_some_and(|p| !pids.contains(&p));
                let age = now.duration_since(s.since);
                match s.phase {
                    Phase::Backoff if s.retry_at.map_or(true, |t| now >= t) => queue.push(id),
                    Phase::Launching | Phase::Running if dead => {
                        relaunch_now.push((id, "game process exited".to_string()))
                    }
                    Phase::Launching if age > launch_to => {
                        fails.push((id, "launch timeout (no heartbeat)".to_string()))
                    }
                    Phase::Running if s.last_hb.map_or(true, |t| now.duration_since(t) > hb_to) => {
                        relaunch_now.push((id, "heartbeat timeout".to_string()))
                    }
                    Phase::Running if s.fails > 0 && age > STABLE_AFTER => s.fails = 0,
                    _ => {}
                }
            }
        }
        for id in queue {
            self.enqueue(id);
        }
        for (id, r) in fails {
            self.fail(id, r);
        }
        for (id, reason) in relaunch_now {
            self.relaunch_now(id, reason);
        }
    }

    pub async fn run_ticker(self: Arc<Self>) {
        let mut iv = tokio::time::interval(Duration::from_secs(2));
        loop {
            iv.tick().await;
            self.tick();
        }
    }

    pub async fn run_launcher(self: Arc<Self>, mut rx: LaunchRx) {
        let mut pending = VecDeque::new();
        loop {
            let request = match pending.pop_front() {
                Some(request) => request,
                None => match rx.recv().await {
                    Some(request) => request,
                    None => break,
                },
            };
            let id = request.id;
            let default_place = self.settings().default_place_id;
            let (acct, name) = {
                let mut slots = self.slots();
                let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == id) else { continue };
                if s.phase != Phase::Queued {
                    continue;
                }
                let mut acct = s.acct.clone();
                if acct.place_id == 0 {
                    acct.place_id = default_place;
                }
                if acct.place_id == 0 {
                    s.set(Phase::Error, "no place id (set one on the account or in settings)");
                    continue;
                }
                s.pid = None;
                s.last_hb = None;
                s.set(Phase::Launching, "requesting auth ticket");
                (acct, s.label())
            };
            let before = platform::roblox_pids();
            match self.rbx.auth_ticket(&acct.cookie).await {
                Ok(ticket) => {
                    self.release_singletons();
                    if let Err(e) = platform::open_uri(&roblox::launch_uri(&ticket, &acct)) {
                        self.fail(id, format!("open: {e:#}"));
                        continue;
                    }
                }
                Err(e) => {
                    self.fail(id, format!("{e:#}"));
                    continue;
                }
            }
            self.event(format!("{name}: launched place {}", acct.place_id));

            let deadline = Instant::now() + PID_WAIT;
            while Instant::now() < deadline {
                tokio::time::sleep(Duration::from_secs(1)).await;
                let now_pids = platform::roblox_pids();
                let mut slots = self.slots();
                let owned: HashSet<u32> = slots.iter().filter_map(|s| s.pid).collect();
                let Some(s) = slots.iter_mut().find(|s| s.acct.user_id == id) else { break };
                if s.phase != Phase::Launching {
                    break;
                }
                if let Some(&p) = now_pids.iter().find(|p| !before.contains(p) && !owned.contains(p)) {
                    s.pid = Some(p);
                    s.note = format!("pid {p}, waiting for heartbeat");
                    break;
                }
            }
            if !request.immediate {
                let until = tokio::time::Instant::now() + Duration::from_secs(self.settings().launch_gap);
                loop {
                    tokio::select! {
                        _ = tokio::time::sleep_until(until) => break,
                        next = rx.recv() => match next {
                            Some(next) if next.immediate => {
                                pending.push_front(next);
                                break;
                            }
                            Some(next) => pending.push_back(next),
                            None => break,
                        }
                    }
                }
            }
        }
    }
}
