'use client';

/**
 * Admin > Discord Control > Community: settings for the bot's chat levels
 * (ProjectV/community.py) - XP rules, level / weekly rewards, the member panel,
 * the member list, and the reward log with approval of credit rewards.
 */

import React from 'react';
import { Ban, CheckCircle, ExternalLink, Plus, RefreshCw, Search, Send, Trash2, Undo2, XCircle } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useToast } from '@/components/Toast';
import {
    DEFAULT_COMMUNITY_CONFIG,
    REWARD_TYPES,
    xpForLevel,
    type CommunityConfig,
    type CommunityReward,
    type RewardType,
} from '@/lib/community';

interface GuildInfo {
    id: string;
    name: string;
    channels: { id: string; name: string; category: string | null; type?: 'text' | 'forum'; canSend?: boolean }[];
    roles?: { id: string; name: string; color: string | null }[];
    voice?: { id: string; name: string }[];
    categories?: { id: string; name: string }[];
}
interface Stats { ready: boolean; members: number; activeThisWeek: number; pendingCredit: number }
interface BotResult { id: string; ok: boolean; error?: string; url?: string; edited?: boolean; at: number }
interface Member {
    discordId: string; name: string; xp: number; level: number; messages: number;
    voiceMinutes: number; weeklyXp: number; streak: number; banned: boolean;
}
interface RewardRow {
    id: number; discordId: string; websiteName: string | null; kind: string; level: number; week: string;
    type: string; detail: string; key: string | null; amount: number | null; status: string; error: string | null; createdAt: string;
}

