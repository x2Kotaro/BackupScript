import React from 'react';
import { BadgeCheck, Check, X } from 'lucide-react';
import { useBalanceRequests, type BalanceRequestRow } from './use-balance-requests';

const statusClass: Record<BalanceRequestRow['status'], string> = {
    pending: 'bg-transparent text-[var(--text-muted)] border-dashed border-[var(--bo-tone-strong-border)]',
    approved: 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]',
    rejected: 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]',
};

export function BalanceRequestsView() {
    const { text, tab, setTab, requests, loading, busyId, describe, preview, decide } = useBalanceRequests();

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight flex items-center gap-3">
                        <BadgeCheck className="w-7 h-7 text-[var(--bo-accent)]" />
                        {text.title}
                    </h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{text.subtitle}</p>
                </div>
                <div className="inline-flex rounded-lg border border-[var(--border-color)] overflow-hidden text-xs">
                    {(['pending', 'all'] as const).map((key) => (
                        <button
                            key={key}
                            onClick={() => setTab(key)}
                            className={`px-4 py-2 font-semibold transition-colors cursor-pointer ${tab === key ? 'bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)]' : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                        >
                            {key === 'pending' ? text.pendingTab : text.allTab}
                        </button>
                    ))}
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                                <th className="px-6 py-4 font-semibold">{text.customer}</th>
                                <th className="px-6 py-4 font-semibold">{text.change}</th>
                                <th className="px-6 py-4 font-semibold">{text.requestedBy}</th>
                                <th className="px-6 py-4 font-semibold text-right">{tab === 'pending' ? text.after : text.current}</th>
                                <th className="px-6 py-4 font-semibold text-center">{text.status}</th>
                                <th className="px-6 py-4 font-semibold text-right">{text.when}</th>
                                {tab === 'pending' && <th className="px-6 py-4" />}
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)] text-sm">
                            {!loading && requests.length === 0 && (
                                <tr>
                                    <td colSpan={7} className="px-6 py-12 text-center text-[var(--text-secondary)]">{text.empty}</td>
                                </tr>
                            )}
                            {requests.map((r) => {
                                const after = preview(r);
                                return (
                                    <tr key={r.id}>
                                        <td className="px-6 py-4">
                                            <div className="font-semibold text-[var(--text-primary)]">{r.customer?.name || '-'}</div>
                                            <div className="text-[10px] text-[var(--text-secondary)]">ID: {r.customer?.discordId || r.userId}</div>
                                        </td>
                                        <td className="px-6 py-4">
                                            <div className="font-semibold text-[var(--text-primary)]">{describe(r)}</div>
                                            {r.note && <div className="text-[10px] text-[var(--text-secondary)] italic">{r.note}</div>}
                                        </td>
                                        <td className="px-6 py-4">
                                            <div className="text-xs font-semibold text-[var(--text-primary)]">{r.requestedByName || '-'}</div>
                                            <div className="text-[10px] text-[var(--text-secondary)]">ID: {r.requestedBy}</div>
                                        </td>
                                        <td className="px-6 py-4 text-right text-xs font-semibold">
                                            {r.status === 'pending'
                                                ? <span className={after < 0 ? 'text-red-400' : 'text-[var(--text-primary)]'}>฿ {(r.customer?.balance ?? 0).toLocaleString()} → ฿ {after.toLocaleString()}</span>
                                                : r.balanceAfter != null
                                                    ? <span className="text-[var(--text-secondary)]">฿ {r.balanceBefore?.toLocaleString()} → ฿ {r.balanceAfter.toLocaleString()}</span>
                                                    : '-'}
                                        </td>
                                        <td className="px-6 py-4 text-center">
                                            <span className={`inline-flex px-2 py-0.5 rounded text-xs font-semibold border ${statusClass[r.status]}`}>
                                                {text.statuses[r.status]}
                                            </span>
                                        </td>
                                        <td className="px-6 py-4 text-right text-xs text-[var(--text-secondary)] whitespace-nowrap">
                                            {new Date(r.createdAt).toLocaleString('th-TH', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' })}
                                        </td>
                                        {tab === 'pending' && (
                                            <td className="px-6 py-4">
                                                <div className="flex items-center justify-end gap-2">
                                                    <button
                                                        disabled={busyId === r.id || after < 0}
                                                        onClick={() => decide(r, 'approve')}
                                                        className="btn-bubble inline-flex items-center gap-1 px-3 py-1.5 text-xs disabled:opacity-50"
                                                    >
                                                        <Check className="w-3 h-3" />{text.approve}
                                                    </button>
                                                    <button
                                                        disabled={busyId === r.id}
                                                        onClick={() => decide(r, 'reject')}
                                                        className="btn-bubble-danger inline-flex items-center gap-1 px-3 py-1.5 text-xs disabled:opacity-50"
                                                    >
                                                        <X className="w-3 h-3" />{text.reject}
                                                    </button>
                                                </div>
                                            </td>
                                        )}
                                    </tr>
                                );
                            })}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
}
