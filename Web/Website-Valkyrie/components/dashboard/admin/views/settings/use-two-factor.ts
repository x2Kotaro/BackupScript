import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';

/** Two-factor setup / enable / disable for the signed-in staff member. */
export function useTwoFactor() {
    const { update, t, pushToast } = useAdmin();

    const [isTwoFactorModalOpen, setIsTwoFactorModalOpen] = React.useState(false);
    const [twoFactorData, setTwoFactorData] = React.useState<{ enabled: boolean, secret?: string, qrcode?: string } | null>(null);
    const [twoFactorCode, setTwoFactorCode] = React.useState('');
    const [isTwoFactorLoading, setIsTwoFactorLoading] = React.useState(false);

    const handleEnableTwoFactor = async (e: React.FormEvent) => {
        e.preventDefault();
        setIsTwoFactorLoading(true);
        try {
            const res = await fetch('/api/admin/2fa', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ action: 'enable', code: twoFactorCode })
            });
            const data = await res.json();
            if (data.success) {
                pushToast(t.ui.twoFaEnabled, 'success');
                setIsTwoFactorModalOpen(false);
                setTwoFactorData({ ...twoFactorData, enabled: true } as any);
                setTwoFactorCode('');
                if (update) await update({ twoFactorEnabled: true });
            } else {
                pushToast(data.error || t.ui.errBadCode, 'error');
            }
        } catch (error) {
            pushToast(t.ui.errGeneric, 'error');
        } finally {
            setIsTwoFactorLoading(false);
        }
    };

    const handleDisableTwoFactor = async () => {
        if (!(await swalConfirm({ title: t.ui.confirmDisable2fa, danger: true }))) return;
        setIsTwoFactorLoading(true);
        try {
            const res = await fetch('/api/admin/2fa', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ action: 'disable', code: twoFactorCode })
            });
            const data = await res.json();
            if (data.success) {
                pushToast(t.ui.twoFaDisabled, 'success');
                setIsTwoFactorModalOpen(false);
                setTwoFactorData({ enabled: false } as any);
                setTwoFactorCode('');
                if (update) await update({ twoFactorEnabled: false });
            } else {
                pushToast(data.error || t.ui.errGeneric, 'error');
            }
        } catch (error) {
            pushToast(t.ui.errGeneric, 'error');
        } finally {
            setIsTwoFactorLoading(false);
        }
    };

    const handleSetupTwoFactor = async () => {
        setIsTwoFactorLoading(true);
        try {
            const res = await fetch('/api/admin/2fa?action=setup');
            const data = await res.json();
            if (data.secret) {
                setTwoFactorData({ ...twoFactorData, enabled: false, secret: data.secret, qrcode: data.qrcode } as any);
            } else {
                pushToast(data.error || t.ui.errGeneric, 'error');
            }
        } catch (error) {
            pushToast(t.ui.errGeneric, 'error');
        } finally {
            setIsTwoFactorLoading(false);
        }
    };

    return {
        isTwoFactorModalOpen,
        setIsTwoFactorModalOpen,
        twoFactorData,
        setTwoFactorData,
        twoFactorCode,
        setTwoFactorCode,
        isTwoFactorLoading,
        setIsTwoFactorLoading,
        handleEnableTwoFactor,
        handleDisableTwoFactor,
        handleSetupTwoFactor,
    };
}

export type TwoFactorController = ReturnType<typeof useTwoFactor>;
