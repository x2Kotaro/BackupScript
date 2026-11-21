import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';

/** Owner-only: payment settings (TrueMoney phone, bank account) and live staff sessions. */
export function useSettings() {
    const { t, isOwnerUser, pushToast } = useAdmin();

    const [truemoneyPhone, setTruemoneyPhone] = React.useState('');
    const [truemoneyPhoneSaving, setTruemoneyPhoneSaving] = React.useState(false);
    const [bankAccountName, setBankAccountName] = React.useState('');
    const [promptpayId, setPromptpayId] = React.useState('');
    const [bankSaving, setBankSaving] = React.useState(false);

    const fetchSettings = async () => {
        try {
            const res = await fetch('/api/admin/settings');
            if (res.ok) {
                const data = await res.json();
                setTruemoneyPhone(data.truemoneyPhone || '');
                setBankAccountName(data.bankAccountName || '');
                setPromptpayId(data.promptpayId || '');
            }
        } catch (e) {
            console.error('Failed to fetch settings', e);
        }
    };

    const handleSaveBankAccount = async () => {
        setBankSaving(true);
        try {
            const res = await fetch('/api/admin/settings', {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    bankAccountName: bankAccountName.trim(),
                    promptpayId: promptpayId.trim(),
                })
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.bankSaved, 'success');
            } else {
                pushToast(data.error || t.ui.saveFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setBankSaving(false);
        }
    };

    const handleSaveTruemoneyPhone = async () => {
        setTruemoneyPhoneSaving(true);
        try {
            const res = await fetch('/api/admin/settings', {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ truemoneyPhone: truemoneyPhone.trim() })
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.payoutPhoneSaved, 'success');
                setTruemoneyPhone(data.truemoneyPhone || '');
            } else {
                pushToast(data.error || t.ui.saveFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setTruemoneyPhoneSaving(false);
        }
    };

    const [sessionsData, setSessionsData] = React.useState<any[] | null>(null);
    const [sessionsLoading, setSessionsLoading] = React.useState(false);
    const [kickingId, setKickingId] = React.useState<string | null>(null);

    const fetchSessions = async () => {
        setSessionsLoading(true);
        try {
            const res = await fetch('/api/admin/sessions');
            const data = await res.json();
            if (res.ok) {
                setSessionsData(data.sessions || []);
            } else {
                setSessionsData([]);
                pushToast(data.error || t.ui.errLoadSessions, 'error');
            }
        } catch (e) {
            setSessionsData([]);
        } finally {
            setSessionsLoading(false);
        }
    };

    const handleKickSession = async (id: string) => {
        if (!(await swalConfirm({ title: t.ui.confirmKickSession, danger: true }))) return;
        setKickingId(id);
        try {
            const res = await fetch(`/api/admin/sessions?id=${encodeURIComponent(id)}`, { method: 'DELETE' });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.sessionKicked, 'success');
                fetchSessions();
            } else {
                pushToast(data.error || t.ui.kickFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setKickingId(null);
        }
    };

    React.useEffect(() => {
        if (!isOwnerUser) return;
        fetchSettings();
        fetchSessions();
    }, [isOwnerUser]);

    return {
        truemoneyPhone,
        setTruemoneyPhone,
        truemoneyPhoneSaving,
        setTruemoneyPhoneSaving,
        bankAccountName,
        setBankAccountName,
        promptpayId,
        setPromptpayId,
        bankSaving,
        setBankSaving,
        fetchSettings,
        handleSaveBankAccount,
        handleSaveTruemoneyPhone,
        sessionsData,
        setSessionsData,
        sessionsLoading,
        setSessionsLoading,
        kickingId,
        setKickingId,
        fetchSessions,
        handleKickSession,
    };
}

export type SettingsController = ReturnType<typeof useSettings>;
