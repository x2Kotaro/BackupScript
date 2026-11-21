use serde::Serialize;
use std::collections::{HashMap, HashSet};
use sysinfo::{Pid, System};

#[cfg(target_os = "windows")]
mod windows;
#[cfg(target_os = "windows")]
pub use windows::*;

#[cfg(not(target_os = "windows"))]
mod mac;
#[cfg(not(target_os = "windows"))]
pub use mac::*;

fn system() -> System {
    let mut s = System::new();
    s.refresh_processes();
    s
}

/// PIDs of every running Roblox player process.
pub fn roblox_pids() -> HashSet<u32> {
    system()
        .processes()
        .iter()
        .filter(|(_, p)| PROCESS_NAMES.iter().any(|n| p.name().eq_ignore_ascii_case(n)))
        .map(|(pid, _)| pid.as_u32())
        .collect()
}

#[derive(Serialize)]
pub struct MemorySnapshot {
    pub total_bytes: u64,
    pub available_bytes: u64,
    pub roblox_bytes: u64,
    pub trim_supported: bool,
    #[serde(skip)]
    per_process: HashMap<u32, u64>,
}

impl MemorySnapshot {
    pub fn process_bytes(&self, pid: u32) -> Option<u64> {
        self.per_process.get(&pid).copied()
    }
}

/// Current system RAM and working-set usage for Roblox player processes.
pub fn memory_snapshot() -> MemorySnapshot {
    let mut system = System::new();
    system.refresh_memory();
    system.refresh_processes();

    let per_process: HashMap<u32, u64> = system
        .processes()
        .iter()
        .filter(|(_, process)| PROCESS_NAMES.iter().any(|name| process.name().eq_ignore_ascii_case(name)))
        .map(|(pid, process)| (pid.as_u32(), process.memory()))
        .collect();
    let roblox_bytes = per_process.values().sum();

    MemorySnapshot {
        total_bytes: system.total_memory(),
        available_bytes: system.available_memory(),
        roblox_bytes,
        trim_supported: cfg!(windows),
        per_process,
    }
}

pub fn kill(pid: u32) -> bool {
    system().process(Pid::from_u32(pid)).map(|p| p.kill()).unwrap_or(false)
}
