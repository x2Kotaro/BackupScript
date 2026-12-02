import aiomysql
import os
from typing import Optional
from dotenv import load_dotenv

load_dotenv()

DB_HOST = os.getenv("DB_HOST", "127.0.0.1")
DB_PORT = int(os.getenv("DB_PORT", 3306))
DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")
DB_NAME = os.getenv("DB_NAME", "whitelist_db")

async def get_db_pool():
    return await aiomysql.create_pool(
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASSWORD,
        db=DB_NAME,
        autocommit=True,
        cursorclass=aiomysql.DictCursor
    )

_shared_pool = None


async def get_shared_pool():
    """One long-lived pool for hot paths (community XP runs on every message);
    get_db_pool() opens and closes a pool per call, too slow for that."""
    global _shared_pool
    if _shared_pool is None or _shared_pool.closed:
        _shared_pool = await aiomysql.create_pool(
            host=DB_HOST,
            port=DB_PORT,
            user=DB_USER,
            password=DB_PASSWORD,
            db=DB_NAME,
            autocommit=True,
            cursorclass=aiomysql.DictCursor,
            minsize=1,
            maxsize=5,
            pool_recycle=600,
        )
    return _shared_pool


async def init_db():
    conn = await aiomysql.connect(
        host=DB_HOST, port=DB_PORT, user=DB_USER, password=DB_PASSWORD, autocommit=True
    )
    async with conn.cursor() as cursor:
        # The website's MySQL user only has rights on its own database, so it may not
        # be allowed to run CREATE DATABASE even when the database already exists.
        try:
            await cursor.execute(f"CREATE DATABASE IF NOT EXISTS {DB_NAME}")
        except aiomysql.OperationalError:
            pass
    conn.close()

    pool = await get_db_pool()
    async with pool.acquire() as conn:
        async with conn.cursor() as cursor:
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS maps (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    map_name VARCHAR(255) UNIQUE NOT NULL,
                    place_id BIGINT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            """)

            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS redeem_keys (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    key_value VARCHAR(255) UNIQUE NOT NULL,
                    map_name VARCHAR(255) NOT NULL,
                    max_uses INT DEFAULT 1,
                    current_uses INT DEFAULT 0,
                    duration_days INT NULL,
                    created_by BIGINT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    is_active TINYINT(1) DEFAULT 1
                )
            """)

            # Main Token Table (One per User)
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS whitelist_tokens (
                    discord_id BIGINT PRIMARY KEY,
                    discord_name VARCHAR(255) NOT NULL,
                    token VARCHAR(255) UNIQUE NOT NULL,
                    roblox_user_id BIGINT DEFAULT 0,
                    last_hwid_reset TIMESTAMP NULL DEFAULT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    is_active TINYINT(1) DEFAULT 1
                )
            """)

            # Map Permissions Table
            # expires_at NULL = lifetime; a timestamp = monthly subscription end.
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS whitelist_permissions (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    discord_id BIGINT NOT NULL,
                    map_name VARCHAR(255) NOT NULL,
                    redeemed_key VARCHAR(255) NOT NULL,
                    granted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    expires_at TIMESTAMP NULL DEFAULT NULL,
                    UNIQUE KEY unique_user_map (discord_id, map_name)
                )
            """)

            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS key_logs (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    discord_id BIGINT NOT NULL,
                    key_value VARCHAR(255) NOT NULL,
                    map_name VARCHAR(255) NOT NULL,
                    token_generated VARCHAR(255) NOT NULL,
                    redeemed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            """)

            # People the owner allowed to run /generatekey and /generatepremium
            # (added with /addadmin). They get key generation only, not the other admin commands.
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS key_admins (
                    discord_id BIGINT PRIMARY KEY,
                    discord_name VARCHAR(255) NOT NULL,
                    added_by BIGINT NOT NULL,
                    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            """)

            # Language a member picked for the bot's replies (panel Language button)
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS user_language (
                    discord_id BIGINT PRIMARY KEY,
                    lang VARCHAR(5) NOT NULL,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
                )
            """)

            # Community levels (community.py): XP from chat/voice, weekly board, streaks
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS community_xp (
                    discord_id BIGINT PRIMARY KEY,
                    name VARCHAR(255) NOT NULL DEFAULT '',
                    xp BIGINT NOT NULL DEFAULT 0,
                    level INT NOT NULL DEFAULT 0,
                    messages INT NOT NULL DEFAULT 0,
                    voice_minutes INT NOT NULL DEFAULT 0,
                    weekly_xp INT NOT NULL DEFAULT 0,
                    week VARCHAR(10) NOT NULL DEFAULT '',
                    daily_xp INT NOT NULL DEFAULT 0,
                    day VARCHAR(10) NOT NULL DEFAULT '',
                    streak INT NOT NULL DEFAULT 0,
                    last_day VARCHAR(10) NOT NULL DEFAULT '',
                    banned TINYINT NOT NULL DEFAULT 0,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                    INDEX idx_xp (xp),
                    INDEX idx_week (week, weekly_xp)
                )
            """)
            # Every reward handed out; the unique key makes granting idempotent
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS community_rewards (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    discord_id BIGINT NOT NULL,
                    kind VARCHAR(10) NOT NULL,
                    level INT NOT NULL DEFAULT 0,
                    week VARCHAR(10) NOT NULL DEFAULT '',
                    reward_type VARCHAR(10) NOT NULL,
                    detail VARCHAR(255) NOT NULL DEFAULT '',
                    key_value VARCHAR(64) NULL,
                    amount DECIMAL(10,2) NULL,
                    status VARCHAR(10) NOT NULL,
                    error VARCHAR(255) NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    UNIQUE KEY uniq_reward (discord_id, kind, level, week, reward_type, detail),
                    INDEX idx_status (status)
                )
            """)

            # One-time codes behind the "Copy" link button: the website page
            # /copy/<code> shows the member's script with copy buttons (10 minutes)
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS copy_links (
                    code VARCHAR(64) PRIMARY KEY,
                    discord_id BIGINT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            """)

            # Machines ("เครื่อง"): one Discord member, several licences. Machine 1 is
            # the member's own whitelist_tokens row (discord_id = their id). Each
            # extra machine is a licence row of its own -- own token, HWID and
            # redeemed maps -- stored under license_id = -id, so every existing
            # check (site route, check.php, permissions) works on it unchanged.
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS license_machines (
                    id BIGINT AUTO_INCREMENT PRIMARY KEY,
                    owner_id BIGINT NOT NULL,
                    machine_no INT NOT NULL,
                    license_id BIGINT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    UNIQUE KEY uniq_owner_machine (owner_id, machine_no),
                    UNIQUE KEY uniq_license (license_id)
                )
            """)

            # Tokens: a member's balance (one per Discord account, shared by all
            # their machines). 1 free Token every 7 days from the last claim; one
            # Token skips the HWID reset cooldown. token_ledger keeps every change.
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS user_tokens (
                    discord_id BIGINT PRIMARY KEY,
                    balance INT NOT NULL DEFAULT 0,
                    last_claim TIMESTAMP NULL DEFAULT NULL,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
                )
            """)
            await cursor.execute("""
                CREATE TABLE IF NOT EXISTS token_ledger (
                    id BIGINT AUTO_INCREMENT PRIMARY KEY,
                    discord_id BIGINT NOT NULL,
                    delta INT NOT NULL,
                    balance_after INT NOT NULL,
                    reason VARCHAR(64) NOT NULL,
                    actor BIGINT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    INDEX idx_user (discord_id, created_at)
                )
            """)

            # Migration: Add last_hwid_reset column if not exists
            try:
                await cursor.execute("ALTER TABLE whitelist_tokens ADD COLUMN last_hwid_reset TIMESTAMP NULL DEFAULT NULL AFTER roblox_user_id")
            except Exception:
                pass # Already exists or table doesn't exist yet (handled by CREATE TABLE)

            # Migration: Add hwid column (device lock used by the Luau/PHP checker)
            try:
                await cursor.execute("ALTER TABLE whitelist_tokens ADD COLUMN hwid VARCHAR(255) NULL AFTER roblox_user_id")
            except Exception:
                pass

            # Migration: monthly/lifetime support on existing installs
            try:
                await cursor.execute("ALTER TABLE redeem_keys ADD COLUMN duration_days INT NULL AFTER current_uses")
            except Exception:
                pass
            try:
                await cursor.execute("ALTER TABLE whitelist_permissions ADD COLUMN expires_at TIMESTAMP NULL DEFAULT NULL AFTER granted_at")
            except Exception:
                pass

            # Migration: place_id is optional now. The Luau loader maps PlaceId -> map
            # name itself, so a map only needs a name to be registered.
            try:
                await cursor.execute("ALTER TABLE maps MODIFY place_id BIGINT NULL")
            except Exception:
                pass

    pool.close()
    await pool.wait_closed()


