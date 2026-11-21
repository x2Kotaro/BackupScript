# Valkyrie Relauncher

Desktop app (Tauri 2 + Rust). จัดการบัญชี Roblox หลายตัวและเฝ้าเกม. ถ้าโปรเซสเกมปิด, เกม disconnect หรือ heartbeat หาย → kill + เปิดใหม่ทันทีโดยไม่รอ backoff. ปัญหาตอนขอ auth ticket/เปิดเกมยังใช้ backoff ตามเดิม. Relauncher ไม่มีระบบตรวจจับหรือแก้ CAPTCHA.

## เพิ่มบัญชี
- **Login** — เปิดหน้าต่าง roblox.com/login (incognito) → login และทำ verification เองเมื่อ Roblox ขอ → app ดึง `.ROBLOSECURITY` แล้วปิดหน้าต่างเอง
- **Cookie** — วาง cookie (หลายบรรทัด = หลายบัญชี)

บัญชีเก็บที่ app data dir (`accounts.json`):
- Mac: `~/Library/Application Support/net.valkyriehub.relauncher/`
- Windows: `%APPDATA%\net.valkyriehub.relauncher\`
ไฟล์นี้มี cookie ทุกบัญชี ห้ามแชร์.

## Heartbeat
`lua/heartbeat.lua` → autoexec ของ executor. Hub แจ้งเองได้: `getgenv().ValkyrieRelauncher.report("disconnected", detail)`

## Memory
หน้า Accounts แสดง working set ต่อโปรเซสและ RAM ที่ Windows ยังพร้อมใช้งาน. บน Windows ปุ่ม **Trim RAM** จะเรียก `EmptyWorkingSet` กับหน้าต่าง Roblox ที่เลือก (ถ้าไม่เลือก จะทำกับทุกหน้าต่างที่กำลังเปิด). เป็นการเอาหน้าออกจาก working set ไม่ได้ลด memory commit ของเกม และอาจทำให้กระตุกชั่วคราว; Windows จะโหลดหน้าเหล่านั้นกลับเมื่อจำเป็น. ไม่ได้เรียก RAMMap ภายนอก.

## UI
Tailwind v4 → `ui/app.css` (commit ไว้แล้ว, build บน Windows ไม่ต้องมี node).
แก้ `ui/*` หรือ `styles/app.css` แล้วรัน `npm install` ครั้งแรก + `npm run css` (หรือ `npm run css:watch`).

## Build
- Dev (Mac/Windows): `cargo run`
- Release exe: `cargo build --release` บน Windows (MSVC Build Tools + WebView2 ซึ่ง Win10/11 มีแล้ว) → `target\release\valkyrie-relauncher.exe`
- Installer (.msi/.exe): `cargo install tauri-cli --version "^2"` แล้ว `cargo tauri build`
- เช็คโค้ด Windows จาก Mac: `cargo check --target x86_64-pc-windows-msvc` (ต้องมี `llvm-rc` ใน PATH สำหรับ icon resource)

## หมายเหตุ
- Windows multi-instance: Roblox รุ่นใหม่ (0.740+, ก.ย. 2026) เช็คทั้ง mutex `ROBLOX_singletonMutex` และ event `ROBLOX_singletonEvent` และตัว Roblox ใน tray (autostart `--launch-to-tray`) ถือไว้ก่อนแอปเปิด → จอใหม่สั่งปิดจอเก่า. แอปจะปิด handle สองตัวนี้ในทุก `RobloxPlayerBeta.exe` ที่เปิดอยู่ (NtQuerySystemInformation + DuplicateHandle `DUPLICATE_CLOSE_SOURCE`) ตอนเปิดแอปและก่อนเปิดทุกจอ แล้วถือ mutex เองต่อ. ถ้า Windows ไม่ให้สิทธิ์ (log ขึ้น "run as administrator") → เปิดแอปแบบ Run as administrator. ชื่อทั้งสองแก้ได้ใน Settings.
- เช็คโค้ด Windows จาก Mac ใช้ llvm ของ brew: `PATH=/opt/homebrew/opt/llvm/bin:$PATH cargo check --target x86_64-pc-windows-msvc`
- Mac: Roblox รันได้ทีละจอ ใช้ทดสอบ 1 บัญชี.
