---
name: dex-mcp
description: Rules for working through the Dex MCP bridge (mcp__dex__* tools - dex_status / dex_exec / dex_inject / dex_console / dex_decompile / dex_grep / dex_tree) in a live Roblox client. Use whenever a task touches the game live - testing a hub script in-game, probing game modules, measuring lag, injecting Hub/Scripts/*.lua ("เทสในเกม", "เช็คในเกม", "inject", "dex").
---

# Dex MCP - ทำตามที่ผู้ใช้สั่งเสมอ

## กฎข้อแรก: คำสั่งผู้ใช้ = ทำตามนั้น

- ผู้ใช้สั่งอะไร ทำตามนั้นเลย ไม่เสนอทางอื่นแทน
  - เช่น "push obf เท่านั้น" = ทำให้ build obf ใช้งานได้ แล้ว `push <slug> --obf` ห้ามกลับไปเสนอ push แบบ raw
  - "เทสเลย" / "เช็คเลย" / "ย้ายเลย" / "push เลย" = ลงมือทันที
- ผู้ใช้เลือกแล้ว = จบ ไม่ย้อนกลับไปเถียงหรือทวงข้อเสียซ้ำ
- คำสั่งไม่ชัด = ถามได้ (AskUserQuestion หรือถามในข้อความ) ถามเรื่องที่ต้องรู้จริงเพื่อทำตามคำสั่ง ไม่ใช่ถามเพื่อเสนอทางอื่น
- ทำเสร็จต้องเทสในเกมผ่าน Dex ก่อนรายงาน แล้วบอกผลตามจริง (ตัวเลขที่วัดได้ / อะไรยังไม่ได้เทส)

## ขั้นตอนทำงาน

1. `dex_status` ก่อนเสมอ - ดู PlaceId (lobby / match) และว่ายังต่ออยู่ไหม
2. ต้องอยู่ในแมตช์แต่ตัวละครอยู่ lobby = บอกผู้ใช้ให้เข้าแมตช์ แล้วรอ (อย่าเดาผล)
3. ทดสอบ hub จากไฟล์ในเครื่อง:
   - ตั้ง beacon ก่อน: `local x=123456789 getgenv()["\0\0rt"]={x,(x*48271)%2147483647}`
   - ก็อปไฟล์ไป scratchpad แล้วเปลี่ยนบรรทัดแรกเป็น `local VkTk = (...) or "devtest-token-0001"`
   - build obf ใช้ `tools/obfuscate <file> -o <out>` แล้วแก้บรรทัดแรกแบบเดียวกัน
   - `dex_inject file=<copy>` (cleanup `ValkyrieCleanup` จะรันให้เอง)
4. อ่านสถานะผ่าน `getgenv().ValkyrieBattle` - ห้ามใช้ `getgc(true)` (หนัก เกมค้าง)
5. หลัง teleport getgenv ถูกล้าง = ตั้ง beacon + inject ใหม่

## โหลดให้เบา

- inject ครั้งเดียวต่อการแก้หนึ่งรอบ อย่า inject ซ้ำโดยไม่จำเป็น
- probe ที่ต้องรอ ใช้ `task.wait` ใน `dex_exec` ได้ แต่ไม่เกิน ~45 วิ (timeout ~60 วิ)
- hook ที่ใส่เพื่อวัด (เช่นห่อ `Battle.PerformSkill`) ต้องคืนค่าเดิมก่อน return เสมอ
- ไม่เปิด `dex_spy` ถ้าไม่จำเป็น (เคยทำให้ server ไม่รับ FireServer)
- ข้อมูลที่ return ให้สั้น - สรุปเป็น string / ตัวเลข ไม่ส่ง instance หรือ table ใหญ่

## ประหยัด token ตอนอ่านโค้ดเกม

- หาโค้ด = `dex_grep pattern=... path=<โฟลเดอร์>` ก่อนเสมอ แล้วค่อย `dex_decompile start_line/end_line` รอบบรรทัดที่เจอ ห้าม decompile ทั้งไฟล์เพื่อหาของ
- source อยู่ใน cache จนกว่า bridge จะเริ่ม session ใหม่ (rejoin/teleport) อ่านช่วงต่อ/grep ซ้ำ = ทันที
- `dex_tree` ใช้ `class_filter` (เช่น `RemoteEvent`) กับ `max_children` แทนการเพิ่ม depth
- ผลถูกตัดที่ `max_chars` 6000 - เพิ่มเฉพาะตอนจำเป็นจริง

## วัด lag

- frame rate บน Mac ล็อก 60 fps ทำให้ไม่เห็นอาการ ให้วัดเวลา CPU ของ connection แทน:
  snapshot `getconnections(RunService.Heartbeat/Stepped/RenderStepped)` ก่อน inject →
  inject → diff หา connection ของ hub → เรียก `c.Function` 20 ครั้งจับเวลา
- build obf (Clyde VM) ช้ากว่า raw 11-66 เท่า: ลูปที่รันทุกเฟรมให้คอมไพล์ผ่าน `loadstring([[...]])()`
  (source เป็น string = โดนเข้ารหัสใน VM) - ตัวอย่างใน Anime-Zero.lua: hook `__namecall`, noclip, `Battle.NativeMove`
