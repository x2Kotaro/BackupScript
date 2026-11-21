import React from 'react';
import { RefreshCw, ChevronLeft, ChevronRight, Clock, Key, Copy, Globe, Search, Calendar, Bot, SlidersHorizontal } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useAdmin } from '../../context/admin-context';
import { useKeyLogs } from './use-key-logs';

export function KeyLogsView() {
    const { t, pushToast } = useAdmin();
    const logsCtrl = useKeyLogs();
    const { keyLogs, keyLogStats, keyLogMaps, keyLogLoading, keyLogPage, setKeyLogPage, keyLogTotalPages, keyLogTotal, keyLogSearch, setKeyLogSearch, keyLogSource, setKeyLogSource, keyLogMap, setKeyLogMap, fetchKeyLogs } = logsCtrl;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {t.ui.keyGenerateLogs}
                    </h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">
                        {t.ui.everyGeneratedKeyFromTheDiscordBotOrTheW}
                    </p>
                </div>
                <button
                    onClick={fetchKeyLogs}
                    disabled={keyLogLoading}
                    className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-40"
                >
                    <RefreshCw className={`w-4 h-4 ${keyLogLoading ? 'animate-spin' : ''}`} />
                    {t.ui.refresh}
                </button>
            </div>

            {/* Stats */}
            <div className="grid grid-cols-2 lg:grid-cols-5 gap-3">
                {[
                    { label: t.ui.total, value: keyLogStats?.total ?? 0, icon: Key },
                    { label: t.ui.today, value: keyLogStats?.today ?? 0, icon: Clock },
                    { label: t.ui.last7Days, value: keyLogStats?.week ?? 0, icon: Calendar },
                    { label: t.ui.fromWebsite, value: keyLogStats?.website ?? 0, icon: Globe },
                    { label: t.ui.fromBot, value: keyLogStats?.bot ?? 0, icon: Bot },
                ].map((card) => (
                    <div key={card.label} className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-4">
                        <div className="flex items-center gap-2 text-[var(--text-secondary)]">
                            <card.icon className="w-4 h-4" />
                            <span className="text-[10px] uppercase font-semibold tracking-widest">{card.label}</span>
                        </div>
                        <div className="text-2xl font-semibold text-[var(--text-primary)] mt-2">{card.value.toLocaleString()}</div>
                    </div>
                ))}
            </div>

            {/* Filters */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-4 flex flex-col lg:flex-row gap-3">
                <div className="relative flex-1">
                    <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-[var(--text-secondary)]" />
                    <input
                        type="text"
                        value={keyLogSearch}
                        onChange={(e) => setKeyLogSearch(e.target.value)}
                        placeholder={t.ui.searchKeyMapCreatorDiscordId}
                        className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 pl-9 pr-4 text-sm text-[var(--text-primary)] font-semibold focus:outline-none focus:border-[var(--bo-focus-border)] transition-all"
                    />
                </div>
                <div className="flex items-center gap-2">
                    <SlidersHorizontal className="w-4 h-4 text-[var(--text-secondary)] shrink-0" />
                    <Dropdown
                        aria-label={t.ui.allSources}
                        value={keyLogSource}
                        onChange={(v) => setKeyLogSource(v as any)}
                        options={[
                            { value: 'all', label: t.ui.allSources },
                            { value: 'website', label: t.ui.website },
                            { value: 'bot', label: t.ui.discordBot },
                        ]}
                    />
                    <Dropdown
                        aria-label={t.ui.allMaps}
                        placeholder={t.ui.allMaps}
                        value={keyLogMap}
                        onChange={setKeyLogMap}
                        options={[
                            { value: '', label: t.ui.allMaps },
                            ...keyLogMaps.map((m) => ({ value: m, label: m === '*' ? t.ui.allMapsPremier : m })),
                        ]}
                    />
                </div>
            </div>

            {/* Table */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                <div className="overflow-x-auto">
                    <table className="w-full text-left">
                        <thead>
                            <tr className="border-b border-[var(--border-color)]">
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.key}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.map}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.createdBy}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.source}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.duration}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.uses}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.generatedAt}</th>
                            </tr>
                        </thead>
                        <tbody>
                            {keyLogLoading ? (
                                <tr><td colSpan={7} className="px-4 py-10 text-center">
                                    <RefreshCw className="w-5 h-5 animate-spin text-[var(--text-secondary)] mx-auto" />
                                </td></tr>
                            ) : keyLogs.length === 0 ? (
                                <tr><td colSpan={7} className="px-4 py-10 text-center text-xs text-[var(--text-secondary)] italic">
                                    {t.ui.noLogsFound}
                                </td></tr>
                            ) : keyLogs.map((log) => (
                                <tr key={log.id} className="border-b border-[var(--border-color)]/50 last:border-0">
                                    <td className="px-4 py-3">
                                        <button
                                            onClick={() => { navigator.clipboard.writeText(log.key); pushToast(t.ui.keyCopied, 'success'); }}
                                            className="flex items-center gap-2 text-xs font-semibold text-[var(--text-primary)] hover:text-[var(--bo-accent)] transition-colors cursor-pointer"
                                            title={t.ui.clickToCopy}
                                        >
                                            {log.key}
                                            <Copy className="w-3 h-3 opacity-50" />
                                        </button>
                                        {log.productName && (
                                            <div className="text-[10px] text-[var(--text-secondary)] mt-0.5">{log.productName}</div>
                                        )}
                                    </td>
                                    <td className="px-4 py-3 text-xs text-[var(--text-secondary)] font-semibold">
                                        {log.mapName === '*' ? (t.ui.allMapsPremier2) : log.mapName}
                                    </td>
                                    <td className="px-4 py-3">
                                        <div className="flex items-center gap-2 min-w-0">
                                            {log.actorImage ? (
                                                <img src={log.actorImage} alt="" className="w-6 h-6 rounded-full object-cover border border-[var(--border-color)]" />
                                            ) : (
                                                <div className="w-6 h-6 rounded-full bg-[var(--bg-active)] flex items-center justify-center border border-[var(--border-color)] text-[9px] font-semibold text-[var(--text-secondary)]">
                                                    {(log.actorName || '?')[0].toUpperCase()}
                                                </div>
                                            )}
                                            <div className="min-w-0">
                                                <div className="text-xs font-semibold text-[var(--text-primary)] truncate">{log.actorName || (t.ui.unknown)}</div>
                                                <div className="text-[10px] text-[var(--text-secondary)] truncate">{log.createdBy}</div>
                                            </div>
                                        </div>
                                    </td>
                                    <td className="px-4 py-3">
                                        <span className={`inline-flex items-center gap-1 px-2 py-1 rounded text-[10px] font-semibold uppercase tracking-wider border ${log.source === 'website'
                                            ? 'bg-sky-500/10 text-sky-400 border-sky-500/30'
                                            : 'bg-violet-500/10 text-violet-400 border-violet-500/30'
                                            }`}>
                                            {log.source === 'website' ? <Globe className="w-3 h-3" /> : <Bot className="w-3 h-3" />}
                                            {log.source === 'website' ? (t.ui.website) : (t.ui.bot)}
                                        </span>
                                    </td>
                                    <td className="px-4 py-3 text-xs text-[var(--text-secondary)] font-semibold">
                                        {log.durationDays === null ? (t.ui.lifetime) : `${log.durationDays} ${t.ui.days}`}
                                    </td>
                                    <td className="px-4 py-3 text-xs font-semibold text-[var(--text-primary)]">
                                        {log.currentUses}/{log.maxUses}
                                        {!log.isActive && (
                                            <span className="ml-2 text-[10px] text-red-400 font-semibold">{t.ui.inactive}</span>
                                        )}
                                    </td>
                                    <td className="px-4 py-3 text-xs text-[var(--text-secondary)] font-semibold whitespace-nowrap">
                                        {log.createdAt ? new Date(log.createdAt).toLocaleString(t.ui.localeTag) : '-'}
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>

                {/* Pagination */}
                <div className="flex items-center justify-between gap-3 px-4 py-3 border-t border-[var(--border-color)]">
                    <span className="text-[11px] text-[var(--text-secondary)] font-semibold">
                        {t.ui.keyLogFooter
                            .replace('{total}', keyLogTotal.toLocaleString())
                            .replace('{page}', String(keyLogPage))
                            .replace('{pages}', String(keyLogTotalPages))}
                    </span>
                    <div className="flex items-center gap-2">
                        <button
                            onClick={() => setKeyLogPage((p) => Math.max(1, p - 1))}
                            disabled={keyLogPage <= 1 || keyLogLoading}
                            className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-all cursor-pointer disabled:opacity-30 disabled:cursor-not-allowed"
                        >
                            <ChevronLeft className="w-4 h-4" />
                        </button>
                        <button
                            onClick={() => setKeyLogPage((p) => Math.min(keyLogTotalPages, p + 1))}
                            disabled={keyLogPage >= keyLogTotalPages || keyLogLoading}
                            className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-all cursor-pointer disabled:opacity-30 disabled:cursor-not-allowed"
                        >
                            <ChevronRight className="w-4 h-4" />
                        </button>
                    </div>
                </div>
            </div>
        </div>
    );
}
