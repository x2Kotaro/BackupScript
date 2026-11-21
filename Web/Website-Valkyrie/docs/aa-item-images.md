# Anime Adventures item images

The item catalog was read through Dex from Anime Adventures, PlaceId 8304191830,
on 17 November 2026. Of 554 definitions, 527 are represented in the inventory
image map. The other 22 are auto-consumed emote unlocks and five are internal
mock definitions; the manifest retains those records without presenting them as
ordinary inventory items.

There are 525 item-specific images and two explicit skin-category fallbacks:
Petal (Academy), `nezuko_school_skin`, and Joyo (Santa),
`luffy_christmas_skin`. Their exact previews were not replicated to the client
and could not be recovered from the reference sources. They use the local shirt
icon with a question mark, never an unrelated skin or the unreplicated-model
mannequin. `fallback: true` identifies them in the manifest.

`unique_item` is a generic template whose actual game model is a mannequin; its
manifest note distinguishes it from failed skin previews. Unit-unlock items use
their corresponding unit portraits.

## Rendering and compatibility

- `lib/aa-item-images.ts` resolves by ID, then by display name for older Hub
  reports. Forty-character legacy name aliases remain supported.
- `lib/kaitan.ts` now preserves the `items` report section, including ID, count,
  category, rarity, and valid HTTPS fallback images. Previously that section was
  discarded during normalization.
- Local art is preferred in the inventory and item-detail views. All image URLs
  resolve under `public/games/anime-adventures`; the browser does not fetch
  third-party image hosts.
- `scripts/aa-item-images.json` records IDs, source information, model/icon
  metadata, internal entry classification, and explicit fallback status.

## Sources

- [Anime Adventures Wiki](https://anime-adventures.info/units): item images
  matched by static item ID.
- Live game: `GUIService.make_item_model`, cloned into a temporary ViewportFrame,
  or exact game icon assets read through EditableImage. Capture UI and temporary
  runtime data were removed afterward; inventory and original models were not
  changed.
- [Bloxodes skin catalog](https://bloxodes.com/wiki/anime-adventures/skins) and
  [Fandom Cosmetics](https://animeadventures.fandom.com/wiki/Cosmetics): exact skin
  showcases, including historical aliases. Fandom community content is available
  under CC BY-SA unless otherwise noted. Individual source URLs remain in the
  manifest.
- [Internet Archive](https://web.archive.org/): recovered Bulby (Festive) image.

Some skin images are screenshots of cosmetic showcases, and some historical
item images have limited resolution. Those are retained rather than inventing
new appearances.

## Verification

```sh
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON scripts/check-aa-item-images.mjs
node --test --disable-warning=MODULE_TYPELESS_PACKAGE_JSON tests/aa-item-images.test.mjs tests/aa-unit-images.test.mjs
```

The coverage check validates all 527 inventory definitions against the UI's
actual lookup, image decoding, dimensions, visible pixels, source records, and
fallback format. Live report extraction was also checked against 79 item kinds
in the connected player's inventory.