async def add_or_update_map(map_name: str, place_id: int = None) -> bool:
    # place_id is legacy: kept only so old loaders that still send place_id can be
    # resolved. COALESCE stops a name-only re-register from wiping an existing id.
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """INSERT INTO maps (map_name, place_id)
                       VALUES (%s, %s) AS new
                       ON DUPLICATE KEY UPDATE place_id = COALESCE(new.place_id, place_id)""",
                    (map_name, place_id)
                )
        return True
    except Exception:
        return False
    finally:
        pool.close()
        await pool.wait_closed()

async def get_map(map_name: str):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT * FROM maps WHERE map_name = %s", (map_name,))
                return await cursor.fetchone()
    finally:
        pool.close()
        await pool.wait_closed()

async def get_all_maps():
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT map_name, place_id FROM maps ORDER BY map_name ASC")
                return await cursor.fetchall()
    finally:
        pool.close()
        await pool.wait_closed()

async def create_redeem_key(key_value: str, map_name: str, max_uses: int, created_by: int, duration_days: int = None) -> bool:
    # duration_days: None = lifetime, otherwise the number of days the map access lasts.
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "INSERT INTO redeem_keys (key_value, map_name, max_uses, created_by, duration_days) VALUES (%s, %s, %s, %s, %s)",
                    (key_value, map_name, max_uses, created_by, duration_days)
                )
        return True
    except aiomysql.IntegrityError:
        return False
    finally:
        pool.close()
        await pool.wait_closed()

