# Anime Adventures unit portraits

The catalog was read from the connected Anime Adventures client through Dex on
17 November 2026 (PlaceId 8304191830). It contains 569 inventory unit IDs and
7 internal summon or evolution-placeholder IDs. Every inventory ID has a local
portrait, including the eight IDs whose display names collide.

`scripts/aa-unit-images.json` records the unit ID, display name, rarity, live
`character_model`, public filename, and source. Portraits are served from
`public/games/anime-adventures`; the browser does not depend on third-party
image servers. Existing name-based paths remain available for older Hub reports.
New reports carry IDs through recent drops, inventory, and team snapshots.

Run the coverage and image-decoding check from the website directory:

```sh
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON scripts/check-aa-unit-images.mjs
node --test --disable-warning=MODULE_TYPELESS_PACKAGE_JSON tests/aa-unit-images.test.mjs
```

The check verifies the same URL lookup used by the UI, both name and ID paths,
WebP decoding, dimensions, visible pixels, and recorded sources.

## Sources

- [Anime Adventures Wiki](https://anime-adventures.info/units): current portraits
  matched by Roblox unit ID.
- [Anime Adventures Fandom](https://animeadventures.fandom.com/wiki/Unit_List):
  historical aliases and portraits, with original uploads preserved by
  [Internet Archive](https://web.archive.org/). Fandom community content is
  available under CC BY-SA unless otherwise noted; the manifest retains the
  individual image and archive URLs.
- [Game.Guide](https://www.game.guide/anime-adventures/units): additional portraits.
- [U7BUY's Update 21 unit guide](https://www.u7buy.com/blog/anime-adventures-update-21-new-units/):
  Troy Flame icon.
- [perso's Mahoraga showcase](https://www.youtube.com/watch?v=cv900oZ9yO8):
  Holy Warlord crop, used only for the internal summon.
- Live game: temporary ViewportFrame snapshots of cloned models through Dex.
  Original game models and player inventory were not changed. Export UI and
  temporary runtime data were removed after capture.

Some legacy portraits are low-resolution historical images. Roblox's current
censored/ghost unit appearances remain censored where the source provides that
appearance. Existing local art with no known upstream URL is identified as such.

## Internal entries

Holy Warlord, Storm Ark, Abyssal Eel, and Iron Sentinel Drone have zero placement
cost and `_hide_upgrade_on_spawn=true`; they are spawned entities, not inventory
units. Elize (Random Equip), Chance (Random Blessing), and the `???` evolution
placeholder are also internal choices. Available portraits for these entries are
retained separately. Abyssal Eel and Iron Sentinel Drone have no portrait URL:
they cannot occur in inventory, team, or unit-drop tiles, and the field rows do
not render portraits. They are not counted as inventory coverage.
