/**
 * Community levels (admin dashboard > Discord Control > Community).
 *
 * The bot (ProjectV/community.py) does the XP and rewards; the website edits the
 * settings and reads the bot's tables. Shared through the `Setting` table:
 *   community_config    website -> bot   CommunityConfig
 *   community_request   website -> bot   { id, action: "update" | "send" }  the member panel
 *   community_result    bot -> website   { id, ok, error?, url?, at }
 * Bot tables read here: community_xp (one row per member), community_rewards (log).
 */

export const COMMUNITY_KEYS = {
    config: "community_config",
    request: "community_request",
    result: "community_result",
} as const;

export const REWARD_TYPES = ["role", "key", "credit"] as const;
export type RewardType = (typeof REWARD_TYPES)[number];

export interface CommunityReward {
    /** Level reward: the level. Weekly reward: the place (1-3). */
    level?: number;
    place?: number;
    type: RewardType;
    roleId?: string;
    /** Map name of a trial key; "*" = every map (Premier). */
    map?: string;
    days?: number;
    amount?: number;
    /** Trial key: skip members who already own that map for life. */
    skipIfOwned?: boolean;
}

export interface CommunityConfig {
    enabled: boolean;
    guildId: string;
    panelChannelId: string;
    announceChannelId: string;
    ignoredChannelIds: string[];
    xpMin: number;
    xpMax: number;
    cooldown: number;
    dailyCap: number;
    minLength: number;
    minAccountDays: number;
    minMemberDays: number;
    voiceXp: number;
    streakBonus: number;
    streakMax: number;
    levelUpMessages: boolean;
    /** Plain-text level-up line: {user} mention, {level}, {rewards} */
    levelUpTemplate: string;
    /** Added under the line when rewards were given and the template has no {rewards} */
    levelUpRewardsLine: string;
    levelUpPing: boolean;
    panelTitle: string;
    panelText: string;
    rewards: CommunityReward[];
    weeklyEnabled: boolean;
    weeklyRewards: CommunityReward[];
}

export const DEFAULT_COMMUNITY_CONFIG: CommunityConfig = {
    enabled: false,
    guildId: "",
    panelChannelId: "",
    announceChannelId: "",
    ignoredChannelIds: [],
    xpMin: 15,
    xpMax: 25,
    cooldown: 60,
    dailyCap: 1500,
    minLength: 5,
    minAccountDays: 7,
    minMemberDays: 3,
    voiceXp: 0,
    streakBonus: 10,
    streakMax: 50,
    levelUpMessages: true,
    levelUpTemplate: "ยินดีด้วย 🎉{user}, คุณพิมพ์แชทคุยจนเลเวลขึ้นเป็น {level}!",
    levelUpRewardsLine: "ได้รับรางวัล: {rewards}",
    levelUpPing: false,
    panelTitle: "Valkyrie Community",
    panelText: "Chat with the community to earn XP, level up and unlock rewards.",
    rewards: [
        { level: 5, type: "role" },
        { level: 10, type: "key", map: "*", days: 1, skipIfOwned: true },
        { level: 20, type: "role" },
        { level: 30, type: "key", map: "*", days: 3, skipIfOwned: true },
        { level: 50, type: "role" },
    ],
    weeklyEnabled: false,
    weeklyRewards: [
        { place: 1, type: "key", map: "*", days: 3, skipIfOwned: true },
        { place: 2, type: "key", map: "*", days: 2, skipIfOwned: true },
        { place: 3, type: "key", map: "*", days: 1, skipIfOwned: true },
    ],
};

const num = (value: unknown, fallback: number, min: number, max: number) => {
    const n = Math.round(Number(value));
    return Number.isFinite(n) ? Math.min(max, Math.max(min, n)) : fallback;
};
const str = (value: unknown, max: number) => (typeof value === "string" ? value : "").slice(0, max);
const digits = (value: unknown) => str(value, 32).replace(/\D/g, "");

