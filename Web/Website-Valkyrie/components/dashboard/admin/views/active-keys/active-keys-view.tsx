import React from 'react';
import { RefreshCw, ChevronLeft, ChevronRight, Clock, Ban, KeyRound, Search, Calendar, User, SlidersHorizontal } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { EXPIRING_SOON_DAYS } from '@/lib/license';
import { useAdmin } from '../../context/admin-context';
import { useActiveKeys } from './use-active-keys';
import { ActiveKeyDetailModal } from './active-key-detail-modal';

export function ActiveKeysView() {
    const { t } = useAdmin();
    const keysCtrl = useActiveKeys();
    const { activeKeys, activeKeyStats, activeKeyMaps, activeKeyLoading, activeKeyPage, setActiveKeyPage, activeKeyTotalPages, activeKeyTotal, activeKeySearch, setActiveKeySearch, activeKeyStatus, setActiveKeyStatus, activeKeyMap, setActiveKeyMap, setActiveKeyDetail, fetchActiveKeys, activeKeyMapLabel, activeKeyTimeLeft } = keysCtrl;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {t.activeKeys.title}
                    </h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">
                        {t.activeKeys.subtitle}
                    </p>
                </div>
                <button
                    onClick={fetchActiveKeys}
                    disabled={activeKeyLoading}
                    className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-40"
                >
                    <RefreshCw className={`w-4 h-4 ${activeKeyLoading ? 'animate-spin' : ''}`} />
                    {t.ui.refresh}
                </button>
            </div>

            {/* Stats */}
            <div className="grid grid-cols-2 lg:grid-cols-5 gap-3">
                {[
                    { label: t.activeKeys.people, value: activeKeyStats?.people ?? 0, icon: User },
                    { label: t.activeKeys.grants, value: activeKeyStats?.grants ?? 0, icon: KeyRound },
                    { label: t.activeKeys.expiringSoon.replace('{n}', String(EXPIRING_SOON_DAYS)), value: activeKeyStats?.expiring ?? 0, icon: Clock },
                    { label: t.activeKeys.lifetime, value: activeKeyStats?.lifetime ?? 0, icon: Calendar },
                    { label: t.activeKeys.blacklisted, value: activeKeyStats?.blacklisted ?? 0, icon: Ban },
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
                        value={activeKeySearch}
                        onChange={(e) => setActiveKeySearch(e.target.value)}
                        placeholder={t.activeKeys.search}
                        className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 pl-9 pr-4 text-sm text-[var(--text-primary)] font-semibold focus:outline-none focus:border-[var(--bo-focus-border)] transition-all"
                    />
                </div>
                <div className="flex items-center gap-2">
                    <SlidersHorizontal className="w-4 h-4 text-[var(--text-secondary)] shrink-0" />
                    <Dropdown
                        aria-label={t.activeKeys.allStatus}
                        value={activeKeyStatus}
                        onChange={(v) => setActiveKeyStatus(v as any)}
                        options={[
                            { value: 'all', label: t.activeKeys.allStatus },
                            { value: 'expiring', label: t.activeKeys.expiring },
                            { value: 'lifetime', label: t.activeKeys.lifetime },
                            { value: 'blacklisted', label: t.activeKeys.blacklisted },
                        ]}
                    />
                    <Dropdown
                        aria-label={t.ui.allMaps}
                        placeholder={t.ui.allMaps}
                        value={activeKeyMap}
                        onChange={setActiveKeyMap}
                        options={[
                            { value: '', label: t.ui.allMaps },
                            ...activeKeyMaps.map((m) => ({ value: m, label: m === '*' ? t.ui.allMapsPremier : m })),
                        ]}
                    />
                </div>
            </div>

            {/* One row per customer; everything else lives behind Detail */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                <div className="overflow-x-auto">
                    <table className="w-full text-left">
                        <thead>
                            <tr className="border-b border-[var(--border-color)]">
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.activeKeys.customer}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.ui.map}</th>
                                <th className="px-4 py-3 text-[10px] uppercase font-semibold tracking-widest text-[var(--text-secondary)]">{t.activeKeys.timeLeft}</th>
                                <th className="px-4 py-3"><span className="sr-only">{t.activeKeys.detail}</span></th>
                            </tr>
                        </thead>
                        <tbody>
                            {activeKeyLoading ? (
                                <tr><td colSpan={4} className="px-4 py-10 text-center">
                                    <RefreshCw className="w-5 h-5 animate-spin text-[var(--text-secondary)] mx-auto" />
                                </td></tr>
                            ) : activeKeys.length === 0 ? (
                                <tr><td colSpan={4} className="px-4 py-10 text-center text-xs text-[var(--text-secondary)] italic">
                                    {t.activeKeys.empty}
                                </td></tr>
                            ) : activeKeys.map((person) => {
                                const mapLabels = person.grants.map(activeKeyMapLabel);
                                const soonest = person.grants[0];
                                return (
                                    <tr key={person.discordId} className="border-b border-[var(--border-color)]/50 last:border-0">
                                        <td className="px-4 py-3">
                                            <div className="flex items-center gap-2 min-w-0">
                                                {person.image ? (
                                                    <img src={person.image} alt="" className="w-8 h-8 rounded-full object-cover border border-[var(--border-color)]" />
                                                ) : (
                                                    <div className="w-8 h-8 shrink-0 rounded-full bg-[var(--bg-active)] flex items-center justify-center border border-[var(--border-color)] text-[10px] font-semibold text-[var(--text-secondary)]">
                                                        {(person.name || '?')[0].toUpperCase()}
                                                    </div>
                                                )}
                                                <div className="min-w-0">
                                                    <div className="text-xs font-semibold text-[var(--text-primary)] truncate">{person.name || t.ui.unknown}</div>
                                                    <div className="text-[10px] text-[var(--text-secondary)] truncate">
                                                        {person.discordId}{person.blacklisted && ` · ${t.activeKeys.blacklisted}`}
                                                    </div>
                                                </div>
                                            </div>
                                        </td>
                                        <td className="px-4 py-3 text-xs text-[var(--text-secondary)] font-semibold" title={mapLabels.join(', ')}>
                                            {mapLabels.length === 0 ? '-' : mapLabels.slice(0, 2).join(', ')}
                                            {mapLabels.length > 2 && ` +${mapLabels.length - 2}`}
                                        </td>
                                        <td className="px-4 py-3 text-xs text-[var(--text-primary)] font-semibold whitespace-nowrap">
                                            {soonest ? activeKeyTimeLeft(soonest.daysLeft) : '-'}
                                        </td>
                                        <td className="px-4 py-3 text-right">
                                            <button
                                                onClick={() => setActiveKeyDetail(person)}
                                                className="btn-bubble-soft px-3 py-1.5 text-xs"
                                            >
                                                {t.activeKeys.detail}
                                            </button>
                                        </td>
                                    </tr>
                                );
                            })}
                        </tbody>
                    </table>
                </div>

                {/* Pagination */}
                <div className="flex items-center justify-between gap-3 px-4 py-3 border-t border-[var(--border-color)]">
                    <span className="text-[11px] text-[var(--text-secondary)] font-semibold">
                        {t.activeKeys.footer
                            .replace('{total}', activeKeyTotal.toLocaleString())
                            .replace('{page}', String(activeKeyPage))
                            .replace('{pages}', String(activeKeyTotalPages))}
                    </span>
                    <div className="flex items-center gap-2">
                        <button
                            onClick={() => setActiveKeyPage((p) => Math.max(1, p - 1))}
                            disabled={activeKeyPage <= 1 || activeKeyLoading}
                            className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-all cursor-pointer disabled:opacity-30 disabled:cursor-not-allowed"
                        >
                            <ChevronLeft className="w-4 h-4" />
                        </button>
                        <button
                            onClick={() => setActiveKeyPage((p) => Math.min(activeKeyTotalPages, p + 1))}
                            disabled={activeKeyPage >= activeKeyTotalPages || activeKeyLoading}
                            className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-all cursor-pointer disabled:opacity-30 disabled:cursor-not-allowed"
                        >
                            <ChevronRight className="w-4 h-4" />
                        </button>
                    </div>
                </div>
            </div>
            <ActiveKeyDetailModal keysCtrl={keysCtrl} />
        </div>
    );
}
