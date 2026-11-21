import React from 'react';
import { swalConfirm } from '@/lib/swal';
import type { ActiveKeyPerson } from '../../types';
import { useAdmin } from '../../context/admin-context';

/** Owner-only: active keys per customer (from whitelist_permissions). */
export function useActiveKeys() {
    const { t, pushToast } = useAdmin();

    const [activeKeys, setActiveKeys] = React.useState<ActiveKeyPerson[]>([]);
    const [activeKeyStats, setActiveKeyStats] = React.useState<any>(null);
    const [activeKeyMaps, setActiveKeyMaps] = React.useState<string[]>([]);
    const [activeKeyLoading, setActiveKeyLoading] = React.useState(false);
    const [activeKeyPage, setActiveKeyPage] = React.useState(1);
    const [activeKeyTotalPages, setActiveKeyTotalPages] = React.useState(1);
    const [activeKeyTotal, setActiveKeyTotal] = React.useState(0);
    const [activeKeySearch, setActiveKeySearch] = React.useState('');
    const [activeKeyStatus, setActiveKeyStatus] = React.useState<'all' | 'expiring' | 'lifetime' | 'blacklisted'>('all');
    const [activeKeyMap, setActiveKeyMap] = React.useState('');
    const [activeKeyDetail, setActiveKeyDetail] = React.useState<ActiveKeyPerson | null>(null);
    const [activeKeyAddDays, setActiveKeyAddDays] = React.useState<Record<string, string>>({});
    const [activeKeyBusy, setActiveKeyBusy] = React.useState(false);

    const fetchActiveKeys = React.useCallback(async () => {
        setActiveKeyLoading(true);
        try {
            const params = new URLSearchParams({
                page: String(activeKeyPage),
                perPage: '25',
                status: activeKeyStatus
            });
            if (activeKeySearch.trim()) params.set('search', activeKeySearch.trim());
            if (activeKeyMap) params.set('map', activeKeyMap);

            const res = await fetch(`/api/admin/active-keys?${params.toString()}`);
            const data = await res.json();
            if (res.ok) {
                setActiveKeys(data.people || []);
                setActiveKeyStats(data.stats || null);
                setActiveKeyMaps(data.maps || []);
                setActiveKeyTotalPages(data.totalPages || 1);
                setActiveKeyTotal(data.total || 0);
            } else {
                setActiveKeys([]);
                pushToast(data.error || t.activeKeys.errLoad, 'error');
            }
        } catch (e) {
            setActiveKeys([]);
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setActiveKeyLoading(false);
        }
    }, [activeKeyPage, activeKeyStatus, activeKeySearch, activeKeyMap, pushToast]);

    const activeKeyMapLabel = (grant: { mapName: string }) => grant.mapName === '*' ? t.ui.allMapsPremier2 : grant.mapName;
    const activeKeyTimeLeft = (daysLeft: number | null) => daysLeft === null ? t.activeKeys.lifetime : t.activeKeys.daysLeft.replace('{n}', String(daysLeft));

    const postActiveKey = async (body: Record<string, unknown>) => {
        setActiveKeyBusy(true);
        try {
            const res = await fetch('/api/admin/active-keys', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(body)
            });
            const data = await res.json();
            if (res.ok) return data;
            pushToast(data.error || t.activeKeys.errSave, 'error');
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setActiveKeyBusy(false);
        }
        return null;
    };

    const handleActiveKeyAddDays = async (mapName: string) => {
        if (!activeKeyDetail) return;
        const days = activeKeyAddDays[mapName] ?? '30';
        const data = await postActiveKey({ action: 'add-days', discordId: activeKeyDetail.discordId, mapName, days });
        if (!data) return;
        // The open person is a snapshot: a filter may drop them from the list after this.
        setActiveKeyDetail((prev) => prev && ({
            ...prev,
            grants: prev.grants.map((g) => g.mapName === mapName ? { ...g, expiresAt: data.expiresAt, daysLeft: data.daysLeft } : g)
        }));
        pushToast(t.activeKeys.daysAdded.replace('{n}', days), 'success');
        fetchActiveKeys();
    };

    const handleActiveKeyBlacklist = async () => {
        if (!activeKeyDetail) return;
        const blacklisting = !activeKeyDetail.blacklisted;
        if (blacklisting && !(await swalConfirm({
            title: t.activeKeys.confirmBlacklist.replace('{name}', activeKeyDetail.name || activeKeyDetail.discordId),
            text: t.activeKeys.blacklistHint,
            danger: true
        }))) return;
        const data = await postActiveKey({ action: blacklisting ? 'blacklist' : 'unblacklist', discordId: activeKeyDetail.discordId });
        if (!data) return;
        setActiveKeyDetail((prev) => prev && ({ ...prev, blacklisted: data.blacklisted }));
        pushToast(blacklisting ? t.activeKeys.blacklistDone : t.activeKeys.unblacklistDone, 'success');
        fetchActiveKeys();
    };

    // Same debounce and page reset as the key logs.
    React.useEffect(() => {
        const timer = setTimeout(() => { fetchActiveKeys(); }, 300);
        return () => clearTimeout(timer);
    }, [fetchActiveKeys]);

    React.useEffect(() => {
        setActiveKeyPage(1);
    }, [activeKeySearch, activeKeyStatus, activeKeyMap]);

    return {
        activeKeys,
        setActiveKeys,
        activeKeyStats,
        setActiveKeyStats,
        activeKeyMaps,
        setActiveKeyMaps,
        activeKeyLoading,
        setActiveKeyLoading,
        activeKeyPage,
        setActiveKeyPage,
        activeKeyTotalPages,
        setActiveKeyTotalPages,
        activeKeyTotal,
        setActiveKeyTotal,
        activeKeySearch,
        setActiveKeySearch,
        activeKeyStatus,
        setActiveKeyStatus,
        activeKeyMap,
        setActiveKeyMap,
        activeKeyDetail,
        setActiveKeyDetail,
        activeKeyAddDays,
        setActiveKeyAddDays,
        activeKeyBusy,
        setActiveKeyBusy,
        fetchActiveKeys,
        activeKeyMapLabel,
        activeKeyTimeLeft,
        postActiveKey,
        handleActiveKeyAddDays,
        handleActiveKeyBlacklist,
    };
}

export type ActiveKeysController = ReturnType<typeof useActiveKeys>;
