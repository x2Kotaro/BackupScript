"""Script status board: a Discord message (Components V2) edited from the website.

The website (admin dashboard > Discord Status) and the bot share the `Setting` table
of the website database, so the bot can run anywhere without an open port:

  discord_status          website -> bot   board config (channel, sections, texts)
  discord_status_request  website -> bot   {"id", "action": "send" | "update"}
  discord_status_result   bot -> website   {"id", "ok", "error", "channelId", "messageId", "at"}
  discord_status_message  bot only         {"channelId", "messageId"} of the posted board
  discord_status_guild    bot -> website   text channels + custom emojis of every guild

Status dots are the server's own emojis (Green_Dot, Red_Dot, Orange_Dot, Gray_Dot,
White_Dot), looked up by name in the channel's guild; unicode circles if missing.

The message is a Components V2 Container card with no accent colour, not an embed,
so it has no colour stripe.

Items with status "auto" are executors: their dot comes from the WEAO status API
(weao.xyz), matched by name. The bot re-checks WEAO every few minutes and edits the
posted board when one of those dots changes.
"""

import json
import re
import time

import aiohttp
import discord
from discord.ext import tasks

import database
from update_post import UpdatePoster

CONFIG_KEY = "discord_status"
REQUEST_KEY = "discord_status_request"
RESULT_KEY = "discord_status_result"
MESSAGE_KEY = "discord_status_message"
GUILD_KEY = "discord_status_guild"

STATUS_EMOJI = {
    "working": ("Green_Dot", "🟢"),
    "broken": ("Red_Dot", "🔴"),
    "updating": ("Orange_Dot", "🟠"),
    "soon": ("Gray_Dot", "⚪"),
    "info": ("White_Dot", "⚪"),
}
LEGEND_ORDER = ("working", "broken", "updating")
TEXT_LIMIT = 4000  # Components V2: all text displays of a message together

WEAO_URL = "https://weao.xyz/api/status/exploits"
WEAO_HEADERS = {"User-Agent": "WEAO-3PService"}  # WEAO rejects requests without it
WEAO_TTL = 120
REFRESH_EVERY = 300


def _load(text):
    try:
        value = json.loads(text) if text else None
        return value if isinstance(value, dict) else None
    except (TypeError, ValueError):
        return None


def _clip(text, limit):
    text = str(text or "")
    return text if len(text) <= limit else text[: limit - 3] + "..."


_INVISIBLE = re.compile("[\u200b-\u200f\u2060-\u2064\ufeff\u00ad]")


def _text(value):
    """Trimmed text without zero-width characters (they shift a line when pasted in)."""
    return _INVISIBLE.sub("", str(value or "")).strip()


def _dot(guild, status):
    name, fallback = STATUS_EMOJI.get(status, STATUS_EMOJI["info"])
    emoji = discord.utils.get(guild.emojis, name=name) if guild else None
    return str(emoji) if emoji else fallback


_EMOJI_TAG = re.compile(r"<a?:\w+:\d+>")


def _executor_key(name):
    """'Volt <:volt:123>' -> 'volt' (custom emojis and spacing ignored)."""
    return re.sub(r"\s+", " ", _EMOJI_TAG.sub("", str(name or ""))).strip().lower()


def weao_status(exploits, name):
    """WEAO entry -> working / updating; None when WEAO does not list that name."""
    key = _executor_key(name)
    found = [e for e in exploits or [] if _executor_key(e.get("title")) == key]
    if not found:
        return None
    return "working" if any(e.get("updateStatus") for e in found) else "updating"


def resolve_status(item, exploits):
    status = item.get("status")
    if status == "auto":
        return weao_status(exploits, item.get("name")) or "info"
    return status


def auto_signature(config, exploits):
    """The resolved WEAO dots of the board, to see when an edit is due."""
    return ",".join(
        f"{_executor_key(item.get('name'))}={resolve_status(item, exploits)}"
        for section in config.get("sections") or [] if isinstance(section, dict)
        for item in section.get("items") or [] if isinstance(item, dict) and item.get("status") == "auto"
    )


