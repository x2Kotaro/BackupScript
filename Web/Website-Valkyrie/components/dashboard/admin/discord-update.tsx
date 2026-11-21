'use client';

/**
 * Admin > Discord Control > Script Updates: write a script update post and have the
 * bot send it as one Discord card. The game name and image come from the Place ID;
 * the changelog can be uploaded as a JSON file (any AI can write one from the prompt).
 * Posting leaves a request the bot (ProjectV/update_post.py) handles within ~3 s.
 */

import React from 'react';
import { ArrowDown, ArrowUp, Bot, CheckCircle, Copy, Download, ExternalLink, FileJson, Plus, RefreshCw, Search, Send, Trash2, Upload, XCircle } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useToast } from '@/components/Toast';
import {
    DEFAULT_UPDATE_CONFIG,
    UPDATE_JSON_EXAMPLE,
    UPDATE_JSON_PROMPT,
    updateFromJson,
    updateToJson,
    type UpdateConfig,
    type UpdateSection,
} from '@/lib/discord-update';

interface GuildInfo {
    id: string;
    name: string;
    channels: { id: string; name: string; category: string | null; type?: 'text' | 'forum'; canSend?: boolean }[];
}
interface BotResult { id: string; ok: boolean; error?: string; url?: string; at: number }

const TEXT = {
    en: {
        title: 'Script Updates',
        subtitle: 'Write an update post - the bot sends it to Discord as one card',
        bot: 'Bot',
        botOnline: 'Online',
        botOffline: 'Offline - start the bot',
        botNever: 'Never connected',
        server: 'Server',
        channel: 'Post to channel',
        pickChannel: 'Pick a channel',
        forum: 'Forum - new post each time',
        mention: 'Ping roles (sent as spoiler)',
        reportChannel: 'Report channel ({channel} in the report line)',
        none: 'None',
        game: 'Game',
        placeId: 'Place ID',
        fetch: 'Fetch',
        fetched: 'Game found',
        gameName: 'Game name',
        imageUrl: 'Image URL (filled from the Place ID)',
        header: 'Header',
        cardTitle: 'Title',
        cardSubtitle: 'Subtitle',
        changelogTitle: 'Changelog heading',
        version: 'Version',
        reportText: 'Report line',
        sections: 'Changelog',
        sectionTitle: 'Section title',
        items: 'Items - one per line',
        addSection: 'Add section',
        save: 'Save',
        post: 'Save & post',
        preview: 'Preview',
        saved: 'Saved',
        waiting: 'Waiting for the bot...',
        posted: 'Posted in Discord',
        failed: 'Bot error',
        timeout: 'The bot did not answer - is it running?',
        open: 'Open message',
        lastResult: 'Last post',
        json: 'JSON file',
        jsonHint: 'Upload an update as a .json file, or paste one. To have an AI write it: copy the prompt, add your notes at the end, paste the answer here.',
        upload: 'Upload .json',
        paste: 'Or paste JSON here',
        importPasted: 'Import',
        copyPrompt: 'Copy AI prompt',
        downloadExample: 'Download example',
        exportJson: 'Export current',
        showExample: 'Example format',
        imported: 'Imported',
        badJson: 'Not valid JSON',
        copied: 'Copied',
    },
    th: {
        title: 'อัปเดตสคริปต์',
        subtitle: 'เขียนประกาศอัปเดต แล้วบอทส่งเข้า Discord เป็นการ์ดเดียว',
        bot: 'บอท',
        botOnline: 'ออนไลน์',
        botOffline: 'ออฟไลน์ - เปิดบอทก่อน',
        botNever: 'ยังไม่เคยเชื่อมต่อ',
        server: 'เซิร์ฟเวอร์',
        channel: 'ห้องที่จะส่ง',
        pickChannel: 'เลือกห้อง',
        forum: 'ฟอรัม - สร้างโพสต์ใหม่ทุกครั้ง',
        mention: 'แท็กยศ (ส่งแบบสปอยเลอร์)',
        reportChannel: 'ห้องแจ้งปัญหา (แทน {channel} ในบรรทัดแจ้งปัญหา)',
        none: 'ไม่มี',
        game: 'เกม',
        placeId: 'Place ID',
        fetch: 'ดึงข้อมูล',
        fetched: 'เจอเกมแล้ว',
        gameName: 'ชื่อเกม',
        imageUrl: 'ลิงก์รูป (ดึงจาก Place ID ให้)',
        header: 'หัวข้อ',
        cardTitle: 'ชื่อหัวข้อ',
        cardSubtitle: 'คำอธิบายใต้หัวข้อ',
        changelogTitle: 'หัวข้อ Changelog',
        version: 'เวอร์ชัน',
        reportText: 'บรรทัดแจ้งปัญหา',
        sections: 'Changelog',
        sectionTitle: 'ชื่อหมวด',
        items: 'รายการ - บรรทัดละรายการ',
        addSection: 'เพิ่มหมวด',
        save: 'บันทึก',
        post: 'บันทึกและส่ง',
        preview: 'ตัวอย่าง',
        saved: 'บันทึกแล้ว',
        waiting: 'รอบอท...',
        posted: 'ส่งเข้า Discord แล้ว',
        failed: 'บอทแจ้งข้อผิดพลาด',
        timeout: 'บอทไม่ตอบ - เปิดบอทอยู่ไหม',
        open: 'เปิดข้อความ',
        lastResult: 'ส่งล่าสุด',
        json: 'ไฟล์ JSON',
        jsonHint: 'อัปโหลดอัปเดตเป็นไฟล์ .json หรือวาง JSON ได้เลย ให้ AI ตัวไหนเขียนก็ได้: คัดลอก prompt ใส่โน้ตต่อท้าย แล้วเอาคำตอบมาวางที่นี่',
        upload: 'อัปโหลด .json',
        paste: 'หรือวาง JSON ที่นี่',
        importPasted: 'นำเข้า',
        copyPrompt: 'คัดลอก prompt ให้ AI',
        downloadExample: 'ดาวน์โหลดตัวอย่าง',
        exportJson: 'ส่งออกที่เขียนอยู่',
        showExample: 'รูปแบบตัวอย่าง',
        imported: 'นำเข้าแล้ว',
        badJson: 'JSON ไม่ถูกต้อง',
        copied: 'คัดลอกแล้ว',
    },
};