const TEXT = {
    en: {
        title: 'Community',
        subtitle: 'Members earn XP by chatting, level up and unlock rewards. The bot does the counting.',
        tabs: { settings: 'Settings', rewards: 'Rewards', members: 'Members', log: 'Reward log' },
        save: 'Save',
        saved: 'Saved',
        notReady: 'The bot has not created the community tables yet - restart the bot once.',
        stats: { members: 'Members with XP', active: 'Active this week', pending: 'Credit waiting' },
        enabled: 'Community levels on',
        server: 'Server',
        panelChannel: 'Panel channel',
        announceChannel: 'Level-up / weekly announcements',
        none: 'None',
        pick: 'Pick',
        panelTitle: 'Panel title',
        panelText: 'Panel text',
        panelUpdate: 'Save & update panel',
        panelSend: 'Save & post new panel',
        waiting: 'Waiting for the bot...',
        posted: 'Panel posted',
        updated: 'Panel updated',
        failed: 'Bot error',
        timeout: 'The bot did not answer - is it running?',
        open: 'Open',
        xpRules: 'XP rules',
        xpMin: 'XP per message (min)',
        xpMax: 'XP per message (max)',
        cooldown: 'Cooldown (seconds)',
        dailyCap: 'Daily XP cap (0 = none)',
        minLength: 'Min letters per message',
        voiceXp: 'Voice XP per minute (0 = off)',
        streakBonus: 'Streak bonus % per day',
        streakMax: 'Streak bonus max %',
        minAccountDays: 'Rewards: account age (days)',
        minMemberDays: 'Rewards: in server (days)',
        levelUpMessages: 'Announce level-ups',
        levelUpTemplate: 'Level-up message ({user} = mention, {level}, {rewards})',
        levelUpRewardsLine: 'Rewards line (added when rewards were given)',
        levelUpPing: 'Notify the member (ping)',
        preview: 'Preview',
        ignored: 'Channels / categories that earn no XP',
        addIgnored: 'Add channel or category',
        curve: 'Level curve (at the average XP per message)',
        curveLine: 'Level {level}: {xp} XP - about {hours} h of active chat',
        levelRewards: 'Level rewards',
        weeklyRewards: 'Weekly top 3 (sent when a new week starts, Monday 00:00 Bangkok)',
        weeklyEnabled: 'Weekly rewards on',
        addReward: 'Add reward',
        level: 'Level',
        place: 'Place',
        type: 'Type',
        types: { role: 'Role', key: 'Trial key', credit: 'Website credit' },
        role: 'Role',
        map: 'Map',
        allMaps: 'All maps (Premier)',
        days: 'Days',
        amount: 'THB',
        skipIfOwned: 'Skip if they own it for life',
        creditNote: 'Credit rewards wait in the Reward log until an admin approves them.',
        allTime: 'All time',
        thisWeek: 'This week',
        search: 'Search name or Discord ID',
        cols: { rank: '#', member: 'Member', level: 'Level', xp: 'XP', week: 'Week', msgs: 'Msgs', voice: 'Voice', streak: 'Streak' },
        addXp: 'Add XP (negative to remove):',
        setXp: 'Set total XP to:',
        resetConfirm: 'Reset all XP of this member?',
        add: '+XP',
        set: 'Set',
        reset: 'Reset',
        ban: 'Exclude',
        unban: 'Include',
        empty: 'Nothing here yet.',
        pendingOnly: 'Pending only',
        approve: 'Approve',
        reject: 'Reject',
        approveConfirm: 'Add {amount} THB to this member\'s website balance?',
        statuses: { done: 'Given', approved: 'Approved', pending: 'Waiting', skipped: 'Skipped (owned)', failed: 'Failed', rejected: 'Rejected' } as Record<string, string>,
    },
    th: {
        title: 'Community',
        subtitle: 'สมาชิกคุยแล้วได้ XP เลเวลอัป และปลดล็อกรางวัล บอทเป็นตัวนับให้',
        tabs: { settings: 'ตั้งค่า', rewards: 'รางวัล', members: 'สมาชิก', log: 'ประวัติรางวัล' },
        save: 'บันทึก',
        saved: 'บันทึกแล้ว',
        notReady: 'บอทยังไม่ได้สร้างตารางของระบบนี้ - รีสตาร์ทบอทหนึ่งครั้ง',
        stats: { members: 'สมาชิกที่มี XP', active: 'คุยสัปดาห์นี้', pending: 'เครดิตรออนุมัติ' },
        enabled: 'เปิดระบบเลเวล',
        server: 'เซิร์ฟเวอร์',
        panelChannel: 'ห้องของแผง',
        announceChannel: 'ห้องประกาศเลเวลอัป / รายสัปดาห์',
        none: 'ไม่มี',
        pick: 'เลือก',
        panelTitle: 'หัวข้อแผง',
        panelText: 'ข้อความในแผง',
        panelUpdate: 'บันทึกและอัปเดตแผง',
        panelSend: 'บันทึกและส่งแผงใหม่',
        waiting: 'รอบอท...',
        posted: 'ส่งแผงแล้ว',
        updated: 'อัปเดตแผงแล้ว',
        failed: 'บอทแจ้งข้อผิดพลาด',
        timeout: 'บอทไม่ตอบ - เปิดบอทอยู่ไหม',
        open: 'เปิด',
        xpRules: 'กติกา XP',
        xpMin: 'XP ต่อข้อความ (ต่ำสุด)',
        xpMax: 'XP ต่อข้อความ (สูงสุด)',
        cooldown: 'คูลดาวน์ (วินาที)',
        dailyCap: 'XP สูงสุดต่อวัน (0 = ไม่จำกัด)',
        minLength: 'ตัวอักษรขั้นต่ำต่อข้อความ',
        voiceXp: 'XP ห้องเสียงต่อนาที (0 = ปิด)',
        streakBonus: 'โบนัส streak % ต่อวัน',
        streakMax: 'โบนัส streak สูงสุด %',
        minAccountDays: 'รับรางวัล: อายุบัญชี (วัน)',
        minMemberDays: 'รับรางวัล: อยู่ในเซิร์ฟ (วัน)',
        levelUpMessages: 'ประกาศเลเวลอัป',
        levelUpTemplate: 'ข้อความเลเวลอัป ({user} = แท็กชื่อ, {level} = เลเวล, {rewards} = รางวัล)',
        levelUpRewardsLine: 'บรรทัดรางวัล (ต่อท้ายเมื่อได้รางวัล)',
        levelUpPing: 'แจ้งเตือนคนนั้น (ping)',
        preview: 'ตัวอย่าง',
        ignored: 'ห้อง / หมวดที่ไม่ได้ XP',
        addIgnored: 'เพิ่มห้องหรือหมวด',
        curve: 'ความยากของเลเวล (คิดจาก XP เฉลี่ยต่อข้อความ)',
        curveLine: 'เลเวล {level}: {xp} XP - คุยจริงประมาณ {hours} ชม.',
        levelRewards: 'รางวัลตามเลเวล',
        weeklyRewards: 'รางวัล top 3 รายสัปดาห์ (แจกเมื่อขึ้นสัปดาห์ใหม่ วันจันทร์ 00:00 เวลาไทย)',
        weeklyEnabled: 'เปิดรางวัลรายสัปดาห์',
        addReward: 'เพิ่มรางวัล',
        level: 'เลเวล',
        place: 'อันดับ',
        type: 'ประเภท',
        types: { role: 'ยศ', key: 'คีย์ทดลอง', credit: 'เครดิตเว็บ' },
        role: 'ยศ',
        map: 'แมพ',
        allMaps: 'ทุกแมพ (Premier)',
        days: 'วัน',
        amount: 'บาท',
        skipIfOwned: 'ข้ามถ้ามีแบบถาวรอยู่แล้ว',
        creditNote: 'รางวัลเครดิตจะรออยู่ในประวัติรางวัลจนกว่าแอดมินจะอนุมัติ',
        allTime: 'ตลอดกาล',
        thisWeek: 'สัปดาห์นี้',
        search: 'ค้นหาชื่อหรือ Discord ID',
        cols: { rank: '#', member: 'สมาชิก', level: 'เลเวล', xp: 'XP', week: 'สัปดาห์', msgs: 'ข้อความ', voice: 'เสียง', streak: 'Streak' },
        addXp: 'เพิ่ม XP (ติดลบ = ลด):',
        setXp: 'ตั้ง XP ทั้งหมดเป็น:',
        resetConfirm: 'รีเซ็ต XP ทั้งหมดของคนนี้?',
        add: '+XP',
        set: 'ตั้ง',
        reset: 'รีเซ็ต',
        ban: 'ตัดออก',
        unban: 'คืนสิทธิ์',
        empty: 'ยังไม่มีข้อมูล',
        pendingOnly: 'เฉพาะรออนุมัติ',
        approve: 'อนุมัติ',
        reject: 'ปฏิเสธ',
        approveConfirm: 'เพิ่ม {amount} บาท เข้ายอดเงินเว็บของคนนี้?',
        statuses: { done: 'ให้แล้ว', approved: 'อนุมัติแล้ว', pending: 'รออนุมัติ', skipped: 'ข้าม (มีแล้ว)', failed: 'ไม่สำเร็จ', rejected: 'ปฏิเสธ' } as Record<string, string>,
    },
};