def build_view(config, guild, exploits=None):
    """Config -> LayoutView: optional spoilered ping, then title, legend, sections, footer."""
    blocks = []

    title = _text(config.get("title"))
    head = [f"## {title}"] if title else []
    if config.get("showLegend", True):
        legend = config.get("legend") or {}
        for status in LEGEND_ORDER:
            text = _text(legend.get(status))
            if text:
                head.append(f"{_dot(guild, status)}  {text}")
    if head:
        blocks.append("\n".join(head))

    for section in config.get("sections") or []:
        if not isinstance(section, dict):
            continue
        lines = []
        section_title = _text(section.get("title"))
        if section_title:
            lines.append(f"### {section_title}")
        for item in section.get("items") or []:
            if isinstance(item, dict) and _text(item.get("name")):
                lines.append(f"{_dot(guild, resolve_status(item, exploits))}  {_text(item['name'])}")
        if lines:
            blocks.append("\n".join(lines))

    footer = _text(config.get("footer"))
    if footer:
        blocks.append(footer)
    if not blocks:
        return None
    blocks.append(f"-# Updated <t:{int(time.time())}:R>")

    mention = str(config.get("mention") or "").strip()
    ping = f"||{mention}||" if mention else ""
    budget = TEXT_LIMIT - len(ping)
    texts = []
    for block in blocks:
        if budget <= 0:
            break
        block = _clip(block, budget)
        budget -= len(block)
        texts.append(block)

    children = []
    for i, text in enumerate(texts):
        if i:
            children.append(discord.ui.Separator(visible=False, spacing=discord.SeparatorSpacing.small))
        children.append(discord.ui.TextDisplay(text))

    view = discord.ui.LayoutView(timeout=None)
    if ping:
        view.add_item(discord.ui.TextDisplay(ping))
    view.add_item(discord.ui.Container(*children))
    return view


async def send_card(channel, view, mentions, thread_name):
    """Post a card: a normal message, or a new post (thread) when the channel is a forum.
    Returns (message, thread_or_None)."""
    if isinstance(channel, discord.ForumChannel):
        tags = []
        if channel.flags.require_tag and channel.available_tags:
            tags = [channel.available_tags[0]]  # the forum refuses posts without one
        created = await channel.create_thread(
            name=_clip(thread_name or "Update", 100),
            view=view,
            allowed_mentions=mentions,
            applied_tags=tags,
        )
        return created.message, created.thread
    return await channel.send(view=view, allowed_mentions=mentions), None


async def fetch_card(bot, channel, message_id, thread_id=None):
    """The posted card (inside its forum thread when there is one); None if gone."""
    try:
        if thread_id:
            thread = bot.get_channel(int(thread_id)) or await bot.fetch_channel(int(thread_id))
            if getattr(thread, "archived", False):
                await thread.edit(archived=False)  # archived threads cannot be edited
            return await thread.fetch_message(int(message_id))
        if isinstance(channel, discord.ForumChannel):
            return None
        return await channel.fetch_message(int(message_id))
    except (discord.NotFound, discord.Forbidden):
        return None


