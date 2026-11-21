import React from 'react';
import type { DashboardStats, FinanceRecords } from '../types';
import { useAdmin } from '../context/admin-context';

/** Dashboard stats, the 3-month chart and the finance ledger. Shared by Overview and Finance. */
export function useFinanceData() {
    const [stats, setStats] = React.useState<DashboardStats>({
        balance: 0,
        overallIncome: 0,
        overallExpense: 0,
        monthlyIncome: 0,
        monthlyExpenses: 0,
        netProfit: 0,
        incomeGrowth: '0',
        expenseGrowth: '0',
        summary3M: { income: 0, expense: 0, profit: 0 }
    });

    const [chartData, setChartData] = React.useState<any[]>([]);

    const fetchStats = async () => {
        try {
            const res = await fetch('/api/admin/dashboard/stats');
            if (res.ok) {
                const data = await res.json();
                setStats(data);
            }
        } catch (error) {
            console.error("Failed to fetch dashboard stats:", error);
        }
    };

    const fetchChartData = async () => {
        try {
            const res = await fetch('/api/admin/dashboard/chart');
            if (res.ok) {
                const data = await res.json();
                setChartData(data.chartData);
                setStats(prev => ({
                    ...prev,
                    summary3M: data.summary3M
                }));
            }
        } catch (error) {
            console.error("Failed to fetch dashboard chart:", error);
        }
    };

    const [financeRecords, setFinanceRecords] = React.useState<FinanceRecords>({
        transactions: [],
        expenses: []
    });

    const fetchFinanceRecords = async () => {
        try {
            const res = await fetch('/api/admin/finance');
            if (res.ok) {
                const data = await res.json();
                setFinanceRecords(data);
            }
        } catch (error) {
            console.error("Failed to fetch finance records:", error);
        }
    };

    React.useEffect(() => {
        fetchStats();
        fetchChartData();
        fetchFinanceRecords();
    }, []);

    return {
        stats,
        setStats,
        chartData,
        setChartData,
        fetchStats,
        fetchChartData,
        financeRecords,
        setFinanceRecords,
        fetchFinanceRecords,
    };
}

export type FinanceDataController = ReturnType<typeof useFinanceData>;
