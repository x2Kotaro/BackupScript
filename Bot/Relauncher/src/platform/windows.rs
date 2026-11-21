use std::collections::HashSet;
use std::ffi::c_void;
use windows_sys::Win32::Foundation::{
    CloseHandle, DuplicateHandle, GetLastError, BOOL, DUPLICATE_CLOSE_SOURCE, DUPLICATE_SAME_ACCESS, HANDLE, HWND, LPARAM,
};
use windows_sys::Win32::System::ProcessStatus::K32EmptyWorkingSet;
use windows_sys::Win32::System::Threading::{
    CreateMutexW, GetCurrentProcess, OpenProcess, PROCESS_DUP_HANDLE, PROCESS_QUERY_INFORMATION,
    PROCESS_SET_QUOTA,
};
use windows_sys::Win32::UI::Shell::ShellExecuteW;
use windows_sys::Win32::UI::WindowsAndMessaging::{
    EnumWindows, GetWindowThreadProcessId, IsWindowVisible, SetForegroundWindow, ShowWindow,
    SW_RESTORE, SW_SHOWNORMAL,
};

pub const PROCESS_NAMES: &[&str] = &["RobloxPlayerBeta.exe"];

fn wide(s: &str) -> Vec<u16> {
    s.encode_utf16().chain(std::iter::once(0)).collect()
}

pub fn open_uri(uri: &str) -> anyhow::Result<()> {
    let op = wide("open");
    let file = wide(uri);
    let r = unsafe {
        ShellExecuteW(0, op.as_ptr(), file.as_ptr(), std::ptr::null(), std::ptr::null(), SW_SHOWNORMAL)
    };
    anyhow::ensure!(r as isize > 32, "ShellExecuteW failed ({})", r as isize);
    Ok(())
}

unsafe extern "system" fn find_window(hwnd: HWND, lp: LPARAM) -> BOOL {
    let target = &mut *(lp as *mut (u32, HWND));
    let mut pid = 0u32;
    GetWindowThreadProcessId(hwnd, &mut pid);
    if pid == target.0 && IsWindowVisible(hwnd) != 0 {
        target.1 = hwnd;
        return 0;
    }
    1
}

pub fn focus(pid: u32) {
    let mut target: (u32, HWND) = (pid, 0);
    unsafe {
        EnumWindows(Some(find_window), &mut target as *mut _ as LPARAM);
        if target.1 != 0 {
            ShowWindow(target.1, SW_RESTORE);
            SetForegroundWindow(target.1);
        }
    }
}

/// Holding Roblox's singleton mutex lets several RobloxPlayerBeta.exe run at once (old clients).
pub struct InstanceGuard(HANDLE);

impl Drop for InstanceGuard {
    fn drop(&mut self) {
        unsafe { CloseHandle(self.0) };
    }
}

pub fn multi_instance_guard(name: &str) -> Option<InstanceGuard> {
    let n = wide(name);
    let h = unsafe { CreateMutexW(std::ptr::null(), 1, n.as_ptr()) };
    (h != 0).then_some(InstanceGuard(h))
}

// Current clients (0.740+, Sep 2026) also gate on the named event ROBLOX_singletonEvent, and the
// tray copy Roblox autostarts (`--launch-to-tray`) holds both objects before this app runs. A new
// client that finds them signals the running one to quit. Fix: before each launch, close those
// handles inside every running RobloxPlayerBeta.exe, so the kernel deletes the objects and the next
// client starts as if it were the only one.

#[repr(C)]
#[allow(dead_code)]
struct HandleEntry {
    object: *mut c_void,
    process_id: usize,
    handle: usize,
    granted_access: u32,
    creator_back_trace_index: u16,
    object_type_index: u16,
    handle_attributes: u32,
    reserved: u32,
}

#[repr(C)]
#[allow(dead_code)]
struct HandleTable {
    count: usize,
    reserved: usize,
    // followed by `count` HandleEntry
}

#[repr(C)]
#[allow(dead_code)]
struct UnicodeString {
    length: u16,
    maximum_length: u16,
    buffer: *const u16,
}

const SYSTEM_EXTENDED_HANDLE_INFORMATION: u32 = 64;
const OBJECT_NAME_INFORMATION: u32 = 1;
const OBJECT_TYPE_INFORMATION: u32 = 2;
const STATUS_INFO_LENGTH_MISMATCH: i32 = 0xC000_0004_u32 as i32;

#[link(name = "ntdll")]
extern "system" {
    fn NtQuerySystemInformation(class: u32, info: *mut c_void, len: u32, ret: *mut u32) -> i32;
    fn NtQueryObject(handle: HANDLE, class: u32, info: *mut c_void, len: u32, ret: *mut u32) -> i32;
}