class StatusBoard:
    def __init__(self, bot):
        self.bot = bot
        self.handled = None  # id of the last request done (also in RESULT_KEY across restarts)
        self.guild_at = 0
        self.refresh_at = 0
        self.weao = None
        self.weao_at = 0
        # Script update posts from the website ride the same loop (update_post.py)
        self.updates = UpdatePoster(bot)

    def start(self):
        self.loop.start()

    @tasks.loop(seconds=3)
    async def loop(self):
        try:
            if time.time() - self.guild_at > 60:
                self.guild_at = time.time()
                await self.publish_guilds()
            await self.check_request()
            await self.updates.check()
            if time.time() - self.refresh_at > REFRESH_EVERY:
                self.refresh_at = time.time()
                await self.refresh_auto()
        except Exception as error:  # one bad round must not stop the loop
            print(f"[status board] {error}")

    @loop.before_loop
    async def before_loop(self):
        await self.bot.wait_until_ready()
        result = _load(await database.get_setting(RESULT_KEY))
        self.handled = result.get("id") if result else None

    async def publish_guilds(self):
        guilds = []
        for guild in self.bot.guilds:
            me = guild.me
            channels = []
            # Text channels and forums (a forum gets a new post per send). All of them are
            # listed: the report-channel link needs none of the bot's permissions; canSend
            # says which ones the bot can post to.
            for channel in [*guild.text_channels, *guild.forums]:
                perms = channel.permissions_for(me) if me else None
                channels.append({
                    "id": str(channel.id),
                    "name": channel.name,
                    "category": channel.category.name if channel.category else None,
                    "type": "forum" if isinstance(channel, discord.ForumChannel) else "text",
                    "canSend": bool(perms and perms.view_channel and perms.send_messages),
                })
            emojis = [{"name": e.name, "id": str(e.id), "animated": e.animated} for e in guild.emojis]
            # Roles the bot can hand out (community rewards): below its top role, not managed
            top = me.top_role.position if me else 0
            roles = [
                {"id": str(r.id), "name": r.name, "color": f"#{r.color.value:06x}" if r.color.value else None}
                for r in sorted(guild.roles, key=lambda r: -r.position)
                if not r.is_default() and not r.managed and r.position < top
            ]
            voice = [{"id": str(c.id), "name": c.name} for c in [*guild.voice_channels, *guild.stage_channels]]
            categories = [{"id": str(c.id), "name": c.name} for c in guild.categories]
            guilds.append({
                "id": str(guild.id), "name": guild.name, "channels": channels, "emojis": emojis,
                "roles": roles, "voice": voice, "categories": categories,
            })
        await database.set_setting(GUILD_KEY, json.dumps({"at": int(time.time() * 1000), "guilds": guilds}))

    async def exploits(self):
        """WEAO executor list, cached; the last good copy if WEAO is down."""
        if self.weao is None or time.time() - self.weao_at > WEAO_TTL:
            try:
                timeout = aiohttp.ClientTimeout(total=10)
                async with aiohttp.ClientSession(timeout=timeout, headers=WEAO_HEADERS) as session:
                    async with session.get(WEAO_URL) as response:
                        response.raise_for_status()
                        data = await response.json(content_type=None)
                if isinstance(data, list):
                    # executors only (wexecutor / aexecutor / ...), not externals (wexternal)
                    self.weao = [e for e in data if isinstance(e, dict) and str(e.get("extype") or "").endswith("executor")]
                    self.weao_at = time.time()
            except Exception as error:
                print(f"[status board] WEAO: {error}")
                self.weao_at = time.time() - WEAO_TTL + 30  # retry in 30 s
        return self.weao or []

    async def refresh_auto(self):
        """Edit the posted board when a WEAO executor dot changed."""
        config = _load(await database.get_setting(CONFIG_KEY))
        pointer = _load(await database.get_setting(MESSAGE_KEY))
        if not config or not pointer or str(pointer.get("channelId")) != str(config.get("channelId")):
            return
        if not auto_signature(config, []):  # no WEAO items on the board
            return
        exploits = await self.exploits()
        if not exploits or auto_signature(config, exploits) == pointer.get("auto"):
            return
        await self.post(False, edit_only=True)

    async def check_request(self):
        request = _load(await database.get_setting(REQUEST_KEY))
        if not request or not request.get("id") or request.get("id") == self.handled:
            return
        self.handled = request["id"]
        result = {"id": request["id"], "ok": False, "at": int(time.time() * 1000)}
        try:
            result.update(await self.post(request.get("action") == "send"))
            result["ok"] = True
        except Exception as error:
            result["error"] = str(error)
        await database.set_setting(RESULT_KEY, json.dumps(result))

    async def post(self, as_new, edit_only=False):
        config = _load(await database.get_setting(CONFIG_KEY))
        if not config:
            raise RuntimeError("No status board saved yet")
        try:
            channel_id = int(config.get("channelId") or 0)
        except (TypeError, ValueError):
            channel_id = 0
        if not channel_id:
            raise RuntimeError("Pick a channel first")
        channel = self.bot.get_channel(channel_id) or await self.bot.fetch_channel(channel_id)

        exploits = await self.exploits()
        view = build_view(config, getattr(channel, "guild", None), exploits)
        if view is None:
            raise RuntimeError("Nothing to post - add a title or a section")

        pointer = _load(await database.get_setting(MESSAGE_KEY)) or {}
        message = None
        if not as_new and str(pointer.get("channelId")) == str(channel_id) and pointer.get("messageId"):
            message = await fetch_card(self.bot, channel, pointer["messageId"], pointer.get("threadId"))

        if message is None and edit_only:
            return None

        mentions = discord.AllowedMentions(roles=True, users=True, everyone=False)
        if message and not message.flags.components_v2:
            # An old embed board cannot be turned into Components V2: replace it
            try:
                await message.delete()
            except discord.HTTPException:
                pass
            message = None
        thread_id = pointer.get("threadId") if message else None
        if message:
            await message.edit(view=view, allowed_mentions=mentions)
            edited = True
        else:
            title = str(config.get("title") or "").strip() or "Scripts Status"
            message, thread = await send_card(channel, view, mentions, title)
            thread_id = str(thread.id) if thread else None
            edited = False

        await database.set_setting(MESSAGE_KEY, json.dumps({
            "channelId": str(channel_id),
            "messageId": str(message.id),
            "threadId": thread_id,
            "auto": auto_signature(config, exploits),
        }))
        return {"channelId": str(channel_id), "messageId": str(message.id), "edited": edited, "url": message.jump_url}
