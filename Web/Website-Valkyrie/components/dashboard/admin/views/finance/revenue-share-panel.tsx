import React from 'react';
import { PieChart } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { currentMonthKey } from '../../lib/month';
import { useAdmin } from '../../context/admin-context';
import { type RevenueShareController } from './use-revenue-share';
import { type PayoutController } from './use-payout';

/** Revenue share — owner sees the whole roster, an admin only their own slice. */
export function RevenueSharePanel({ share, payout }: { share: RevenueShareController; payout: PayoutController }) {
    const { t, isOwnerUser } = useAdmin();
    const { shareMonth, setShareMonth, shareData, shareLoading, shareDrafts, setShareDrafts, shareSavingId, newShareId, setNewShareId, newSharePercent, setNewSharePercent, handleSaveShare, handleRemoveShare, handleChangeShareBase } = share;
    const { openPayout } = payout;

    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden mb-6">
            <div className="p-4 border-b border-[var(--border-color)] flex flex-col md:flex-row md:items-center justify-between gap-4">
                <div className="flex items-center gap-2">
                    <PieChart className="w-4 h-4 text-[var(--bo-accent)]" />
                    <div>
                        <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.finance.share.title}</h3>
                        <p className="text-xs text-[var(--text-secondary)]">
                            {isOwnerUser ? t.finance.share.subtitleOwner : t.finance.share.subtitleSelf}
                        </p>
                    </div>
                </div>
                <div className="flex items-center gap-2 flex-wrap">
                    <label className="text-xs text-[var(--text-secondary)]">{t.finance.share.month}</label>
                    <input
                        type="month"
                        value={shareMonth}
                        onChange={(e) => setShareMonth(e.target.value || currentMonthKey())}
                        className="bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-1.5 px-3 text-xs text-[var(--text-primary)] focus:outline-none"
                    />
                    {isOwnerUser && (
                        <Dropdown
                            size="sm"
                            aria-label={t.finance.share.month}
                            value={shareData?.baseMode || 'net'}
                            onChange={(v) => handleChangeShareBase(v as 'net' | 'gross')}
                            options={[
                                { value: 'net', label: t.finance.share.baseNet },
                                { value: 'gross', label: t.finance.share.baseGross },
                            ]}
                        />
                    )}
                </div>
            </div>

            {shareLoading && (
                <div className="p-6 text-center text-xs text-[var(--text-secondary)]">Loading...</div>
            )}

            {!shareLoading && shareData && (
                <div className="p-4 space-y-4">
                    {/* Pool tiles */}
                    <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                        <div className="rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] p-3">
                            <div className="text-[10px] uppercase tracking-tight text-[var(--text-secondary)]">{t.finance.share.pool}</div>
                            <div className="text-lg font-semibold text-[var(--text-primary)]">฿ {(shareData.base || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}</div>
                            <div className="text-[10px] text-[var(--text-muted)] mt-0.5">
                                {shareData.baseMode === 'gross' ? t.finance.share.baseGross : t.finance.share.baseNet}
                            </div>
                        </div>
                        {isOwnerUser ? (
                            <>
                                <div className="rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] p-3">
                                    <div className="text-[10px] uppercase tracking-tight text-[var(--text-secondary)]">{t.finance.share.allocated}</div>
                                    <div className="text-lg font-semibold text-[var(--text-primary)]">{shareData.allocatedPercent}%</div>
                                    <div className="w-full bg-[var(--bo-tone-soft-bg)] h-1.5 rounded-full mt-2 overflow-hidden">
                                        <div className="bg-[var(--bo-accent)] h-1.5 rounded-full" style={{ width: `${Math.min(100, shareData.allocatedPercent || 0)}%` }}></div>
                                    </div>
                                </div>
                                <div className="rounded-lg border border-dashed border-[var(--bo-tone-strong-border)] bg-transparent p-3">
                                    <div className="text-[10px] uppercase tracking-tight text-[var(--text-secondary)]">{t.finance.share.unallocated}</div>
                                    <div className="text-lg font-semibold text-[var(--text-primary)]">{shareData.unallocatedPercent}%</div>
                                    <div className="text-[10px] text-[var(--text-muted)] mt-0.5">฿ {(shareData.unallocatedAmount || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}</div>
                                </div>
                            </>
                        ) : (
                            <>
                                <div className="rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] p-3">
                                    <div className="text-[10px] uppercase tracking-tight text-[var(--text-secondary)]">{t.finance.share.myShare}</div>
                                    <div className="text-lg font-semibold text-[var(--text-primary)]">{shareData.share ? `${shareData.share.percent}%` : '—'}</div>
                                </div>
                                <div className="rounded-lg border border-[var(--bo-tone-strong-border)] bg-[var(--bo-tone-strong-bg)] p-3">
                                    <div className="text-[10px] uppercase tracking-tight text-[var(--text-secondary)]">{t.finance.share.myPayout}</div>
                                    <div className="text-lg font-semibold text-[var(--text-primary)]">
                                        ฿ {(shareData.share?.payout || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}
                                    </div>
                                    {!shareData.share && (
                                        <div className="text-[10px] text-[var(--text-muted)] mt-0.5">{t.finance.share.noShare}</div>
                                    )}
                                </div>
                            </>
                        )}
                    </div>

                    {/* Owner roster */}
                    {isOwnerUser && (
                        <div className="overflow-x-auto rounded-lg border border-[var(--border-color)]">
                            <table className="w-full text-left">
                                <thead className="bg-[var(--bg-background)] text-[10px] uppercase tracking-tight text-[var(--text-secondary)]">
                                    <tr>
                                        <th className="px-4 py-2 font-semibold">{t.finance.share.member}</th>
                                        <th className="px-4 py-2 font-semibold w-28">{t.finance.share.percent}</th>
                                        <th className="px-4 py-2 font-semibold text-right">{t.ui.grossShare}</th>
                                        <th className="px-4 py-2 font-semibold text-right">{t.ui.paidOut}</th>
                                        <th className="px-4 py-2 font-semibold text-right">{t.ui.netRemaining}</th>
                                        <th className="px-4 py-2 font-semibold text-right w-56">{t.finance.share.actions}</th>
                                    </tr>
                                </thead>
                                <tbody className="divide-y divide-[var(--border-color)]">
                                    {(shareData.shares || []).length === 0 && (
                                        <tr>
                                            <td colSpan={6} className="px-4 py-6 text-center text-xs text-[var(--text-secondary)]">{t.finance.share.empty}</td>
                                        </tr>
                                    )}
                                    {(shareData.shares || []).map((s: any) => (
                                        <tr key={s.id}>
                                            <td className="px-4 py-3">
                                                <div className="flex items-center gap-2">
                                                    {s.image ? (
                                                        <img src={s.image} alt="" className="w-7 h-7 rounded-full object-cover border border-[var(--border-color)]" />
                                                    ) : (
                                                        <div className="w-7 h-7 rounded-full bg-gradient-to-tr from-zinc-700 to-zinc-600 border border-[var(--border-color)]"></div>
                                                    )}
                                                    <div>
                                                        <div className="text-sm font-semibold text-[var(--text-primary)]">{s.name}</div>
                                                        <div className="text-[10px] text-[var(--text-muted)] font-semibold tracking-wide">{s.discordId}</div>
                                                    </div>
                                                    {s.role === 'owner' && (
                                                        <span className="ml-1 px-2 py-0.5 rounded text-[10px] font-semibold bg-[var(--bo-tone-strong-bg)] border border-[var(--bo-tone-strong-border)] text-[var(--text-primary)]">
                                                            {t.finance.share.owner}
                                                        </span>
                                                    )}
                                                </div>
                                            </td>
                                            <td className="px-4 py-3">
                                                <div className="flex items-center gap-1">
                                                    <input
                                                        type="number"
                                                        min={0}
                                                        max={100}
                                                        step="0.1"
                                                        value={shareDrafts[s.discordId] ?? String(s.percent)}
                                                        onChange={(e) => setShareDrafts({ ...shareDrafts, [s.discordId]: e.target.value })}
                                                        className="w-20 bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-1 px-2 text-sm text-[var(--text-primary)] focus:outline-none"
                                                    />
                                                    <span className="text-xs text-[var(--text-secondary)]">%</span>
                                                </div>
                                            </td>
                                            {/* Gross */}
                                            <td className="px-4 py-3 text-right text-xs font-semibold text-[var(--text-secondary)]">
                                                ฿ {(s.grossPayout ?? s.payout ?? 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}
                                            </td>
                                            {/* Withdrawn */}
                                            <td className="px-4 py-3 text-right">
                                                <div className="text-xs font-semibold text-amber-400">
                                                    ฿ {(s.totalWithdrawn || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}
                                                </div>
                                                {s.payouts && s.payouts.length > 0 && (
                                                    <button
                                                        onClick={() => openPayout(s, shareMonth)}
                                                        className="text-[10px] text-amber-500/70 hover:text-amber-300 underline cursor-pointer mt-0.5"
                                                    >
                                                        {s.payouts.length} {t.ui.itemsUnit}
                                                    </button>
                                                )}
                                            </td>
                                            {/* Remaining */}
                                            <td className="px-4 py-3 text-right text-sm font-semibold text-[#23afdc]">
                                                ฿ {(s.remainingPayout ?? s.payout ?? 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}
                                            </td>
                                            {/* Actions */}
                                            <td className="px-4 py-3 text-right">
                                                <div className="flex items-center justify-end gap-1.5 flex-wrap">
                                                    <button
                                                        onClick={() => openPayout(s, shareMonth)}
                                                        className="btn-bubble px-2.5 py-1 text-xs whitespace-nowrap"
                                                    >
                                                        {t.ui.addPayoutShort}
                                                    </button>
                                                    <button
                                                        onClick={() => handleSaveShare(s.discordId, shareDrafts[s.discordId] ?? String(s.percent))}
                                                        disabled={shareSavingId === s.discordId}
                                                        className="btn-bubble-soft px-2.5 py-1 text-xs"
                                                    >
                                                        {t.finance.share.save}
                                                    </button>
                                                    <button
                                                        onClick={() => handleRemoveShare(s.discordId)}
                                                        className="btn-bubble-danger px-2.5 py-1 text-xs"
                                                    >
                                                        {t.finance.share.remove}
                                                    </button>
                                                </div>
                                            </td>
                                        </tr>
                                    ))}
                                </tbody>
                            </table>
                        </div>
                    )}

                    {/* Owner: add / update a member's slice */}
                    {isOwnerUser && (
                        <div className="rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] p-3">
                            <div className="text-xs font-semibold text-[var(--text-primary)] mb-2">{t.finance.share.addTitle}</div>
                            <div className="flex flex-col sm:flex-row gap-2">
                                <input
                                    value={newShareId}
                                    onChange={(e) => setNewShareId(e.target.value)}
                                    placeholder={t.finance.share.discordId}
                                    className="flex-1 bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] font-semibold tracking-wide focus:outline-none"
                                />
                                <input
                                    type="number"
                                    min={0}
                                    max={100}
                                    step="0.1"
                                    value={newSharePercent}
                                    onChange={(e) => setNewSharePercent(e.target.value)}
                                    placeholder="%"
                                    className="w-full sm:w-28 bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none"
                                />
                                <button
                                    onClick={() => handleSaveShare(newShareId, newSharePercent)}
                                    disabled={shareSavingId === newShareId}
                                    className="btn-bubble px-4 py-2 text-sm"
                                >
                                    {t.finance.share.save}
                                </button>
                            </div>
                        </div>
                    )}

                    {/* Payout history for the signed-in member */}
                    {(shareData.history || []).length > 0 && (
                        <div>
                            <div className="text-xs font-semibold text-[var(--text-primary)] mb-2">{t.finance.share.history}</div>
                            <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-2">
                                {shareData.history.map((h: any) => (
                                    <div key={h.month} className={`rounded-lg border p-2 ${h.month === shareData.month ? 'border-[var(--text-primary)]' : 'border-[var(--border-color)]'}`}>
                                        <div className="text-[10px] text-[var(--text-muted)]">{h.month}</div>
                                        <div className="text-sm font-semibold text-[var(--text-primary)]">
                                            ฿ {(h.myPayout || 0).toLocaleString('th-TH')}
                                        </div>
                                        {isOwnerUser && (
                                            <div className="text-[10px] text-[var(--text-secondary)]">
                                                {t.finance.share.pool}: ฿ {(h.base || 0).toLocaleString('th-TH')}
                                            </div>
                                        )}
                                    </div>
                                ))}
                            </div>
                        </div>
                    )}
                </div>
            )}
        </div>
    );
}