function cleanReward(input: any, weekly: boolean): CommunityReward | null {
    if (!input || typeof input !== "object") return null;
    const type: RewardType = REWARD_TYPES.includes(input.type) ? input.type : "role";
    const reward: CommunityReward = { type };
    if (weekly) reward.place = num(input.place, 1, 1, 3);
    else reward.level = num(input.level, 1, 1, 500);
    if (type === "role") reward.roleId = digits(input.roleId);
    if (type === "key") {
        reward.map = str(input.map, 100) || "*";
        reward.days = num(input.days, 1, 1, 365);
        reward.skipIfOwned = input.skipIfOwned !== false;
    }
    if (type === "credit") reward.amount = Math.min(10000, Math.max(0, Math.round(Number(input.amount) * 100) / 100 || 0));
    return reward;
}

/** Untrusted JSON -> settings the bot can use. */
export function cleanCommunityConfig(input: any): CommunityConfig {
    const base = DEFAULT_COMMUNITY_CONFIG;
    if (!input || typeof input !== "object") return structuredClone(base);
    const xpMin = num(input.xpMin, base.xpMin, 0, 1000);
    return {
        enabled: input.enabled === true,
        guildId: digits(input.guildId),
        panelChannelId: digits(input.panelChannelId),
        announceChannelId: digits(input.announceChannelId),
        ignoredChannelIds: (Array.isArray(input.ignoredChannelIds) ? input.ignoredChannelIds : [])
            .map(digits).filter(Boolean).slice(0, 100),
        xpMin,
        xpMax: num(input.xpMax, base.xpMax, xpMin, 1000),
        cooldown: num(input.cooldown, base.cooldown, 0, 3600),
        dailyCap: num(input.dailyCap, base.dailyCap, 0, 1_000_000),
        minLength: num(input.minLength, base.minLength, 0, 200),
        minAccountDays: num(input.minAccountDays, base.minAccountDays, 0, 365),
        minMemberDays: num(input.minMemberDays, base.minMemberDays, 0, 365),
        voiceXp: num(input.voiceXp, base.voiceXp, 0, 1000),
        streakBonus: num(input.streakBonus, base.streakBonus, 0, 100),
        streakMax: num(input.streakMax, base.streakMax, 0, 500),
        levelUpMessages: input.levelUpMessages !== false,
        levelUpTemplate: str(input.levelUpTemplate, 500) || base.levelUpTemplate,
        levelUpRewardsLine: str(input.levelUpRewardsLine, 300),
        levelUpPing: input.levelUpPing === true,
        panelTitle: str(input.panelTitle, 200),
        panelText: str(input.panelText, 2000),
        rewards: (Array.isArray(input.rewards) ? input.rewards : [])
            .map((r: any) => cleanReward(r, false)).filter(Boolean).slice(0, 50) as CommunityReward[],
        weeklyEnabled: input.weeklyEnabled === true,
        weeklyRewards: (Array.isArray(input.weeklyRewards) ? input.weeklyRewards : [])
            .map((r: any) => cleanReward(r, true)).filter(Boolean).slice(0, 3) as CommunityReward[],
    };
}

/** XP from `level` to `level + 1` (same curve as the bot). */
export function needFor(level: number) {
    return 5 * level * level + 50 * level + 100;
}

export function levelFor(xp: number) {
    let level = 0;
    let rest = Math.max(0, Math.floor(xp));
    while (rest >= needFor(level)) {
        rest -= needFor(level);
        level += 1;
    }
    return { level, into: rest, need: needFor(level) };
}

/** Total XP at the start of `level`. */
export function xpForLevel(level: number) {
    let total = 0;
    for (let i = 0; i < level; i++) total += needFor(i);
    return total;
}

/** ISO week in Bangkok time, as the bot writes it ("2026-W42"). */
export function weekKey(date = new Date()) {
    const bkk = new Date(date.getTime() + 7 * 3600 * 1000);
    const d = new Date(Date.UTC(bkk.getUTCFullYear(), bkk.getUTCMonth(), bkk.getUTCDate()));
    const day = d.getUTCDay() || 7;
    d.setUTCDate(d.getUTCDate() + 4 - day);
    const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
    const week = Math.ceil(((d.getTime() - yearStart.getTime()) / 86400000 + 1) / 7);
    return `${d.getUTCFullYear()}-W${String(week).padStart(2, "0")}`;
}
