use crate::app::App;
use std::sync::Arc;
use std::time::Duration;
use tauri::{AppHandle, Emitter, Manager, WebviewUrl, WebviewWindowBuilder};

const LOGIN_URL: &str = "https://www.roblox.com/login";
const COOKIE_URL: &str = "https://www.roblox.com/";
const COOKIE_NAME: &str = ".ROBLOSECURITY";

/// Opens a private browser window on roblox.com/login. The user signs in by hand;
/// once the session cookie appears it is saved as an account.
pub fn open(handle: AppHandle, core: Arc<App>) -> Result<(), String> {
    let label = format!("login-{}", chrono::Local::now().timestamp_millis());
    let url = LOGIN_URL.parse().map_err(|e| format!("{e}"))?;
    WebviewWindowBuilder::new(&handle, &label, WebviewUrl::External(url))
        .title("Roblox Login · Valkyrie Relauncher")
        .inner_size(480.0, 720.0)
        .incognito(true)
        .build()
        .map_err(|e| e.to_string())?;

    // A signed-in but locked account ("confirm you're human") has a cookie the API
    // still rejects, so keep retrying until the user unlocks it or closes the window.
    tauri::async_runtime::spawn(async move {
        let target: tauri::Url = COOKIE_URL.parse().expect("url");
        let mut last_err = String::new();
        loop {
            tokio::time::sleep(Duration::from_millis(if last_err.is_empty() { 1000 } else { 4000 })).await;
            let Some(win) = handle.get_webview_window(&label) else { return };
            let Ok(cookies) = win.cookies_for_url(target.clone()) else { continue };
            let Some(value) = cookies.iter().find(|c| c.name() == COOKIE_NAME).map(|c| c.value().to_string())
            else {
                continue;
            };
            match core.add_cookie(&value).await {
                Ok(name) => {
                    let _ = handle.emit("login-done", name);
                    let _ = win.close();
                    return;
                }
                Err(e) => {
                    let msg = format!("{e:#}");
                    if msg != last_err {
                        core.event(format!("login: {msg} (finish verification in the login window)"));
                        let _ = handle.emit("login-error", msg.clone());
                        last_err = msg;
                    }
                }
            }
        }
    });
    Ok(())
}
