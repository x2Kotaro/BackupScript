import React from 'react';
import { Wallet, TrendingUp, TrendingDown, PieChart, ArrowUp } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { type FinanceDataController } from '../../hooks/use-finance-data';

export function FinanceSummaryCards({ data }: { data: FinanceDataController }) {
    const { t } = useAdmin();
    const { stats } = data;

    return (
        <div className="grid grid-cols-1 md:grid-cols-4 gap-6 mb-6">
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                <div className="absolute top-0 right-0 p-12 bg-[var(--bo-tone-faint-bg)] rounded-full blur-xl -translate-y-1/2 translate-x-1/2 pointer-events-none group-hover:bg-[var(--bo-tone-soft-bg)] transition-colors"></div>
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.finance.stats.balance}</span>
                    <Wallet className="text-[var(--bo-accent)] w-5 h-5" />
                </div>
                <div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] font-semibold">฿ {stats.balance.toLocaleString()}</div>
                    <div className="text-xs text-[var(--text-secondary)] mt-1">{t.finance.stats.available}</div>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.finance.stats.monthlyIncome}</span>
                    <TrendingUp className="text-[var(--text-secondary)] w-5 h-5" />
                </div>
                <div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] font-semibold">฿ {stats.monthlyIncome.toLocaleString()}</div>
                    <div className="text-xs text-[var(--text-primary)] mt-1 flex items-center gap-1">
                        <ArrowUp className="w-3 h-3" /> {stats.incomeGrowth}% {t.finance.stats.vsLastMonth}
                    </div>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.finance.stats.monthlyExpense}</span>
                    <TrendingDown className="text-[var(--text-secondary)] w-5 h-5" />
                </div>
                <div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] font-semibold">฿ {stats.monthlyExpenses.toLocaleString()}</div>
                    <div className="text-xs text-[var(--text-primary)] mt-1 flex items-center gap-1">
                        {parseFloat(stats.expenseGrowth) >= 0 ? <ArrowUp className="w-3 h-3" /> : <TrendingDown className="w-3 h-3" />}
                        {Math.abs(parseFloat(stats.expenseGrowth))}% {t.finance.stats.vsLastMonth}
                    </div>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.finance.stats.netProfit}</span>
                    <PieChart className="text-[var(--bo-accent)] w-5 h-5" />
                </div>
                <div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] font-semibold">฿ {stats.netProfit.toLocaleString()}</div>
                    <div className="w-full bg-zinc-700 h-1.5 rounded-full mt-2 overflow-hidden">
                        <div className="bg-[var(--bo-accent)] h-1.5 rounded-full" style={{ width: `${Math.min(100, (stats.netProfit / (stats.monthlyIncome || 1)) * 100)}%` }}></div>
                    </div>
                </div>
            </div>
        </div>
    );
}
