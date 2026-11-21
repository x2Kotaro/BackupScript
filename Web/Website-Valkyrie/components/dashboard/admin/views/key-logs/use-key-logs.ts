import React from 'react';
import type { KeyLogRow } from '../../types';
import { useAdmin } from '../../context/admin-context';

/** Owner-only: key generation logs (bot + website, from redeem_keys). */
export function useKeyLogs() {
    const { t, pushToast } = useAdmin();

    const [keyLogs, setKeyLogs] = React.useState<KeyLogRow[]>([]);
    const [keyLogStats, setKeyLogStats] = React.useState<any>(null);
    const [keyLogMaps, setKeyLogMaps] = React.useState<string[]>([]);
    const [keyLogLoading, setKeyLogLoading] = React.useState(false);
    const [keyLogPage, setKeyLogPage] = React.useState(1);
    const [keyLogTotalPages, setKeyLogTotalPages] = React.useState(1);
    const [keyLogTotal, setKeyLogTotal] = React.useState(0);
    const [keyLogSearch, setKeyLogSearch] = React.useState('');
    const [keyLogSource, setKeyLogSource] = React.useState<'all' | 'website' | 'bot'>('all');
    const [keyLogMap, setKeyLogMap] = React.useState('');

    const fetchKeyLogs = React.useCallback(async () => {
        setKeyLogLoading(true);
        try {
            const params = new URLSearchParams({
                page: String(keyLogPage),
                perPage: '25',
                source: keyLogSource
            });
            if (keyLogSearch.trim()) params.set('search', keyLogSearch.trim());
            if (keyLogMap) params.set('map', keyLogMap);

            const res = await fetch(`/api/admin/key-logs?${params.toString()}`);
            const data = await res.json();
            if (res.ok) {
                setKeyLogs(data.logs || []);
                setKeyLogStats(data.stats || null);
                setKeyLogMaps(data.maps || []);
                setKeyLogTotalPages(data.totalPages || 1);
                setKeyLogTotal(data.total || 0);
            } else {
                setKeyLogs([]);
                pushToast(data.error || t.ui.errLoadLogs, 'error');
            }
        } catch (e) {
            setKeyLogs([]);
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setKeyLogLoading(false);
        }
    }, [keyLogPage, keyLogSource, keyLogSearch, keyLogMap, pushToast]);

    // Typing in the search box is debounced so the table doesn't re-query on every keystroke.
    React.useEffect(() => {
        const timer = setTimeout(() => { fetchKeyLogs(); }, 300);
        return () => clearTimeout(timer);
    }, [fetchKeyLogs]);

    // Filters change the result set, so go back to the first page.
    React.useEffect(() => {
        setKeyLogPage(1);
    }, [keyLogSearch, keyLogSource, keyLogMap]);

    return {
        keyLogs,
        setKeyLogs,
        keyLogStats,
        setKeyLogStats,
        keyLogMaps,
        setKeyLogMaps,
        keyLogLoading,
        setKeyLogLoading,
        keyLogPage,
        setKeyLogPage,
        keyLogTotalPages,
        setKeyLogTotalPages,
        keyLogTotal,
        setKeyLogTotal,
        keyLogSearch,
        setKeyLogSearch,
        keyLogSource,
        setKeyLogSource,
        keyLogMap,
        setKeyLogMap,
        fetchKeyLogs,
    };
}

export type KeyLogsController = ReturnType<typeof useKeyLogs>;
