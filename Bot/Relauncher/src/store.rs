use anyhow::Context;
use serde::{Deserialize, Serialize};
use std::path::PathBuf;

#[derive(Serialize, Deserialize, Clone)]
#[serde(default)]
pub struct Settings {
    pub port: u16,
    pub webhook: String,
    pub heartbeat_timeout: u64,
    pub launch_timeout: u64,
    pub launch_gap: u64,
    pub backoff: Vec<u64>,
    pub win_singleton_mutex: String,
    pub win_singleton_event: String,
    pub default_place_id: u64,
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            port: 7963,
            webhook: String::new(),
            heartbeat_timeout: 60,
            launch_timeout: 180,
            launch_gap: 8,
            backoff: vec![10, 30, 60, 120, 300],
            win_singleton_mutex: "ROBLOX_singletonMutex".into(),
            win_singleton_event: "ROBLOX_singletonEvent".into(),
            default_place_id: 0,
        }
    }
}

impl Settings {
    /// Kernel object names Roblox uses to allow only one client.
    pub fn singleton_names(&self) -> Vec<String> {
        [&self.win_singleton_mutex, &self.win_singleton_event]
            .into_iter()
            .map(|n| n.trim().to_string())
            .filter(|n| !n.is_empty())
            .collect()
    }

    pub fn backoff_for(&self, fails: u32) -> u64 {
        if self.backoff.is_empty() {
            return 30;
        }
        let i = (fails.max(1) - 1) as usize;
        self.backoff[i.min(self.backoff.len() - 1)]
    }
}

#[derive(Serialize, Deserialize, Clone, Default)]
#[serde(default)]
pub struct Account {
    pub user_id: u64,
    pub username: String,
    pub display_name: String,
    pub avatar: String,
    pub cookie: String,
    pub alias: String,
    pub place_id: u64,
    pub job_id: String,
    pub link_code: String,
    pub autostart: bool,
    pub added_at: i64,
}

#[derive(Serialize, Deserialize, Default)]
#[serde(default)]
pub struct StoreData {
    pub settings: Settings,
    pub accounts: Vec<Account>,
}

pub struct Store {
    path: PathBuf,
}

impl Store {
    pub fn new(dir: PathBuf) -> anyhow::Result<Self> {
        std::fs::create_dir_all(&dir).with_context(|| format!("create {}", dir.display()))?;
        Ok(Self { path: dir.join("accounts.json") })
    }

    pub fn load(&self) -> anyhow::Result<StoreData> {
        if !self.path.exists() {
            return Ok(StoreData::default());
        }
        let text = std::fs::read_to_string(&self.path)?;
        serde_json::from_str(&text).with_context(|| format!("parse {}", self.path.display()))
    }

    pub fn save(&self, data: &StoreData) -> anyhow::Result<()> {
        let tmp = self.path.with_extension("json.tmp");
        std::fs::write(&tmp, serde_json::to_vec_pretty(data)?)?;
        std::fs::rename(&tmp, &self.path)?;
        Ok(())
    }
}
