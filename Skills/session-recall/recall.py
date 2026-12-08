#!/usr/bin/env python3
import argparse
import json
import os
import re
import sys
from collections import Counter
from datetime import datetime, timedelta, timezone
from pathlib import Path

ROOT = Path(os.environ.get("CLAUDE_PROJECTS_DIR", Path.home() / ".claude" / "projects"))
CACHE = Path(os.environ.get("SESSION_RECALL_CACHE", Path.home() / ".cache" / "session-recall"))
CURRENT = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
VERSION = 3
HOME = str(Path.home())

NOISE_TAGS = (
    "system-reminder", "ide_opened_file", "ide_selection", "command-message", "command-args",
    "local-command-stdout", "local-command-stderr", "local-command-caveat", "bash-stdout",
    "bash-stderr", "bash-input", "task-notification", "user-prompt-submit-hook", "tool_use_error",
)
TAG_RE = re.compile(r"<(%s)\b[^>]*>.*?</\1>" % "|".join(NOISE_TAGS), re.S)
CMD_RE = re.compile(r"<command-name>\s*(.*?)\s*</command-name>", re.S)
PASTE_RE = re.compile(r"<pasted_content[^>]*>(.*?)</pasted_content[^>]*>", re.S)
EDIT_TOOLS = {"Edit", "Write", "MultiEdit", "NotebookEdit"}
COMMIT_RE = re.compile(r"git commit[^\n]*?-m\s+(?:\"\$\(cat <<'?EOF'?\s*\n)?[\"']?([^\n\"']+)")

