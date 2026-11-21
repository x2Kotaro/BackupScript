import React from 'react';
import { currentMonthKey, prevMonthKey } from '../../lib/month';
import { useAdmin } from '../../context/admin-context';

/** Payroll: the revenue-share numbers, read for a month that has closed. Keeps its own month so it never disturbs Finance. */
export function usePayroll() {
    const { t, pushToast } = useAdmin();

    const [payrollMonth, setPayrollMonth] = React.useState(prevMonthKey());
    const [payrollData, setPayrollData] = React.useState<any>(null);
    const [payrollLoading, setPayrollLoading] = React.useState(false);

    const fetchPayroll = async (month: string) => {
        setPayrollLoading(true);
        try {
            const res = await fetch(`/api/admin/revenue-share?month=${encodeURIComponent(month)}&history=0`);
            const data = await res.json();
            if (res.ok) {
                setPayrollData(data);
            } else {
                setPayrollData(null);
                pushToast(data.error || t.ui.errLoadShares, 'error');
            }
        } catch (e) {
            setPayrollData(null);
        } finally {
            setPayrollLoading(false);
        }
    };

    // Totals for the payroll header tiles.
    const payrollTotals = React.useMemo(() => {
        const rows: any[] = payrollData?.shares || [];
        const owed = rows.reduce((sum, r) => sum + (r.grossPayout || 0), 0);
        const paid = rows.reduce((sum, r) => sum + (r.totalWithdrawn || 0), 0);
        const outstanding = rows.reduce((sum, r) => sum + (r.remainingPayout ?? r.payout ?? 0), 0);
        return { owed, paid, outstanding };
    }, [payrollData]);

    // "2026-07" < "2026-08" — a plain string compare is enough for YYYY-MM.
    const payrollMonthClosed = payrollMonth < currentMonthKey();

    React.useEffect(() => { fetchPayroll(payrollMonth); }, [payrollMonth]);

    return {
        payrollMonth,
        setPayrollMonth,
        payrollData,
        setPayrollData,
        payrollLoading,
        setPayrollLoading,
        fetchPayroll,
        payrollTotals,
        payrollMonthClosed,
    };
}

export type PayrollController = ReturnType<typeof usePayroll>;