const inputClass =
    'w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]';
const labelClass = 'block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5';
const cardClass = 'rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5';

export default function DiscordUpdatePanel({ language }: { language: 'en' | 'th' }) {
    const t = TEXT[language] || TEXT.en;
    const { pushToast } = useToast();
    const [config, setConfig] = React.useState<UpdateConfig>(DEFAULT_UPDATE_CONFIG);
    const [guilds, setGuilds] = React.useState<GuildInfo[]>([]);
    const [botAt, setBotAt] = React.useState<number | null>(null);
    const [result, setResult] = React.useState<BotResult | null>(null);
    const [busy, setBusy] = React.useState(false);
    const [fetching, setFetching] = React.useState(false);
    const [waitingFor, setWaitingFor] = React.useState<string | null>(null);

    const load = React.useCallback(async (keepConfig = false) => {
        const res = await fetch('/api/admin/discord-update', { cache: 'no-store' });
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || 'Load failed');
        if (!keepConfig) setConfig(data.config);
        setGuilds(data.guild?.guilds || []);
        setBotAt(data.guild?.at || null);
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

    // While a post is out, poll until the bot answers it (or ~30 s pass)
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
                    if (data.result.ok) pushToast(t.posted, 'success');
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
    const channels = guild?.channels || [];
    const botOnline = botAt !== null && Date.now() - botAt < 3 * 60 * 1000;

    const update = (patch: Partial<UpdateConfig>) => setConfig((c) => ({ ...c, ...patch }));
    const updateSection = (index: number, patch: Partial<UpdateSection>) =>
        setConfig((c) => ({ ...c, sections: c.sections.map((s, i) => (i === index ? { ...s, ...patch } : s)) }));
    const moveSection = (index: number, step: number) =>
        setConfig((c) => {
            const next = [...c.sections];
            const to = index + step;
            if (to < 0 || to >= next.length) return c;
            [next[index], next[to]] = [next[to], next[index]];
            return { ...c, sections: next };
        });

    const save = async () => {
        const res = await fetch('/api/admin/discord-update', {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ config: { ...config, guildId: guild?.id || config.guildId } }),
        });
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || 'Save failed');
        setConfig(data.config);
    };

    const run = async (action: 'save' | 'post') => {
        setBusy(true);
        try {
            await save();
            if (action === 'save') {
                pushToast(t.saved, 'success');
                return;
            }
            const res = await fetch('/api/admin/discord-update', { method: 'POST' });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Request failed');
            setWaitingFor(data.request.id);
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        } finally {
            setBusy(false);
        }
    };

    // imageOnly: after a JSON import, whose game name and title must stay as written
    const fetchGame = async (placeId = config.placeId, imageOnly = false) => {
        if (!placeId) return;
        setFetching(true);
        try {
            const res = await fetch(`/api/admin/discord-update/game?placeId=${encodeURIComponent(placeId)}`);
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Lookup failed');
            setConfig((c) => {
                if (imageOnly) {
                    return { ...c, imageUrl: data.imageUrl || c.imageUrl, gameName: c.gameName || data.name || '' };
                }
                // The title follows the game unless it was written by hand
                const autoTitle = !c.title || (c.gameName && c.title === `${c.gameName} - Updated`);
                return {
                    ...c,
                    gameName: data.name || c.gameName,
                    imageUrl: data.imageUrl || c.imageUrl,
                    title: autoTitle && data.name ? `${data.name} - Updated` : c.title,
                };
            });
            pushToast(`${t.fetched}: ${data.name}`, 'success');
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        } finally {
            setFetching(false);
        }
    };

    const [pasted, setPasted] = React.useState('');
    const fileRef = React.useRef<HTMLInputElement>(null);

    const importJson = (raw: string) => {
        let parsed: unknown;
        try {
            parsed = JSON.parse(raw.replace(/^\s*```(?:json)?\s*|\s*```\s*$/g, ''));
        } catch {
            pushToast(t.badJson, 'error');
            return false;
        }
        try {
            const patch = updateFromJson(parsed);
            setConfig((c) => {
                const next = { ...c, ...patch };
                // A new game without its own title gets the usual "{game} - Updated"
                if (patch.gameName && !patch.title) next.title = `${patch.gameName} - Updated`;
                if (patch.placeId && patch.placeId !== c.placeId && !patch.imageUrl) next.imageUrl = '';
                return next;
            });
            pushToast(t.imported, 'success');
            if (patch.placeId && !patch.imageUrl) fetchGame(patch.placeId, true);
            return true;
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
            return false;
        }
    };

    const onFile = async (e: React.ChangeEvent<HTMLInputElement>) => {
        const file = e.target.files?.[0];
        e.target.value = '';
        if (!file) return;
        if (file.size > 200_000) return pushToast(t.badJson, 'error');
        importJson(await file.text());
    };

    const copyText = async (text: string) => {
        try {
            await navigator.clipboard.writeText(text);
            pushToast(t.copied, 'success');
        } catch { /* clipboard blocked */ }
    };

    const downloadJson = (data: unknown, name: string) => {
        const url = URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' }));
        const a = document.createElement('a');
        a.href = url;
        a.download = name;
        a.click();
        URL.revokeObjectURL(url);
    };

    // Every text/forum channel: the report link needs none of the bot's permissions
    const allChannelOptions = channels.map((c) => ({
        value: c.id,
        label: `${c.type === 'forum' ? '' : '#'}${c.name}${c.type === 'forum' ? `  (${t.forum})` : ''}${c.category ? `  ·  ${c.category}` : ''}`,
        searchText: c.name,
    }));
    // Posting: only channels the bot can send in (canSend is missing from older bot versions)
    const channelOptions = allChannelOptions.filter((o) => channels.find((c) => c.id === o.value)?.canSend !== false);
    const channelName = (id: string) => channels.find((c) => c.id === id)?.name;

    const reportLine = config.reportText
        ? config.reportText.replace('{channel}', config.reportChannelId ? `#${channelName(config.reportChannelId) || config.reportChannelId}` : '').trim()
        : '';
    const disabled = busy || !!waitingFor;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.subtitle}</p>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                    <button disabled={disabled} onClick={() => run('save')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                        <CheckCircle className="w-4 h-4" />{t.save}
                    </button>
                    <button disabled={disabled} onClick={() => run('post')} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-50">
                        {waitingFor ? <RefreshCw className="w-4 h-4 animate-spin" /> : <Send className="w-4 h-4" />}
                        {waitingFor ? t.waiting : t.post}
                    </button>
                </div>
            </div>

            <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
                <div className="space-y-6">
                    {/* Destination */}
                    <div className={cardClass}>
                        <div className="flex items-center justify-between mb-4">
                            <span className="flex items-center gap-2 text-sm font-semibold text-[var(--text-primary)]"><Bot className="w-4 h-4" />{t.bot}</span>
                            <span className={`text-xs font-semibold ${botOnline ? 'text-[#23afdc]' : 'text-[var(--text-secondary)]'}`}>
                                {botAt === null ? t.botNever : botOnline ? t.botOnline : t.botOffline}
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
                                        onChange={(v) => update({ guildId: v, channelId: '', reportChannelId: '' })}
                                    />
                                </div>
                            )}
                            <div>
                                <label className={labelClass}>{t.channel}</label>
                                <Dropdown fullWidth options={channelOptions} value={config.channelId || undefined} placeholder={t.pickChannel} onChange={(v) => update({ channelId: v, guildId: guild?.id || '' })} />
                            </div>
                            <div>
                                <label className={labelClass}>{t.reportChannel}</label>
                                <Dropdown
                                    fullWidth
                                    options={[{ value: '', label: t.none, searchText: t.none }, ...allChannelOptions]}
                                    value={config.reportChannelId || ''}
                                    onChange={(v) => update({ reportChannelId: v })}
                                />
                            </div>
                            <div className="md:col-span-2">
                                <label className={labelClass}>{t.mention}</label>
                                <input value={config.mention} onChange={(e) => update({ mention: e.target.value })} placeholder="<@&123> <@&456>" className={inputClass} />
                            </div>
                        </div>
                        {result && (
                            <div className="mt-4 text-xs text-[var(--text-secondary)] flex items-center gap-2 flex-wrap">
                                {result.ok ? <CheckCircle className="w-4 h-4 text-[#23afdc]" /> : <XCircle className="w-4 h-4 text-red-400" />}
                                <span>{t.lastResult}: {result.ok ? t.posted : `${t.failed}: ${result.error}`} · {new Date(result.at).toLocaleString()}</span>
                                {result.ok && result.url && (
                                    <a href={result.url} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 text-[var(--text-primary)] underline">
                                        <ExternalLink className="w-3 h-3" />{t.open}
                                    </a>
                                )}
                            </div>
                        )}
                    </div>

                    {/* Game */}
                    <div className={cardClass}>
                        <span className="block text-sm font-semibold text-[var(--text-primary)] mb-4">{t.game}</span>
                        <div className="space-y-4">
                            <div>
                                <label className={labelClass}>{t.placeId}</label>
                                <div className="flex gap-2">
                                    <input
                                        value={config.placeId}
                                        inputMode="numeric"
                                        onChange={(e) => update({ placeId: e.target.value.replace(/\D/g, '') })}
                                        onKeyDown={(e) => { if (e.key === 'Enter') fetchGame(); }}
                                        placeholder="5956785391"
                                        className={inputClass}
                                    />
                                    <button disabled={fetching || !config.placeId} onClick={() => fetchGame()} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm shrink-0 disabled:opacity-50">
                                        {fetching ? <RefreshCw className="w-4 h-4 animate-spin" /> : <Search className="w-4 h-4" />}{t.fetch}
                                    </button>
                                </div>
                            </div>
                            <div>
                                <label className={labelClass}>{t.gameName}</label>
                                <input value={config.gameName} onChange={(e) => update({ gameName: e.target.value })} className={inputClass} />
                            </div>
                            <div>
                                <label className={labelClass}>{t.imageUrl}</label>
                                <input value={config.imageUrl} onChange={(e) => update({ imageUrl: e.target.value })} placeholder="https://" className={inputClass} />
                            </div>
                        </div>
                    </div>

                    {/* Header */}
                    <div className={cardClass}>
                        <span className="block text-sm font-semibold text-[var(--text-primary)] mb-4">{t.header}</span>
                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                            <div className="md:col-span-2">
                                <label className={labelClass}>{t.cardTitle}</label>
                                <input value={config.title} onChange={(e) => update({ title: e.target.value })} placeholder="Project Slayers 2 - Updated" className={inputClass} />
                            </div>
                            <div className="md:col-span-2">
                                <label className={labelClass}>{t.cardSubtitle}</label>
                                <input value={config.subtitle} onChange={(e) => update({ subtitle: e.target.value })} className={inputClass} />
                            </div>
                            <div>
                                <label className={labelClass}>{t.changelogTitle}</label>
                                <input value={config.changelogTitle} onChange={(e) => update({ changelogTitle: e.target.value })} className={inputClass} />
                            </div>
                            <div>
                                <label className={labelClass}>{t.version}</label>
                                <input value={config.version} onChange={(e) => update({ version: e.target.value })} placeholder="v0.0.1.3" className={inputClass} />
                            </div>
                            <div className="md:col-span-2">
                                <label className={labelClass}>{t.reportText}</label>
                                <input value={config.reportText} onChange={(e) => update({ reportText: e.target.value })} className={inputClass} />
                            </div>
                        </div>
                    </div>

                    {/* JSON file */}
                    <div className={cardClass}>
                        <span className="flex items-center gap-2 text-sm font-semibold text-[var(--text-primary)] mb-2"><FileJson className="w-4 h-4" />{t.json}</span>
                        <p className="text-xs text-[var(--text-secondary)] mb-4">{t.jsonHint}</p>
                        <div className="flex flex-wrap gap-2 mb-4">
                            <input ref={fileRef} type="file" accept=".json,application/json" onChange={onFile} className="hidden" />
                            <button onClick={() => fileRef.current?.click()} className="btn-bubble flex items-center gap-2 px-3 py-2 text-xs">
                                <Upload className="w-3.5 h-3.5" />{t.upload}
                            </button>
                            <button onClick={() => copyText(UPDATE_JSON_PROMPT)} className="btn-bubble flex items-center gap-2 px-3 py-2 text-xs">
                                <Copy className="w-3.5 h-3.5" />{t.copyPrompt}
                            </button>
                            <button onClick={() => downloadJson(UPDATE_JSON_EXAMPLE, 'update-example.json')} className="btn-bubble flex items-center gap-2 px-3 py-2 text-xs">
                                <Download className="w-3.5 h-3.5" />{t.downloadExample}
                            </button>
                            <button
                                onClick={() => downloadJson(updateToJson(config), `update-${(config.gameName || 'script').replace(/[^\w-]+/g, '-')}-${config.version || 'draft'}.json`)}
                                className="btn-bubble flex items-center gap-2 px-3 py-2 text-xs"
                            >
                                <Download className="w-3.5 h-3.5" />{t.exportJson}
                            </button>
                        </div>
                        <label className={labelClass}>{t.paste}</label>
                        <textarea rows={5} value={pasted} onChange={(e) => setPasted(e.target.value)} placeholder='{ "version": "v1.0.0", "sections": [ ... ] }' className={`${inputClass} font-mono`} />
                        <div className="flex items-center justify-between mt-2">
                            <details>
                                <summary className="cursor-pointer text-xs text-[var(--text-secondary)] hover:text-[var(--text-primary)]">{t.showExample}</summary>
                                <pre className="mt-2 rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] p-3 text-xs overflow-x-auto">{JSON.stringify(UPDATE_JSON_EXAMPLE, null, 2)}</pre>
                            </details>
                            <button disabled={!pasted.trim()} onClick={() => { if (importJson(pasted)) setPasted(''); }} className="btn-bubble px-4 py-2 text-xs self-start disabled:opacity-50">
                                {t.importPasted}
                            </button>
                        </div>
                    </div>

                    {/* Sections */}
                    <div className={cardClass}>
                        <div className="flex items-center justify-between mb-4">
                            <span className="text-sm font-semibold text-[var(--text-primary)]">{t.sections}</span>
                            <button
                                disabled={config.sections.length >= 10}
                                onClick={() => update({ sections: [...config.sections, { title: '', items: [] }] })}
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
                                    <div>
                                        <label className={labelClass}>{t.items}</label>
                                        <textarea
                                            rows={Math.max(3, section.items.length + 1)}
                                            value={section.items.join('\n')}
                                            onChange={(e) => updateSection(si, { items: e.target.value.split('\n') })}
                                            className={inputClass}
                                        />
                                    </div>
                                </div>
                            ))}
                        </div>
                    </div>
                </div>

                {/* Preview, drawn like the Discord card */}
                <div className="xl:sticky xl:top-6 self-start">
                    <div className={cardClass}>
                        <span className="block text-sm font-semibold text-[var(--text-primary)] mb-4">{t.preview}</span>
                        <div className="rounded-lg bg-[#313338] p-4 space-y-2 text-[#dbdee1]">
                            {config.mention && (
                                <div className="text-sm"><span className="rounded bg-[#1e1f22] text-[#1e1f22] px-1 select-none">{config.mention}</span></div>
                            )}
                            <div className="rounded-lg border border-[#3f4147] bg-[#393a41] p-4 space-y-3">
                                {(config.title || config.subtitle) && (
                                    <>
                                        {config.title && <div className="text-xl font-bold text-white">{config.title}</div>}
                                        {config.subtitle && <div className="text-sm">{config.subtitle}</div>}
                                        <hr className="border-[#4e5058]" />
                                    </>
                                )}
                                <div className="text-xl font-bold text-white">
                                    {config.changelogTitle || 'Changelog'}{config.version ? ` [${config.version}]` : ''}
                                </div>
                                {reportLine && <div className="text-sm italic">{reportLine}</div>}
                                {config.sections.map((section, si) => {
                                    const items = section.items.filter((i) => i.trim());
                                    if (items.length === 0) return null;
                                    return (
                                        <div key={si}>
                                            {section.title && <div className="text-base font-bold text-white mb-1">{section.title}</div>}
                                            <ul className="list-disc pl-6 text-sm space-y-0.5">
                                                {items.map((item, ii) => <li key={ii}>{item}</li>)}
                                            </ul>
                                        </div>
                                    );
                                })}
                                {config.imageUrl && (
                                    // eslint-disable-next-line @next/next/no-img-element
                                    <img src={config.imageUrl} alt="" className="w-full rounded-lg" />
                                )}
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
}
