import React from 'react';
import Link from 'next/link';
import { Cable, ChevronRight, Search, Unplug, Users, Wifi } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { accountName, useConnections, type OwnerGroup, type RunSummary } from './use-connections';

function Tile({ label, value, icon: Icon }: { label: string; value: number; icon: React.ComponentType<{ className?: string }> }) {
    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5">
            <div className="flex items-center justify-between mb-2">
                <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{label}</span>
                <Icon className="w-4 h-4 text-[var(--bo-accent)]" />
            </div>
            <div className="text-2xl font-semibold text-[var(--text-primary)]">{value.toLocaleString()}</div>
        </div>
    );
}

// Opens the customer's own account page, view-only (/dashboard/kaitan/[robloxId]).
function AccountRow({ account }: { account: RunSummary }) {
    const { timeAgo } = useAdmin();
    return (
        <Link
            href={`/dashboard/kaitan/${encodeURIComponent(account.robloxId)}`}
            className="w-full flex items-center gap-3 px-4 py-3 text-left hover:bg-[var(--bg-surface-hover)] transition-colors cursor-pointer"
        >
            <div className="relative shrink-0">
                {account.avatarUrl ? (
                    <img src={account.avatarUrl} alt="" className="w-9 h-9 rounded-full object-cover border border-[var(--border-color)]" />
                ) : (
                    <div className="w-9 h-9 rounded-full bg-[var(--bo-tone-strong-bg)] border border-[var(--border-color)]" />
                )}
                <span className={`absolute -bottom-0.5 -right-0.5 w-3 h-3 rounded-full border-2 border-[var(--bg-surface)] ${account.online ? 'bg-[var(--bo-accent)]' : 'bg-[var(--text-muted)]'}`} />
            </div>
            <div className="flex-1 min-w-0">
                <div className="text-sm font-semibold text-[var(--text-primary)] truncate">{accountName(account)}</div>
                <div className="text-[10px] text-[var(--text-secondary)] truncate">
                    {account.game} · {account.mode} · ID {account.robloxId}
                </div>
            </div>
            <div className="hidden sm:block w-28">
                <div className="w-full h-1.5 rounded-full bg-[var(--bo-tone-soft-bg)] overflow-hidden">
                    <div className="h-full bg-[var(--bo-accent)]" style={{ width: `${Math.min(100, Math.max(0, account.progress))}%` }} />
                </div>
                <div className="text-[10px] text-[var(--text-secondary)] mt-1 text-right">{Math.round(account.progress)}%</div>
            </div>
            <div className="hidden md:block text-[10px] text-[var(--text-secondary)] w-24 text-right">{timeAgo(account.lastSeenAt)}</div>
            <ChevronRight className="w-4 h-4 text-[var(--text-secondary)] shrink-0" />
        </Link>
    );
}

function OwnerCard({ owner }: { owner: OwnerGroup }) {
    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
            <div className="flex items-center gap-3 px-4 py-3 border-b border-[var(--border-color)] bg-[var(--bg-background)]/40">
                {owner.image ? (
                    <img src={owner.image} alt="" className="w-8 h-8 rounded-full object-cover border border-[var(--border-color)]" />
                ) : (
                    <div className="w-8 h-8 rounded-full bg-gradient-to-tr from-zinc-700 to-zinc-600 border border-[var(--border-color)]" />
                )}
                <div className="flex-1 min-w-0">
                    <div className="text-sm font-semibold text-[var(--text-primary)] truncate">{owner.name || 'Unknown'}</div>
                    <div className="text-[10px] text-[var(--text-secondary)]">Discord {owner.discordId}</div>
                </div>
                <span className="text-xs font-semibold text-[var(--text-primary)]">{owner.online}/{owner.total}</span>
            </div>
            <div className="divide-y divide-[var(--border-color)]">
                {owner.accounts.map((a) => <AccountRow key={a.robloxId} account={a} />)}
            </div>
        </div>
    );
}

