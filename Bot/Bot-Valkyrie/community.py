"""Community levels: members earn XP by chatting (and optionally voice), level up, and
get rewards (roles, trial keys, website credit after admin approval).

Configured on the website (admin dashboard > Discord Control > Community), which
shares the `Setting` table with the bot:

  community_config          website -> bot   settings, level rewards, weekly rewards
  community_request         website -> bot   {"id", "action": "panel"}  post / refresh the panel
  community_result          bot -> website   {"id", "ok", "error", "url", "at"}
  community_panel           bot only         {"channelId", "messageId", "threadId"}
  community_week_awarded    bot only         last week whose top 3 were rewarded

Data lives in community_xp (one row per member) and community_rewards (every reward
given; its unique key makes granting idempotent). Members use the panel (Rank,
Leaderboard, Rewards, Language) instead of slash commands.

Anti-farming: XP once per cooldown per member, short / emoji-only / repeated messages
earn nothing, a daily cap, ignored channels, and rewards wait until the account and
the membership are old enough (XP still counts meanwhile).
"""

import datetime
import hashlib
import json
import random
import re
import time

import discord
from discord import ui
from discord.ext import tasks

import database

CONFIG_KEY = "community_config"
REQUEST_KEY = "community_request"
RESULT_KEY = "community_result"
PANEL_KEY = "community_panel"
WEEK_KEY = "community_week_awarded"

BKK = datetime.timezone(datetime.timedelta(hours=7))

DEFAULTS = {
    "enabled": False,
    "guildId": "",
    "panelChannelId": "",
    "announceChannelId": "",
    "ignoredChannelIds": [],
    "xpMin": 15,
    "xpMax": 25,
    "cooldown": 60,
    "dailyCap": 1500,
    "minLength": 5,
    "minAccountDays": 7,
    "minMemberDays": 3,
    "voiceXp": 0,
    "streakBonus": 10,
    "streakMax": 50,
    "levelUpMessages": True,
    # Plain-text level-up line: {user} mention, {level}, {rewards} (only when some were given)
    "levelUpTemplate": "ยินดีด้วย 🎉{user}, คุณพิมพ์แชทคุยจนเลเวลขึ้นเป็น {level}!",
    "levelUpRewardsLine": "ได้รับรางวัล: {rewards}",
    "levelUpPing": False,
    "panelTitle": "Valkyrie Community",
    "panelText": "Chat with the community to earn XP, level up and unlock rewards.",
    "rewards": [],
    "weeklyEnabled": False,
    "weeklyRewards": [],
}


# ── Levels ──

def need_for(level):
    """XP to go from `level` to `level + 1` (the curve MEE6 uses)."""
    return 5 * level * level + 50 * level + 100


def level_for(xp):
    """Total XP -> (level, XP into this level, XP this level needs)."""
    level = 0
    xp = max(0, int(xp))
    while xp >= need_for(level):
        xp -= need_for(level)
        level += 1
    return level, xp, need_for(level)


def bar(into, need, size=12):
    filled = int(round(size * into / need)) if need else size
    return "█" * filled + "░" * (size - filled)


# ── Time (Bangkok days / ISO weeks) ──

def now_bkk():
    return datetime.datetime.now(BKK)


def day_key(when=None):
    return (when or now_bkk()).strftime("%Y-%m-%d")


def week_key(when=None):
    year, week, _ = (when or now_bkk()).isocalendar()
    return f"{year}-W{week:02d}"


def prev_week_key():
    return week_key(now_bkk() - datetime.timedelta(days=7))


def _load(text):
    try:
        value = json.loads(text) if text else None
        return value if isinstance(value, dict) else None
    except (TypeError, ValueError):
        return None


def _int(value, default=0):
    try:
        return int(value)
    except (TypeError, ValueError):
        return default


# ── Text (TH / EN, same language pick as the key panel) ──

