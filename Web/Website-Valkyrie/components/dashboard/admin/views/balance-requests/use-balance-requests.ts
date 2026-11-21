import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';

export type BalanceRequestRow = {
    id: string;
    userId: string;
    mode: 'add' | 'subtract' | 'set';
    amount: number;
    note: string | null;
    requestedBy: string;
    requestedByName: string | null;
    status: 'pending' | 'approved' | 'rejected';
    decidedBy: string | null;
    decidedAt: string | null;
    balanceBefore: number | null;
    balanceAfter: number | null;
    createdAt: string;
    customer: { id: string; name: string | null; discordId: string; image: string | null; balance: number } | null;
};

export const BALANCE_REQUEST_TEXT = {
    en: {
        title: 'Balance Approvals',
        subtitle: 'Balance changes by admins other than the Founder wait here. Nothing changes until you approve.',
        pendingTab: 'Pending', allTab: 'History',
        empty: 'No requests', customer: 'Customer', change: 'Change', requestedBy: 'Requested by',
        current: 'Current', after: 'After approval', status: 'Status', when: 'When',
        approve: 'Approve', reject: 'Reject',
        confirmApprove: 'Approve {change} for {name}?',
        confirmReject: 'Reject this request?',
        approved: 'Approved — balance updated', rejected: 'Request rejected', failed: 'Action failed',
        statuses: { pending: 'Pending', approved: 'Approved', rejected: 'Rejected' },
        modes: { add: '+{n}', subtract: '−{n}', set: 'Set to {n}' },
    },
    th: {
        title: 'รออนุมัติยอดเงิน',
        subtitle: 'การแก้ยอดเงินโดยแอดมินที่ไม่ใช่ Founder จะรออยู่ที่นี่ ยอดเงินจะไม่เปลี่ยนจนกว่าคุณจะอนุมัติ',
        pendingTab: 'รออนุมัติ', allTab: 'ประวัติ',
        empty: 'ไม่มีคำขอ', customer: 'ลูกค้า', change: 'รายการ', requestedBy: 'ผู้ขอ',
        current: 'ยอดปัจจุบัน', after: 'ยอดหลังอนุมัติ', status: 'สถานะ', when: 'เวลา',
        approve: 'อนุมัติ', reject: 'ปฏิเสธ',
        confirmApprove: 'อนุมัติ {change} ให้ {name}?',
        confirmReject: 'ปฏิเสธคำขอนี้?',
        approved: 'อนุมัติแล้ว — อัปเดตยอดเงินแล้ว', rejected: 'ปฏิเสธคำขอแล้ว', failed: 'ทำรายการไม่สำเร็จ',
        statuses: { pending: 'รออนุมัติ', approved: 'อนุมัติแล้ว', rejected: 'ปฏิเสธแล้ว' },
        modes: { add: '+{n}', subtract: '−{n}', set: 'ตั้งเป็น {n}' },
    },
};

/** Founder-only: list balance requests and approve / reject them. */
export function useBalanceRequests() {
    const { language, pushToast } = useAdmin();
    const text = BALANCE_REQUEST_TEXT[language];

    const [tab, setTab] = React.useState<'pending' | 'all'>('pending');
    const [requests, setRequests] = React.useState<BalanceRequestRow[]>([]);
    const [loading, setLoading] = React.useState(false);
    const [busyId, setBusyId] = React.useState<string | null>(null);

    const fetchRequests = React.useCallback(async () => {
        setLoading(true);
        try {
            const res = await fetch(`/api/admin/balance-requests?status=${tab === 'all' ? 'all' : 'pending'}`);
            const data = await res.json();
            if (res.ok) setRequests(data.requests || []);
            else pushToast(data.error || text.failed, 'error');
        } catch {
            pushToast(text.failed, 'error');
        } finally {
            setLoading(false);
        }
    }, [tab, pushToast, text.failed]);

    React.useEffect(() => { fetchRequests(); }, [fetchRequests]);

    const describe = (r: Pick<BalanceRequestRow, 'mode' | 'amount'>) =>
        text.modes[r.mode].replace('{n}', `฿${r.amount.toLocaleString()}`);

    /** What the balance would become if approved now (a "set" ignores the current value). */
    const preview = (r: BalanceRequestRow) => {
        const current = r.customer?.balance ?? 0;
        return r.mode === 'add' ? current + r.amount : r.mode === 'subtract' ? current - r.amount : r.amount;
    };

    const decide = async (r: BalanceRequestRow, action: 'approve' | 'reject') => {
        const question = action === 'approve'
            ? text.confirmApprove.replace('{change}', describe(r)).replace('{name}', r.customer?.name || r.userId)
            : text.confirmReject;
        if (!(await swalConfirm({ title: question, danger: action === 'reject' }))) return;

        setBusyId(r.id);
        try {
            const res = await fetch(`/api/admin/balance-requests/${encodeURIComponent(r.id)}`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ action }),
            });
            const data = await res.json();
            if (res.ok) pushToast(action === 'approve' ? text.approved : text.rejected, 'success');
            else pushToast(data.error || text.failed, 'error');
        } catch {
            pushToast(text.failed, 'error');
        } finally {
            setBusyId(null);
            fetchRequests();
        }
    };

    return { text, tab, setTab, requests, loading, busyId, describe, preview, decide };
}