async def get_redeem_key(key_value: str):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "SELECT * FROM redeem_keys WHERE key_value = %s AND is_active = 1", (key_value,)
                )
                return await cursor.fetchone()
    finally:
        pool.close()
        await pool.wait_closed()

async def increment_redeem_key_usage(key_value: str):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "UPDATE redeem_keys SET current_uses = current_uses + 1 WHERE key_value = %s", (key_value,)
                )
    finally:
        pool.close()
        await pool.wait_closed()

async def get_user_token_data(discord_id: int):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT * FROM whitelist_tokens WHERE discord_id = %s", (discord_id,))
                return await cursor.fetchone()
    finally:
        pool.close()
        await pool.wait_closed()

async def has_map_permission(discord_id: int, map_name: str):
    # Active = lifetime (expires_at NULL) or not yet expired.
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """SELECT * FROM whitelist_permissions
                       WHERE discord_id = %s AND map_name = %s
                         AND (expires_at IS NULL OR expires_at > NOW())""",
                    (discord_id, map_name)
                )
                return await cursor.fetchone() is not None
    finally:
        pool.close()
        await pool.wait_closed()

async def has_lifetime_permission(discord_id: int, map_name: str):
    # Lifetime = a granted row with no expiry. Nothing a timed key adds can improve it.
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """SELECT 1 FROM whitelist_permissions
                       WHERE discord_id = %s AND map_name = %s AND expires_at IS NULL""",
                    (discord_id, map_name)
                )
                return await cursor.fetchone() is not None
    finally:
        pool.close()
        await pool.wait_closed()

async def grant_permission(discord_id: int, map_name: str, key_value: str, discord_name: str, token: str, duration_days: int = None):
    # duration_days None = lifetime; otherwise access expires that many days from now.
    # Renewals extend from the later of now or the current (unexpired) expiry.
    # One transaction: a failure part way rolls everything back, so a new machine
    # never keeps a token without a permission (that left empty machines behind).
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            await conn.begin()
            try:
                granted = await _grant_permission_tx(conn, discord_id, map_name, key_value, discord_name, token, duration_days)
            except Exception:
                await conn.rollback()
                raise
            if granted:
                await conn.commit()
            else:
                await conn.rollback()
            return granted
    except Exception:
        import traceback
        traceback.print_exc()
        return False
    finally:
        pool.close()
        await pool.wait_closed()


