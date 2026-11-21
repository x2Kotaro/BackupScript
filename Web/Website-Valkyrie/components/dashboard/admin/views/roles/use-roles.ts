import React from 'react';
import { swalConfirm } from '@/lib/swal';
import type { StaffMember, PermissionMeta } from '../../types';
import { useAdmin } from '../../context/admin-context';

/** Owner-only: staff list, permission toggles, add / remove admin. */
export function useRoles() {
    const { t, pushToast } = useAdmin();

    const [staffList, setStaffList] = React.useState<StaffMember[]>([]);
    const [permissionCatalog, setPermissionCatalog] = React.useState<PermissionMeta[]>([]);
    const [rolesLoading, setRolesLoading] = React.useState(false);
    const [newAdminId, setNewAdminId] = React.useState('');
    const [adminActionLoading, setAdminActionLoading] = React.useState(false);
    // Unsaved toggle state, keyed by Discord ID, so a row can be edited then saved.
    const [permissionDrafts, setPermissionDrafts] = React.useState<Record<string, string[]>>({});
    const [savingPermissionsFor, setSavingPermissionsFor] = React.useState<string | null>(null);

    const fetchRoles = async () => {
        setRolesLoading(true);
        try {
            const res = await fetch('/api/admin/roles');
            const data = await res.json();
            if (res.ok) {
                const members: StaffMember[] = data.members || [];
                setStaffList(members);
                setPermissionCatalog(data.catalog || []);
                setPermissionDrafts(
                    Object.fromEntries(members.map((m) => [m.discordId, [...(m.permissions || [])]]))
                );
            } else {
                pushToast(data.error || t.ui.errLoadRoles, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setRolesLoading(false);
        }
    };

    const togglePermissionDraft = (discordId: string, key: string) => {
        setPermissionDrafts((prev) => {
            const current = prev[discordId] || [];
            return {
                ...prev,
                [discordId]: current.includes(key)
                    ? current.filter((k) => k !== key)
                    : [...current, key]
            };
        });
    };

    const setAllPermissionsDraft = (discordId: string, all: boolean) => {
        setPermissionDrafts((prev) => ({
            ...prev,
            [discordId]: all ? permissionCatalog.map((p) => p.key) : []
        }));
    };

    /** True while a row differs from what the server last returned. */
    const isPermissionDraftDirty = (member: StaffMember) => {
        const draft = permissionDrafts[member.discordId] || [];
        const saved = member.permissions || [];
        if (draft.length !== saved.length) return true;
        return draft.some((k) => !saved.includes(k));
    };

    const handleSavePermissions = async (discordId: string) => {
        setSavingPermissionsFor(discordId);
        try {
            const res = await fetch('/api/admin/roles', {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ discordId, permissions: permissionDrafts[discordId] || [] })
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.permsSaved, 'success');
                fetchRoles();
            } else {
                pushToast(data.error || t.ui.permsSaveFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setSavingPermissionsFor(null);
        }
    };

    const handleAddAdmin = async () => {
        if (!newAdminId.trim()) return;
        setAdminActionLoading(true);
        try {
            const res = await fetch('/api/admin/roles', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ discordId: newAdminId.trim() })
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.adminAdded, 'success');
                setNewAdminId('');
                fetchRoles();
            } else {
                pushToast(data.error || t.ui.addFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        } finally {
            setAdminActionLoading(false);
        }
    };

    const handleRemoveAdmin = async (discordId: string) => {
        if (!(await swalConfirm({ title: t.ui.confirmRemoveAdmin, danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/roles?discordId=${encodeURIComponent(discordId)}`, { method: 'DELETE' });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.adminRemoved, 'success');
                fetchRoles();
            } else {
                pushToast(data.error || t.ui.removeFailed, 'error');
            }
        } catch (e) {
            pushToast(t.ui.errConnection, 'error');
        }
    };

    React.useEffect(() => {
        fetchRoles();
    }, []);

    return {
        staffList,
        setStaffList,
        permissionCatalog,
        setPermissionCatalog,
        rolesLoading,
        setRolesLoading,
        newAdminId,
        setNewAdminId,
        adminActionLoading,
        setAdminActionLoading,
        permissionDrafts,
        setPermissionDrafts,
        savingPermissionsFor,
        setSavingPermissionsFor,
        fetchRoles,
        togglePermissionDraft,
        setAllPermissionsDraft,
        isPermissionDraftDirty,
        handleSavePermissions,
        handleAddAdmin,
        handleRemoveAdmin,
    };
}

export type RolesController = ReturnType<typeof useRoles>;
