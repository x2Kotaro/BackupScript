import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { currentMonthKey } from '../../lib/month';
import { useAdmin } from '../../context/admin-context';

/** Revenue share (profit split). Owner sees everyone, an admin only sees themselves. */
export function useRevenueShare() {
    const { t, pushToast } = useAdmin();

    const [shareMonth, setShareMonth] = React.useState(currentMonthKey());
    const [shareData, setShareData] = React.useState<any>(null);
    const [shareLoading, setShareLoading] = React.useState(false);
    const [shareDrafts, setShareDrafts] = React.useState<Record<string, string>>({});
    const [shareSavingId, setShareSavingId] = React.useState<string | null>(null);
    const [newShareId, setNewShareId] = React.useState('');
    const [newSharePercent, setNewSharePercent] = React.useState('');

    const fetchRevenueShare = async (month: string) => {
        setShareLoading(true);
        try {
            const res = await fetch(`/api/admin/revenue-share?month=${encodeURIComponent(month)}`);
            const data = await res.json();
            if (res.ok) {
                setShareData(data);
                setShareDrafts(
                    Object.fromEntries((data.shares || []).map((s: any) => [s.discordId, String(s.percent)]))
                );
            } else {
                setShareData(null);
                pushToast(data.error || t.ui.errLoadShares, 'error');
            }
        } catch (e) {
            setShareData(null);
        } finally {
            setShareLoading(false);
        }
    };

    const handleSaveShare = async (discordId: string, percentRaw: string) => {
        const percent = parseFloat(percentRaw);
        if (!discordId.trim() || !Number.isFinite(percent)) {
            pushToast(t.ui.errShareInput, 'error');
            return;
        }
        setShareSavingId(discordId);
        try {
            const res = await fetch('/api/admin/revenue-share', {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ discordId: discordId.trim(), percent })
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.shareSaved, 'success');
                setNewShareId('');
                setNewSharePercent('');
                fetchRevenueShare(shareMonth);
            } else {
                pushToast(data.error || t.ui.saveFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setShareSavingId(null);
        }
    };

    const handleRemoveShare = async (discordId: string) => {
        if (!(await swalConfirm({ title: t.finance.share.confirmRemove, danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/revenue-share?discordId=${encodeURIComponent(discordId)}`, { method: 'DELETE' });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.shareDeleted, 'success');
                fetchRevenueShare(shareMonth);
            } else {
                pushToast(data.error || t.ui.deleteFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        }
    };

    const handleChangeShareBase = async (baseMode: 'net' | 'gross') => {
        try {
            const res = await fetch('/api/admin/revenue-share', {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ baseMode })
            });
            if (res.ok) {
                fetchRevenueShare(shareMonth);
            } else {
                const data = await res.json();
                pushToast(data.error || t.ui.shareBaseFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        }
    };

    React.useEffect(() => { fetchRevenueShare(shareMonth); }, [shareMonth]);

    return {
        shareMonth,
        setShareMonth,
        shareData,
        setShareData,
        shareLoading,
        setShareLoading,
        shareDrafts,
        setShareDrafts,
        shareSavingId,
        setShareSavingId,
        newShareId,
        setNewShareId,
        newSharePercent,
        setNewSharePercent,
        fetchRevenueShare,
        handleSaveShare,
        handleRemoveShare,
        handleChangeShareBase,
    };
}

export type RevenueShareController = ReturnType<typeof useRevenueShare>;
