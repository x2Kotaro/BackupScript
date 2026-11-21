#!/usr/bin/env bash
# Deploy the Discord bot (and check.php) from this Mac to the VPS.
#
#   bash Bot/Bot-Valkyrie/deploy.sh          # sync + restart
#   bash Bot/Bot-Valkyrie/deploy.sh --dry    # show what would change, touch nothing
#
# Uses the `valkyrie` host from ~/.ssh/config (key login). The bot's folder on the
# VPS is read from pm2 (valkyrie-bot's cwd); override with BOT_DIR=/path. The
# served check.php is found by searching web roots; override with CHECK_PHP=/path.
# Never sends .env, venv, caches or .bak files, and never deletes remote files.
set -euo pipefail

HOST="${HOST:-valkyrie}"
SRC="$(cd "$(dirname "$0")" && pwd)/"
DRY=""
[[ "${1:-}" == "--dry" ]] && DRY="--dry-run"

ssh -o BatchMode=yes -o ConnectTimeout=10 "$HOST" true 2>/dev/null || {
    echo "SSH key login to $HOST failed. Run once:  ssh-copy-id -i ~/.ssh/Deep1432.pub root@119.59.99.19"
    exit 1
}

# The pm2 app whose folder holds bot.py (named "python" on the VPS today).
read -r PM2_NAME PM2_DIR < <(ssh "$HOST" "pm2 jlist 2>/dev/null" | python3 -c '
import sys, json
for p in json.load(sys.stdin):
    cwd = p["pm2_env"].get("pm_cwd", "")
    if p.get("name") == "valkyrie-bot" or cwd.rstrip("/").endswith("ProjectV"):
        print(p["name"], cwd); break
' || true)
BOT_DIR="${BOT_DIR:-${PM2_DIR:-}}"
PM2_NAME="${PM2_NAME:-valkyrie-bot}"
[[ -n "$BOT_DIR" ]] || { echo "bot not found in pm2 on $HOST. Set BOT_DIR=/path and rerun."; exit 1; }
echo "bot dir: $HOST:$BOT_DIR (pm2: $PM2_NAME)"

if [[ -z "$DRY" ]]; then
    STAMP="$(date +%Y%m%d-%H%M%S)"
    ssh "$HOST" "tar czf /root/ProjectV-backup-$STAMP.tgz --exclude=venv --exclude=__pycache__ -C '$BOT_DIR' . && echo 'backup: /root/ProjectV-backup-$STAMP.tgz'"
fi

rsync -avzc $DRY \
    --exclude '.env*' --exclude 'venv/' --exclude '__pycache__/' --exclude '*.bak*' \
    --exclude '.DS_Store' --exclude 'deploy.sh' \
    "$SRC" "$HOST:$BOT_DIR/"

if [[ -z "${CHECK_PHP:-}" ]]; then
    CHECK_PHP="$(ssh "$HOST" "find /var/www /usr/share/nginx -maxdepth 4 -name check.php 2>/dev/null | grep -v '$BOT_DIR' | head -1" || true)"
fi
if [[ -n "$CHECK_PHP" ]]; then
    echo "check.php: $HOST:$CHECK_PHP"
    if [[ -n "$DRY" ]]; then
        rsync -avzc $DRY "${SRC}check.php" "$HOST:$CHECK_PHP"
    else
        # Lint on the server's own PHP first; the old copy is kept in /root, never
        # beside the live file (a .bak in the web root would be downloadable).
        rsync -az "${SRC}check.php" "$HOST:/tmp/check.php.new"
        ssh "$HOST" "php -l /tmp/check.php.new >/dev/null && cp -p '$CHECK_PHP' /root/check.php.bak-$STAMP \
            && install -m 644 -o \$(stat -c %U '$CHECK_PHP') -g \$(stat -c %G '$CHECK_PHP') /tmp/check.php.new '$CHECK_PHP' \
            && rm -f /tmp/check.php.new && echo 'check.php installed (old: /root/check.php.bak-$STAMP)'" \
            || { echo "check.php NOT installed (php -l failed?)"; ssh "$HOST" "php -l /tmp/check.php.new"; }
    fi
else
    echo "check.php: no served copy found (set CHECK_PHP=/path to deploy it)"
fi

if [[ -z "$DRY" ]]; then
    ssh "$HOST" "cd '$BOT_DIR' && { [ -x venv/bin/pip ] && venv/bin/pip install -q -r requirements.txt || true; } && pm2 restart '$PM2_NAME' --update-env && sleep 6 && pm2 logs '$PM2_NAME' --lines 15 --nostream"
fi
