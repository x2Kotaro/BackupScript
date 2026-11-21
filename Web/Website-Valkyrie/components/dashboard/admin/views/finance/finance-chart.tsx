import React from 'react';
import { AreaChart, Area, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';
import { useAdmin } from '../../context/admin-context';
import { type FinanceDataController } from '../../hooks/use-finance-data';

export function FinanceChart({ data }: { data: FinanceDataController }) {
    const { t } = useAdmin();
    const { chartData } = data;

    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-6 mb-6">
            <div className="flex items-center justify-between mb-6">
                <div>
                    <h3 className="text-[var(--text-primary)] font-semibold text-lg">{t.finance.chart.title}</h3>
                    <p className="text-xs text-[var(--text-secondary)]">{t.finance.chart.subtitle}</p>
                </div>
                <div className="flex gap-4">
                    {/* Mono legend: income = filled dot, expense = hollow dot (matches the dashed series) */}
                    <div className="flex items-center gap-2 text-xs">
                        <span className="w-3 h-3 rounded-full bg-[var(--bo-accent)]"></span>
                        <span className="text-[var(--text-secondary)]">{t.finance.chart.income}</span>
                    </div>
                    <div className="flex items-center gap-2 text-xs">
                        <span className="w-3 h-3 rounded-full border-2 border-dashed border-[var(--text-muted)]"></span>
                        <span className="text-[var(--text-secondary)]">{t.finance.chart.expense}</span>
                    </div>
                </div>
            </div>

            <div className="h-[300px] mt-6 w-full">
                <ResponsiveContainer width="100%" height="100%">
                    <AreaChart data={chartData}>
                        <defs>
                            <linearGradient id="colorIncome" x1="0" y1="0" x2="0" y2="1">
                                <stop offset="5%" stopColor="var(--bo-chart-line)" stopOpacity={0.22} />
                                <stop offset="95%" stopColor="var(--bo-chart-line)" stopOpacity={0} />
                            </linearGradient>
                            <linearGradient id="colorExpense" x1="0" y1="0" x2="0" y2="1">
                                <stop offset="5%" stopColor="var(--bo-chart-line-alt)" stopOpacity={0.16} />
                                <stop offset="95%" stopColor="var(--bo-chart-line-alt)" stopOpacity={0} />
                            </linearGradient>
                        </defs>
                        <CartesianGrid strokeDasharray="3 3" stroke="var(--border-color)" vertical={false} />
                        <XAxis
                            dataKey="name"
                            axisLine={false}
                            tickLine={false}
                            tick={{ fill: 'var(--text-secondary)', fontSize: 12 }}
                            dy={10}
                        />
                        <YAxis
                            axisLine={false}
                            tickLine={false}
                            tick={{ fill: 'var(--text-secondary)', fontSize: 12 }}
                            tickFormatter={(value) => `฿${value}`}
                        />
                        <Tooltip
                            contentStyle={{
                                backgroundColor: 'var(--bg-surface)',
                                border: '1px solid var(--border-color)',
                                borderRadius: '8px',
                                color: 'var(--text-primary)'
                            }}
                            itemStyle={{ fontSize: '12px' }}
                        />
                        <Area
                            type="monotone"
                            dataKey="income"
                            stroke="var(--bo-chart-line)"
                            strokeWidth={2}
                            fillOpacity={1}
                            fill="url(#colorIncome)"
                        />
                        {/* Expense reads as the secondary series via dash pattern, not hue */}
                        <Area
                            type="monotone"
                            dataKey="expense"
                            stroke="var(--bo-chart-line-alt)"
                            strokeDasharray="5 4"
                            strokeWidth={2}
                            fillOpacity={1}
                            fill="url(#colorExpense)"
                        />
                    </AreaChart>
                </ResponsiveContainer>
            </div>
        </div>
    );
}
