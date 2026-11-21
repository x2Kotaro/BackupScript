'use client';

/**
 * Admin > Discord Status: edit the script status board the Discord bot posts (Components V2 text).
 * Saving writes the config to the Setting table; "Update" / "Post new" leave a request
 * there that the bot (ProjectV/status_board.py) picks up within ~3 seconds.
 * "Auto" items take their dot from WEAO (weao.xyz) - the bot keeps those current by itself.
 */

import React from 'react';
import { ArrowDown, ArrowUp, Bot, CheckCircle, Copy, ExternalLink, Plus, RefreshCw, Send, Trash2, XCircle } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useToast } from '@/components/Toast';
import {
    DEFAULT_STATUS_CONFIG,
    ITEM_STATUSES,
    resolveStatus,
    type DotStatus,
    type ItemStatus,
    type StatusConfig,
    type WeaoExploit,
} from '@/lib/discord-status';

interface GuildEmoji { name: string; id: string; animated: boolean }
interface GuildInfo {
    id: string;
    name: string;
    channels: { id: string; name: string; category: string | null; type?: 'text' | 'forum'; canSend?: boolean }[];
    emojis: GuildEmoji[];
}
interface BotResult { id: string; ok: boolean; error?: string; url?: string; edited?: boolean; at: number }

const TEXT = {
    en: {
        title: 'Discord Status',
        subtitle: 'Script status board the bot posts in Discord - edit here, the bot updates the message',
        bot: 'Bot',
        botOnline: 'Online',
        botOffline: 'Offline - start the bot',
        botNever: 'Never connected',
        lastSeen: 'last seen',
        server: 'Server',
        channel: 'Channel',
        pickChannel: 'Pick a channel',
        forum: 'Forum',
        mention: 'Ping roles (sent as spoiler)',
        header: 'Header',
        boardTitle: 'Title',
        showLegend: 'Show the legend',
        updated: 'Updated just now',
        legendWorking: 'Working',
        legendBroken: 'Not working',
        legendUpdating: 'Updating',
        sections: 'Sections',
        sectionTitle: 'Section title',
        addSection: 'Add section',
        addItem: 'Add item',
        itemName: 'Name (custom emojis like <:volt:123> work)',
        addExecutor: 'Add executor from WEAO',
        weaoDown: 'WEAO did not answer - Auto items show white until it does',
        footer: 'Footer line (under the last section)',
        emojis: 'Server emojis - click to copy',
        save: 'Save',
        update: 'Save & update board',
        sendNew: 'Save & post new message',
        preview: 'Preview',
        saved: 'Saved',
        waiting: 'Waiting for the bot...',
        done: 'Board updated in Discord',
        posted: 'Board posted in Discord',
        failed: 'Bot error',
        timeout: 'The bot did not answer - is it running?',
        copied: 'Copied',
        open: 'Open message',
        lastResult: 'Last result',
        statuses: { auto: 'Auto (WEAO)', working: 'Working', broken: 'Not working', updating: 'Updating', soon: 'Soon', info: 'Neutral' },
    },
    th: {
        title: 'Discord Status',
        subtitle: 'ป้ายสถานะสคริปต์ที่บอทส่งใน Discord - แก้ที่นี่ แล้วบอทอัปเดตข้อความให้',
        bot: 'บอท',
        botOnline: 'ออนไลน์',
        botOffline: 'ออฟไลน์ - เปิดบอทก่อน',
        botNever: 'ยังไม่เคยเชื่อมต่อ',
        lastSeen: 'เห็นล่าสุด',
        server: 'เซิร์ฟเวอร์',
        channel: 'ห้อง',
        pickChannel: 'เลือกห้อง',
        forum: 'ฟอรัม',
        mention: 'แท็กยศ (ส่งแบบสปอยเลอร์)',
        header: 'หัวข้อ',
        boardTitle: 'ชื่อหัวข้อ',
        showLegend: 'แสดงคำอธิบายสัญลักษณ์',
        updated: 'อัปเดตเมื่อสักครู่',
        legendWorking: 'ใช้งานได้',
        legendBroken: 'ใช้งานไม่ได้',
        legendUpdating: 'กำลังอัปเดต',
        sections: 'หมวด',
        sectionTitle: 'ชื่อหมวด',
        addSection: 'เพิ่มหมวด',
        addItem: 'เพิ่มรายการ',
        itemName: 'ชื่อ (ใส่อีโมจิแบบ <:volt:123> ได้)',
        addExecutor: 'เพิ่มตัวรันจาก WEAO',
        weaoDown: 'ดึง WEAO ไม่ได้ - รายการ Auto จะเป็นจุดขาวจนกว่าจะดึงได้',
        footer: 'บรรทัดท้าย (ใต้หมวดสุดท้าย)',
        emojis: 'อีโมจิในเซิร์ฟเวอร์ - กดเพื่อคัดลอก',
        save: 'บันทึก',
        update: 'บันทึกและอัปเดตข้อความ',
        sendNew: 'บันทึกและส่งข้อความใหม่',
        preview: 'ตัวอย่าง',
        saved: 'บันทึกแล้ว',
        waiting: 'รอบอท...',
        done: 'อัปเดตข้อความใน Discord แล้ว',
        posted: 'ส่งข้อความใน Discord แล้ว',
        failed: 'บอทแจ้งข้อผิดพลาด',
        timeout: 'บอทไม่ตอบ - เปิดบอทอยู่ไหม',
        copied: 'คัดลอกแล้ว',
        open: 'เปิดข้อความ',
        lastResult: 'ผลล่าสุด',
        statuses: { auto: 'อัตโนมัติ (WEAO)', working: 'ใช้งานได้', broken: 'ใช้ไม่ได้', updating: 'กำลังอัปเดต', soon: 'เร็ว ๆ นี้', info: 'ทั่วไป' },
    },
};

