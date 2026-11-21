import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';

/** Payout modal shared by Finance and Payroll. `onChanged` refreshes whichever screen opened it. */
export function usePayout(onChanged: () => void) {
    const { t, pushToast } = useAdmin();

    const [payoutModalUser, setPayoutModalUser] = React.useState<any | null>(null);
    // Which month a recorded payout belongs to. Finance and Payroll can be on
    // different months, so the modal has to carry the month it was opened from.
    const [payoutModalMonth, setPayoutModalMonth] = React.useState<string>('');
    const [payoutAmount, setPayoutAmount] = React.useState('');
    const [payoutNote, setPayoutNote] = React.useState('');
    const [payoutSubmitting, setPayoutSubmitting] = React.useState(false);

    const handleCreatePayout = async (userId: string, customAmount?: number) => {
        const amountVal = customAmount !== undefined ? customAmount : parseFloat(payoutAmount);
        if (!Number.isFinite(amountVal) || amountVal <= 0) {
            pushToast(t.ui.errPayoutAmount, 'error');
            return;
        }
        setPayoutSubmitting(true);
        try {
            const res = await fetch('/api/admin/revenue-share/payout', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    userId,
                    month: payoutModalMonth,
                    amount: amountVal,
                    // Stored, not displayed: keep the persisted default in one
                    // language so existing rows and new ones stay comparable.
                    note: payoutNote.trim() || 'เบิกเงินส่วนแบ่ง'
                })
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.payoutSaved, 'success');
                setPayoutAmount('');
                setPayoutNote('');
                setPayoutModalUser(null);
                onChanged();
            } else {
                pushToast(data.error || t.ui.payoutSaveFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setPayoutSubmitting(false);
        }
    };

    const handleDeletePayoutItem = async (payoutId: string) => {
        if (!(await swalConfirm({ title: t.ui.confirmDeletePayout, danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/revenue-share/payout?id=${encodeURIComponent(payoutId)}`, { method: 'DELETE' });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.payoutDeleted, 'success');
                onChanged();
                if (payoutModalUser) {
                    setPayoutModalUser((prev: any) => prev ? {
                        ...prev,
                        totalWithdrawn: Math.max(0, (prev.totalWithdrawn || 0) - ((prev.payouts || []).find((p: any) => p.id === payoutId)?.amount || 0)),
                        remainingPayout: (prev.remainingPayout || 0) + ((prev.payouts || []).find((p: any) => p.id === payoutId)?.amount || 0),
                        payouts: (prev.payouts || []).filter((p: any) => p.id !== payoutId)
                    } : null);
                }
            } else {
                pushToast(data.error || t.ui.deleteFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        }
    };

    const openPayout = (user: any, month: string) => {
        setPayoutModalUser(user);
        setPayoutModalMonth(month);
        setPayoutAmount('');
        setPayoutNote('');
    };

    return {
        payoutModalUser,
        setPayoutModalUser,
        payoutModalMonth,
        setPayoutModalMonth,
        payoutAmount,
        setPayoutAmount,
        payoutNote,
        setPayoutNote,
        payoutSubmitting,
        setPayoutSubmitting,
        handleCreatePayout,
        handleDeletePayoutItem,
        openPayout,
    };
}

export type PayoutController = ReturnType<typeof usePayout>;