async def _grant_permission_tx(conn, discord_id, map_name, key_value, discord_name, token, duration_days):
    import datetime
    async with conn.cursor() as cursor:
        # Machines 2+ (negative ids) must still exist: prune_empty_machines may
        # have just removed an empty one. FOR UPDATE holds it until commit.
        if discord_id < 0:
            await cursor.execute(
                "SELECT id FROM license_machines WHERE license_id = %s FOR UPDATE", (discord_id,)
            )
            if await cursor.fetchone() is None:
                return False

        # 1. Ensure user has a token
        await cursor.execute(
            """INSERT INTO whitelist_tokens (discord_id, discord_name, token)
               VALUES (%s, %s, %s) AS new
               ON DUPLICATE KEY UPDATE discord_name = new.discord_name""",
            (discord_id, discord_name, token)
        )

        # Compute new expiry, stacking onto any remaining time for monthly renewals
        expires_at = None
        if duration_days is not None:
            await cursor.execute(
                "SELECT expires_at FROM whitelist_permissions WHERE discord_id = %s AND map_name = %s",
                (discord_id, map_name)
            )
            existing = await cursor.fetchone()
            if existing and existing["expires_at"] is None:
                # Already lifetime -- a timed key must never downgrade it.
                expires_at = None
            else:
                now = datetime.datetime.now()
                base = now
                if existing and existing["expires_at"] > now:
                    base = existing["expires_at"]
                expires_at = base + datetime.timedelta(days=duration_days)

        # 2. Grant / renew Map Permission
        await cursor.execute(
            """INSERT INTO whitelist_permissions (discord_id, map_name, redeemed_key, granted_at, expires_at)
               VALUES (%s, %s, %s, NOW(), %s) AS new
               ON DUPLICATE KEY UPDATE redeemed_key = new.redeemed_key,
                                       granted_at = NOW(),
                                       expires_at = new.expires_at""",
            (discord_id, map_name, key_value, expires_at)
        )

        # 3. Log it
        await cursor.execute(
            """INSERT INTO key_logs (discord_id, key_value, map_name, token_generated)
               VALUES (%s, %s, %s, %s)""",
            (discord_id, key_value, map_name, token)
        )
    return True

async def get_all_user_permissions(discord_id: int):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "SELECT map_name, granted_at, expires_at FROM whitelist_permissions WHERE discord_id = %s",
                    (discord_id,)
                )
                return await cursor.fetchall()
    finally:
        pool.close()
        await pool.wait_closed()

async def validate_token_and_map(token: str, map_name: str = None):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                # 1. Get user by token
                await cursor.execute("SELECT * FROM whitelist_tokens WHERE token = %s AND is_active = 1", (token,))
                user = await cursor.fetchone()
                if not user:
                    return None
                
                # 2. Check permission for map (expired access is treated as no access).
                #    A Premier ("*") permission unlocks every map while it is active.
                if map_name:
                    await cursor.execute(
                        """SELECT * FROM whitelist_permissions
                           WHERE discord_id = %s AND map_name = '*'
                             AND (expires_at IS NULL OR expires_at > NOW())""",
                        (user["discord_id"],)
                    )
                    if await cursor.fetchone():
                        return {"user": user, "has_perm": True, "premium": True}

                    await cursor.execute(
                        """SELECT * FROM whitelist_permissions
                           WHERE discord_id = %s AND map_name = %s
                             AND (expires_at IS NULL OR expires_at > NOW())""",
                        (user["discord_id"], map_name)
                    )
                    perm = await cursor.fetchone()
                    if not perm:
                        return {"user": user, "has_perm": False}
                    return {"user": user, "has_perm": True}
                
                return {"user": user, "has_perm": True}
    finally:
        pool.close()
        await pool.wait_closed()

async def bind_roblox_user(token: str, roblox_user_id: int) -> bool:
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "UPDATE whitelist_tokens SET roblox_user_id = %s WHERE token = %s AND is_active = 1",
                    (roblox_user_id, token)
                )
                return cursor.rowcount > 0
    finally:
        pool.close()
        await pool.wait_closed()
async def reset_hwid(discord_id: int, cooldown_hours: int = 12) -> "tuple[bool, str, Optional[int]]":
    """-> (ok, code, next_reset_unix). code: ok / no_license / cooldown / failed.
    next_reset_unix is when the cooldown ends (set for ok and cooldown)."""
    import datetime
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                # 1. Get user data
                await cursor.execute("SELECT last_hwid_reset FROM whitelist_tokens WHERE discord_id = %s", (discord_id,))
                user = await cursor.fetchone()

                if not user:
                    return False, "no_license", None

                now = datetime.datetime.now()
                cooldown = datetime.timedelta(hours=cooldown_hours)

                if user["last_hwid_reset"] and now - user["last_hwid_reset"] < cooldown:
                    return False, "cooldown", int((user["last_hwid_reset"] + cooldown).timestamp())

                # 2. Reset HWID + account bind
                await cursor.execute(
                    "UPDATE whitelist_tokens SET roblox_user_id = 0, hwid = NULL, last_hwid_reset = %s WHERE discord_id = %s",
                    (now, discord_id)
                )
                if cursor.rowcount < 1:
                    return False, "failed", None
                return True, "ok", int((now + cooldown).timestamp())
    finally:
        pool.close()
        await pool.wait_closed()