// Same emoji names the bot looks up (status_board.STATUS_EMOJI) + a fallback colour.
const DOTS: Record<DotStatus, { emoji: string; color: string }> = {
    working: { emoji: 'Green_Dot', color: '#3ba55c' },
    broken: { emoji: 'Red_Dot', color: '#ed4245' },
    updating: { emoji: 'Orange_Dot', color: '#faa61a' },
    soon: { emoji: 'Gray_Dot', color: '#8e9297' },
    info: { emoji: 'White_Dot', color: '#dcddde' },
};

const inputClass =
    'w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]';
const labelClass = 'block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5';
const cardClass = 'rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5';

function emojiUrl(id: string, animated: boolean) {
    return `https://cdn.discordapp.com/emojis/${id}.${animated ? 'gif' : 'png'}?size=48`;
}

/** Discord text -> nodes, with <:name:id> / <a:name:id> drawn as images like Discord does. */
function DiscordText({ text }: { text: string }) {
    const parts: React.ReactNode[] = [];
    const re = /<(a?):(\w+):(\d+)>/g;
    let last = 0;
    let match: RegExpExecArray | null;
    while ((match = re.exec(text))) {
        if (match.index > last) parts.push(text.slice(last, match.index));
        parts.push(
            <img key={match.index} src={emojiUrl(match[3], match[1] === 'a')} alt={match[2]} className="inline-block w-5 h-5 align-text-bottom mx-0.5" />
        );
        last = re.lastIndex;
    }
    if (last < text.length) parts.push(text.slice(last));
    return <>{parts}</>;
}

function Dot({ status, emojis }: { status: DotStatus; emojis: GuildEmoji[] }) {
    const dot = DOTS[status] || DOTS.info;
    const emoji = emojis.find((e) => e.name === dot.emoji);
    if (emoji) return <img src={emojiUrl(emoji.id, emoji.animated)} alt={dot.emoji} className="inline-block w-4 h-4 shrink-0" />;
    return <span className="inline-block w-3 h-3 rounded-full shrink-0" style={{ background: dot.color }} />;
}