TEXT = {
    "en": {
        "rank": "Rank",
        "leaderboard": "Leaderboard",
        "rewards": "Rewards",
        "language": "Language",
        "level": "Level",
        "xp": "XP",
        "rank_line": "Level **{level}** · Rank **#{rank}**",
        "progress": "`{bar}` {into:,} / {need:,} XP",
        "total": "Total XP: **{xp:,}**",
        "weekly": "This week: **{xp:,} XP** (#{rank})",
        "weekly_none": "This week: **0 XP**",
        "streak": "Streak: **{days} day(s)** (+{bonus}% XP)",
        "activity": "Messages: **{messages:,}** · Voice: **{voice:,} min**",
        "next_reward": "Next reward: Level **{level}** - {reward}",
        "no_next": "You have unlocked every level reward.",
        "not_eligible": "-# Rewards unlock once your Discord account is {account} days old and you have been here {member} days. Your XP still counts.",
        "banned": "You are excluded from community levels.",
        "disabled": "Community levels are not running right now.",
        "board_weekly": "Leaderboard - This Week",
        "board_all": "Leaderboard - All Time",
        "board_line": "**{place}.** <@{id}> - Level {level} · {xp:,} XP",
        "board_empty": "Nobody has XP yet.",
        "board_you": "You: **#{rank}** · {xp:,} XP",
        "this_week": "This Week",
        "all_time": "All Time",
        "rewards_title": "Level Rewards",
        "rewards_none": "No level rewards are set yet.",
        "reward_got": "[unlocked]",
        "reward_skipped": "[skipped - you already own it]",
        "reward_pending": "[waiting for admin]",
        "reward_failed": "[failed - ask staff]",
        "reward_locked": "[locked]",
        "your_keys": "### Your Trial Keys",
        "key_line": "- Level {level}: ||`{key}`|| ({detail})",
        "key_hint": "-# Redeem a key with **Redeem Key** on the license panel.",
        "role": "Role {name}",
        "key": "{days}-day trial key ({scope})",
        "credit": "{amount} THB website credit",
        "premier": "All maps",
        "dm_title": "Community Reward",
        "dm_key": "You reached **Level {level}** and earned a **{detail}**.\n```\n{key}\n```\nRedeem it with **Redeem Key** on the license panel.",
        "weekly_title": "Top Chatters - {week}",
        "weekly_line": "**{place}.** <@{id}> - {xp:,} XP{reward}",
        "lang_title": "Language",
        "lang_hint": "> Pick the language for replies from the panels.",
        "lang_pick": "Choose a language",
        "lang_set": "> Replies from the panels are now in **English**.",
        "lang_done": "Language Changed",
    },
    "th": {
        "rank": "Rank",
        "leaderboard": "Leaderboard",
        "rewards": "Rewards",
        "language": "Language",
        "level": "เลเวล",
        "xp": "XP",
        "rank_line": "เลเวล **{level}** · อันดับ **#{rank}**",
        "progress": "`{bar}` {into:,} / {need:,} XP",
        "total": "XP ทั้งหมด: **{xp:,}**",
        "weekly": "สัปดาห์นี้: **{xp:,} XP** (#{rank})",
        "weekly_none": "สัปดาห์นี้: **0 XP**",
        "streak": "คุยติดกัน: **{days} วัน** (+{bonus}% XP)",
        "activity": "ข้อความ: **{messages:,}** · ห้องเสียง: **{voice:,} นาที**",
        "next_reward": "รางวัลถัดไป: เลเวล **{level}** - {reward}",
        "no_next": "ปลดล็อกรางวัลครบทุกเลเวลแล้ว",
        "not_eligible": "-# รับรางวัลได้เมื่อบัญชี Discord อายุครบ {account} วัน และอยู่ในเซิร์ฟครบ {member} วัน ระหว่างนี้ XP ยังนับตามปกติ",
        "banned": "คุณถูกตัดออกจากระบบเลเวล",
        "disabled": "ระบบเลเวลยังไม่เปิดใช้งาน",
        "board_weekly": "อันดับ - สัปดาห์นี้",
        "board_all": "อันดับ - ตลอดกาล",
        "board_line": "**{place}.** <@{id}> - เลเวล {level} · {xp:,} XP",
        "board_empty": "ยังไม่มีใครได้ XP",
        "board_you": "คุณ: **#{rank}** · {xp:,} XP",
        "this_week": "สัปดาห์นี้",
        "all_time": "ตลอดกาล",
        "rewards_title": "รางวัลตามเลเวล",
        "rewards_none": "ยังไม่ได้ตั้งรางวัล",
        "reward_got": "[ได้แล้ว]",
        "reward_skipped": "[ข้าม - มีอยู่แล้ว]",
        "reward_pending": "[รอแอดมินอนุมัติ]",
        "reward_failed": "[ไม่สำเร็จ - แจ้งทีมงาน]",
        "reward_locked": "[ยังไม่ถึง]",
        "your_keys": "### คีย์ทดลองของคุณ",
        "key_line": "- เลเวล {level}: ||`{key}`|| ({detail})",
        "key_hint": "-# ใช้คีย์ด้วยปุ่ม **Redeem Key** ที่แผงคีย์",
        "role": "ยศ {name}",
        "key": "คีย์ทดลอง {days} วัน ({scope})",
        "credit": "เครดิตเว็บ {amount} บาท",
        "premier": "ทุกแมพ",
        "dm_title": "รางวัลคอมมูนิตี้",
        "dm_key": "คุณถึง **เลเวล {level}** และได้รับ **{detail}**\n```\n{key}\n```\nใช้คีย์ด้วยปุ่ม **Redeem Key** ที่แผงคีย์",
        "weekly_title": "คนคุยเยอะสุด - {week}",
        "weekly_line": "**{place}.** <@{id}> - {xp:,} XP{reward}",
        "lang_title": "ภาษา",
        "lang_hint": "> เลือกภาษาของข้อความจากแผง",
        "lang_pick": "เลือกภาษา",
        "lang_set": "> ข้อความจากแผงจะเป็น **ภาษาไทย**",
        "lang_done": "เปลี่ยนภาษาแล้ว",
    },
}