# ---- Machines ("เครื่อง") ----

async def get_machines(owner_id: int) -> list:
    """Every licence the member holds, machine 1 first: dicts with machine_no,
    license_id, token, hwid, last_hwid_reset. Empty when nothing was redeemed yet."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """SELECT 1 AS machine_no, t.discord_id AS license_id, t.token, t.hwid, t.last_hwid_reset
                       FROM whitelist_tokens t WHERE t.discord_id = %s
                       UNION ALL
                       SELECT m.machine_no, m.license_id, t.token, t.hwid, t.last_hwid_reset
                       FROM license_machines m JOIN whitelist_tokens t ON t.discord_id = m.license_id
                       WHERE m.owner_id = %s
                       ORDER BY machine_no""",
                    (owner_id, owner_id)
                )
                return list(await cursor.fetchall())
    finally:
        pool.close()
        await pool.wait_closed()


async def license_for_machine(owner_id: int, machine_no: int) -> Optional[int]:
    """license_id of an existing machine (machine 1 = owner_id), else None."""
    if machine_no == 1:
        return owner_id
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "SELECT license_id FROM license_machines WHERE owner_id = %s AND machine_no = %s AND license_id IS NOT NULL",
                    (owner_id, machine_no)
                )
                row = await cursor.fetchone()
                return int(row["license_id"]) if row else None
    finally:
        pool.close()
        await pool.wait_closed()


async def add_machine(owner_id: int) -> "tuple[int, int]":
    """Reserves the next machine number. -> (machine_no, license_id). Called only
    once a key is known to be good, so a bad key never leaves an empty machine."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                for _ in range(5):  # two redeems at once may pick the same number
                    await cursor.execute(
                        "SELECT COALESCE(MAX(machine_no), 1) + 1 AS n FROM license_machines WHERE owner_id = %s",
                        (owner_id,)
                    )
                    n = int((await cursor.fetchone())["n"])
                    try:
                        await cursor.execute(
                            "INSERT INTO license_machines (owner_id, machine_no) VALUES (%s, %s)", (owner_id, n)
                        )
                    except aiomysql.IntegrityError:
                        continue
                    row_id = cursor.lastrowid
                    await cursor.execute(
                        "UPDATE license_machines SET license_id = %s WHERE id = %s", (-row_id, row_id)
                    )
                    return n, -row_id
                raise RuntimeError("could not reserve a machine number")
    finally:
        pool.close()
        await pool.wait_closed()


