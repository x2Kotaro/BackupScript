/**
 * Anime Adventures maps -> the Roblox image asset the hub draws each map with
 * (Hologram.Maps in AA.luau, `Image = ...`). Keyed by the slug of the map's
 * name, the same slug as /public/games/anime-adventures/map-<slug>.webp.
 *
 * A map that has no file in /public yet (a new map in the hub) is drawn from
 * this asset instead, through /api/kaitan/map-image/[slug]. Add a line here when
 * the hub gains a map; drop a webp in /public to serve it locally.
 */
export const AA_MAP_ASSETS: Record<string, string> = {
    "adventurer-town": "139726948966462", // Adventurer Town
    "alien-spaceship": "93195236891030", // Alien Spaceship
    "ant-kingdom": "86653111148183", // Ant Kingdom
    "cursed-festival": "90025370804868", // Cursed Festival
    "dungeon-throne": "82737170118563", // Dungeon Throne
    "fabled-kingdom": "75102944418920", // Fabled Kingdom
    "fiend-city": "76270166283135", // Fiend City
    "future-city": "79538928689175", // Future City
    "future-city-tyrant-s-invasion": "129825581589629", // Future City (Tyrant's Invasion)
    "haunted-academy": "96462832300899", // Haunted Academy
    "hellish-city": "87081554632284", // Hellish City
    "magic-hills": "102345914524932", // Magic Hills
    "magic-town": "102603153228883", // Magic Town
    "mountain-temple": "118123982167389", // Mountain Temple
    "navy-bay": "93271290101093", // Navy Bay
    "nightmare-train": "130254392569776", // Nightmare Train
    "otherwordly-plane": "86335325147428", // Otherwordly Plane
    "planet-greenie": "136177353822249", // Planet Greenie
    "puppet-island": "100207285408976", // Puppet Island
    "rain-village": "126204115709268", // Rain Village
    "ruined-city": "123100294111705", // Ruined City
    "sacred-planet": "109585162054267", // Sacred Planet
    "sand-village": "80200076841667", // Sand Village
    "shibuya-district": "127584300603773", // Shibuya District
    "sky-aircraft": "89793580589638", // Sky Aircraft
    "sky-island": "124188080702567", // Sky Island
    "snowy-kingdom": "101982815006453", // Snowy Kingdom
    "snowy-town": "89594124008013", // Snowy Town
    "space-center": "112725808044275", // Space Center
    "spirit-town": "86922675653719", // Spirit Town
    "spirit-world": "101715768885268", // Spirit World
    "storm-hideout": "126426247929812", // Storm Hideout
    "strange-town": "102722999832076", // Strange Town
    "virtual-dungeon": "105284244558764", // Virtual Dungeon
    "walled-city": "81547182581111", // Walled City
};