const inputClass =
    'w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]';
const labelClass = 'block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5';
const cardClass = 'rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5';
const smallBtn = 'px-2 py-1 rounded-md border border-[var(--border-color)] text-xs text-[var(--text-secondary)] hover:text-[var(--text-primary)] disabled:opacity-50';

type Tab = 'settings' | 'rewards' | 'members' | 'log';

export default function CommunityPanel({ language }: { language: 'en' | 'th' }) {
    const t = TEXT[language] || TEXT.en;
    const { pushToast } = useToast();
    const [tab, setTab] = React.useState<Tab>('settings');
    const [config, setConfig] = React.useState<CommunityConfig>(DEFAULT_COMMUNITY_CONFIG);
    const [guilds, setGuilds] = React.useState<GuildInfo[]>([]);
    const [maps, setMaps] = React.useState<string[]>([]);
    const [stats, setStats] = React.useState<Stats | null>(null);
    const [result, setResult] = React.useState<BotResult | null>(null);
    const [busy, setBusy] = React.useState(false);
    const [waitingFor, setWaitingFor] = React.useState<string | null>(null);

    const load = React.useCallback(async (keepConfig = false) => {
        const res = await fetch('/api/admin/community', { cache: 'no-store' });
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || 'Load failed');
        if (!keepConfig) setConfig(data.config);
        setGuilds(data.guild?.guilds || []);
        setMaps(data.maps || []);
        setStats(data.stats || null);
        setResult(data.result || null);
        return data as { result: BotResult | null };
    }, []);

    // First load only: a later re-run would replace unsaved edits with the saved copy
    const loadedRef = React.useRef(false);
    React.useEffect(() => {
        if (loadedRef.current) return;
        loadedRef.current = true;
        load().catch((e) => pushToast(String(e.message || e), 'error'));
    }, [load, pushToast]);

    React.useEffect(() => {
        if (!waitingFor) return;
        let stopped = false;
        const started = Date.now();
        const tick = async () => {
            if (stopped) return;
            try {
                const data = await load(true);
                if (data.result?.id === waitingFor) {
                    setWaitingFor(null);
                    if (data.result.ok) pushToast(data.result.edited ? t.updated : t.posted, 'success');
                    else pushToast(`${t.failed}: ${data.result.error || '?'}`, 'error');
                    return;
                }
            } catch { /* keep polling */ }
            if (Date.now() - started > 30000) {
                setWaitingFor(null);
                pushToast(t.timeout, 'error');
                return;
            }
            setTimeout(tick, 2000);
        };
        const timer = setTimeout(tick, 1500);
        return () => { stopped = true; clearTimeout(timer); };
    }, [waitingFor, load, pushToast, t]);

    const guild = guilds.find((g) => g.id === config.guildId) || (config.guildId ? undefined : guilds[0]);
    const update = (patch: Partial<CommunityConfig>) => setConfig((c) => ({ ...c, ...patch }));

    const save = async () => {
        const res = await fetch('/api/admin/community', {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ config: { ...config, guildId: config.guildId || guild?.id || '' } }),
        });
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || 'Save failed');
        setConfig(data.config);
    };

    const run = async (action: 'save' | 'update' | 'send') => {
        setBusy(true);
        try {
            await save();
            if (action === 'save') {
                pushToast(t.saved, 'success');
                return;
            }
            const res = await fetch('/api/admin/community', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ action }),
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Request failed');
            setWaitingFor(data.request.id);
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        } finally {
            setBusy(false);
        }
    };

    const channels = guild?.channels || [];
    const sendable = channels.filter((c) => c.canSend !== false);
    const channelLabel = (c: { name: string; type?: string; category?: string | null }) =>
        `${c.type === 'forum' ? '' : '#'}${c.name}${c.category ? `  ·  ${c.category}` : ''}`;
    const panelOptions = sendable.map((c) => ({ value: c.id, label: channelLabel(c), searchText: c.name }));
    const announceOptions = [
        { value: '', label: t.none, searchText: t.none },
        ...sendable.filter((c) => c.type !== 'forum').map((c) => ({ value: c.id, label: channelLabel(c), searchText: c.name })),
    ];
    const ignorable = [
        ...channels.map((c) => ({ id: c.id, label: channelLabel(c) })),
        ...(guild?.voice || []).map((c) => ({ id: c.id, label: `voice: ${c.name}` })),
        ...(guild?.categories || []).map((c) => ({ id: c.id, label: `[${c.name}]` })),
    ];
    const ignorableLabel = (id: string) => ignorable.find((c) => c.id === id)?.label || id;
    const roleOptions = (guild?.roles || []).map((r) => ({ value: r.id, label: r.name, searchText: r.name }));
    const mapOptions = [{ value: '*', label: t.allMaps, searchText: 'premier all' }, ...maps.map((m) => ({ value: m, label: m, searchText: m }))];

    const numberField = (key: keyof CommunityConfig, label: string) => (
        <div key={key}>
            <label className={labelClass}>{label}</label>
            <input
                type="number"
                value={String(config[key] as number)}
                onChange={(e) => update({ [key]: Number(e.target.value) } as Partial<CommunityConfig>)}
                className={inputClass}
            />
        </div>
    );

    const avgXp = (config.xpMin + config.xpMax) / 2 || 1;
    const perHour = avgXp * (3600 / Math.max(config.cooldown, 1));
    const disabled = busy || !!waitingFor;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.subtitle}</p>
                </div>
                <button disabled={disabled} onClick={() => run('save')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                    <CheckCircle className="w-4 h-4" />{t.save}
                </button>
            </div>

            {stats && !stats.ready && <div className="rounded-lg border border-amber-500/40 bg-amber-500/10 p-3 text-sm text-amber-300">{t.notReady}</div>}
            {stats?.ready && (
                <div className="grid grid-cols-3 gap-4">
                    {[[t.stats.members, stats.members], [t.stats.active, stats.activeThisWeek], [t.stats.pending, stats.pendingCredit]].map(([label, value]) => (
                        <div key={String(label)} className={cardClass}>
                            <div className="text-xs text-[var(--text-secondary)]">{label}</div>
                            <div className="text-2xl font-semibold text-[var(--text-primary)] mt-1">{Number(value).toLocaleString()}</div>
                        </div>
                    ))}
                </div>
            )}

            <div className="flex flex-wrap gap-2">
                {(Object.keys(t.tabs) as Tab[]).map((key) => (
                    <button
                        key={key}
                        onClick={() => setTab(key)}
                        className={`px-4 py-2 rounded-lg text-sm border transition-colors ${tab === key
                            ? 'border-[var(--bo-accent)] bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)]'
                            : 'border-[var(--border-color)] text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                    >
                        {t.tabs[key]}
                    </button>
                ))}
            </div>

            {tab === 'settings' && (
                <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
                    <div className={`${cardClass} space-y-4`}>
                        <label className="flex items-center gap-2 text-sm font-semibold text-[var(--text-primary)] cursor-pointer">
                            <input type="checkbox" checked={config.enabled} onChange={(e) => update({ enabled: e.target.checked })} />
                            {t.enabled}
                        </label>
                        {guilds.length > 0 && (
                            <div>
                                <label className={labelClass}>{t.server}</label>
                                <Dropdown
                                    fullWidth
                                    options={guilds.map((g) => ({ value: g.id, label: g.name }))}
                                    value={guild?.id}
                                    placeholder={t.pick}
                                    onChange={(v) => update({ guildId: v, panelChannelId: '', announceChannelId: '', ignoredChannelIds: [] })}
                                />
                            </div>
                        )}
                        <div>
                            <label className={labelClass}>{t.panelChannel}</label>
                            <Dropdown fullWidth options={panelOptions} value={config.panelChannelId || undefined} placeholder={t.pick} onChange={(v) => update({ panelChannelId: v })} />
                        </div>
                        <div>
                            <label className={labelClass}>{t.announceChannel}</label>
                            <Dropdown fullWidth options={announceOptions} value={config.announceChannelId} onChange={(v) => update({ announceChannelId: v })} />
                        </div>
                        <div>
                            <label className={labelClass}>{t.panelTitle}</label>
                            <input value={config.panelTitle} onChange={(e) => update({ panelTitle: e.target.value })} className={inputClass} />
                        </div>
                        <div>
                            <label className={labelClass}>{t.panelText}</label>
                            <textarea rows={3} value={config.panelText} onChange={(e) => update({ panelText: e.target.value })} className={inputClass} />
                        </div>
                        <div className="flex flex-wrap gap-2">
                            <button disabled={disabled} onClick={() => run('update')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                                <RefreshCw className={`w-4 h-4 ${waitingFor ? 'animate-spin' : ''}`} />{waitingFor ? t.waiting : t.panelUpdate}
                            </button>
                            <button disabled={disabled} onClick={() => run('send')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                                <Send className="w-4 h-4" />{t.panelSend}
                            </button>
                        </div>
                        {result && (
                            <div className="text-xs text-[var(--text-secondary)] flex items-center gap-2 flex-wrap">
                                {result.ok ? <CheckCircle className="w-4 h-4 text-[#23afdc]" /> : <XCircle className="w-4 h-4 text-red-400" />}
                                <span>{result.ok ? (result.edited ? t.updated : t.posted) : `${t.failed}: ${result.error}`} · {new Date(result.at).toLocaleString()}</span>
                                {result.ok && result.url && (
                                    <a href={result.url} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 text-[var(--text-primary)] underline">
                                        <ExternalLink className="w-3 h-3" />{t.open}
                                    </a>
                                )}
                            </div>
                        )}
                    </div>

                    <div className="space-y-6">
                        <div className={cardClass}>
                            <span className="block text-sm font-semibold text-[var(--text-primary)] mb-4">{t.xpRules}</span>
                            <div className="grid grid-cols-2 gap-4">
                                {numberField('xpMin', t.xpMin)}
                                {numberField('xpMax', t.xpMax)}
                                {numberField('cooldown', t.cooldown)}
                                {numberField('dailyCap', t.dailyCap)}
                                {numberField('minLength', t.minLength)}
                                {numberField('voiceXp', t.voiceXp)}
                                {numberField('streakBonus', t.streakBonus)}
                                {numberField('streakMax', t.streakMax)}
                                {numberField('minAccountDays', t.minAccountDays)}
                                {numberField('minMemberDays', t.minMemberDays)}
                            </div>
                        </div>

                        <div className={`${cardClass} space-y-4`}>
                            <label className="flex items-center gap-2 text-sm font-semibold text-[var(--text-primary)] cursor-pointer">
                                <input type="checkbox" checked={config.levelUpMessages} onChange={(e) => update({ levelUpMessages: e.target.checked })} />
                                {t.levelUpMessages}
                            </label>
                            <div>
                                <label className={labelClass}>{t.levelUpTemplate}</label>
                                <input value={config.levelUpTemplate} onChange={(e) => update({ levelUpTemplate: e.target.value })} className={inputClass} />
                            </div>
                            <div>
                                <label className={labelClass}>{t.levelUpRewardsLine}</label>
                                <input value={config.levelUpRewardsLine} onChange={(e) => update({ levelUpRewardsLine: e.target.value })} className={inputClass} />
                            </div>
                            <label className="flex items-center gap-2 text-sm text-[var(--text-primary)] cursor-pointer">
                                <input type="checkbox" checked={config.levelUpPing} onChange={(e) => update({ levelUpPing: e.target.checked })} />
                                {t.levelUpPing}
                            </label>
                            <div>
                                <label className={labelClass}>{t.preview}</label>
                                <div className="rounded-lg bg-[#313338] p-3 text-sm text-[#dbdee1] whitespace-pre-wrap">
                                    {(() => {
                                        const rewards = language === 'th' ? 'ยศ Active, คีย์ทดลอง 1 วัน (ทุกแมพ)' : 'Role Active, 1-day trial key (All maps)';
                                        const template = config.levelUpTemplate || '';
                                        let text = template.replace('{level}', '10').replace('{rewards}', rewards);
                                        if (config.levelUpRewardsLine && !template.includes('{rewards}')) text += '\n' + config.levelUpRewardsLine.replace('{rewards}', rewards);
                                        const [before, ...after] = text.split('{user}');
                                        return (
                                            <>
                                                {before}
                                                {after.length > 0 && <span className="rounded px-0.5 bg-[#5865f24d] text-[#c9cdfb]">@Six_Seven</span>}
                                                {after.join('@Six_Seven')}
                                            </>
                                        );
                                    })()}
                                </div>
                            </div>
                        </div>

                        <div className={cardClass}>
                            <label className={labelClass}>{t.ignored}</label>
                            <div className="flex flex-wrap gap-2 mb-3">
                                {config.ignoredChannelIds.map((id) => (
                                    <span key={id} className="inline-flex items-center gap-1 rounded-md border border-[var(--border-color)] px-2 py-1 text-xs text-[var(--text-secondary)]">
                                        {ignorableLabel(id)}
                                        <button onClick={() => update({ ignoredChannelIds: config.ignoredChannelIds.filter((x) => x !== id) })} className="hover:text-red-400">
                                            <XCircle className="w-3 h-3" />
                                        </button>
                                    </span>
                                ))}
                            </div>
                            <Dropdown
                                fullWidth
                                size="sm"
                                options={ignorable.filter((c) => !config.ignoredChannelIds.includes(c.id)).map((c) => ({ value: c.id, label: c.label, searchText: c.label }))}
                                value={undefined}
                                placeholder={t.addIgnored}
                                onChange={(v) => update({ ignoredChannelIds: [...config.ignoredChannelIds, v] })}
                            />
                        </div>

                        <div className={cardClass}>
                            <span className="block text-sm font-semibold text-[var(--text-primary)] mb-2">{t.curve}</span>
                            <div className="text-xs text-[var(--text-secondary)] space-y-1">
                                {[5, 10, 20, 30, 50].map((level) => (
                                    <div key={level}>
                                        {t.curveLine
                                            .replace('{level}', String(level))
                                            .replace('{xp}', xpForLevel(level).toLocaleString())
                                            .replace('{hours}', (xpForLevel(level) / perHour).toFixed(1))}
                                    </div>
                                ))}
                            </div>
                        </div>
                    </div>
                </div>
            )}

            {tab === 'rewards' && (
                <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
                    <RewardList
                        t={t}
                        title={t.levelRewards}
                        weekly={false}
                        rewards={config.rewards}
                        onChange={(rewards) => update({ rewards })}
                        roleOptions={roleOptions}
                        mapOptions={mapOptions}
                    />
                    <div className="space-y-4">
                        <label className="flex items-center gap-2 text-sm font-semibold text-[var(--text-primary)] cursor-pointer">
                            <input type="checkbox" checked={config.weeklyEnabled} onChange={(e) => update({ weeklyEnabled: e.target.checked })} />
                            {t.weeklyEnabled}
                        </label>
                        <RewardList
                            t={t}
                            title={t.weeklyRewards}
                            weekly
                            rewards={config.weeklyRewards}
                            onChange={(weeklyRewards) => update({ weeklyRewards })}
                            roleOptions={roleOptions}
                            mapOptions={mapOptions}
                        />
                        <p className="text-xs text-[var(--text-secondary)]">{t.creditNote}</p>
                    </div>
                </div>
            )}

            {tab === 'members' && <Members t={t} />}
            {tab === 'log' && <RewardLog t={t} onChanged={() => load(true).catch(() => {})} />}
        </div>
    );
}

type T = (typeof TEXT)['en'];
type Option = { value: string; label: string; searchText?: string };

function RewardList({ t, title, weekly, rewards, onChange, roleOptions, mapOptions }: {
    t: T; title: string; weekly: boolean; rewards: CommunityReward[];
    onChange: (rewards: CommunityReward[]) => void; roleOptions: Option[]; mapOptions: Option[];
}) {
    const set = (i: number, patch: Partial<CommunityReward>) => onChange(rewards.map((r, j) => (j === i ? { ...r, ...patch } : r)));
    const typeOptions = REWARD_TYPES.map((type) => ({ value: type, label: t.types[type] }));
    return (
        <div className={cardClass}>
            <div className="flex items-center justify-between mb-4 gap-2">
                <span className="text-sm font-semibold text-[var(--text-primary)]">{title}</span>
                {!(weekly && rewards.length >= 3) && (
                    <button
                        onClick={() => onChange([...rewards, weekly
                            ? { place: Math.min(3, rewards.length + 1), type: 'key', map: '*', days: 1, skipIfOwned: true }
                            : { level: (Math.max(0, ...rewards.map((r) => r.level || 0)) || 0) + 5, type: 'role' }])}
                        className="btn-bubble flex items-center gap-1 px-3 py-1.5 text-xs shrink-0"
                    >
                        <Plus className="w-3 h-3" />{t.addReward}
                    </button>
                )}
            </div>
            <div className="space-y-3">
                {rewards.map((reward, i) => (
                    <div key={i} className="rounded-lg border border-[var(--border-color)] p-3 grid grid-cols-2 md:grid-cols-6 gap-2 items-end">
                        <div>
                            <label className={labelClass}>{weekly ? t.place : t.level}</label>
                            <input
                                type="number"
                                min={1}
                                max={weekly ? 3 : 500}
                                value={weekly ? reward.place ?? 1 : reward.level ?? 1}
                                onChange={(e) => set(i, weekly ? { place: Number(e.target.value) } : { level: Number(e.target.value) })}
                                className={inputClass}
                            />
                        </div>
                        <div className="md:col-span-2">
                            <label className={labelClass}>{t.type}</label>
                            <Dropdown
                                fullWidth
                                size="sm"
                                options={typeOptions}
                                value={reward.type}
                                onChange={(v) => set(i, { type: v as RewardType, ...(v === 'key' ? { map: reward.map || '*', days: reward.days || 1, skipIfOwned: reward.skipIfOwned !== false } : {}) })}
                            />
                        </div>
                        <div className="md:col-span-2">
                            {reward.type === 'role' && (
                                <>
                                    <label className={labelClass}>{t.role}</label>
                                    <Dropdown fullWidth size="sm" options={roleOptions} value={reward.roleId || undefined} placeholder={t.pick} onChange={(v) => set(i, { roleId: v })} />
                                </>
                            )}
                            {reward.type === 'key' && (
                                <div className="grid grid-cols-3 gap-2">
                                    <div className="col-span-2">
                                        <label className={labelClass}>{t.map}</label>
                                        <Dropdown fullWidth size="sm" options={mapOptions} value={reward.map || '*'} onChange={(v) => set(i, { map: v })} />
                                    </div>
                                    <div>
                                        <label className={labelClass}>{t.days}</label>
                                        <input type="number" min={1} value={reward.days ?? 1} onChange={(e) => set(i, { days: Number(e.target.value) })} className={inputClass} />
                                    </div>
                                </div>
                            )}
                            {reward.type === 'credit' && (
                                <>
                                    <label className={labelClass}>{t.amount}</label>
                                    <input type="number" min={0} value={reward.amount ?? 0} onChange={(e) => set(i, { amount: Number(e.target.value) })} className={inputClass} />
                                </>
                            )}
                        </div>
                        <div className="flex items-center justify-end gap-2">
                            <button onClick={() => onChange(rewards.filter((_, j) => j !== i))} className="p-2 text-red-400 hover:text-red-300"><Trash2 className="w-4 h-4" /></button>
                        </div>
                        {reward.type === 'key' && (
                            <label className="col-span-2 md:col-span-6 flex items-center gap-2 text-xs text-[var(--text-secondary)] cursor-pointer">
                                <input type="checkbox" checked={reward.skipIfOwned !== false} onChange={(e) => set(i, { skipIfOwned: e.target.checked })} />
                                {t.skipIfOwned}
                            </label>
                        )}
                    </div>
                ))}
            </div>
        </div>
    );
}

function Members({ t }: { t: T }) {
    const { pushToast } = useToast();
    const [board, setBoard] = React.useState<'all' | 'weekly'>('all');
    const [query, setQuery] = React.useState('');
    const [members, setMembers] = React.useState<Member[]>([]);
    const [loading, setLoading] = React.useState(false);

    const fetchMembers = React.useCallback(async (b: 'all' | 'weekly', q: string) => {
        setLoading(true);
        try {
            const res = await fetch(`/api/admin/community/members?board=${b}&q=${encodeURIComponent(q)}`, { cache: 'no-store' });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Load failed');
            setMembers(data.members);
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        } finally {
            setLoading(false);
        }
    }, [pushToast]);

    React.useEffect(() => { fetchMembers(board, ''); }, [board, fetchMembers]);

    const act = async (discordId: string, action: string, xp?: number) => {
        const res = await fetch('/api/admin/community/members', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ discordId, action, xp }),
        });
        const data = await res.json();
        if (!res.ok) return pushToast(data.error || 'Failed', 'error');
        fetchMembers(board, query);
    };

    const ask = (label: string) => {
        const value = window.prompt(label);
        if (value === null || value.trim() === '' || !Number.isFinite(Number(value))) return null;
        return Number(value);
    };

    return (
        <div className={cardClass}>
            <div className="flex flex-wrap items-center gap-2 mb-4">
                {(['all', 'weekly'] as const).map((b) => (
                    <button
                        key={b}
                        onClick={() => { setQuery(''); setBoard(b); }}
                        className={`px-3 py-1.5 rounded-lg text-xs border ${board === b ? 'border-[var(--bo-accent)] text-[var(--text-primary)]' : 'border-[var(--border-color)] text-[var(--text-secondary)]'}`}
                    >
                        {b === 'all' ? t.allTime : t.thisWeek}
                    </button>
                ))}
                <div className="flex items-center gap-2 ml-auto w-full md:w-72">
                    <input
                        value={query}
                        onChange={(e) => setQuery(e.target.value)}
                        onKeyDown={(e) => { if (e.key === 'Enter') fetchMembers(board, query); }}
                        placeholder={t.search}
                        className={inputClass}
                    />
                    <button onClick={() => fetchMembers(board, query)} className="btn-bubble p-2"><Search className="w-4 h-4" /></button>
                </div>
            </div>
            <div className="overflow-x-auto">
                <table className="w-full text-sm">
                    <thead className="text-xs text-[var(--text-secondary)]">
                        <tr className="text-left">
                            <th className="py-2 pr-2">{t.cols.rank}</th>
                            <th className="py-2 pr-2">{t.cols.member}</th>
                            <th className="py-2 pr-2 text-right">{t.cols.level}</th>
                            <th className="py-2 pr-2 text-right">{t.cols.xp}</th>
                            <th className="py-2 pr-2 text-right">{t.cols.week}</th>
                            <th className="py-2 pr-2 text-right">{t.cols.msgs}</th>
                            <th className="py-2 pr-2 text-right">{t.cols.voice}</th>
                            <th className="py-2 pr-2 text-right">{t.cols.streak}</th>
                            <th className="py-2" />
                        </tr>
                    </thead>
                    <tbody>
                        {members.length === 0 && (
                            <tr><td colSpan={9} className="py-6 text-center text-[var(--text-secondary)]">{loading ? '...' : t.empty}</td></tr>
                        )}
                        {members.map((m, i) => (
                            <tr key={m.discordId} className={`border-t border-[var(--border-color)] ${m.banned ? 'opacity-50' : ''}`}>
                                <td className="py-2 pr-2 text-[var(--text-secondary)]">{i + 1}</td>
                                <td className="py-2 pr-2">
                                    <div className="text-[var(--text-primary)]">{m.name || '-'}</div>
                                    <div className="text-[10px] text-[var(--text-secondary)]">{m.discordId}</div>
                                </td>
                                <td className="py-2 pr-2 text-right">{m.level}</td>
                                <td className="py-2 pr-2 text-right">{m.xp.toLocaleString()}</td>
                                <td className="py-2 pr-2 text-right">{m.weeklyXp.toLocaleString()}</td>
                                <td className="py-2 pr-2 text-right">{m.messages.toLocaleString()}</td>
                                <td className="py-2 pr-2 text-right">{m.voiceMinutes.toLocaleString()}</td>
                                <td className="py-2 pr-2 text-right">{m.streak}</td>
                                <td className="py-2">
                                    <div className="flex justify-end gap-1">
                                        <button className={smallBtn} onClick={() => { const v = ask(t.addXp); if (v !== null) act(m.discordId, 'add', v); }}>{t.add}</button>
                                        <button className={smallBtn} onClick={() => { const v = ask(t.setXp); if (v !== null) act(m.discordId, 'set', v); }}>{t.set}</button>
                                        <button className={smallBtn} onClick={() => { if (window.confirm(t.resetConfirm)) act(m.discordId, 'reset'); }}>{t.reset}</button>
                                        <button className={smallBtn} onClick={() => act(m.discordId, m.banned ? 'unban' : 'ban')}>
                                            {m.banned ? <Undo2 className="w-3 h-3 inline" /> : <Ban className="w-3 h-3 inline" />} {m.banned ? t.unban : t.ban}
                                        </button>
                                    </div>
                                </td>
                            </tr>
                        ))}
                    </tbody>
                </table>
            </div>
        </div>
    );
}

function RewardLog({ t, onChanged }: { t: T; onChanged: () => void }) {
    const { pushToast } = useToast();
    const [pendingOnly, setPendingOnly] = React.useState(false);
    const [rows, setRows] = React.useState<RewardRow[]>([]);
    const [busyId, setBusyId] = React.useState<number | null>(null);

    const fetchRows = React.useCallback(async (pending: boolean) => {
        try {
            const res = await fetch(`/api/admin/community/rewards${pending ? '?status=pending' : ''}`, { cache: 'no-store' });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Load failed');
            setRows(data.rewards);
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        }
    }, [pushToast]);

    React.useEffect(() => { fetchRows(pendingOnly); }, [pendingOnly, fetchRows]);

    const decide = async (row: RewardRow, action: 'approve' | 'reject') => {
        if (action === 'approve' && !window.confirm(t.approveConfirm.replace('{amount}', String(row.amount ?? 0)))) return;
        setBusyId(row.id);
        try {
            const res = await fetch('/api/admin/community/rewards', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ id: row.id, action }),
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Failed');
            fetchRows(pendingOnly);
            onChanged();
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        } finally {
            setBusyId(null);
        }
    };

    const what = (row: RewardRow) => {
        const [kind, a, b] = row.detail.split(':');
        if (kind === 'role') return `${t.types.role} ${a}`;
        if (kind === 'key') return `${t.types.key} ${b}d (${a === '*' ? t.allMaps : a})`;
        if (kind === 'credit') return `${t.types.credit} ${a} ${t.amount}`;
        return row.detail;
    };

    return (
        <div className={cardClass}>
            <label className="flex items-center gap-2 text-sm text-[var(--text-primary)] cursor-pointer mb-4">
                <input type="checkbox" checked={pendingOnly} onChange={(e) => setPendingOnly(e.target.checked)} />
                {t.pendingOnly}
            </label>
            <div className="space-y-2">
                {rows.length === 0 && <div className="py-6 text-center text-sm text-[var(--text-secondary)]">{t.empty}</div>}
                {rows.map((row) => (
                    <div key={row.id} className="flex flex-wrap items-center gap-3 rounded-lg border border-[var(--border-color)] px-3 py-2 text-sm">
                        <div className="min-w-0 flex-1">
                            <div className="text-[var(--text-primary)]">
                                {row.websiteName || row.discordId}
                                <span className="text-[var(--text-secondary)]"> · {row.kind === 'weekly' ? `${t.place} ${row.level} (${row.week})` : `${t.level} ${row.level}`}</span>
                            </div>
                            <div className="text-xs text-[var(--text-secondary)]">
                                {what(row)}{row.key ? ` · ${row.key}` : ''}{row.error ? ` · ${row.error}` : ''} · {new Date(row.createdAt).toLocaleString()}
                            </div>
                        </div>
                        <span className={`text-xs ${row.status === 'pending' ? 'text-amber-400' : row.status === 'failed' || row.status === 'rejected' ? 'text-red-400' : 'text-[#23afdc]'}`}>
                            {t.statuses[row.status] || row.status}
                        </span>
                        {row.status === 'pending' && (
                            <div className="flex gap-1">
                                <button disabled={busyId === row.id} className={smallBtn} onClick={() => decide(row, 'approve')}>{t.approve}</button>
                                <button disabled={busyId === row.id} className={smallBtn} onClick={() => decide(row, 'reject')}>{t.reject}</button>
                            </div>
                        )}
                    </div>
                ))}
            </div>
        </div>
    );
}