async def drop_machine(owner_id: int, machine_no: int) -> None:
    """Undo add_machine when the grant that followed it failed."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """DELETE m, t FROM license_machines m
                       LEFT JOIN whitelist_tokens t ON t.discord_id = m.license_id AND t.discord_id < 0
                       WHERE m.owner_id = %s AND m.machine_no = %s
                         AND NOT EXISTS (SELECT 1 FROM whitelist_permissions p WHERE p.discord_id = m.license_id)""",
                    (owner_id, machine_no)
                )
    finally:
        pool.close()
        await pool.wait_closed()


async def prune_empty_machines(hours: int = 24) -> int:
    """Removes machines 2+ that were created `hours` ago or more and never got a
    permission (a redeem that never finished). Machine 1 is never touched. -> count."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """DELETE m, t FROM license_machines m
                       LEFT JOIN whitelist_tokens t ON t.discord_id = m.license_id AND t.discord_id < 0
                       WHERE m.created_at < NOW() - INTERVAL %s HOUR
                         AND NOT EXISTS (SELECT 1 FROM whitelist_permissions p WHERE p.discord_id = m.license_id)""",
                    (hours,)
                )
                return cursor.rowcount
    finally:
        pool.close()
        await pool.wait_closed()


async def reset_machine_hwid(owner_id: int, machine_no: int, cooldown_hours: int = 12, skip_cooldown: bool = False) -> "tuple[bool, str, Optional[int]]":
    """Clears one machine's HWID. The cooldown is shared: a reset on any machine
    starts it for all of them. skip_cooldown = paid with a Token. -> (ok, code,
    next_reset_unix); code: ok / no_license / cooldown / failed."""
    import datetime
    machines = await get_machines(owner_id)
    target = next((m for m in machines if int(m["machine_no"]) == machine_no), None)
    if not target:
        return False, "no_license", None

    now = datetime.datetime.now()
    cooldown = datetime.timedelta(hours=cooldown_hours)
    last = max((m["last_hwid_reset"] for m in machines if m["last_hwid_reset"]), default=None)
    if last and now - last < cooldown and not skip_cooldown:
        return False, "cooldown", int((last + cooldown).timestamp())

    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "UPDATE whitelist_tokens SET roblox_user_id = 0, hwid = NULL, last_hwid_reset = %s WHERE discord_id = %s",
                    (now, int(target["license_id"]))
                )
                if cursor.rowcount < 1:
                    return False, "failed", None
                return True, "ok", int((now + cooldown).timestamp())
    finally:
        pool.close()
        await pool.wait_closed()


# ---- Tokens ----

TOKEN_CLAIM_DAYS = 7


async def has_active_license(owner_id: int) -> bool:
    """Any of the member's machines holds a map that has not expired."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """SELECT 1 FROM whitelist_permissions p
                       WHERE (p.discord_id = %s
                              OR p.discord_id IN (SELECT license_id FROM license_machines WHERE owner_id = %s))
                         AND (p.expires_at IS NULL OR p.expires_at > NOW())
                       LIMIT 1""",
                    (owner_id, owner_id)
                )
                return await cursor.fetchone() is not None
    finally:
        pool.close()
        await pool.wait_closed()


async def get_token_wallet(discord_id: int) -> "tuple[int, Optional[int]]":
    """-> (balance, next_claim_unix or None when a claim is available now)."""
    import datetime
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT balance, last_claim FROM user_tokens WHERE discord_id = %s", (discord_id,))
                row = await cursor.fetchone()
    finally:
        pool.close()
        await pool.wait_closed()
    if not row:
        return 0, None
    nxt = None
    if row["last_claim"]:
        end = row["last_claim"] + datetime.timedelta(days=TOKEN_CLAIM_DAYS)
        if end > datetime.datetime.now():
            nxt = int(end.timestamp())
    return int(row["balance"]), nxt


async def _ledger(cursor, discord_id: int, delta: int, reason: str, actor: Optional[int]):
    await cursor.execute("SELECT balance FROM user_tokens WHERE discord_id = %s", (discord_id,))
    row = await cursor.fetchone()
    await cursor.execute(
        "INSERT INTO token_ledger (discord_id, delta, balance_after, reason, actor) VALUES (%s, %s, %s, %s, %s)",
        (discord_id, delta, int(row["balance"]) if row else 0, reason, actor)
    )


async def claim_weekly_token(discord_id: int) -> "tuple[bool, int, Optional[int]]":
    """+1 Token when the last claim is 7+ days old. The check and the credit are
    one UPDATE, so a double click cannot claim twice. -> (ok, balance, next_claim_unix)."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("INSERT IGNORE INTO user_tokens (discord_id) VALUES (%s)", (discord_id,))
                await cursor.execute(
                    """UPDATE user_tokens SET balance = balance + 1, last_claim = NOW()
                       WHERE discord_id = %s
                         AND (last_claim IS NULL OR last_claim <= NOW() - INTERVAL %s DAY)""",
                    (discord_id, TOKEN_CLAIM_DAYS)
                )
                ok = cursor.rowcount > 0
                if ok:
                    await _ledger(cursor, discord_id, 1, "weekly_claim", None)
    finally:
        pool.close()
        await pool.wait_closed()
    balance, nxt = await get_token_wallet(discord_id)
    return ok, balance, nxt


