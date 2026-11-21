import React from 'react';
import { Wallet, X, Trash2 } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import { useAdmin } from '../../context/admin-context';
import { type PayoutController } from './use-payout';

export function PayoutModal({ payout }: { payout: PayoutController }) {
    const { t } = useAdmin();
    const { payoutModalUser, setPayoutModalUser, payoutModalMonth, payoutAmount, setPayoutAmount, payoutNote, setPayoutNote, payoutSubmitting, handleCreatePayout, handleDeletePayoutItem } = payout;

    if (!(payoutModalUser)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity animate-in fade-in" onClick={() => setPayoutModalUser(null)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-lg overflow-hidden shadow-2xl animate-in fade-in zoom-in-95 duration-200">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between">
                        <div>
                            <h2 className="text-lg font-semibold text-[var(--text-primary)] flex items-center gap-2">
                                <Wallet className="w-5 h-5 text-[var(--bo-accent)]" />
                                {t.ui.recordPayout} ({payoutModalUser.name})
                            </h2>
                            <p className="text-xs text-[var(--text-secondary)] mt-0.5">{t.ui.forMonth} {payoutModalMonth}</p>
                        </div>
                        <button onClick={() => setPayoutModalUser(null)} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>

                    <div className="p-6 space-y-5 max-h-[80vh] overflow-y-auto">
                        {/* Overview cards */}
                        <div className="grid grid-cols-3 gap-2">
                            <div className="bg-[var(--bg-background)] p-3 rounded-lg border border-[var(--border-color)]">
                                <div className="text-[10px] text-[var(--text-secondary)]">{t.ui.thisMonthShare}</div>
                                <div className="text-sm font-semibold text-[var(--text-primary)]">฿ {(payoutModalUser.grossPayout || payoutModalUser.payout || 0).toLocaleString('th-TH')}</div>
                            </div>
                            <div className="bg-[var(--bg-background)] p-3 rounded-lg border border-[var(--border-color)]">
                                <div className="text-[10px] text-[var(--text-secondary)]">{t.ui.paidOut}</div>
                                <div className="text-sm font-semibold text-amber-400">฿ {(payoutModalUser.totalWithdrawn || 0).toLocaleString('th-TH')}</div>
                            </div>
                            <div className="bg-[var(--bg-background)] p-3 rounded-lg border border-[var(--border-color)]">
                                <div className="text-[10px] text-[var(--text-secondary)]">{t.ui.netRemaining}</div>
                                <div className="text-sm font-semibold text-[#23afdc]">฿ {(payoutModalUser.remainingPayout ?? payoutModalUser.payout ?? 0).toLocaleString('th-TH')}</div>
                            </div>
                        </div>

                        {/* Payout Form */}
                        <form onSubmit={(e) => { e.preventDefault(); handleCreatePayout(payoutModalUser.userId); }} className="space-y-3 bg-[var(--bg-background)] p-4 rounded-xl border border-[var(--border-color)]">
                            <div className="text-xs font-semibold text-[var(--text-primary)]">{t.ui.addNewPayout}</div>
                            <div>
                                <div className="flex items-center justify-between mb-1">
                                    <label className="text-[10px] font-semibold text-[var(--text-secondary)] uppercase">{t.ui.amountBahtLabel}</label>
                                    {(payoutModalUser.remainingPayout ?? payoutModalUser.payout ?? 0) > 0 && (
                                        <button
                                            type="button"
                                            onClick={() => setPayoutAmount(String(payoutModalUser.remainingPayout ?? payoutModalUser.payout ?? 0))}
                                            className="text-[10px] text-[#23afdc] hover:underline cursor-pointer"
                                        >
                                            {t.ui.payoutAll} (฿ {(payoutModalUser.remainingPayout ?? payoutModalUser.payout ?? 0).toLocaleString('th-TH')})
                                        </button>
                                    )}
                                </div>
                                <input
                                    type="number"
                                    required
                                    min={1}
                                    step="any"
                                    value={payoutAmount}
                                    onChange={(e) => setPayoutAmount(e.target.value)}
                                    placeholder={t.ui.phAmount}
                                    className="w-full bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] font-semibold focus:outline-none"
                                />
                            </div>
                            <div>
                                <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.noteDetailsLabel}</label>
                                <input
                                    type="text"
                                    value={payoutNote}
                                    onChange={(e) => setPayoutNote(e.target.value)}
                                    placeholder={t.ui.phPayoutNote}
                                    className="w-full bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-lg py-2 px-3 text-xs text-[var(--text-primary)] focus:outline-none"
                                />
                            </div>
                            <button
                                type="submit"
                                disabled={payoutSubmitting}
                                className="btn-bubble w-full py-2 text-xs uppercase font-semibold cursor-pointer"
                            >
                                {t.ui.recordPayout}
                            </button>
                        </form>

                        {/* List of payouts for this month */}
                        <div>
                            <div className="text-xs font-semibold text-[var(--text-primary)] mb-2">{t.ui.payoutHistoryMonth} {payoutModalMonth}</div>
                            {(!payoutModalUser.payouts || payoutModalUser.payouts.length === 0) ? (
                                <div className="text-xs text-[var(--text-secondary)] italic py-3 text-center border border-dashed border-[var(--border-color)] rounded-lg">
                                    {t.ui.noPayoutsThisMonth}
                                </div>
                            ) : (
                                <div className="space-y-2 max-h-48 overflow-y-auto pr-1">
                                    {payoutModalUser.payouts.map((p: any) => (
                                        <div key={p.id} className="flex items-center justify-between p-2.5 rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] text-xs">
                                            <div>
                                                <div className="font-semibold text-amber-400">- ฿ {p.amount.toLocaleString('th-TH')}</div>
                                                <div className="text-[10px] text-[var(--text-secondary)]">{p.note || t.ui.payoutDefaultNote} • {new Date(p.createdAt).toLocaleDateString('th-TH')} {new Date(p.createdAt).toLocaleTimeString('th-TH', { hour: '2-digit', minute: '2-digit' })}</div>
                                            </div>
                                            <button
                                                onClick={() => handleDeletePayoutItem(p.id)}
                                                className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-950/30 transition-colors cursor-pointer"
                                                title={t.ui.deleteThisPayout}
                                            >
                                                <Trash2 className="w-3.5 h-3.5" />
                                            </button>
                                        </div>
                                    ))}
                                </div>
                            )}
                        </div>
                    </div>
                </div>
            </div>
        </ModalPortal>
    );
}
