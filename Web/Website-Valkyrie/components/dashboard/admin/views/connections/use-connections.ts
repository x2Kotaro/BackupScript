import React from 'react';
import { useAdmin } from '../../context/admin-context';

export type RunStat = { label: string; value: string };

export type RunSummary = {
    robloxId: string;
    mode: 'manual' | 'kaitan';
    game: string;
    robloxName: string | null;
    displayName: string | null;
    avatarUrl: string | null;
    hidden: boolean;
    executor: string | null;
    phase: string | null;
    action: string | null;
    progress: number;
    done: boolean;
    uptime: number;
    players: number;
    online: boolean;
    firstSeenAt: string;
    lastSeenAt: string;
    stats: RunStat[];
};

export type OwnerGroup = {
    discordId: string;
    name: string | null;
    image: string | null;
    total: number;
    online: number;
    accounts: RunSummary[];
};

export type BlockRow = {
    id: string;
    robloxId: string;
    ownerDiscordId: string | null;
    robloxName: string | null;
    reason: string | null;
    blockedBy: string;
    blockedByName: string | null;
    expiresAt: string | null;
    createdAt: string;
};

export const CONNECTIONS_TEXT = {
    en: {
        title: 'Connected Scripts',
        subtitle: 'Every Roblox account running the script, grouped by the Discord account it reports under. Click an account to open its page.',
        owners: 'Customers', accounts: 'Accounts', online: 'Online', disconnected: 'Disconnected',
        connectedTab: 'Connected', disconnectedTab: 'Disconnected',
        search: 'Search customer, Roblox name or id…',
        empty: 'No scripts connected right now', emptyBlocks: 'No disconnected accounts',
        owner: 'Customer', reconnect: 'Reconnect', forever: 'Until reconnected',
        reconnectedDone: 'Reconnected', failed: 'Action failed', until: 'Until', by: 'By',
        perProcessNote: 'Shows the runs reporting to this server process.',
    },
    th: {
        title: 'Script ที่เชื่อมอยู่',
        subtitle: 'บัญชี Roblox ทุกบัญชีที่กำลังรัน script แยกตามบัญชี Discord ของลูกค้า กดที่บัญชีเพื่อเปิดหน้าของบัญชีนั้น',
        owners: 'ลูกค้า', accounts: 'บัญชี', online: 'ออนไลน์', disconnected: 'ถูกตัดการเชื่อมต่อ',
        connectedTab: 'เชื่อมอยู่', disconnectedTab: 'ถูกตัดการเชื่อมต่อ',
        search: 'ค้นหาลูกค้า ชื่อ Roblox หรือไอดี…',
        empty: 'ตอนนี้ไม่มี script ที่เชื่อมอยู่', emptyBlocks: 'ไม่มีบัญชีที่ถูกตัดการเชื่อมต่อ',
        owner: 'ลูกค้า', reconnect: 'ปลดบล็อก', forever: 'จนกว่าจะปลดบล็อก',
        reconnectedDone: 'ปลดบล็อกแล้ว', failed: 'ทำรายการไม่สำเร็จ', until: 'ถึง', by: 'โดย',
        perProcessNote: 'แสดง script ที่รายงานเข้ามาที่ process นี้ของเซิร์ฟเวอร์',
    },
};

const POLL_MS = 15_000;

/** Any admin: watch every connected script and reconnect disconnected accounts. */
export function useConnections() {
    const { language, pushToast } = useAdmin();
    const text = CONNECTIONS_TEXT[language];

    const [tab, setTab] = React.useState<'connected' | 'disconnected'>('connected');
    const [owners, setOwners] = React.useState<OwnerGroup[]>([]);
    const [blocks, setBlocks] = React.useState<BlockRow[]>([]);
    const [summary, setSummary] = React.useState({ owners: 0, accounts: 0, online: 0, disconnected: 0 });
    const [loading, setLoading] = React.useState(true);
    const [search, setSearch] = React.useState('');
    const [busy, setBusy] = React.useState(false);

    const fetchList = React.useCallback(async () => {
        try {
            const res = await fetch('/api/admin/kaitan');
            const data = await res.json();
            if (!res.ok) throw new Error(data.error);
            setOwners(data.owners || []);
            setBlocks(data.blocks || []);
            setSummary(data.summary);
        } catch {
            // keep what is on screen; the next poll tries again
        } finally {
            setLoading(false);
        }
    }, []);

    React.useEffect(() => {
        fetchList();
        const timer = setInterval(fetchList, POLL_MS);
        return () => clearInterval(timer);
    }, [fetchList]);

    const post = async (robloxId: string, body: Record<string, unknown>) => {
        setBusy(true);
        try {
            const res = await fetch(`/api/admin/kaitan/${encodeURIComponent(robloxId)}`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(body),
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error);
            return true;
        } catch (e: any) {
            pushToast(e?.message || text.failed, 'error');
            return false;
        } finally {
            setBusy(false);
            fetchList();
        }
    };

    const reconnect = async (robloxId: string) => {
        if (await post(robloxId, { action: 'reconnect' })) pushToast(text.reconnectedDone, 'success');
    };

    const filteredOwners = React.useMemo(() => {
        const q = search.trim().toLowerCase();
        if (!q) return owners;
        return owners
            .map((o) => {
                if ([o.name, o.discordId].some((v) => v?.toLowerCase().includes(q))) return o;
                const accounts = o.accounts.filter((a) =>
                    [a.robloxName, a.displayName, a.robloxId, a.game].some((v) => v?.toLowerCase().includes(q)));
                return accounts.length ? { ...o, accounts } : null;
            })
            .filter((o): o is OwnerGroup => o !== null);
    }, [owners, search]);

    return {
        text, tab, setTab, summary, loading, search, setSearch,
        filteredOwners, blocks,
        busy, reconnect,
    };
}

export type ConnectionsController = ReturnType<typeof useConnections>;

export const accountName = (a: Pick<RunSummary, 'displayName' | 'robloxName' | 'robloxId'>) =>
    a.displayName || a.robloxName || a.robloxId;