async def lang_of(interaction):
    saved = await database.get_user_language(interaction.user.id)
    if saved in TEXT:
        return saved
    return "th" if str(interaction.locale).startswith("th") else "en"


def card(*blocks, accessory_url=None, rows=()):
    """Components V2 card (no colour stripe) from text blocks and optional button rows."""
    children = []
    texts = [b for b in blocks if b]
    if accessory_url and texts:
        children.append(ui.Section(ui.TextDisplay(texts[0][:4000]), accessory=ui.Thumbnail(accessory_url)))
        texts = texts[1:]
    for text in texts:
        children.append(ui.TextDisplay(text[:4000]))
    for row in rows:
        children.append(row)
    view = ui.LayoutView(timeout=300)
    view.add_item(ui.Container(*children))
    return view


def reward_detail(reward):
    """Stable identity of a reward (part of the community_rewards unique key)."""
    kind = reward.get("type")
    if kind == "role":
        return f"role:{reward.get('roleId')}"
    if kind == "key":
        return f"key:{reward.get('map') or '*'}:{_int(reward.get('days'), 1)}"
    if kind == "credit":
        return f"credit:{float(reward.get('amount') or 0):g}"
    return str(kind)


def reward_label(reward, lang, guild=None):
    t = TEXT[lang]
    kind = reward.get("type")
    if kind == "role":
        role = guild.get_role(_int(reward.get("roleId"))) if guild else None
        return t["role"].format(name=role.name if role else reward.get("roleId"))
    if kind == "key":
        scope = t["premier"] if (reward.get("map") or "*") == "*" else reward.get("map")
        return t["key"].format(days=_int(reward.get("days"), 1), scope=scope)
    if kind == "credit":
        return t["credit"].format(amount=f"{float(reward.get('amount') or 0):g}")
    return str(kind)


# ── Panel (persistent buttons) ──

class CommunityPanel(ui.LayoutView):
    """The posted panel. Text comes from the config at post time; the buttons are
    dispatched by custom_id, so one registered instance serves every posted copy."""

    def __init__(self, title="Valkyrie Community", text=""):
        super().__init__(timeout=None)
        row = ui.ActionRow()
        for label, custom_id, style in (
            ("Rank", "community:rank", discord.ButtonStyle.green),
            ("Leaderboard", "community:leaderboard", discord.ButtonStyle.blurple),
            ("Rewards", "community:rewards", discord.ButtonStyle.grey),
            ("Language", "community:language", discord.ButtonStyle.grey),
        ):
            button = ui.Button(label=label, custom_id=custom_id, style=style)
            button.callback = self._callback(custom_id)
            row.add_item(button)
        body = f"# {title}" + (f"\n{text}" if text else "")
        self.add_item(ui.Container(ui.TextDisplay(body[:4000]), ui.Separator(), row))

    @staticmethod
    def _callback(custom_id):
        async def callback(interaction):
            community = getattr(interaction.client, "community", None)
            if community is None:
                return
            action = custom_id.split(":", 1)[1]
            await getattr(community, f"show_{action}")(interaction)
        return callback


class LeaderboardView(ui.LayoutView):
    def __init__(self, community, lang, board, user_id):
        super().__init__(timeout=300)
        self.community, self.lang, self.board, self.user_id = community, lang, board, user_id

    async def render(self):
        t = TEXT[self.lang]
        weekly = self.board == "weekly"
        rows = await self.community.top(weekly, 10)
        lines = [f"## {t['board_weekly'] if weekly else t['board_all']}"]
        if not rows:
            lines.append(t["board_empty"])
        for place, row in enumerate(rows, 1):
            xp = row["weekly_xp"] if weekly else row["xp"]
            lines.append(t["board_line"].format(place=place, id=row["discord_id"], level=row["level"], xp=xp))
        mine = await self.community.member_row(self.user_id)
        if mine:
            my_xp = (mine["weekly_xp"] if mine["week"] == week_key() else 0) if weekly else mine["xp"]
            if my_xp > 0:
                rank = await self.community.rank_of(self.user_id, weekly)
                lines.append("\n" + t["board_you"].format(rank=rank, xp=my_xp))

        self.clear_items()
        row = ui.ActionRow()
        for board, label in (("weekly", t["this_week"]), ("all", t["all_time"])):
            button = ui.Button(
                label=label,
                style=discord.ButtonStyle.blurple if board == self.board else discord.ButtonStyle.grey,
                disabled=board == self.board,
            )
            button.callback = self._switch(board)
            row.add_item(button)
        self.add_item(ui.Container(ui.TextDisplay("\n".join(lines)[:4000]), row))
        return self

    def _switch(self, board):
        async def callback(interaction):
            self.board = board
            await interaction.response.edit_message(view=await self.render())
        return callback