export function ConnectionsView() {
    const ctrl = useConnections();
    const { text, tab, setTab, summary, loading, search, setSearch, filteredOwners, blocks, reconnect, busy } = ctrl;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div>
                <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight flex items-center gap-3">
                    <Cable className="w-7 h-7 text-[var(--bo-accent)]" />
                    {text.title}
                </h1>
                <p className="text-[var(--text-secondary)] mt-1 text-sm">{text.subtitle}</p>
            </div>

            <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
                <Tile label={text.owners} value={summary.owners} icon={Users} />
                <Tile label={text.accounts} value={summary.accounts} icon={Cable} />
                <Tile label={text.online} value={summary.online} icon={Wifi} />
                <Tile label={text.disconnected} value={summary.disconnected} icon={Unplug} />
            </div>

            <div className="flex flex-col md:flex-row md:items-center justify-between gap-3">
                <div className="inline-flex rounded-lg border border-[var(--border-color)] overflow-hidden text-xs">
                    {(['connected', 'disconnected'] as const).map((key) => (
                        <button
                            key={key}
                            onClick={() => setTab(key)}
                            className={`px-4 py-2 font-semibold transition-colors cursor-pointer ${tab === key ? 'bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)]' : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                        >
                            {key === 'connected' ? text.connectedTab : `${text.disconnectedTab} (${blocks.length})`}
                        </button>
                    ))}
                </div>
                {tab === 'connected' && (
                    <div className="relative w-full md:w-80">
                        <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-[var(--text-secondary)] pointer-events-none" />
                        <input
                            type="search"
                            value={search}
                            onChange={(e) => setSearch(e.target.value)}
                            placeholder={text.search}
                            maxLength={100}
                            className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2 pl-9 pr-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]"
                        />
                    </div>
                )}
            </div>

            {tab === 'connected' ? (
                filteredOwners.length === 0 ? (
                    <div className="rounded-xl border border-dashed border-[var(--border-color)] p-12 text-center text-sm text-[var(--text-secondary)]">
                        {loading ? '…' : text.empty}
                    </div>
                ) : (
                    <div className="grid grid-cols-1 xl:grid-cols-2 gap-4">
                        {filteredOwners.map((o) => <OwnerCard key={o.discordId} owner={o} />)}
                    </div>
                )
            ) : (
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                                <th className="px-6 py-3 font-semibold">Roblox</th>
                                <th className="px-6 py-3 font-semibold">{text.owner}</th>
                                <th className="px-6 py-3 font-semibold">{text.by}</th>
                                <th className="px-6 py-3 font-semibold">{text.until}</th>
                                <th className="px-6 py-3" />
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)] text-sm">
                            {blocks.length === 0 && (
                                <tr><td colSpan={5} className="px-6 py-12 text-center text-[var(--text-secondary)]">{text.emptyBlocks}</td></tr>
                            )}
                            {blocks.map((b) => (
                                <tr key={b.id}>
                                    <td className="px-6 py-3">
                                        <div className="font-semibold text-[var(--text-primary)]">{b.robloxName || '-'}</div>
                                        <div className="text-[10px] text-[var(--text-secondary)]">ID {b.robloxId}</div>
                                        {b.reason && <div className="text-[10px] text-[var(--text-secondary)] italic mt-0.5">{b.reason}</div>}
                                    </td>
                                    <td className="px-6 py-3 text-xs text-[var(--text-secondary)]">{b.ownerDiscordId ? `Discord ${b.ownerDiscordId}` : '-'}</td>
                                    <td className="px-6 py-3 text-xs text-[var(--text-primary)]">{b.blockedByName || b.blockedBy}</td>
                                    <td className="px-6 py-3 text-xs text-[var(--text-secondary)] whitespace-nowrap">
                                        {b.expiresAt ? new Date(b.expiresAt).toLocaleString('th-TH', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' }) : text.forever}
                                    </td>
                                    <td className="px-6 py-3 text-right">
                                        <button disabled={busy} onClick={() => reconnect(b.robloxId)} className="btn-bubble-soft px-3 py-1.5 text-xs disabled:opacity-50">
                                            {text.reconnect}
                                        </button>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            )}

            <p className="text-[10px] text-[var(--text-muted)]">{text.perProcessNote}</p>
        </div>
    );
}
