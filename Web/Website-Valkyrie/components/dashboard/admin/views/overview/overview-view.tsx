import React from 'react';
import { TrendingUp, TrendingDown, CreditCard, Zap, PlusSquare, FileText, Package } from 'lucide-react';
import { AreaChart, Area, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';
import { useAdmin } from '../../context/admin-context';
import { useFinanceData } from '../../hooks/use-finance-data';
import { useCatalog } from '../../hooks/use-catalog';

export function OverviewView() {
    const { t } = useAdmin();
    const data = useFinanceData();
    const { stats, chartData, financeRecords } = data;
    const catalog = useCatalog();
    const { lowStockItems } = catalog;
    const [selectedTimeRange, setSelectedTimeRange] = React.useState<'7D' | '30D'>('7D');

    return (
        <>
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.dashboard.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.dashboard.subtitle}</p>
                </div>
                <div className="flex items-center gap-2">
                    <span className="px-2 py-1 bg-[var(--bo-tone-soft-bg)] border border-[var(--bo-tone-soft-border)] text-[var(--bo-accent)] text-xs rounded font-semibold">{t.header.liveData}</span>
                    <span className="text-[var(--text-secondary)] text-xs font-semibold">UTC +7</span>
                </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-12 gap-6 auto-rows-min">
                {/* Total Balance Chart */}
                <div className="col-span-1 md:col-span-8 lg:col-span-7 relative group overflow-hidden rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)]">
                    <div className="absolute top-0 right-0 p-32 bg-[var(--bo-tone-faint-bg)] rounded-full blur-3xl -translate-y-1/2 translate-x-1/2 pointer-events-none"></div>
                    <div className="p-6 h-full flex flex-col justify-between">
                        <div className="flex items-start justify-between">
                            <div>
                                <h3 className="text-[var(--text-secondary)] text-sm font-semibold mb-1">{t.dashboard.totalBalance}</h3>
                                <div className="text-4xl font-semibold text-[var(--text-primary)] tracking-tight font-prompt glow-text">฿ {stats.balance.toLocaleString()}</div>
                                <div className="flex items-center gap-3 mt-3">
                                    <span className="flex items-center gap-1 text-[var(--bo-accent)] text-xs font-semibold bg-[var(--bo-tone-soft-bg)] px-2 py-1 rounded border border-[var(--bo-tone-soft-border)]">
                                        <TrendingUp className="w-3 h-3" />
                                        +{stats.incomeGrowth}%
                                    </span>
                                    <span className="text-[var(--text-secondary)] text-xs font-normal">{t.dashboard.vsLast24h}</span>
                                </div>
                            </div>
                            <div className="flex gap-2">
                                <button className={`px-3 py-1 text-xs font-semibold transition-colors rounded border cursor-pointer ${selectedTimeRange === '7D' ? 'text-[var(--text-primary)] bg-[var(--bg-active)] border-[var(--border-color)]' : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] border-transparent'}`} onClick={() => setSelectedTimeRange('7D')}>7D</button>
                                <button className={`px-3 py-1 text-xs font-semibold transition-colors rounded border cursor-pointer ${selectedTimeRange === '30D' ? 'text-[var(--text-primary)] bg-[var(--bg-active)] border-[var(--border-color)]' : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] border-transparent'}`} onClick={() => setSelectedTimeRange('30D')}>30D</button>
                            </div>
                        </div>
                        <div className="h-48 mt-6 w-full relative">
                            <ResponsiveContainer width="100%" height="100%">
                                <AreaChart data={chartData}>
                                    <defs>
                                        <linearGradient id="main-gradient" x1="0" y1="0" x2="0" y2="1">
                                            <stop offset="5%" stopColor="var(--bo-chart-line)" stopOpacity={0.22} />
                                            <stop offset="95%" stopColor="var(--bo-chart-line)" stopOpacity={0} />
                                        </linearGradient>
                                    </defs>
                                    <CartesianGrid strokeDasharray="3 3" stroke="var(--border-color)" vertical={false} />
                                    <XAxis
                                        dataKey="name"
                                        hide={true}
                                    />
                                    <YAxis hide={true} />
                                    <Tooltip
                                        contentStyle={{
                                            backgroundColor: 'var(--bg-surface)',
                                            border: '1px solid var(--border-color)',
                                            borderRadius: '8px',
                                            color: 'var(--text-primary)'
                                        }}
                                    />
                                    <Area
                                        type="monotone"
                                        dataKey="income"
                                        stroke="var(--bo-chart-line)"
                                        strokeWidth={2}
                                        fillOpacity={1}
                                        fill="url(#main-gradient)"
                                    />
                                </AreaChart>
                            </ResponsiveContainer>
                        </div>
                    </div>
                </div>

                {/* Revenue & Expenses + Quick Actions */}
                <div className="col-span-1 md:col-span-4 lg:col-span-5 grid grid-rows-2 gap-6 h-full">
                    <div className="grid grid-cols-2 gap-4 h-full">
                        {/* Total Revenue */}
                        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden h-full group">
                            <div className="absolute top-0 right-0 p-12 bg-[var(--bo-tone-faint-bg)] rounded-full blur-xl -translate-y-1/2 translate-x-1/2 pointer-events-none group-hover:bg-[var(--bo-tone-soft-bg)] transition-colors"></div>
                            <div className="flex items-center justify-between mb-2">
                                <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.dashboard.quickStats.totalRevenue}</span>
                                <CreditCard className="text-[var(--bo-accent)] w-5 h-5" />
                            </div>
                            <div>
                                <div className="text-xl lg:text-2xl font-semibold text-[var(--text-primary)] font-prompt">฿ {stats.overallIncome.toLocaleString()}</div>
                                <div className="text-xs text-[var(--text-secondary)] mt-1">{t.dashboard.quickStats.totalRevenue}</div>
                            </div>
                            <div className="w-full bg-[var(--border-color)] h-1 mt-4 rounded-full overflow-hidden">
                                <div className="bg-[var(--bo-accent)] h-full glow-indicator" style={{ width: `${stats.overallIncome > 0 ? 100 : 0}%` }}></div>
                            </div>
                        </div>

                        {/* Total Expenses */}
                        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden h-full group">
                            <div className="absolute top-0 right-0 p-12 bg-[var(--bo-tone-faint-bg)] rounded-full blur-xl -translate-y-1/2 translate-x-1/2 pointer-events-none group-hover:bg-[var(--bo-tone-soft-bg)] transition-colors"></div>
                            <div className="flex items-center justify-between mb-2">
                                <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.dashboard.quickStats.totalExpenses}</span>
                                <TrendingDown className="text-[var(--text-primary)] w-5 h-5" />
                            </div>
                            <div>
                                <div className="text-xl lg:text-2xl font-semibold text-[var(--text-primary)] font-prompt">฿ {stats.overallExpense.toLocaleString()}</div>
                                <div className="text-xs text-[var(--text-secondary)] mt-1">{t.dashboard.quickStats.totalExpenses}</div>
                            </div>
                            <div className="w-full bg-[var(--border-color)] h-1 mt-4 rounded-full overflow-hidden">
                                <div className="bg-[var(--bo-chart-line-alt)] h-full" style={{ width: `${Math.min(100, (stats.overallExpense / (stats.overallIncome || 1)) * 100)}%` }}></div>
                            </div>
                        </div>
                    </div>

                    {/* Quick Actions */}
                    <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col h-full">
                        <div className="flex items-center justify-between mb-4">
                            <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.dashboard.quickActions.title}</h3>
                            <Zap className="text-[var(--text-secondary)] w-4 h-4" />
                        </div>
                        <div className="grid grid-cols-2 gap-3 h-full">
                            <button className="btn-bubble-soft btn-bubble-block flex flex-col items-center justify-center gap-2 p-3 text-center group">
                                <PlusSquare className="text-[var(--bo-accent)] w-6 h-6 group-hover:scale-110 transition-transform" />
                                <span className="text-xs text-[var(--text-primary)] font-semibold">{t.dashboard.quickActions.addProduct}</span>
                            </button>
                            <button className="btn-bubble-soft btn-bubble-block flex flex-col items-center justify-center gap-2 p-3 text-center group">
                                <FileText className="text-[var(--text-secondary)] w-6 h-6 group-hover:scale-110 transition-transform" />
                                <span className="text-xs text-[var(--text-primary)] font-semibold">{t.dashboard.quickActions.genReport}</span>
                            </button>
                        </div>
                    </div>
                </div>

                {/* Low Stock Alerts */}
                <div className="col-span-1 md:col-span-12 lg:col-span-4 rounded-xl border border-[var(--bo-tone-strong-border)] bg-[var(--bg-surface)] flex flex-col h-full relative overflow-hidden">
                    <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between bg-[var(--bo-tone-faint-bg)]">
                        <div className="flex items-center gap-2">
                            <div className="w-2 h-2 rounded-full bg-[var(--bo-accent)] animate-pulse glow-indicator"></div>
                            <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.dashboard.lowStock.title}</h3>
                        </div>
                        <span className="text-xs text-[var(--text-primary)] font-semibold">{t.dashboard.lowStock.action}</span>
                    </div>
                    <div className="p-4 flex flex-col gap-3 overflow-y-auto max-h-[300px]">
                        {lowStockItems.map((item) => (
                            <div key={item.id} className="flex items-center justify-between p-3 rounded-lg bg-[var(--bo-tone-faint-bg)] border border-[var(--bo-tone-soft-border)] hover:border-[var(--bo-tone-strong-border)] transition-colors">
                                <div className="flex items-center gap-3">
                                    <div className="w-10 h-10 rounded bg-[var(--bg-background)] flex items-center justify-center border border-[var(--border-color)] text-[var(--text-primary)]">
                                        <Package className="w-5 h-5" />
                                    </div>
                                    <div>
                                        <p className="text-sm font-semibold text-[var(--text-primary)]">{item.name}</p>
                                        <p className="text-xs text-[var(--text-primary)] font-semibold">{t.dashboard.lowStock.only} {item.stockLeft} {t.dashboard.lowStock.keysLeft}</p>
                                    </div>
                                </div>
                                <button className="btn-bubble-danger px-3 py-1.5 text-xs">
                                    {t.dashboard.lowStock.restock}
                                </button>
                            </div>
                        ))}
                    </div>
                </div>

                {/* Recent Transactions */}
                <div className="col-span-1 md:col-span-12 lg:col-span-8 rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] flex flex-col">
                    <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between">
                        <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.dashboard.recentTransactions}</h3>
                        <a className="text-xs text-[var(--bo-accent)] hover:underline cursor-pointer" href="#">{t.dashboard.viewAll}</a>
                    </div>
                    <div className="grid grid-cols-1 md:grid-cols-2 divide-y md:divide-y-0 md:divide-x divide-[var(--border-color)]">
                        {financeRecords.transactions.slice(0, 6).map((transaction: any) => (
                            <div key={transaction.id} className="p-4 hover:bg-[var(--bg-surface-hover)] transition-colors cursor-pointer group flex items-center gap-4">
                                <div className={`w-10 h-10 rounded-full flex items-center justify-center text-sm font-semibold shrink-0 overflow-hidden bg-[var(--bo-tone-strong-bg)] border border-[var(--bo-tone-soft-border)] text-[var(--text-secondary)]`}>
                                    {transaction.user?.image ? (
                                        <img src={transaction.user.image} alt="" className="w-full h-full object-cover" />
                                    ) : (
                                        (transaction.user?.name || 'U')[0].toUpperCase()
                                    )}
                                </div>
                                <div className="flex-1 min-w-0">
                                    <div className="flex justify-between items-start">
                                        <p className="text-sm font-semibold text-[var(--text-primary)] truncate">{transaction.user?.name || 'Unknown User'}</p>
                                        <span className={`text-[10px] px-1.5 py-0.5 rounded font-semibold bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border border-[var(--bo-tone-strong-border)] uppercase`}>
                                            {transaction.status || 'Success'}
                                        </span>
                                    </div>
                                    <p className="text-xs text-[var(--text-secondary)] truncate mt-0.5">{transaction.detail || 'Top-up Credit'}</p>
                                    <div className="flex justify-between items-center mt-1">
                                        <span className="text-xs text-[var(--text-primary)] font-semibold">฿ {transaction.amount.toLocaleString()}</span>
                                        <span className="text-[10px] text-[var(--text-secondary)] font-semobold">{new Date(transaction.createdAt).toLocaleDateString('th-TH')}</span>
                                    </div>
                                </div>
                            </div>
                        ))}
                        {financeRecords.transactions.length === 0 && (
                            <div className="col-span-2 p-10 text-center text-[var(--text-secondary)] italic">
                                {t.emptyStates.noRecentTransactions}
                            </div>
                        )}
                    </div>
                </div>
            </div>
        </>
    );
}
