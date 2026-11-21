use std::process::Command;

pub const PROCESS_NAMES: &[&str] = &["RobloxPlayer"];

pub fn open_uri(uri: &str) -> anyhow::Result<()> {
    let st = Command::new("open").arg(uri).status()?;
    anyhow::ensure!(st.success(), "open exited with {st}");
    Ok(())
}

pub fn focus(_pid: u32) {
    let _ = Command::new("open").args(["-a", "Roblox"]).status();
}

/// macOS Roblox has no singleton mutex; one instance per app bundle.
pub struct InstanceGuard;

pub fn multi_instance_guard(_name: &str) -> Option<InstanceGuard> {
    None
}

pub fn trim_working_set(_pid: u32) -> anyhow::Result<()> {
    anyhow::bail!("working-set trimming is only available on Windows")
}

pub struct SingletonReport {
    pub closed: usize,
    pub denied: Vec<u32>,
}

/// macOS clients have no singleton objects to release.
pub fn release_singletons(_pids: &std::collections::HashSet<u32>, _names: &[String]) -> anyhow::Result<SingletonReport> {
    Ok(SingletonReport { closed: 0, denied: Vec::new() })
}