REDACT = [
    (re.compile(r"(?i)(bearer\s+)[A-Za-z0-9._~+/=-]{8,}"), r"\1[redacted]"),
    (re.compile(r"(?i)\b([A-Z0-9_]*(?:token|secret|passw(?:or)?d|pwd|api[_-]?key|private[_-]?key|cookie|roblosecurity)[A-Z0-9_]*)(\s*[:=]\s*)([\"']?)[^\s\"'`,;)]{6,}"), r"\1\2\3[redacted]"),
    (re.compile(r"\b(?:sk-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,})"), "[redacted]"),
    (re.compile(r"\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}"), "[jwt]"),
    (re.compile(r"_\|WARNING:[^\s\"']+"), "[roblosecurity]"),
    (re.compile(r"https?://(?:ptb\.|canary\.)?discord(?:app)?\.com/api/webhooks/\S+"), "[webhook]"),
    (re.compile(r"(?<![\w/.~-])[A-Za-z0-9+/]{48,}={0,2}"), lambda m: m.group(0) if looks_like_path(m.group(0)) else "[blob]"),
    (re.compile(r"\b[a-fA-F0-9]{40,}\b"), "[hex]"),
    (re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"), "[email]"),
    (re.compile(r"\b(?!127\.0\.0\.1\b)(?!0\.0\.0\.0\b)(?:25[0-5]|2[0-4]\d|1?\d?\d)(?:\.(?:25[0-5]|2[0-4]\d|1?\d?\d)){3}\b"), "[ip]"),
]


def looks_like_path(s):
    parts = [p for p in s.split("/") if p]
    return len(parts) > 1 and max(len(p) for p in parts) < 40


def redact(s):
    for pat, rep in REDACT:
        s = pat.sub(rep, s)
    return s


def emit(line=""):
    sys.stdout.write(redact(line) + "\n")


def squash(s, width):
    s = re.sub(r"\s+", " ", s).strip()
    if width and len(s) > width:
        return s[: width - 1] + "…"
    return s


def clean_user(text):
    cmds = CMD_RE.findall(text)
    text = PASTE_RE.sub(lambda m: "[paste] " + squash(m.group(1), 160), text)
    text = TAG_RE.sub("", text)
    text = CMD_RE.sub("", text)
    text = re.sub(r"<[a-z_-]+>|</[a-z_-]+>", "", text).strip()
    if cmds:
        text = (" ".join(cmds) + " " + text).strip()
    if text.startswith("This session is being continued from a previous conversation"):
        return "[compacted: previous context summary]"
    return text


def parse_ts(s):
    if not s:
        return 0.0
    try:
        return datetime.fromisoformat(s.replace("Z", "+00:00")).timestamp()
    except ValueError:
        return 0.0


def parse_session(path):
    entries, edits, commits, tools, cwds = [], Counter(), [], Counter(), Counter()
    title = ""
    first = last = 0.0
    with open(path, encoding="utf-8", errors="replace") as fh:
        for raw in fh:
            if '"type"' not in raw:
                continue
            try:
                d = json.loads(raw)
            except ValueError:
                continue
            kind = d.get("type")
            if kind == "ai-title":
                title = d.get("aiTitle") or title
                continue
            if kind not in ("user", "assistant") or d.get("isSidechain") or d.get("isMeta"):
                continue
            ts = parse_ts(d.get("timestamp"))
            if ts:
                first = first or ts
                last = max(last, ts)
            if d.get("cwd"):
                cwds[d["cwd"]] += 1
            content = (d.get("message") or {}).get("content")
            if isinstance(content, str):
                blocks = [{"type": "text", "text": content}]
            elif isinstance(content, list):
                blocks = content
            else:
                continue
            if kind == "user":
                texts = [b.get("text", "") for b in blocks if isinstance(b, dict) and b.get("type") == "text"]
                if not texts:
                    continue
                text = clean_user("\n".join(texts))
                if text and not text.startswith("[Request interrupted"):
                    entries.append([ts, "u", text])
                continue
            for b in blocks:
                if not isinstance(b, dict):
                    continue
                bt = b.get("type")
                if bt == "text" and b.get("text", "").strip():
                    entries.append([ts, "a", b["text"].strip()])
                elif bt == "tool_use":
                    name = b.get("name", "")
                    tools[name] += 1
                    inp = b.get("input") or {}
                    if name in EDIT_TOOLS:
                        fp = inp.get("file_path") or inp.get("notebook_path")
                        if fp:
                            edits[fp] += 1
                    elif name == "Bash" and "git commit" in str(inp.get("command", "")):
                        m = COMMIT_RE.search(inp["command"])
                        if m and not (commits and commits[-1][1] == m.group(1).strip()):
                            commits.append([ts, m.group(1).strip()])
    cwd = cwds.most_common(1)[0][0] if cwds else ""
    return {
        "title": title, "cwd": cwd, "first": first, "last": last, "entries": entries,
        "edits": dict(edits), "commits": commits, "tools": dict(tools),
    }


def load_all(include_current=False, rebuild=False):
    CACHE.mkdir(parents=True, exist_ok=True)
    sessions = []
    for path in sorted(ROOT.glob("*/*.jsonl")):
        sid = path.stem
        if sid == CURRENT and not include_current:
            continue
        st = path.stat()
        cfile = CACHE / (sid + ".json")
        data = None
        if cfile.exists() and not rebuild:
            try:
                data = json.loads(cfile.read_text(encoding="utf-8"))
                if data.get("v") != VERSION or data.get("size") != st.st_size or data.get("mtime") != st.st_mtime:
                    data = None
            except ValueError:
                data = None
        if data is None:
            data = parse_session(path)
            data.update(v=VERSION, id=sid, size=st.st_size, mtime=st.st_mtime, folder=path.parent.name)
            tmp = cfile.with_suffix(".tmp")
            tmp.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
            tmp.replace(cfile)
        if data["entries"]:
            sessions.append(data)
    sessions.sort(key=lambda s: s["last"], reverse=True)
    return sessions


def project_name(s):
    return os.path.basename(s["cwd"].rstrip("/")) if s["cwd"] else s.get("folder", "?")


def short_path(fp, cwd):
    if cwd and fp.startswith(cwd.rstrip("/") + "/"):
        return fp[len(cwd.rstrip("/")) + 1:]
    if fp.startswith(HOME + "/"):
        return "~/" + fp[len(HOME) + 1:]
    return fp


def fmt(ts, pattern="%Y-%m-%d %H:%M"):
    return datetime.fromtimestamp(ts).strftime(pattern) if ts else "?"


def filter_sessions(sessions, args):
    out = sessions
    if getattr(args, "project", None):
        p = args.project.lower()
        out = [s for s in out if p in s["cwd"].lower() or p in s.get("folder", "").lower()]
    if getattr(args, "days", None):
        cutoff = (datetime.now(timezone.utc) - timedelta(days=args.days)).timestamp()
        out = [s for s in out if s["last"] >= cutoff]
    return out


def find_session(sessions, prefix):
    hits = [s for s in sessions if s["id"].startswith(prefix)]
    if len(hits) == 1:
        return hits[0]
    if not hits:
        sys.exit("no session matches %r" % prefix)
    for s in hits[:10]:
        emit("%s  %s" % (s["id"], s["title"]))
    sys.exit("ambiguous prefix %r" % prefix)


def prompts(s):
    return [e for e in s["entries"] if e[1] == "u"]


def header(s):
    return "%s  %s  %s  %dp  %s" % (
        s["id"][:8], fmt(s["last"], "%Y-%m-%d %H:%M"), project_name(s), len(prompts(s)),
        s["title"] or squash(prompts(s)[0][2] if prompts(s) else "", 70),
    )


def top_edits(s, n):
    return [short_path(fp, s["cwd"]) for fp, _ in sorted(s["edits"].items(), key=lambda kv: -kv[1])[:n]]


def cmd_list(sessions, args):
    rows = filter_sessions(sessions, args)
    for s in rows[: args.limit]:
        emit(header(s))
    if len(rows) > args.limit:
        emit("… %d more (raise -n or narrow with -p/-d)" % (len(rows) - args.limit))


def cmd_recap(sessions, args):
    rows = filter_sessions(sessions, args)[: args.limit]
    for s in rows:
        emit(header(s))
        ps = prompts(s)
        if ps:
            emit("  > " + squash(ps[0][2], args.width))
        files = top_edits(s, 6)
        if files:
            emit("  files: " + ", ".join(files))
        for _, msg in s["commits"][-4:]:
            emit("  commit: " + squash(msg, args.width))


def cmd_search(sessions, args):
    rows = filter_sessions(sessions, args)
    if args.session:
        rows = [find_session(rows, args.session)]
    terms = [t.lower() for t in args.terms]
    if args.regex:
        rx = re.compile(" ".join(args.terms), re.I)
        match = lambda txt: rx.search(txt)
    elif args.any:
        match = lambda txt: any(t in txt.lower() for t in terms)
    else:
        match = lambda txt: all(t in txt.lower() for t in terms)
    hits = 0
    for s in rows:
        found = []
        for ts, role, text in s["entries"]:
            if args.role and role != args.role:
                continue
            if match(text):
                found.append((ts, role, text))
        if args.files:
            for fp in s["edits"]:
                if match(fp):
                    found.append((s["last"], "f", fp))
        if not found:
            continue
        emit("== " + header(s))
        for ts, role, text in found[: args.per_session]:
            emit("  %s %s: %s" % (fmt(ts, "%H:%M"), role.upper(), snippet(text, terms, args.width, args.regex and rx)))
            hits += 1
            if hits >= args.limit:
                emit("… hit limit %d (raise -n, add terms, or use -s/-p/-d)" % args.limit)
                return
        if len(found) > args.per_session:
            emit("  … %d more in this session (show %s or -s %s)" % (len(found) - args.per_session, s["id"][:8], s["id"][:8]))
    if not hits:
        emit("no hits")


def snippet(text, terms, width, rx=None):
    flat = re.sub(r"\s+", " ", text).strip()
    low = flat.lower()
    pos = -1
    if rx:
        m = rx.search(flat)
        pos = m.start() if m else -1
    else:
        for t in terms:
            pos = low.find(t)
            if pos >= 0:
                break
    if pos < 0 or len(flat) <= width:
        return squash(flat, width)
    start = max(0, pos - width // 3)
    end = min(len(flat), start + width)
    return ("…" if start else "") + flat[start:end] + ("…" if end < len(flat) else "")


def turns(s):
    out, cur = [], None
    for ts, role, text in s["entries"]:
        if role == "u":
            cur = [ts, text, []]
            out.append(cur)
        elif cur is not None:
            cur[2].append(text)
        else:
            cur = [ts, "", [text]]
            out.append(cur)
    return out


def cmd_show(sessions, args):
    s = find_session(sessions, args.id)
    emit("# %s" % (s["title"] or s["id"]))
    emit("id %s | %s | %s → %s | %d prompts" % (
        s["id"], s["cwd"] or s.get("folder", ""), fmt(s["first"]), fmt(s["last"]), len(prompts(s))))
    files = top_edits(s, 15)
    if files:
        emit("files: " + ", ".join(files))
    for ts, msg in s["commits"][-10:]:
        emit("commit %s: %s" % (fmt(ts, "%m-%d %H:%M"), squash(msg, 120)))
    tl = turns(s)
    start = max(0, args.start - 1)
    if args.tail:
        start = max(0, len(tl) - args.tail)
    budget = args.max
    emit("")
    for i in range(start, len(tl)):
        ts, utext, answers = tl[i]
        block = []
        if utext:
            block.append("[%d] %s U: %s" % (i + 1, fmt(ts, "%m-%d %H:%M"), squash(utext, args.width)))
        if answers and not args.prompts_only:
            ans = answers if args.all_text else answers[-1:]
            for a in ans:
                block.append("    A: " + squash(a, args.width))
        size = sum(len(b) for b in block)
        if size > budget and i > start:
            emit("… stopped at turn %d of %d (budget). Next: show %s --from %d" % (i + 1, len(tl), s["id"][:8], i + 1))
            return
        budget -= size
        for b in block:
            emit(b)


def cmd_files(sessions, args):
    rows = filter_sessions(sessions, args)
    agg = {}
    for s in rows:
        for fp, n in s["edits"].items():
            key = short_path(fp, s["cwd"]) if not args.absolute else fp
            a = agg.setdefault(key, [0, 0.0, []])
            a[0] += n
            a[1] = max(a[1], s["last"])
            if s["id"][:8] not in a[2]:
                a[2].append(s["id"][:8])
    ordered = sorted(agg.items(), key=lambda kv: (-kv[1][1] if args.recent else -kv[1][0]))
    for fp, (n, ts, ids) in ordered[: args.limit]:
        emit("%4d  %s  %s  [%s%s]" % (n, fmt(ts, "%m-%d"), fp, " ".join(ids[:3]), " +%d" % (len(ids) - 3) if len(ids) > 3 else ""))


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(prog="recall", description="Search and digest past Claude Code sessions.")
    ap.add_argument("--include-current", action="store_true", help="include the running session")
    ap.add_argument("--rebuild", action="store_true", help="re-parse every transcript, ignore cache")
    sub = ap.add_subparsers(dest="cmd", required=True)

    def scope(p, limit):
        p.add_argument("-p", "--project", help="substring of project path")
        p.add_argument("-d", "--days", type=float, help="only sessions active in last N days")
        p.add_argument("-n", "--limit", type=int, default=limit)

    p = sub.add_parser("list", help="one line per session")
    scope(p, 30)
    p.set_defaults(fn=cmd_list)

    p = sub.add_parser("recap", help="per session: first prompt, files edited, commits")
    scope(p, 15)
    p.add_argument("-w", "--width", type=int, default=160)
    p.set_defaults(fn=cmd_recap)

    p = sub.add_parser("search", help="find text across sessions")
    p.add_argument("terms", nargs="+")
    scope(p, 20)
    p.add_argument("-s", "--session", help="session id prefix")
    p.add_argument("-r", "--role", choices=["u", "a"], help="u = user prompts, a = assistant replies")
    p.add_argument("-w", "--width", type=int, default=200)
    p.add_argument("--per-session", type=int, default=4)
    p.add_argument("--any", action="store_true", help="match any term instead of all")
    p.add_argument("--regex", action="store_true", help="treat terms as one regex")
    p.add_argument("--files", action="store_true", help="also match edited file paths")
    p.set_defaults(fn=cmd_search)

    p = sub.add_parser("show", help="digest of one session")
    p.add_argument("id")
    p.add_argument("-w", "--width", type=int, default=240)
    p.add_argument("--max", type=int, default=8000, help="character budget")
    p.add_argument("--from", dest="start", type=int, default=1, help="start at turn N")
    p.add_argument("--tail", type=int, help="only last N turns")
    p.add_argument("--prompts-only", action="store_true")
    p.add_argument("--all-text", action="store_true", help="every assistant text, not just the last per turn")
    p.set_defaults(fn=cmd_show)

    p = sub.add_parser("files", help="most edited files across sessions")
    scope(p, 30)
    p.add_argument("--recent", action="store_true", help="sort by last edit instead of count")
    p.add_argument("--absolute", action="store_true")
    p.set_defaults(fn=cmd_files)

    args = ap.parse_args()
    sessions = load_all(args.include_current, args.rebuild)
    args.fn(sessions, args)


if __name__ == "__main__":
    main()
