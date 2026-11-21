import React from 'react';
import { RefreshCw, Calendar } from 'lucide-react';
import { prevMonthKey } from '../../lib/month';
import { useAdmin } from '../../context/admin-context';
import { usePayroll } from './use-payroll';
import { usePayout } from '../finance/use-payout';
import { PayoutModal } from '../finance/payout-modal';

export function PayrollView() {
    const { t } = useAdmin();
    const payroll = usePayroll();
    const { payrollMonth, setPayrollMonth, payrollData, payrollLoading, fetchPayroll, payrollTotals, payrollMonthClosed } = payroll;
    const payout = usePayout(() => payroll.fetchPayroll(payroll.payrollMonth));
    const { openPayout } = payout;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {t.payroll.title}
                    </h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">
                        {t.payroll.subtitle}
                    </p>
                </div>
                <div className="flex items-center gap-2 flex-wrap">
                    <label className="text-xs text-[var(--text-secondary)]">{t.payroll.month}</label>
                    <input
                        type="month"
                        value={payrollMonth}
                        onChange={(e) => setPayrollMonth(e.target.value || prevMonthKey())}
                        className="bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-1.5 px-3 text-xs text-[var(--text-primary)] focus:outline-none"
                    />
                    <button
                        onClick={() => fetchPayroll(payrollMonth)}
                        disabled={payrollLoading}
                        className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-40"
                    >
                        <RefreshCw className={`w-4 h-4 ${payrollLoading ? 'animate-spin' : ''}`} />
                        {t.ui.refresh}
                    </button>
                </div>
            </div>

            {/* Whether the figures below are final or still moving */}
            <div className={`rounded-xl border px-4 py-3 text-xs flex items-start gap-2 ${payrollMonthClosed
                ? 'border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)]'
                : 'border-amber-500/30 bg-amber-500/5 text-amber-300'}`}>
                <Calendar className="w-4 h-4 shrink-0 mt-0.5" />
                <span>{payrollMonthClosed ? t.payroll.closed : t.payroll.stillOpen}</span>
            </div>

            {payrollLoading && (
                <div className="p-6 text-center text-xs text-[var(--text-secondary)]">{t.payroll.loading}</div>
            )}

            {!payrollLoading && payrollData && (
                <>
                    <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
                        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-4">
                            <div className="text-[10px] text-[var(--text-secondary)] uppercase tracking-tight">{t.payroll.base}</div>
                            <div className="text-xl font-semibold text-[var(--text-primary)] mt-1">฿ {(payrollData.base || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}</div>
                        </div>
                        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-4">
                            <div className="text-[10px] text-[var(--text-secondary)] uppercase tracking-tight">{t.payroll.totalDue}</div>
                            <div className="text-xl font-semibold text-[var(--text-primary)] mt-1">฿ {payrollTotals.owed.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</div>
                        </div>
                        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-4">
                            <div className="text-[10px] text-[var(--text-secondary)] uppercase tracking-tight">{t.payroll.totalPaid}</div>
                            <div className="text-xl font-semibold text-amber-400 mt-1">฿ {payrollTotals.paid.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</div>
                        </div>
                        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-4">
                            <div className="text-[10px] text-[var(--text-secondary)] uppercase tracking-tight">{t.payroll.outstanding}</div>
                            <div className="text-xl font-semibold text-[#23afdc] mt-1">฿ {payrollTotals.outstanding.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</div>
                        </div>
                    </div>

                    <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                        <div className="overflow-x-auto">
                            <table className="w-full text-left border-collapse">
                                <thead className="text-[10px] uppercase text-[var(--text-secondary)] border-b border-[var(--border-color)]">
                                    <tr>
                                        <th className="px-4 py-3 font-normal tracking-tight">{t.payroll.partner}</th>
                                        <th className="px-4 py-3 font-normal tracking-tight text-center">{t.payroll.percent}</th>
                                        <th className="px-4 py-3 font-normal tracking-tight text-right">{t.payroll.gross}</th>
                                        <th className="px-4 py-3 font-normal tracking-tight text-right">{t.payroll.paid}</th>
                                        <th className="px-4 py-3 font-normal tracking-tight text-right">{t.payroll.remaining}</th>
                                        <th className="px-4 py-3 font-normal tracking-tight text-right">{t.payroll.action}</th>
                                    </tr>
                                </thead>
                                <tbody className="text-xs">
                                    {(payrollData.shares || []).length === 0 && (
                                        <tr>
                                            <td colSpan={6} className="px-4 py-6 text-center text-[var(--text-secondary)] italic">
                                                {t.payroll.empty}
                                            </td>
                                        </tr>
                                    )}
                                    {(payrollData.shares || []).map((s: any) => {
                                        const remaining = s.remainingPayout ?? s.payout ?? 0;
                                        return (
                                            <tr key={s.id} className="border-b border-[var(--border-color)] last:border-0">
                                                <td className="px-4 py-3">
                                                    <div className="flex items-center gap-2">
                                                        {s.image && (
                                                            <img src={s.image} alt="" className="w-7 h-7 rounded-full object-cover border border-[var(--border-color)]" />
                                                        )}
                                                        <div>
                                                            <div className="text-[var(--text-primary)]">{s.name}</div>
                                                            <div className="text-[10px] text-[var(--text-secondary)]">{s.discordId}</div>
                                                        </div>
                                                    </div>
                                                </td>
                                                <td className="px-4 py-3 text-center text-[var(--text-secondary)]">{s.percent}%</td>
                                                <td className="px-4 py-3 text-right text-[var(--text-primary)]">฿ {(s.grossPayout || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}</td>
                                                <td className="px-4 py-3 text-right text-amber-400">฿ {(s.totalWithdrawn || 0).toLocaleString('th-TH', { minimumFractionDigits: 2 })}</td>
                                                <td className="px-4 py-3 text-right text-[#23afdc]">฿ {remaining.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</td>
                                                <td className="px-4 py-3 text-right">
                                                    {remaining > 0 ? (
                                                        <button
                                                            onClick={() => openPayout(s, payrollMonth)}
                                                            className="btn-bubble px-3 py-1.5 text-[11px] cursor-pointer"
                                                        >
                                                            {t.payroll.pay}
                                                        </button>
                                                    ) : (
                                                        <span className="text-[10px] text-[var(--text-secondary)] italic">{t.payroll.settled}</span>
                                                    )}
                                                </td>
                                            </tr>
                                        );
                                    })}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </>
            )}
            <PayoutModal payout={payout} />
        </div>
    );
}
