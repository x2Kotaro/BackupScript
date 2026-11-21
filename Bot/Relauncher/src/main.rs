#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod app;
mod commands;
mod login;
mod platform;
mod roblox;
mod server;
mod store;

use app::App;
use tauri::Manager;

fn main() {
    let app = tauri::Builder::default()
        .setup(|tauri_app| {
            let dir = tauri_app.path().app_data_dir()?;
            let store = store::Store::new(dir)?;
            let data = store.load()?;
            let port = data.settings.port;

            // Roblox's tray copy (autostart) may already hold the singleton objects: release them
            // first so the mutex below is really ours. Lives as long as the app.
            let early = platform::release_singletons(&platform::roblox_pids(), &data.settings.singleton_names());
            let guard = platform::multi_instance_guard(&data.settings.win_singleton_mutex);
            if cfg!(windows) && guard.is_none() {
                eprintln!("warning: could not create {}, multi-instance disabled", data.settings.win_singleton_mutex);
            }
            Box::leak(Box::new(guard));

            let (core, rx) = App::new(store, data);
            tauri_app.manage(core.clone());

            match &early {
                Ok(r) if r.closed > 0 => core.event(format!("multi-roblox: released {} singleton handle(s) at startup", r.closed)),
                Ok(r) if !r.denied.is_empty() => core.event("multi-roblox: no access to running Roblox - run as administrator".to_string()),
                Err(e) => core.event(format!("multi-roblox: {e:#}")),
                _ => {}
            }

            tauri::async_runtime::spawn(async move {
                match tokio::net::TcpListener::bind(("127.0.0.1", port)).await {
                    Ok(listener) => {
                        core.event(format!("heartbeat server on 127.0.0.1:{port}"));
                        let router = server::router(core.clone());
                        tokio::spawn(async move { axum::serve(listener, router).await });
                    }
                    Err(e) => core.event(format!("heartbeat port {port} unavailable: {e}")),
                }
                tokio::spawn(core.clone().run_launcher(rx));
                tokio::spawn(core.clone().run_ticker());
                core.verify_all().await;
                core.autostart();
            });
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            commands::get_state,
            commands::add_cookie,
            commands::login_open,
            commands::remove_accounts,
            commands::update_account,
            commands::action,
            commands::trim_memory,
            commands::save_settings,
        ])
        .build(tauri::generate_context!())
        .expect("error while building tauri application");

    app.run(|_app_handle, _event| {});
}
