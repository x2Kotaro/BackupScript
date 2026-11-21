/**
 * Discord script status board (admin dashboard > Discord Status).
 *
 * The website never talks to the bot directly: both share the `Setting` table.
 *   discord_status          website -> bot   board config (this file's StatusConfig)
 *   discord_status_request  website -> bot   { id, action: "send" | "update" }
 *   discord_status_result   bot -> website   { id, ok, error?, channelId, messageId, url, edited, at }
 *   discord_status_guild    bot -> website   { at, guilds: [{ id, name, channels, emojis }] }
 * The bot (ProjectV/status_board.py) checks for a new request every 3 seconds, posts or
 * edits the message (a Components V2 card without the embed colour stripe), and refreshes the channel/emoji list every minute.
 *
 * Items with status "auto" are executors whose dot comes from the WEAO API (weao.xyz),
 * matched by name; the bot re-checks WEAO every 5 minutes and edits the board on a change.
 */

export const STATUS_KEYS = {
    config: "discord_status",
    request: "discord_status_request",
    result: "discord_status_result",
    guild: "discord_status_guild",
} as const;

export const ITEM_STATUSES = ["auto", "working", "broken", "updating", "soon", "info"] as const;
export type ItemStatus = (typeof ITEM_STATUSES)[number];
export type DotStatus = Exclude<ItemStatus, "auto">;

export const WEAO_URL = "https://weao.xyz/api/status/exploits";
export const WEAO_HEADERS = { "User-Agent": "WEAO-3PService" }; // WEAO rejects requests without it

export interface WeaoExploit {
    title: string;
    platform: string;
    version: string;
    updateStatus: boolean;
}

/** 'Volt <:volt:123>' -> 'volt' (custom emojis and spacing ignored), same as the bot. */
export function executorKey(name: string) {
    return name.replace(/<a?:\w+:\d+>/g, "").replace(/\s+/g, " ").trim().toLowerCase();
}

/** "auto" -> working / updating from WEAO (info when WEAO does not list the name). */
export function resolveStatus(item: StatusItem, exploits: WeaoExploit[]): DotStatus {
    if (item.status !== "auto") return item.status;
    const key = executorKey(item.name);
    const found = exploits.filter((e) => executorKey(e.title) === key);
    if (found.length === 0) return "info";
    return found.some((e) => e.updateStatus) ? "working" : "updating";
}

export interface StatusItem {
    name: string;
    status: ItemStatus;
}

export interface StatusSection {
    title: string;
    items: StatusItem[];
}

export interface StatusConfig {
    guildId: string;
    channelId: string;
    mention: string;
    title: string;
    showLegend: boolean;
    legend: { working: string; broken: string; updating: string };
    sections: StatusSection[];
    footer: string;
}

export const DEFAULT_STATUS_CONFIG: StatusConfig = {
    guildId: "",
    channelId: "",
    mention: "",
    title: "สถานะของสคริปต์ - Scripts Status",
    showLegend: true,
    legend: {
        working: "ทำงานได้ตามปกติ - Working",
        broken: "ไม่สามารถใช้งานได้หรือเลิกอัพเดท",
        updating: "กำลังแก้อัพเดท - Updating",
    },
    sections: [
        {
            title: "Executor - ที่แนะนำจากทางค่าย",
            items: [
                { name: "Volt", status: "auto" },
                { name: "Wave", status: "auto" },
                { name: "Potassium", status: "auto" },
            ],
        },
        {
            title: "Executor - ใช้ไม่ได้เลย",
            items: [
                { name: "Real", status: "broken" },
                { name: "Xeno", status: "broken" },
                { name: "Solara", status: "broken" },
            ],
        },
        {
            title: "Scripts",
            items: [
                { name: "Haze Seas", status: "working" },
                { name: "Steal An Egg", status: "broken" },
                { name: "Grow a Chicken Fighter", status: "working" },
                { name: "Project Slayer 2", status: "working" },
                { name: "Loot To Forge", status: "working" },
                { name: "Anime Zero", status: "working" },
            ],
        },
    ],
    footer: "SOON",
};

// Zero-width characters come along when text is pasted and shift the line in Discord
const INVISIBLE = /[\u200b-\u200f\u2060-\u2064\ufeff\u00ad]/g;
const str = (value: unknown, max: number) => (typeof value === "string" ? value.replace(INVISIBLE, "") : "").slice(0, max);

/** Untrusted JSON -> a config the bot can always post (the bot clips text at Discord's 4000). */
export function cleanStatusConfig(input: any): StatusConfig {
    const base = DEFAULT_STATUS_CONFIG;
    if (!input || typeof input !== "object") return structuredClone(base);
    const sections: StatusSection[] = (Array.isArray(input.sections) ? input.sections : [])
        .slice(0, 15)
        .map((section: any) => ({
            title: str(section?.title, 256),
            items: (Array.isArray(section?.items) ? section.items : []).slice(0, 40).map((item: any) => ({
                name: str(item?.name, 200),
                status: ITEM_STATUSES.includes(item?.status) ? item.status : "working",
            })),
        }));
    return {
        guildId: str(input.guildId, 32).replace(/\D/g, ""),
        channelId: str(input.channelId, 32).replace(/\D/g, ""),
        mention: str(input.mention, 500),
        title: str(input.title, 256),
        showLegend: input.showLegend !== false,
        legend: {
            working: str(input.legend?.working, 200),
            broken: str(input.legend?.broken, 200),
            updating: str(input.legend?.updating, 200),
        },
        sections,
        footer: str(input.footer, 1000),
    };
}

export function parseJson<T>(text: string | null | undefined): T | null {
    if (!text) return null;
    try {
        return JSON.parse(text) as T;
    } catch {
        return null;
    }
}