export default function DiscordStatusPanel({ language }: { language: 'en' | 'th' }) {
    const t = TEXT[language] || TEXT.en;
    const { pushToast } = useToast();
    const [config, setConfig] = React.useState<StatusConfig>(DEFAULT_STATUS_CONFIG);
    const [guilds, setGuilds] = React.useState<GuildInfo[]>([]);
    const [botAt, setBotAt] = React.useState<number | null>(null);
    const [result, setResult] = React.useState<BotResult | null>(null);
    const [exploits, setExploits] = React.useState<WeaoExploit[] | null>(null);
    const [busy, setBusy] = React.useState(false);
    const [waitingFor, setWaitingFor] = React.useState<string | null>(null);

    const load = React.useCallback(async (keepConfig = false) => {
        const res = await fetch('/api/admin/discord-status', { cache: 'no-store' });
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || 'Load failed');
        if (!keepConfig) setConfig(data.config);
        setGuilds(data.guild?.guilds || []);
        setBotAt(data.guild?.at || null);
        setResult(data.result || null);
        if (!keepConfig) setExploits(Array.isArray(data.exploits) ? data.exploits : []);
        return data as { result: BotResult | null };
    }, []);

    // First load only: a later re-run would replace unsaved edits with the saved copy
    const loadedRef = React.useRef(false);
    React.useEffect(() => {
        if (loadedRef.current) return;
        loadedRef.current = true;
        load().catch((e) => pushToast(String(e.message || e), 'error'));
    }, [load, pushToast]);

    // While a request is out, poll until the bot answers it (or ~30 s pass)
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
                    if (data.result.ok) pushToast(data.result.edited ? t.done : t.posted, 'success');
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

    const guild = guilds.find((g) => g.id === config.guildId)
        || guilds.find((g) => g.channels.some((c) => c.id === config.channelId))
        || guilds[0];
    const emojis = guild?.emojis || [];
    const botOnline = botAt !== null && Date.now() - botAt < 3 * 60 * 1000;

    const update = (patch: Partial<StatusConfig>) => setConfig((c) => ({ ...c, ...patch }));
    const updateSection = (index: number, patch: Partial<StatusConfig['sections'][number]>) =>
        setConfig((c) => ({ ...c, sections: c.sections.map((s, i) => (i === index ? { ...s, ...patch } : s)) }));
    const moveSection = (index: number, step: number) =>
        setConfig((c) => {
            const next = [...c.sections];
            const to = index + step;
            if (to < 0 || to >= next.length) return c;
            [next[index], next[to]] = [next[to], next[index]];
            return { ...c, sections: next };
        });
    const updateItem = (si: number, ii: number, patch: Partial<{ name: string; status: ItemStatus }>) =>
        updateSection(si, { items: config.sections[si].items.map((it, i) => (i === ii ? { ...it, ...patch } : it)) });
    const moveItem = (si: number, ii: number, step: number) => {
        const items = [...config.sections[si].items];
        const to = ii + step;
        if (to < 0 || to >= items.length) return;
        [items[ii], items[to]] = [items[to], items[ii]];
        updateSection(si, { items });
    };

    const save = async () => {
        const res = await fetch('/api/admin/discord-status', {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ config: { ...config, guildId: guild?.id || config.guildId } }),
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
            const res = await fetch('/api/admin/discord-status', {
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

    const copy = async (text: string) => {
        try {
            await navigator.clipboard.writeText(text);
            pushToast(`${t.copied} ${text}`, 'success');
        } catch { /* clipboard blocked */ }
    };

    const statusOptions = ITEM_STATUSES.map((s) => ({
        value: s,
        label: (
            <span className="inline-flex items-center gap-2">
                {s === 'auto' ? <RefreshCw className="w-3.5 h-3.5 shrink-0" /> : <Dot status={s} emojis={emojis} />}
                {t.statuses[s]}
            </span>
        ),
        searchText: t.statuses[s],
    }));

    // One entry per executor name (Delta is listed for Android and iOS)
    const executorOptions = Array.from(
        (exploits || []).reduce((byName, e) => {
            const prev = byName.get(e.title);
            byName.set(e.title, {
                title: e.title,
                platforms: prev ? `${prev.platforms}, ${e.platform}` : e.platform,
                updated: (prev?.updated ?? false) || e.updateStatus,
            });
            return byName;
        }, new Map<string, { title: string; platforms: string; updated: boolean }>()).values()
    )
        .sort((a, b) => a.title.localeCompare(b.title))
        .map((e) => ({
            value: e.title,
            label: (
                <span className="inline-flex items-center gap-2">
                    <Dot status={e.updated ? 'working' : 'updating'} emojis={emojis} />
                    {e.title}<span className="text-[var(--text-secondary)] text-xs">{e.platforms}</span>
                </span>
            ),
            searchText: e.title,
        }));
    const dotOf = (item: { name: string; status: ItemStatus }) => resolveStatus(item, exploits || []);

    // Only channels the bot can post to (canSend is missing from older bot versions)
    const channelOptions = (guild?.channels || []).filter((c) => c.canSend !== false).map((c) => ({
        value: c.id,
        label: `${c.type === 'forum' ? '' : '#'}${c.name}${c.type === 'forum' ? `  (${t.forum})` : ''}${c.category ? `  ·  ${c.category}` : ''}`,
        searchText: c.name,
    }));

    const legendRows: [DotStatus, string][] = [
        ['working', config.legend.working],
        ['broken', config.legend.broken],
        ['updating', config.legend.updating],
    ];

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.subtitle}</p>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                    <button disabled={busy || !!waitingFor} onClick={() => run('save')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                        <CheckCircle className="w-4 h-4" />{t.save}
                    </button>
                    <button disabled={busy || !!waitingFor} onClick={() => run('update')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                        {waitingFor ? <RefreshCw className="w-4 h-4 animate-spin" /> : <RefreshCw className="w-4 h-4" />}
                        {waitingFor ? t.waiting : t.update}
                    </button>
                    <button disabled={busy || !!waitingFor} onClick={() => run('send')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                        <Send className="w-4 h-4" />{t.sendNew}
                    </button>
                </div>
            </div>

            <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
                {/* Editor */}
                <div className="space-y-6">
                    <div className={cardClass}>
                        <div className="flex items-center justify-between mb-4">
                            <span className="flex items-center gap-2 text-sm font-semibold text-[var(--text-primary)]"><Bot className="w-4 h-4" />{t.bot}</span>
                            <span className={`text-xs font-semibold ${botOnline ? 'text-[#23afdc]' : 'text-[var(--text-secondary)]'}`}>
                                {botAt === null ? t.botNever : botOnline ? t.botOnline : t.botOffline}
                                {botAt !== null && <span className="text-[var(--text-secondary)] font-normal"> · {t.lastSeen} {new Date(botAt).toLocaleTimeString()}</span>}
                            </span>
                        </div>
                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                            {guilds.length > 1 && (
                                <div className="md:col-span-2">
                                    <label className={labelClass}>{t.server}</label>
                                    <Dropdown
                                        fullWidth
                                        options={guilds.map((g) => ({ value: g.id, label: g.name }))}
                                        value={guild?.id}
                                        onChange={(v) => update({ guildId: v, channelId: '' })}
                                    />
                                </div>
                            )}
                            <div>
                                <label className={labelClass}>{t.channel}</label>
                                <Dropdown fullWidth options={channelOptions} value={config.channelId || undefined} placeholder={t.pickChannel} onChange={(v) => update({ channelId: v, guildId: guild?.id || '' })} />
                            </div>
                            <div>
                                <label className={labelClass}>{t.mention}</label>
                                <input value={config.mention} onChange={(e) => update({ mention: e.target.value })} placeholder="<@&123> <@&456>" className={inputClass} />
                            </div>
                        </div>
                        {exploits !== null && exploits.length === 0 && (
                            <div className="mt-4 text-xs text-amber-400">{t.weaoDown}</div>
                        )}
                        {result && (
                            <div className="mt-4 text-xs text-[var(--text-secondary)] flex items-center gap-2 flex-wrap">
                                {result.ok ? <CheckCircle className="w-4 h-4 text-[#23afdc]" /> : <XCircle className="w-4 h-4 text-red-400" />}
                                <span>{t.lastResult}: {result.ok ? (result.edited ? t.done : t.posted) : `${t.failed}: ${result.error}`} · {new Date(result.at).toLocaleString()}</span>
                                {result.ok && result.url && (
                                    <a href={result.url} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 text-[var(--text-primary)] underline">
                                        <ExternalLink className="w-3 h-3" />{t.open}
                                    </a>
                                )}
                            </div>
                        )}
                    </div>

                    <div className={cardClass}>
                        <span className="block text-sm font-semibold text-[var(--text-primary)] mb-4">{t.header}</span>
                        <div className="space-y-4">
                            <div>
                                <label className={labelClass}>{t.boardTitle}</label>
                                <input value={config.title} onChange={(e) => update({ title: e.target.value })} className={inputClass} />
                            </div>
                            <label className="flex items-center gap-2 text-sm text-[var(--text-primary)] cursor-pointer">
                                <input type="checkbox" checked={config.showLegend} onChange={(e) => update({ showLegend: e.target.checked })} />
                                {t.showLegend}
                            </label>
                            {config.showLegend && (
                                <div className="space-y-2">
                                    {([['working', t.legendWorking], ['broken', t.legendBroken], ['updating', t.legendUpdating]] as [keyof StatusConfig['legend'], string][]).map(([key, label]) => (
                                        <div key={key} className="flex items-center gap-3">
                                            <Dot status={key} emojis={emojis} />
                                            <input value={config.legend[key]} placeholder={label} onChange={(e) => update({ legend: { ...config.legend, [key]: e.target.value } })} className={inputClass} />
                                        </div>
                                    ))}
                                </div>
                            )}
                            <div>
                                <label className={labelClass}>{t.footer}</label>
                                <input value={config.footer} onChange={(e) => update({ footer: e.target.value })} className={inputClass} />
                            </div>
                        </div>
                    </div>

                    <div className={cardClass}>
                        <div className="flex items-center justify-between mb-4">
                            <span className="text-sm font-semibold text-[var(--text-primary)]">{t.sections}</span>
                            <button
                                disabled={config.sections.length >= 15}
                                onClick={() => update({ sections: [...config.sections, { title: '', items: [{ name: '', status: 'working' }] }] })}
                                className="btn-bubble flex items-center gap-1 px-3 py-1.5 text-xs disabled:opacity-50"
                            >
                                <Plus className="w-3 h-3" />{t.addSection}
                            </button>
                        </div>
                        <div className="space-y-4">
                            {config.sections.map((section, si) => (
                                <div key={si} className="rounded-lg border border-[var(--border-color)] p-4 space-y-3">
                                    <div className="flex items-center gap-2">
                                        <input value={section.title} placeholder={t.sectionTitle} onChange={(e) => updateSection(si, { title: e.target.value })} className={inputClass} />
                                        <button onClick={() => moveSection(si, -1)} className="p-2 text-[var(--text-secondary)] hover:text-[var(--text-primary)]"><ArrowUp className="w-4 h-4" /></button>
                                        <button onClick={() => moveSection(si, 1)} className="p-2 text-[var(--text-secondary)] hover:text-[var(--text-primary)]"><ArrowDown className="w-4 h-4" /></button>
                                        <button onClick={() => update({ sections: config.sections.filter((_, i) => i !== si) })} className="p-2 text-red-400 hover:text-red-300"><Trash2 className="w-4 h-4" /></button>
                                    </div>
                                    {section.items.map((item, ii) => (
                                        <div key={ii} className="flex items-center gap-2">
                                            <div className="w-44 shrink-0">
                                                <Dropdown fullWidth size="sm" options={statusOptions} value={item.status} onChange={(v) => updateItem(si, ii, { status: v as ItemStatus })} />
                                            </div>
                                            {item.status === 'auto' && <Dot status={dotOf(item)} emojis={emojis} />}
                                            <input value={item.name} placeholder={t.itemName} onChange={(e) => updateItem(si, ii, { name: e.target.value })} className={inputClass} />
                                            <button onClick={() => moveItem(si, ii, -1)} className="p-1.5 text-[var(--text-secondary)] hover:text-[var(--text-primary)]"><ArrowUp className="w-3.5 h-3.5" /></button>
                                            <button onClick={() => moveItem(si, ii, 1)} className="p-1.5 text-[var(--text-secondary)] hover:text-[var(--text-primary)]"><ArrowDown className="w-3.5 h-3.5" /></button>
                                            <button onClick={() => updateSection(si, { items: section.items.filter((_, i) => i !== ii) })} className="p-1.5 text-red-400 hover:text-red-300"><Trash2 className="w-3.5 h-3.5" /></button>
                                        </div>
                                    ))}
                                    <div className="flex flex-wrap items-center gap-4">
                                        <button
                                            disabled={section.items.length >= 40}
                                            onClick={() => updateSection(si, { items: [...section.items, { name: '', status: 'working' }] })}
                                            className="flex items-center gap-1 text-xs text-[var(--text-secondary)] hover:text-[var(--text-primary)] disabled:opacity-50"
                                        >
                                            <Plus className="w-3 h-3" />{t.addItem}
                                        </button>
                                        {executorOptions.length > 0 && section.items.length < 40 && (
                                            <div className="w-56">
                                                <Dropdown
                                                    fullWidth
                                                    size="sm"
                                                    options={executorOptions}
                                                    value={undefined}
                                                    placeholder={t.addExecutor}
                                                    onChange={(v) => updateSection(si, { items: [...section.items, { name: v, status: 'auto' }] })}
                                                />
                                            </div>
                                        )}
                                    </div>
                                </div>
                            ))}
                        </div>
                    </div>

                    {emojis.length > 0 && (
                        <div className={cardClass}>
                            <span className="block text-sm font-semibold text-[var(--text-primary)] mb-3">{t.emojis}</span>
                            <div className="flex flex-wrap gap-2 max-h-48 overflow-y-auto">
                                {emojis.map((e) => (
                                    <button
                                        key={e.id}
                                        title={e.name}
                                        onClick={() => copy(`<${e.animated ? 'a' : ''}:${e.name}:${e.id}>`)}
                                        className="flex items-center gap-1.5 rounded-md border border-[var(--border-color)] px-2 py-1 text-xs text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)]"
                                    >
                                        <img src={emojiUrl(e.id, e.animated)} alt={e.name} className="w-4 h-4" />
                                        {e.name}
                                        <Copy className="w-3 h-3 opacity-50" />
                                    </button>
                                ))}
                            </div>
                        </div>
                    )}
                </div>

                {/* Preview, drawn like Discord embeds */}
                <div className="xl:sticky xl:top-6 self-start">
                    <div className={cardClass}>
                        <span className="block text-sm font-semibold text-[var(--text-primary)] mb-4">{t.preview}</span>
                        <div className="rounded-lg bg-[#313338] p-4 space-y-2 text-[#dbdee1]">
                            {config.mention && (
                                <div className="text-sm"><span className="rounded bg-[#1e1f22] text-[#1e1f22] px-1 select-none">{config.mention}</span></div>
                            )}
<div className="space-y-2 rounded-lg border border-[#3f4147] bg-[#393a41] p-4">
                                {config.title && <div className="text-xl font-bold text-white"><DiscordText text={config.title} /></div>}
                                {config.showLegend && legendRows.some(([, text]) => text) && (
                                    <div>
                                        {legendRows.filter(([, text]) => text).map(([status, text]) => (
                                            <div key={status} className="flex items-center gap-2 text-sm leading-6"><Dot status={status} emojis={emojis} /><DiscordText text={text} /></div>
                                        ))}
                                    </div>
                                )}
                                {config.sections.map((section, si) => {
                                    const items = section.items.filter((it) => it.name.trim());
                                    if (!section.title && items.length === 0) return null;
                                    return (
                                        <div key={si}>
                                            {section.title && <div className="text-base font-bold text-white leading-7"><DiscordText text={section.title} /></div>}
                                            {items.map((item, ii) => (
                                                <div key={ii} className="flex items-center gap-2 text-sm leading-6"><Dot status={dotOf(item)} emojis={emojis} /><DiscordText text={item.name} /></div>
                                            ))}
                                        </div>
                                    );
                                })}
                                {config.footer && <div className="text-sm"><DiscordText text={config.footer} /></div>}
                                <div className="text-xs text-[#949ba4]">{t.updated}</div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
}