/// Every open handle in the system (SystemExtendedHandleInformation).
fn handle_table() -> anyhow::Result<Vec<HandleEntry>> {
    let mut size: usize = 1 << 20;
    for _ in 0..8 {
        let mut buf: Vec<u64> = vec![0; size / 8];
        let mut needed = 0u32;
        let status = unsafe {
            NtQuerySystemInformation(SYSTEM_EXTENDED_HANDLE_INFORMATION, buf.as_mut_ptr() as *mut c_void, size as u32, &mut needed)
        };
        if status == STATUS_INFO_LENGTH_MISMATCH {
            size = (needed as usize).max(size * 2) + (1 << 16);
            continue;
        }
        anyhow::ensure!(status >= 0, "NtQuerySystemInformation failed (0x{:08X})", status as u32);
        let table = buf.as_ptr() as *const HandleTable;
        let count = unsafe { (*table).count };
        let first = unsafe { (table as *const u8).add(std::mem::size_of::<HandleTable>()) as *const HandleEntry };
        let fits = (size - std::mem::size_of::<HandleTable>()) / std::mem::size_of::<HandleEntry>();
        let mut out = Vec::with_capacity(count.min(fits));
        for i in 0..count.min(fits) {
            let e = unsafe { &*first.add(i) };
            out.push(HandleEntry {
                object: e.object,
                process_id: e.process_id,
                handle: e.handle,
                granted_access: e.granted_access,
                creator_back_trace_index: e.creator_back_trace_index,
                object_type_index: e.object_type_index,
                handle_attributes: e.handle_attributes,
                reserved: e.reserved,
            });
        }
        return Ok(out);
    }
    anyhow::bail!("handle table kept growing")
}

/// Type name ("Event", "Mutant", ...) or object name of a handle owned by this process.
fn query_text(handle: HANDLE, class: u32) -> Option<String> {
    let mut buf: Vec<u64> = vec![0; 512];
    let mut needed = 0u32;
    let status = unsafe { NtQueryObject(handle, class, buf.as_mut_ptr() as *mut c_void, (buf.len() * 8) as u32, &mut needed) };
    if status < 0 {
        return None;
    }
    let text = unsafe { &*(buf.as_ptr() as *const UnicodeString) };
    if text.buffer.is_null() || text.length == 0 {
        return Some(String::new());
    }
    let chars = unsafe { std::slice::from_raw_parts(text.buffer, text.length as usize / 2) };
    Some(String::from_utf16_lossy(chars))
}

/// What `release_singletons` did.
pub struct SingletonReport {
    pub closed: usize,
    pub denied: Vec<u32>,
}

/// Closes Roblox's singleton mutex/event handles inside the given Roblox processes.
/// `names` = object names to drop (matched on the end of the full kernel path).
pub fn release_singletons(pids: &HashSet<u32>, names: &[String]) -> anyhow::Result<SingletonReport> {
    let mut report = SingletonReport { closed: 0, denied: Vec::new() };
    if pids.is_empty() {
        return Ok(report);
    }
    let table = handle_table()?;
    let me = unsafe { GetCurrentProcess() };
    for &pid in pids {
        let process = unsafe { OpenProcess(PROCESS_DUP_HANDLE, 0, pid) };
        if process == 0 {
            report.denied.push(pid);
            continue;
        }
        for entry in table.iter().filter(|e| e.process_id == pid as usize) {
            let mut local: HANDLE = 0;
            let copied = unsafe {
                DuplicateHandle(process, entry.handle as HANDLE, me, &mut local, 0, 0, DUPLICATE_SAME_ACCESS)
            };
            if copied == 0 {
                continue;
            }
            // Type first: asking a pipe/file handle for its name can block; events and mutants never do.
            let kind = query_text(local, OBJECT_TYPE_INFORMATION).unwrap_or_default();
            let wanted = (kind == "Event" || kind == "Mutant")
                && query_text(local, OBJECT_NAME_INFORMATION)
                    .is_some_and(|name| names.iter().any(|n| !n.is_empty() && name.ends_with(&format!("\\{n}"))));
            unsafe { CloseHandle(local) };
            if wanted {
                let closed = unsafe {
                    DuplicateHandle(process, entry.handle as HANDLE, 0, std::ptr::null_mut(), 0, 0, DUPLICATE_CLOSE_SOURCE)
                };
                if closed != 0 {
                    report.closed += 1;
                }
            }
        }
        unsafe { CloseHandle(process) };
    }
    Ok(report)
}

/// Trims pages out of a Roblox process's physical working set.
pub fn trim_working_set(pid: u32) -> anyhow::Result<()> {
    let handle = unsafe {
        OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_SET_QUOTA, 0, pid)
    };
    anyhow::ensure!(handle != 0, "cannot access Roblox process {pid}");

    let trimmed = unsafe { K32EmptyWorkingSet(handle) } != 0;
    let error = if trimmed { 0 } else { unsafe { GetLastError() } };
    unsafe { CloseHandle(handle) };
    anyhow::ensure!(trimmed, "Windows could not trim process {pid} (error {error})");
    Ok(())
}