async def spend_token(discord_id: int, reason: str) -> bool:
    """-1 Token if the member has one (never goes below zero)."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    "UPDATE user_tokens SET balance = balance - 1 WHERE discord_id = %s AND balance >= 1",
                    (discord_id,)
                )
                ok = cursor.rowcount > 0
                if ok:
                    await _ledger(cursor, discord_id, -1, reason, None)
                return ok
    finally:
        pool.close()
        await pool.wait_closed()


async def add_tokens(discord_id: int, amount: int, reason: str, actor: Optional[int] = None) -> int:
    """Admin grant / refund / later purchases. Negative amounts take Tokens away
    (floored at zero). -> new balance."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("INSERT IGNORE INTO user_tokens (discord_id) VALUES (%s)", (discord_id,))
                await cursor.execute(
                    "UPDATE user_tokens SET balance = GREATEST(balance + %s, 0) WHERE discord_id = %s",
                    (amount, discord_id)
                )
                await _ledger(cursor, discord_id, amount, reason, actor)
                await cursor.execute("SELECT balance FROM user_tokens WHERE discord_id = %s", (discord_id,))
                return int((await cursor.fetchone())["balance"])
    finally:
        pool.close()
        await pool.wait_closed()


async def get_user_language(discord_id: int) -> Optional[str]:
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT lang FROM user_language WHERE discord_id = %s", (discord_id,))
                row = await cursor.fetchone()
                return row["lang"] if row else None
    finally:
        pool.close()
        await pool.wait_closed()


async def set_user_language(discord_id: int, lang: str) -> bool:
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """INSERT INTO user_language (discord_id, lang) VALUES (%s, %s) AS new
                       ON DUPLICATE KEY UPDATE lang = new.lang""",
                    (discord_id, lang)
                )
                return True
    except Exception:
        return False
    finally:
        pool.close()
        await pool.wait_closed()


async def add_key_admin(discord_id: int, discord_name: str, added_by: int) -> bool:
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """INSERT INTO key_admins (discord_id, discord_name, added_by)
                       VALUES (%s, %s, %s) AS new
                       ON DUPLICATE KEY UPDATE discord_name = new.discord_name""",
                    (discord_id, discord_name, added_by)
                )
        return True
    except Exception:
        return False
    finally:
        pool.close()
        await pool.wait_closed()

async def remove_key_admin(discord_id: int) -> bool:
    """True when someone was removed."""
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("DELETE FROM key_admins WHERE discord_id = %s", (discord_id,))
                return cursor.rowcount > 0
    except Exception:
        return False
    finally:
        pool.close()
        await pool.wait_closed()

async def is_key_admin(discord_id: int) -> bool:
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT 1 FROM key_admins WHERE discord_id = %s", (discord_id,))
                return await cursor.fetchone() is not None
    except Exception:
        return False
    finally:
        pool.close()
        await pool.wait_closed()

async def get_key_admins():
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT discord_id, discord_name, added_by, added_at FROM key_admins ORDER BY added_at ASC")
                return await cursor.fetchall()
    finally:
        pool.close()
        await pool.wait_closed()


# ---- Website settings (Prisma model `Setting`: key / value / updatedAt, same database) ----
# The website and the bot share these rows to talk to each other without a network
# call: the website writes the status board config and "send" requests, the bot writes
# back results and the guild's channel/emoji list. updatedAt has no DB default (Prisma
# fills it), so it is set here too.

async def get_setting(key: str):
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("SELECT `value` FROM `Setting` WHERE `key` = %s", (key,))
                row = await cursor.fetchone()
                return row["value"] if row else None
    finally:
        pool.close()
        await pool.wait_closed()

async def set_setting(key: str, value: str) -> bool:
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute(
                    """INSERT INTO `Setting` (`key`, `value`, `updatedAt`) VALUES (%s, %s, NOW(3)) AS new
                       ON DUPLICATE KEY UPDATE `value` = new.`value`, `updatedAt` = NOW(3)""",
                    (key, value)
                )
        return True
    except Exception:
        return False
    finally:
        pool.close()
        await pool.wait_closed()


async def create_copy_link(discord_id: int) -> Optional[str]:
    """New code for the website copy page (it accepts codes younger than 10 minutes)."""
    import secrets
    code = secrets.token_urlsafe(24)
    pool = await get_db_pool()
    try:
        async with pool.acquire() as conn:
            async with conn.cursor() as cursor:
                await cursor.execute("DELETE FROM copy_links WHERE created_at < NOW() - INTERVAL 1 DAY")
                await cursor.execute(
                    "INSERT INTO copy_links (code, discord_id) VALUES (%s, %s)", (code, discord_id)
                )
                return code
    except Exception:
        return None
    finally:
        pool.close()
        await pool.wait_closed()
