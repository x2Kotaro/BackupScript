---
name: session-recall
description: Recall work from past Claude Code sessions in every project without loading their transcripts. Use when the user asks what was done before, wants to continue earlier work, or says "ดูงานเก่า", "แชทเก่า", "session เก่า", "เคยทำอะไรไปแล้ว", "ไปดูว่าเคยแก้", "เรียนรู้จากงานที่ผ่านมา", "recall", "/session-recall".
argument-hint: "[search terms | session id | recap]"
---

# session-recall

Reads `~/.claude/projects/*/*.jsonl` through a cached index. Returns user prompts, assistant replies, edited files and commit subjects only; tool results, thinking and system reminders are dropped and secrets are redacted. The running session is excluded.

```
R=/Users/phoenix/ProjectValkyrieHub/Skills/session-recall/recall.py
python3 $R list   [-p PROJECT] [-d DAYS] [-n 30]
python3 $R recap  [-p PROJECT] [-d DAYS] [-n 15]
python3 $R search TERM... [-p] [-d] [-s ID] [-r u|a] [--any|--regex] [--files] [-n 20]
python3 $R show   ID [--tail N | --from N] [--prompts-only] [--max 8000]
python3 $R files  [-p] [-d] [--recent] [-n 30]
```

`-p` matches any part of the project path (`Website`, `Scripts`, `ProjectValkyrieHub`). IDs accept the 8-char prefix shown by `list`.

## Workflow

1. Orient: `recap -d 14` (or `list`) for the whole picture across projects.
2. Narrow: `search` with exact identifiers (remote names, functions, game names, file names). Add terms or `-p`/`-d` before raising `-n`.
3. Read one session: `show ID --tail 10` or `--prompts-only`; page with `--from N` when it stops at the budget.
4. Verify anything that names a file, function or flag against the current code before acting on it; the transcript reflects that day, not now.
5. Save durable facts (decisions, measured values, user rules) to the memory directory so the next session does not need to search again.

## Rules

- Never `cat`, `Read` or `grep` the `.jsonl` files directly.
- Keep each call small: tight terms, default limits, `-w` lower when only locating.
- Report what past sessions show, with the session id and date; mark it as history, not current state.
- `--include-current` only when the user asks about this session; `--rebuild` only if results look stale.
