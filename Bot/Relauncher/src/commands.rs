use crate::app::{AccountPatch, App};
use crate::store::Settings;
use std::sync::Arc;
use tauri::{AppHandle, State};

type Core<'a> = State<'a, Arc<App>>;

#[tauri::command]
pub fn get_state(core: Core) -> serde_json::Value {
    let (slots, memory) = core.dashboard();
    serde_json::json!({
        "slots": slots,
        "log": core.logs(),
        "settings": core.settings(),
        "memory": memory,
    })
}

#[tauri::command]
pub async fn add_cookie(core: Core<'_>, cookie: String) -> Result<String, String> {
    core.add_cookie(&cookie).await.map_err(|e| format!("{e:#}"))
}

#[tauri::command]
pub fn login_open(handle: AppHandle, core: Core) -> Result<(), String> {
    crate::login::open(handle, core.inner().clone())
}

#[tauri::command]
pub fn remove_accounts(core: Core, ids: Vec<u64>) {
    core.remove(&ids);
}

#[tauri::command]
pub fn update_account(core: Core, id: u64, patch: AccountPatch) -> Result<(), String> {
    core.update(id, patch)
}

/// Runs one action on many accounts; returns per-account errors.
#[tauri::command]
pub fn action(core: Core, ids: Vec<u64>, act: String) -> Vec<String> {
    let core = core.inner();
    ids.into_iter().filter_map(|id| core.action(id, &act).err()).collect()
}

#[tauri::command]
pub fn trim_memory(core: Core, ids: Vec<u64>) -> Result<usize, String> {
    core.trim_memory(&ids)
}

#[tauri::command]
pub fn save_settings(core: Core, settings: Settings) {
    core.save_settings(settings);
}
