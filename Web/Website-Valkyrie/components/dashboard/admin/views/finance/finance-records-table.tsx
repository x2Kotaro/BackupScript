import React from 'react';
import { Filter, Plus, MoreVertical, ChevronLeft, ChevronRight, Trash2, Minus, Edit } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useAdmin } from '../../context/admin-context';
import { type FinanceDataController } from '../../hooks/use-finance-data';
import { type FinanceController } from './use-finance';

export function FinanceRecordsTable({ data, finance }: { data: FinanceDataController; finance: FinanceController }) {
    const { t } = useAdmin();
    const { financeRecords } = data;
    const { activeDropdown, setActiveDropdown, handleEditTransaction, handleDeleteTransaction } = finance;

    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
            <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between gap-4">
                <h3 className="text-[var(--text-primary)] font-semibold text-sm whitespace-nowrap">{t.finance.table.title}</h3>
                <div className="flex gap-2 w-full md:w-auto">
                    <div className="w-full md:w-64">
                        <Dropdown
                            fullWidth
                            size="sm"
                            aria-label={t.finance.table.title}
                            leadingIcon={<Filter className="w-3 h-3" />}
                            defaultValue={t.finance.table.filter.all}
                            options={[
                                { value: t.finance.table.filter.all, label: t.finance.table.filter.all },
                                { value: t.finance.table.filter.income, label: t.finance.table.filter.income },
                                { value: t.finance.table.filter.expense, label: t.finance.table.filter.expense },
                                { value: t.finance.table.filter.highValue, label: t.finance.table.filter.highValue },
                            ]}
                        />
                    </div>
                </div>
            </div>

            <div className="overflow-x-auto">
                <table className="w-full text-left border-collapse">
                    <thead>
                        <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.finance.table.category}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.finance.table.type}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.finance.table.amount}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.finance.table.detail}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.finance.table.dateTime}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.finance.table.manage}</th>
                        </tr>
                    </thead>
                    <tbody className="divide-y divide-[var(--border-color)] text-sm">
                        {(() => {
                            const allRecords = [
                                ...financeRecords.transactions.map(tr => ({ ...tr, displayType: 'income' })),
                                ...financeRecords.expenses.map(ex => ({ ...ex, displayType: 'expense', createdAt: ex.date }))
                            ].sort((a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime());

                            if (allRecords.length === 0) {
                                return (
                                    <tr>
                                        <td colSpan={6} className="px-6 py-10 text-center text-[var(--text-secondary)] italic">
                                            {t.emptyStates.noTransactions}
                                        </td>
                                    </tr>
                                );
                            }

                            return allRecords.slice(0, 50).map((record: any, idx) => (
                                <tr key={idx} className="group hover:bg-[var(--bg-surface-hover)] transition-colors">
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-3">
                                            <div className={`w-8 h-8 rounded-lg flex items-center justify-center shrink-0 border ${record.displayType === 'income'
                                                ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                                : 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]'
                                                }`}>
                                                {record.displayType === 'income' ? <Plus className="w-4 h-4" /> : <Minus className="w-4 h-4" />}
                                            </div>
                                            <span className="text-[var(--text-primary)] font-prompt">
                                                {record.category || (record.displayType === 'income' ? 'Income' : 'Other')}
                                            </span>
                                        </div>
                                    </td>
                                    <td className="px-6 py-4">
                                        <span className={`inline-flex items-center gap-1.5 px-2 py-1 rounded text-xs font-semibold border ${record.displayType === 'income'
                                            ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                            : 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]'
                                            }`}>
                                            <span className={`w-1.5 h-1.5 rounded-full ${record.displayType === 'income' ? 'bg-[var(--bo-accent)]' : 'border border-[var(--text-muted)]'}`}></span>
                                            {record.displayType === 'income' ? t.ui.income : t.ui.expense}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-[var(--text-primary)] font-semibold">
                                        {record.displayType === 'income' ? '+' : '-'} ฿ {record.amount.toLocaleString()}
                                    </td>
                                    <td className="px-6 py-4 text-[var(--text-secondary)] text-xs font-semibold">
                                        {record.detail || record.description || record.user?.name || '-'}
                                        {(record.detail?.startsWith('[Bank Transfer]') || record.detail?.startsWith('[TrueMoney Gift]')) && record.user && (
                                            <div className="flex items-center gap-2 mt-1.5">
                                                <div className={`w-6 h-6 rounded-full flex items-center justify-center text-[10px] font-semibold border shrink-0 overflow-hidden ${!record.user.image ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-secondary)] border-[var(--bo-tone-soft-border)]' : 'border-[var(--border-color)]'}`}>
                                                    {record.user.image ? (
                                                        <img src={record.user.image} alt="" className="w-full h-full object-cover" />
                                                    ) : (
                                                        (record.user.name || 'U')[0].toUpperCase()
                                                    )}
                                                </div>
                                                <div className="flex flex-col min-w-0">
                                                    <span className="text-[var(--text-primary)] truncate max-w-[160px]">{record.user.name || 'Unknown'}</span>
                                                    <span className="text-[10px] font-normal">ID: {record.user.discordId || '-'}</span>
                                                </div>
                                            </div>
                                        )}
                                    </td>
                                    <td className="px-6 py-4 text-right text-[var(--text-secondary)] font-semibold text-xs whitespace-nowrap">
                                        {new Date(record.createdAt).toLocaleDateString('th-TH')} • {new Date(record.createdAt).toLocaleTimeString('th-TH', { hour: '2-digit', minute: '2-digit' })}
                                    </td>
                                    <td className="px-6 py-4 text-right">
                                        <div className="relative">
                                            <button
                                                onClick={() => setActiveDropdown(activeDropdown === `${record.id}-${idx}` ? null : `${record.id}-${idx}`)}
                                                className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors cursor-pointer"
                                            >
                                                <MoreVertical className="w-4 h-4" />
                                            </button>

                                            {activeDropdown === `${record.id}-${idx}` && (
                                                <div className="absolute right-0 top-full mt-1 w-36 bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-lg shadow-lg z-50">
                                                    <button
                                                        onClick={() => handleEditTransaction(record)}
                                                        className="w-full flex items-center gap-2 px-3 py-2 text-sm text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-colors text-left"
                                                    >
                                                        <Edit className="w-3 h-3" />
                                                        {t.ui.edit}
                                                    </button>
                                                    <button
                                                        onClick={() => handleDeleteTransaction(record)}
                                                        className="w-full flex items-center gap-2 px-3 py-2 text-sm text-[var(--text-primary)] hover:bg-[var(--bo-tone-soft-bg)] transition-colors text-left"
                                                    >
                                                        <Trash2 className="w-3 h-3" />
                                                        {t.ui.delete}
                                                    </button>
                                                </div>
                                            )}
                                        </div>
                                    </td>
                                </tr>
                            ));
                        })()}
                    </tbody>
                </table>
            </div>

            {/* Pagination */}
            <div className="p-4 border-t border-[var(--border-color)] flex items-center justify-between">
                <span className="text-xs text-[var(--text-secondary)]">{t.customers.table.showing} 1-6 {t.customers.table.from} 142 {t.customers.table.items}</span>
                <div className="flex gap-1">
                    <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all disabled:opacity-50 cursor-pointer">
                        <ChevronLeft className="w-4 h-4" />
                    </button>
                    <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--bo-tone-soft-border)] bg-[var(--bo-tone-soft-bg)] text-[var(--bo-accent)] transition-all font-semobold text-xs cursor-pointer">1</button>
                    <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all font-semobold text-xs cursor-pointer">2</button>
                    <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all font-semobold text-xs cursor-pointer">3</button>
                    <span className="w-8 h-8 flex items-center justify-center text-[var(--text-secondary)]">...</span>
                    <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all cursor-pointer">
                        <ChevronRight className="w-4 h-4" />
                    </button>
                </div>
            </div>
        </div>
    );
}
