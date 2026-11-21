import React from 'react';
import { Users, CheckCircle, Filter, ChevronLeft, ChevronRight, UserPlus, Receipt, Eye, Search } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useAdmin } from '../../context/admin-context';
import { useCustomers } from './use-customers';
import { CustomerModal } from './customer-modal';

export function CustomersView() {
    const { t } = useAdmin();
    const customersCtrl = useCustomers();
    const { customerStats, openCustomerModal, customerSearch, setCustomerSearch, filteredCustomers } = customersCtrl;

    return (
        <>
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.customers.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.customers.subtitle}</p>
                </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-4 gap-6 mb-6">
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="absolute top-0 right-0 p-12 bg-[var(--bo-tone-faint-bg)] rounded-full blur-xl -translate-y-1/2 translate-x-1/2 pointer-events-none group-hover:bg-[var(--bo-tone-soft-bg)] transition-colors"></div>
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.customers.stats.totalCustomers}</span>
                        <Users className="text-[var(--bo-accent)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold text-[var(--text-primary)] font-prompt">{customerStats.totalCustomers.toLocaleString()}</div>
                        <div className="text-xs text-[var(--text-secondary)] mt-1">{t.customers.stats.registered}</div>
                    </div>
                </div>
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.customers.stats.newCustomers}</span>
                        <UserPlus className="text-[var(--text-secondary)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold text-[var(--text-primary)] font-prompt">+{customerStats.newToday.toLocaleString()}</div>
                        <div className="text-xs text-[var(--text-primary)] mt-1 flex items-center gap-1">
                            <span className="w-1.5 h-1.5 rounded-full bg-[var(--bo-accent)]"></span> {t.customers.stats.today}
                        </div>
                    </div>
                </div>
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.customers.stats.activeCustomers}</span>
                        <CheckCircle className="text-[var(--text-primary)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold text-[var(--text-primary)] font-prompt">{customerStats.activeCustomers.toLocaleString()}</div>
                        <div className="text-xs text-[var(--text-secondary)] mt-1">{t.customers.stats.recentTrans}</div>
                    </div>
                </div>
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.customers.stats.totalTrans}</span>
                        <Receipt className="text-[var(--text-secondary)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold font-prompt">{customerStats.totalTransactions.toLocaleString()}</div>
                        <div className="text-xs text-[var(--text-secondary)] mt-1">{t.customers.stats.allRecords}</div>
                    </div>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between gap-4">
                    <h3 className="text-[var(--text-primary)] font-semibold text-sm whitespace-nowrap">{t.customers.table.title}</h3>
                    <div className="flex flex-col sm:flex-row gap-2 w-full md:w-auto">
                        <div className="relative w-full md:w-72">
                            <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-[var(--text-secondary)] pointer-events-none" />
                            <input
                                type="search"
                                value={customerSearch}
                                onChange={(e) => setCustomerSearch(e.target.value)}
                                placeholder={t.customers.table.search}
                                aria-label={t.customers.table.search}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2 pl-9 pr-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)] transition-all"
                            />
                        </div>
                        <div className="w-full md:w-64">
                            <Dropdown
                                fullWidth
                                size="sm"
                                aria-label={t.customers.table.title}
                                leadingIcon={<Filter className="w-3 h-3" />}
                                defaultValue={t.customers.table.filter.all}
                                options={[
                                    { value: t.customers.table.filter.all, label: t.customers.table.filter.all },
                                    { value: t.customers.table.filter.withTrans, label: t.customers.table.filter.withTrans },
                                    { value: t.customers.table.filter.noTrans, label: t.customers.table.filter.noTrans },
                                    { value: t.customers.table.filter.new, label: t.customers.table.filter.new },
                                ]}
                            />
                        </div>
                    </div>
                </div>

                <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                                <th className="px-6 py-4 font-semibold tracking-tight">{t.customers.table.customer}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.customers.table.joinDate}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.customers.table.lastActive}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.customers.table.transCount}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.customers.table.status}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.customers.table.action}</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)] text-sm">
                            {filteredCustomers.length === 0 && customerSearch.trim() && (
                                <tr>
                                    <td colSpan={6} className="px-6 py-12 text-center text-sm text-[var(--text-secondary)]">{t.customers.table.noResults}</td>
                                </tr>
                            )}
                            {filteredCustomers.map((customer) => (
                                <tr key={customer.id} className="group hover:bg-[var(--bg-surface-hover)] transition-colors">
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-4">
                                            <div className={`w-10 h-10 rounded-full flex items-center justify-center shrink-0 border border-[var(--border-color)] text-xs font-semibold overflow-hidden ${!customer.image ? `bg-gradient-to-br ${customer.color}` : ''}`}>
                                                {customer.image ? (
                                                    <img src={customer.image} alt="" className="w-full h-full object-cover" />
                                                ) : (
                                                    customer.initials
                                                )}
                                            </div>
                                            <div>
                                                <div className="font-semibold text-[var(--text-primary)] text-base">{customer.name}</div>
                                                <div className="text-xs text-[var(--text-secondary)]">{customer.email}</div>
                                            </div>
                                        </div>
                                    </td>
                                    <td className="px-6 py-4 text-center text-[var(--text-secondary)] font-semibold text-xs">{customer.joinDate}</td>
                                    <td className="px-6 py-4 text-center text-[var(--text-secondary)] font-semibold text-xs">{customer.lastTransactionTime}</td>
                                    <td className="px-6 py-4 text-center">
                                        <span className="inline-flex items-center px-3 py-1 rounded-full text-xs font-semibold bg-[var(--bo-tone-soft-bg)] text-[var(--bo-accent)] border border-[var(--bo-tone-soft-border)] font-semibold">
                                            {customer.transactionCount} {t.customers.table.items}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${customer.status === 'Active' ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]' :
                                            customer.status === 'Banned' ? 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]' :
                                                'bg-transparent text-[var(--text-muted)] border-dashed border-[var(--bo-tone-strong-border)]'
                                            }`}>
                                            {customer.status}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-right">
                                        <button
                                            onClick={() => openCustomerModal(customer)}
                                            className="btn-bubble-soft inline-flex items-center gap-1 px-4 py-1.5 text-[var(--bo-accent)]! text-xs"
                                        >
                                            <Eye className="w-4 h-4" />
                                            {t.customers.table.viewDetail}
                                        </button>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>

                <div className="p-4 border-t border-[var(--border-color)] flex items-center justify-between">
                    <span className="text-xs text-[var(--text-secondary)]">{t.customers.table.showing} {filteredCustomers.length ? 1 : 0}-{filteredCustomers.length} {t.customers.table.from} {customerStats.totalCustomers.toLocaleString()} {t.customers.table.customer}</span>
                    <div className="flex gap-1">
                        <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all disabled:opacity-50 cursor-pointer">
                            <ChevronLeft className="w-4 h-4" />
                        </button>
                        <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--bo-tone-soft-border)] bg-[var(--bo-tone-soft-bg)] text-[var(--bo-accent)] transition-all font-semibold text-xs cursor-pointer">
                            1
                        </button>
                        <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all font-semibold text-xs cursor-pointer">
                            2
                        </button>
                        <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all font-semibold text-xs cursor-pointer">
                            3
                        </button>
                        <span className="w-8 h-8 flex items-center justify-center text-[var(--text-secondary)]">...</span>
                        <button className="w-8 h-8 flex items-center justify-center rounded border border-[var(--border-color)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:border-[var(--border-color)] transition-all cursor-pointer">
                            <ChevronRight className="w-4 h-4" />
                        </button>
                    </div>
                </div>
            </div>
            <CustomerModal customersCtrl={customersCtrl} />
        </>
    );
}
