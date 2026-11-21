"""Script update announcement: one Components V2 card posted from the website.

Website (admin dashboard > Discord Control > Script Updates) saves the draft to the
`Setting` table and leaves a request; StatusBoard's loop (status_board.py) picks it up:

  discord_update          website -> bot   draft (channel, game, version, sections, image)
  discord_update_request  website -> bot   {"id", "at"}
  discord_update_result   bot -> website   {"id", "ok", "error", "url", "at"}

Card layout: "## {title}" + subtitle, divider, "## Changelog [version]", italic report
line, one "### section" with bullets per section, then the game image.
"""

import json
import re
import time

import discord

import database

CONFIG_KEY = "discord_update"
REQUEST_KEY = "discord_update_request"
RESULT_KEY = "discord_update_result"

TEXT_LIMIT = 4000
_INVISIBLE = re.compile("[​-‏⁠-⁤﻿­]")


def _load(text):
    try:
        value = json.loads(text) if text else None
        return value if isinstance(value, dict) else None
    except (TypeError, ValueError):
        return None


def _text(value):
    return _INVISIBLE.sub("", str(value or "")).strip()


def build_update_view(config):
    """Draft -> LayoutView (None when there is nothing to post)."""
    head = []
    title = _text(config.get("title"))
    if title:
        head.append(f"## {title}")
    subtitle = _text(config.get("subtitle"))
    if subtitle:
        head.append(subtitle)

    body = []
    version = _text(config.get("version"))
    changelog = _text(config.get("changelogTitle")) or "Changelog"
    body.append(f"## {changelog} [{version}]" if version else f"## {changelog}")
    report = _text(config.get("reportText"))
    report_channel = re.sub(r"\D", "", str(config.get("reportChannelId") or ""))
    if report:
        report = report.replace("{channel}", f"<#{report_channel}>" if report_channel else "")
        body.append(f"*{report.strip()}*")
    has_items = False
    for section in config.get("sections") or []:
        if not isinstance(section, dict):
            continue
        items = [_text(i) for i in section.get("items") or [] if _text(i)]
        section_title = _text(section.get("title"))
        if not items:
            continue
        has_items = True
        if section_title:
            body.append(f"### {section_title}")
        body.extend(f"- {item}" for item in items)
    if not (head or has_items):
        return None

    mention = _text(config.get("mention"))
    ping = f"||{mention}||" if mention else ""

    budget = TEXT_LIMIT - len(ping)
    head_text = "\n".join(head)[:budget]
    body_text = "\n".join(body)[: max(0, budget - len(head_text))]

    children = []
    if head_text:
        children.append(discord.ui.TextDisplay(head_text))
        children.append(discord.ui.Separator(visible=True, spacing=discord.SeparatorSpacing.large))
    if body_text:
        children.append(discord.ui.TextDisplay(body_text))
    image = str(config.get("imageUrl") or "").strip()
    if image.startswith("https://"):
        children.append(discord.ui.MediaGallery(discord.MediaGalleryItem(image)))

    view = discord.ui.LayoutView(timeout=None)
    if ping:
        view.add_item(discord.ui.TextDisplay(ping))
    view.add_item(discord.ui.Container(*children))
    return view


class UpdatePoster:
    """Called from StatusBoard's 3-second loop."""

    def __init__(self, bot):
        self.bot = bot
        self.handled = None
        self.ready = False

    async def check(self):
        if not self.ready:
            result = _load(await database.get_setting(RESULT_KEY))
            self.handled = result.get("id") if result else None
            self.ready = True
        request = _load(await database.get_setting(REQUEST_KEY))
        if not request or not request.get("id") or request.get("id") == self.handled:
            return
        self.handled = request["id"]
        result = {"id": request["id"], "ok": False, "at": int(time.time() * 1000)}
        try:
            result.update(await self.post())
            result["ok"] = True
        except Exception as error:
            result["error"] = str(error)
        await database.set_setting(RESULT_KEY, json.dumps(result))

    async def post(self):
        config = _load(await database.get_setting(CONFIG_KEY))
        if not config:
            raise RuntimeError("No update saved yet")
        try:
            channel_id = int(config.get("channelId") or 0)
        except (TypeError, ValueError):
            channel_id = 0
        if not channel_id:
            raise RuntimeError("Pick a channel first")
        channel = self.bot.get_channel(channel_id) or await self.bot.fetch_channel(channel_id)
        view = build_update_view(config)
        if view is None:
            raise RuntimeError("Nothing to post - add a title or changelog items")
        mention = _text(config.get("mention"))
        mentions = discord.AllowedMentions(roles=True, users=True, everyone="@everyone" in mention or "@here" in mention)
        # Forum: a new post named after the title (+ version)
        from status_board import send_card
        name = " ".join(x for x in (_text(config.get("title")), _text(config.get("version"))) if x) or "Update"
        message, thread = await send_card(channel, view, mentions, name)
        return {
            "channelId": str(channel_id),
            "messageId": str(message.id),
            "threadId": str(thread.id) if thread else None,
            "url": thread.jump_url if thread else message.jump_url,
        }