class LanguagePicker(ui.LayoutView):
    def __init__(self, current):
        super().__init__(timeout=300)
        t = TEXT[current]
        self.select = ui.Select(
            placeholder=t["lang_pick"],
            options=[
                discord.SelectOption(label="ภาษาไทย", value="th", default=current == "th"),
                discord.SelectOption(label="English", value="en", default=current == "en"),
            ],
        )
        self.select.callback = self.picked
        self.add_item(ui.Container(ui.TextDisplay(f"## {t['lang_title']}\n{t['lang_hint']}"), ui.ActionRow(self.select)))

    async def picked(self, interaction):
        lang = self.select.values[0] if self.select.values and self.select.values[0] in TEXT else "en"
        await database.set_user_language(interaction.user.id, lang)
        t = TEXT[lang]
        await interaction.response.edit_message(view=card(f"## {t['lang_done']}\n{t['lang_set']}"))


# ── The system ──

class Community:
    def __init__(self, bot):
        self.bot = bot
        self.config = dict(DEFAULTS)
        self.config_at = 0
        self.handled = None
        self.voice_at = 0
        self.week_at = 0
        self.last_xp = {}       # member id -> time of the last message that earned XP
        self.last_hash = {}     # member id -> hash of their last message (repeat filter)
        self.reward_check = {}  # member id -> time rewards were last ensured

    def start(self):
        self.loop.start()

    # ── config / loop ──

    async def reload(self):
        saved = _load(await database.get_setting(CONFIG_KEY)) or {}
        config = dict(DEFAULTS)
        config.update({k: v for k, v in saved.items() if k in DEFAULTS})
        self.config = config
        self.config_at = time.time()

    def guild(self):
        gid = _int(self.config.get("guildId"))
        return self.bot.get_guild(gid) if gid else None

    @tasks.loop(seconds=5)
    async def loop(self):
        try:
            if time.time() - self.config_at > 30:
                await self.reload()
            await self.check_request()
            if not self.config.get("enabled"):
                return
            if time.time() - self.voice_at >= 60:
                self.voice_at = time.time()
                await self.voice_tick()
            if time.time() - self.week_at >= 300:
                self.week_at = time.time()
                await self.weekly_awards()
        except Exception as error:  # one bad round must not stop the loop
            print(f"[community] {error}")

    @loop.before_loop
    async def before_loop(self):
        await self.bot.wait_until_ready()
        await self.reload()
        result = _load(await database.get_setting(RESULT_KEY))
        self.handled = result.get("id") if result else None

    # ── XP from messages ──

    def ignored(self, channel):
        ignored = {str(c) for c in self.config.get("ignoredChannelIds") or []}
        ids = {str(channel.id)}
        parent = getattr(channel, "parent", None)  # threads count as their channel
        if parent:
            ids.add(str(parent.id))
            channel = parent
        if getattr(channel, "category_id", None):
            ids.add(str(channel.category_id))
        return bool(ids & ignored)

    async def on_message(self, message):
        config = self.config
        if not config.get("enabled") or message.author.bot or not message.guild:
            return
        if str(message.guild.id) != str(config.get("guildId")) or self.ignored(message.channel):
            return
        # Words only: custom emojis, symbols and spaces do not count toward the length
        words = re.sub(r"<a?:\w+:\d+>", "", message.content or "")
        if len(re.findall(r"\w", words)) < _int(config.get("minLength"), 5):
            return
        user = message.author.id
        digest = hashlib.sha1(words.strip().lower().encode()).hexdigest()
        repeated = self.last_hash.get(user) == digest
        self.last_hash[user] = digest
        if repeated:
            return
        now = time.time()
        if now - self.last_xp.get(user, 0) < _int(config.get("cooldown"), 60):
            return
        self.last_xp[user] = now
        low, high = sorted((_int(config.get("xpMin"), 15), _int(config.get("xpMax"), 25)))
        await self.add_xp(message.author, random.randint(max(0, low), max(0, high)), message=message)

    async def voice_tick(self):
        amount = _int(self.config.get("voiceXp"))
        guild = self.guild()
        if amount <= 0 or not guild:
            return
        for channel in guild.voice_channels + list(guild.stage_channels):
            if guild.afk_channel and channel.id == guild.afk_channel.id or self.ignored(channel):
                continue
            humans = [m for m in channel.members if not m.bot]
            if len(humans) < 2:  # alone in a channel earns nothing
                continue
            for member in humans:
                state = member.voice
                if state and (state.self_deaf or state.deaf):
                    continue
                await self.add_xp(member, amount, voice=True)

    async def add_xp(self, member, amount, message=False, voice=False):
        """Adds XP with the daily cap and streak bonus; handles level-ups and rewards."""
        config = self.config
        today, week = day_key(), week_key()
        yesterday = day_key(now_bkk() - datetime.timedelta(days=1))
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                await cur.execute("SELECT * FROM community_xp WHERE discord_id = %s", (member.id,))
                row = await cur.fetchone() or {
                    "xp": 0, "level": 0, "messages": 0, "voice_minutes": 0, "weekly_xp": 0, "week": "",
                    "daily_xp": 0, "day": "", "streak": 0, "last_day": "", "banned": 0,
                }
                if row["banned"]:
                    return
                daily = row["daily_xp"] if row["day"] == today else 0
                weekly = row["weekly_xp"] if row["week"] == week else 0
                streak = row["streak"]
                if row["last_day"] != today:
                    streak = streak + 1 if row["last_day"] == yesterday else 1
                bonus = min(max(0, streak - 1) * _int(config.get("streakBonus"), 10), _int(config.get("streakMax"), 50))
                gain = int(round(amount * (100 + bonus) / 100))
                cap = _int(config.get("dailyCap"), 1500)
                if cap > 0:
                    gain = max(0, min(gain, cap - daily))
                xp = row["xp"] + gain
                level = level_for(xp)[0]
                await cur.execute(
                    """INSERT INTO community_xp
                         (discord_id, name, xp, level, messages, voice_minutes, weekly_xp, week, daily_xp, day, streak, last_day)
                       VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                       ON DUPLICATE KEY UPDATE name = VALUES(name), xp = VALUES(xp), level = VALUES(level),
                         messages = VALUES(messages), voice_minutes = VALUES(voice_minutes),
                         weekly_xp = VALUES(weekly_xp), week = VALUES(week), daily_xp = VALUES(daily_xp),
                         day = VALUES(day), streak = VALUES(streak), last_day = VALUES(last_day)""",
                    (
                        member.id, str(member)[:255], xp, level,
                        row["messages"] + (1 if message else 0),
                        row["voice_minutes"] + (1 if voice else 0),
                        weekly + gain, week, daily + gain, today, streak, today,
                    ),
                )
        old_level = row["level"]
        if level > old_level:
            granted = await self.ensure_rewards(member, level)
            await self.announce_level(member, level, granted, message if isinstance(message, discord.Message) else None)
        elif time.time() - self.reward_check.get(member.id, 0) > 3600:
            # Rewards held back (account too new) are handed out once it qualifies
            await self.ensure_rewards(member, level)

    # ── rewards ──

    def eligible(self, member):
        now = discord.utils.utcnow()
        account = _int(self.config.get("minAccountDays"), 7)
        joined = _int(self.config.get("minMemberDays"), 3)
        if (now - member.created_at).days < account:
            return False
        if getattr(member, "joined_at", None) and (now - member.joined_at).days < joined:
            return False
        return True

    async def ensure_rewards(self, member, level):
        """Grants every level reward up to `level` not given yet. Returns the newly given rewards."""
        self.reward_check[member.id] = time.time()
        if not self.eligible(member):
            return []
        granted = []
        for reward in self.config.get("rewards") or []:
            if not isinstance(reward, dict) or _int(reward.get("level")) > level or _int(reward.get("level")) <= 0:
                continue
            if reward.get("type") == "role" and not _int(reward.get("roleId")):
                continue  # role not picked yet on the website
            if await self.grant(member, reward, "level", _int(reward.get("level")), ""):
                granted.append(reward)
        return granted

    async def grant(self, member, reward, kind, level, week):
        """One reward, at most once (community_rewards unique key). Returns its label if newly given."""
        detail = reward_detail(reward)
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                await cur.execute(
                    """SELECT id FROM community_rewards WHERE discord_id = %s AND kind = %s AND level = %s
                       AND week = %s AND reward_type = %s AND detail = %s""",
                    (member.id, kind, level, week, reward.get("type"), detail),
                )
                if await cur.fetchone():
                    return None

        status, key_value, amount, error = "done", None, None, None
        kind_type = reward.get("type")
        try:
            if kind_type == "role":
                role = member.guild.get_role(_int(reward.get("roleId"))) if hasattr(member, "guild") else None
                if not role:
                    raise RuntimeError("role not found")
                await member.add_roles(role, reason=f"Community {kind} reward")
            elif kind_type == "key":
                map_name = reward.get("map") or "*"
                owned = await database.has_lifetime_permission(member.id, map_name) or \
                    await database.has_lifetime_permission(member.id, "*")
                if owned and reward.get("skipIfOwned", True):
                    status = "skipped"
                else:
                    from bot import generate_redeem_key  # bot.py imports this module
                    key_value = generate_redeem_key()
                    days = max(1, _int(reward.get("days"), 1))
                    if not await database.create_redeem_key(key_value, map_name, 1, self.bot.user.id, days):
                        raise RuntimeError("could not create key")
                    await self.dm_key(member, level, reward, key_value)
            elif kind_type == "credit":
                amount = float(reward.get("amount") or 0)
                status = "pending"  # website admin approves before the balance changes
            else:
                raise RuntimeError(f"unknown reward type {kind_type}")
        except Exception as exc:
            status, error = "failed", str(exc)[:255]

        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                await cur.execute(
                    """INSERT IGNORE INTO community_rewards
                         (discord_id, kind, level, week, reward_type, detail, key_value, amount, status, error)
                       VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)""",
                    (member.id, kind, level, week, kind_type, detail, key_value, amount, status, error),
                )
        if status in ("done", "pending"):
            return reward_label(reward, "en", getattr(member, "guild", None))
        return None

    async def dm_key(self, member, level, reward, key_value):
        lang = await database.get_user_language(member.id) or "en"
        t = TEXT[lang]
        detail = reward_label(reward, lang, getattr(member, "guild", None))
        try:
            await member.send(view=card(f"## {t['dm_title']}\n" + t["dm_key"].format(level=level, detail=detail, key=key_value)))
        except discord.HTTPException:
            pass  # DMs closed: the key is still listed under Rewards on the panel

    async def announce(self, text):
        channel_id = _int(self.config.get("announceChannelId"))
        if not channel_id:
            return
        channel = self.bot.get_channel(channel_id)
        if channel is None or isinstance(channel, discord.ForumChannel):
            return
        try:
            await channel.send(view=card(text), allowed_mentions=discord.AllowedMentions.none())
        except discord.HTTPException:
            pass

    async def announce_level(self, member, level, granted, source=None):
        """Plain message from the website's template, e.g. "ยินดีด้วย 🎉@name, ... เป็น 12!".
        Chat level-ups are posted as a normal message in the channel where the member typed; voice level-ups go to that
        voice channel's chat. The announce channel is only the fallback."""
        if not self.config.get("levelUpMessages", True):
            return
        template = str(self.config.get("levelUpTemplate") or DEFAULTS["levelUpTemplate"])
        # Reward names follow the template's language
        lang = "th" if re.search("[\u0e00-\u0e7f]", template) else "en"
        rewards = ", ".join(reward_label(r, lang, getattr(member, "guild", None)) for r in granted)
        text = template.replace("{user}", member.mention).replace("{level}", str(level)).replace("{rewards}", rewards)
        line = str(self.config.get("levelUpRewardsLine") or "")
        if rewards and line and "{rewards}" not in template:
            text += "\n" + line.replace("{rewards}", rewards)
        pinged = bool(self.config.get("levelUpPing"))
        ping = discord.AllowedMentions(users=[member] if pinged else False, everyone=False, roles=False)
        text = text[:2000]
        if source is not None:
            try:
                await source.channel.send(content=text, allowed_mentions=ping)
                return
            except discord.HTTPException:
                pass
        voice = getattr(getattr(member, "voice", None), "channel", None)
        if source is None and voice is not None and not self.ignored(voice):
            try:
                await voice.send(content=text, allowed_mentions=ping)
                return
            except (discord.HTTPException, AttributeError):
                pass
        channel_id = _int(self.config.get("announceChannelId"))
        channel = self.bot.get_channel(channel_id) if channel_id else None
        if channel is None or isinstance(channel, discord.ForumChannel):
            return
        try:
            await channel.send(content=text, allowed_mentions=ping)
        except discord.HTTPException:
            pass

    async def weekly_awards(self):
        """Once a new week starts: reward and announce last week's top chatters."""
        previous = prev_week_key()
        if await database.get_setting(WEEK_KEY) == previous:
            return
        await database.set_setting(WEEK_KEY, previous)
        if not self.config.get("weeklyEnabled"):
            return
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                await cur.execute(
                    """SELECT discord_id, weekly_xp FROM community_xp WHERE week = %s AND banned = 0
                       AND weekly_xp > 0 ORDER BY weekly_xp DESC LIMIT 3""",
                    (previous,),
                )
                top = await cur.fetchall()
        if not top:
            return
        guild = self.guild()
        by_place = {_int(r.get("place")): r for r in self.config.get("weeklyRewards") or [] if isinstance(r, dict)}
        lines = [f"## {TEXT['en']['weekly_title'].format(week=previous)}"]
        for place, row in enumerate(top, 1):
            reward = by_place.get(place)
            label = ""
            member = guild.get_member(row["discord_id"]) if guild else None
            if reward and reward.get("type") == "role" and not _int(reward.get("roleId")):
                reward = None
            if reward and member and self.eligible(member):
                given = await self.grant(member, reward, "weekly", place, previous)
                if given:
                    label = f" - {given}"
            lines.append(TEXT["en"]["weekly_line"].format(place=place, id=row["discord_id"], xp=row["weekly_xp"], reward=label))
        await self.announce("\n".join(lines))

    # ── queries for the panel ──

    async def member_row(self, user_id):
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                await cur.execute("SELECT * FROM community_xp WHERE discord_id = %s", (user_id,))
                return await cur.fetchone()

    async def rank_of(self, user_id, weekly=False):
        row = await self.member_row(user_id)
        if not row:
            return 0
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                if weekly:
                    await cur.execute(
                        "SELECT COUNT(*) AS n FROM community_xp WHERE banned = 0 AND week = %s AND weekly_xp > %s",
                        (week_key(), row["weekly_xp"] if row["week"] == week_key() else 0),
                    )
                else:
                    await cur.execute("SELECT COUNT(*) AS n FROM community_xp WHERE banned = 0 AND xp > %s", (row["xp"],))
                return (await cur.fetchone())["n"] + 1

    async def top(self, weekly, limit):
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                if weekly:
                    await cur.execute(
                        """SELECT discord_id, level, xp, weekly_xp FROM community_xp WHERE banned = 0 AND week = %s
                           AND weekly_xp > 0 ORDER BY weekly_xp DESC LIMIT %s""",
                        (week_key(), limit),
                    )
                else:
                    await cur.execute(
                        "SELECT discord_id, level, xp, weekly_xp FROM community_xp WHERE banned = 0 AND xp > 0 ORDER BY xp DESC LIMIT %s",
                        (limit,),
                    )
                return await cur.fetchall()

    async def rewards_of(self, user_id):
        pool = await database.get_shared_pool()
        async with pool.acquire() as conn:
            async with conn.cursor() as cur:
                await cur.execute("SELECT * FROM community_rewards WHERE discord_id = %s ORDER BY created_at", (user_id,))
                return await cur.fetchall()

    # ── panel buttons ──

    async def _guard(self, interaction, lang):
        if not self.config.get("enabled"):
            await interaction.response.send_message(view=card(TEXT[lang]["disabled"]), ephemeral=True)
            return False
        return True

    async def show_rank(self, interaction):
        lang = await lang_of(interaction)
        t = TEXT[lang]
        if not await self._guard(interaction, lang):
            return
        member = interaction.user
        row = await self.member_row(member.id)
        if row and row["banned"]:
            await interaction.response.send_message(view=card(t["banned"]), ephemeral=True)
            return
        xp = row["xp"] if row else 0
        level, into, need = level_for(xp)
        if row and hasattr(member, "guild"):
            await self.ensure_rewards(member, level)  # claim anything held back
        rank = await self.rank_of(member.id) if row else 0
        head = [f"## {member.display_name}", t["rank_line"].format(level=level, rank=rank or "-"),
                t["progress"].format(bar=bar(into, need), into=into, need=need), t["total"].format(xp=xp)]
        info = []
        weekly_xp = row["weekly_xp"] if row and row["week"] == week_key() else 0
        if weekly_xp:
            info.append(t["weekly"].format(xp=weekly_xp, rank=await self.rank_of(member.id, weekly=True)))
        else:
            info.append(t["weekly_none"])
        if row:
            streak = row["streak"] if row["last_day"] in (day_key(), day_key(now_bkk() - datetime.timedelta(days=1))) else 0
            if streak:
                bonus = min(max(0, streak - 1) * _int(self.config.get("streakBonus"), 10), _int(self.config.get("streakMax"), 50))
                info.append(t["streak"].format(days=streak, bonus=bonus))
            info.append(t["activity"].format(messages=row["messages"], voice=row["voice_minutes"]))
        upcoming = sorted(
            (r for r in self.config.get("rewards") or [] if isinstance(r, dict) and _int(r.get("level")) > level),
            key=lambda r: _int(r.get("level")),
        )
        info.append(t["next_reward"].format(level=upcoming[0]["level"], reward=reward_label(upcoming[0], lang, interaction.guild))
                    if upcoming else t["no_next"])
        if hasattr(member, "created_at") and hasattr(member, "joined_at") and not self.eligible(member):
            info.append(t["not_eligible"].format(account=self.config.get("minAccountDays"), member=self.config.get("minMemberDays")))
        avatar = member.display_avatar.url if member.display_avatar else None
        await interaction.response.send_message(view=card("\n".join(head), "\n".join(info), accessory_url=avatar), ephemeral=True)

    async def show_leaderboard(self, interaction):
        lang = await lang_of(interaction)
        if not await self._guard(interaction, lang):
            return
        view = await LeaderboardView(self, lang, "weekly", interaction.user.id).render()
        await interaction.response.send_message(view=view, ephemeral=True)

    async def show_rewards(self, interaction):
        lang = await lang_of(interaction)
        t = TEXT[lang]
        if not await self._guard(interaction, lang):
            return
        member = interaction.user
        row = await self.member_row(member.id)
        level = level_for(row["xp"])[0] if row else 0
        if row and not row["banned"] and hasattr(member, "guild"):
            await self.ensure_rewards(member, level)
        given = await self.rewards_of(member.id)
        status_of = {(g["kind"], g["level"], g["reward_type"], g["detail"]): g["status"] for g in given}
        lines = [f"## {t['rewards_title']}"]
        rewards = sorted((r for r in self.config.get("rewards") or [] if isinstance(r, dict)), key=lambda r: _int(r.get("level")))
        if not rewards:
            lines.append(t["rewards_none"])
        for reward in rewards:
            status = status_of.get(("level", _int(reward.get("level")), reward.get("type"), reward_detail(reward)))
            tag = {
                "done": t["reward_got"], "approved": t["reward_got"], "skipped": t["reward_skipped"],
                "pending": t["reward_pending"], "failed": t["reward_failed"], "rejected": t["reward_failed"],
            }.get(status, t["reward_locked"])
            lines.append(f"- {t['level']} **{reward.get('level')}** - {reward_label(reward, lang, interaction.guild)} {tag}")
        keys = [g for g in given if g["key_value"]]
        blocks = ["\n".join(lines)]
        if keys:
            key_lines = [t["your_keys"]]
            for g in keys:
                parts = g["detail"].split(":")
                fake = {"type": "key", "map": parts[1] if len(parts) > 1 else "*", "days": parts[2] if len(parts) > 2 else 1}
                key_lines.append(t["key_line"].format(level=g["level"], key=g["key_value"], detail=reward_label(fake, lang)))
            key_lines.append(t["key_hint"])
            blocks.append("\n".join(key_lines))
        await interaction.response.send_message(view=card(*blocks), ephemeral=True)

    async def show_language(self, interaction):
        await interaction.response.send_message(view=LanguagePicker(await lang_of(interaction)), ephemeral=True)

    # ── panel posting (website request) ──

    async def check_request(self):
        request = _load(await database.get_setting(REQUEST_KEY))
        if not request or not request.get("id") or request.get("id") == self.handled:
            return
        self.handled = request["id"]
        result = {"id": request["id"], "ok": False, "at": int(time.time() * 1000)}
        try:
            await self.reload()
            result.update(await self.post_panel(request.get("action") == "send"))
            result["ok"] = True
        except Exception as error:
            result["error"] = str(error)
        await database.set_setting(RESULT_KEY, json.dumps(result))

    async def post_panel(self, as_new):
        from status_board import fetch_card, send_card
        channel_id = _int(self.config.get("panelChannelId"))
        if not channel_id:
            raise RuntimeError("Pick a panel channel first")
        channel = self.bot.get_channel(channel_id) or await self.bot.fetch_channel(channel_id)
        title = str(self.config.get("panelTitle") or "Valkyrie Community")
        view = CommunityPanel(title, str(self.config.get("panelText") or ""))
        pointer = _load(await database.get_setting(PANEL_KEY)) or {}
        message = None
        if not as_new and str(pointer.get("channelId")) == str(channel_id) and pointer.get("messageId"):
            message = await fetch_card(self.bot, channel, pointer["messageId"], pointer.get("threadId"))
        thread_id = pointer.get("threadId") if message else None
        if message:
            await message.edit(view=view)
            edited = True
        else:
            message, thread = await send_card(channel, view, discord.AllowedMentions.none(), title)
            thread_id = str(thread.id) if thread else None
            edited = False
        await database.set_setting(PANEL_KEY, json.dumps({
            "channelId": str(channel_id), "messageId": str(message.id), "threadId": thread_id,
        }))
        return {"edited": edited, "url": message.jump_url}
