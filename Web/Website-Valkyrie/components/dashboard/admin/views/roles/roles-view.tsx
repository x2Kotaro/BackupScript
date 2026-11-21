import React from 'react';
import { RefreshCw, UserPlus, Trash2, ShieldCheck, Check } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useRoles } from './use-roles';

export function RolesView() {
    const { t, language } = useAdmin();
    const roles = useRoles();
    const { staffList, permissionCatalog, rolesLoading, newAdminId, setNewAdminId, adminActionLoading, permissionDrafts, savingPermissionsFor, fetchRoles, togglePermissionDraft, setAllPermissionsDraft, isPermissionDraftDirty, handleSavePermissions, handleAddAdmin, handleRemoveAdmin } = roles;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {t.ui.roleManagement}
                    </h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">
                        {t.ui.pickAnAdminAndToggleWhatTheyCanDoOwnerOn}
                    </p>
                </div>
                <button
                    onClick={fetchRoles}
                    disabled={rolesLoading}
                    className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm disabled:opacity-40"
                >
                    <RefreshCw className={`w-4 h-4 ${rolesLoading ? 'animate-spin' : ''}`} />
                    {t.ui.refresh}
                </button>
            </div>

            {/* Add admin */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between">
                    <div className="flex items-center gap-2">
                        <UserPlus className="text-[var(--text-secondary)] w-5 h-5" />
                        <h3 className="text-[var(--text-primary)] font-semibold text-sm">
                            {t.ui.addNewAdmin}
                        </h3>
                    </div>
                    <span className="px-2 py-1 bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] border border-[var(--bo-tone-soft-border)] rounded text-xs font-semibold">Owner</span>
                </div>
                <div className="p-6 space-y-4">
                    <p className="text-xs text-[var(--text-secondary)] font-semibold">
                        {t.ui.enterADiscordIdTheUserMustHaveLoggedInOn}
                    </p>
                    <div className="flex flex-col sm:flex-row gap-2">
                        <input
                            type="text"
                            value={newAdminId}
                            onChange={(e) => setNewAdminId(e.target.value)}
                            onKeyDown={(e) => { if (e.key === 'Enter') handleAddAdmin(); }}
                            placeholder={t.ui.discordIdEG123456789012345678}
                            className="flex-1 bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 px-4 text-sm text-[var(--text-primary)] font-semibold focus:outline-none focus:border-[var(--bo-focus-border)] transition-all"
                        />
                        <button
                            onClick={handleAddAdmin}
                            disabled={adminActionLoading || !newAdminId.trim()}
                            className="flex items-center justify-center gap-2 px-5 py-2.5 bg-[var(--bo-tone-soft-bg)] hover:bg-[var(--bo-tone-strong-bg)] text-[var(--text-secondary)] border border-[var(--bo-tone-soft-border)] rounded-lg text-sm font-semibold transition-all cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
                        >
                            {adminActionLoading ? (t.ui.adding) : (t.ui.addAdmin)}
                        </button>
                    </div>
                </div>
            </div>

            {/* Staff list with permission toggles */}
            {rolesLoading && staffList.length === 0 ? (
                <div className="flex items-center justify-center py-16 border border-dashed border-[var(--border-color)] rounded-xl">
                    <RefreshCw className="w-5 h-5 animate-spin text-[var(--text-secondary)]" />
                </div>
            ) : staffList.length === 0 ? (
                <div className="flex items-center justify-center py-16 border border-dashed border-[var(--border-color)] rounded-xl">
                    <p className="text-xs text-[var(--text-secondary)] italic">
                        {t.ui.noStaffYet}
                    </p>
                </div>
            ) : (
                <div className="space-y-4">
                    {staffList.map((member) => {
                        const draft = permissionDrafts[member.discordId] || [];
                        const owner = member.role === 'owner';
                        const dirty = isPermissionDraftDirty(member);
                        return (
                            <div key={member.id} className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                                <div className="p-4 border-b border-[var(--border-color)] flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                                    <div className="flex items-center gap-3 min-w-0">
                                        {member.image ? (
                                            <img src={member.image} alt="" className="w-10 h-10 rounded-full object-cover border border-[var(--border-color)]" />
                                        ) : (
                                            <div className="w-10 h-10 rounded-full bg-[var(--bg-active)] flex items-center justify-center border border-[var(--border-color)] text-xs font-semibold text-[var(--text-secondary)]">
                                                {(member.name || 'A')[0].toUpperCase()}
                                            </div>
                                        )}
                                        <div className="min-w-0">
                                            <div className="flex items-center gap-2">
                                                <span className="text-sm font-semibold text-[var(--text-primary)] truncate">{member.name || 'Unknown'}</span>
                                                <span className={`px-2 py-0.5 rounded text-[10px] font-semibold uppercase tracking-wider border ${owner
                                                    ? 'bg-amber-500/10 text-amber-400 border-amber-500/30'
                                                    : 'bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] border-[var(--bo-tone-soft-border)]'
                                                    }`}>
                                                    {owner ? 'Owner' : 'Admin'}
                                                </span>
                                                {member.fromEnv && !owner && (
                                                    <span className="px-2 py-0.5 rounded text-[10px] font-semibold border bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] border-[var(--bo-tone-soft-border)]">
                                                        ENV
                                                    </span>
                                                )}
                                            </div>
                                            <div className="text-[10px] text-[var(--text-secondary)] font-semibold tracking-wide truncate">{member.discordId}</div>
                                        </div>
                                    </div>

                                    {!owner && (
                                        <div className="flex items-center gap-2 shrink-0">
                                            <button
                                                onClick={() => setAllPermissionsDraft(member.discordId, true)}
                                                className="px-3 py-1.5 text-[11px] rounded-lg border border-[var(--border-color)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all cursor-pointer"
                                            >
                                                {t.ui.selectAll}
                                            </button>
                                            <button
                                                onClick={() => setAllPermissionsDraft(member.discordId, false)}
                                                className="px-3 py-1.5 text-[11px] rounded-lg border border-[var(--border-color)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all cursor-pointer"
                                            >
                                                {t.ui.clear}
                                            </button>
                                            <button
                                                onClick={() => handleSavePermissions(member.discordId)}
                                                disabled={!dirty || savingPermissionsFor === member.discordId}
                                                className="btn-bubble flex items-center gap-1.5 px-3 py-1.5 text-[11px] disabled:opacity-40 disabled:cursor-not-allowed"
                                            >
                                                <Check className="w-3 h-3" />
                                                {savingPermissionsFor === member.discordId
                                                    ? (t.ui.saving)
                                                    : (t.ui.save)}
                                            </button>
                                            {!member.fromEnv && (
                                                <button
                                                    onClick={() => handleRemoveAdmin(member.discordId)}
                                                    className="btn-bubble-danger flex items-center gap-1 px-3 py-1.5 text-[11px]"
                                                >
                                                    <Trash2 className="w-3 h-3" />
                                                    {t.ui.remove}
                                                </button>
                                            )}
                                        </div>
                                    )}
                                </div>

                                <div className="p-4">
                                    {owner ? (
                                        <div className="flex items-center gap-2 text-xs text-[var(--text-secondary)] italic">
                                            <ShieldCheck className="w-4 h-4" />
                                            {t.ui.theOwnerAlwaysHoldsEveryPermission}
                                        </div>
                                    ) : (
                                        <>
                                            {!member.hasCustomPermissions && (
                                                <p className="text-[11px] text-amber-400/90 mb-3 font-semibold">
                                                    {t.ui.noPermissionsSetYetCurrentlyHasFullAcces}
                                                </p>
                                            )}
                                            <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-2">
                                                {permissionCatalog.map((perm) => {
                                                    const on = draft.includes(perm.key);
                                                    return (
                                                        <button
                                                            key={perm.key}
                                                            onClick={() => togglePermissionDraft(member.discordId, perm.key)}
                                                            className={`text-left p-3 rounded-lg border transition-all cursor-pointer ${on
                                                                ? 'border-[#23afdc]/40 bg-[#23afdc]/10'
                                                                : 'border-[var(--border-color)] bg-[var(--bg-background)]/40 hover:bg-[var(--bg-surface-hover)]'
                                                                }`}
                                                        >
                                                            <div className="flex items-start justify-between gap-2">
                                                                <div className="min-w-0">
                                                                    <div className={`text-xs font-semibold truncate ${on ? 'text-[#23afdc]' : 'text-[var(--text-primary)]'}`}>
                                                                        {language === 'th' ? perm.labelTh : perm.labelEn}
                                                                    </div>
                                                                    <div className="text-[10px] text-[var(--text-secondary)] mt-0.5 leading-snug">
                                                                        {language === 'th' ? perm.descTh : perm.descEn}
                                                                    </div>
                                                                </div>
                                                                <div className={`w-9 h-5 rounded-full shrink-0 relative transition-all ${on ? 'bg-[#23afdc]' : 'bg-[var(--bg-active)] border border-[var(--border-color)]'}`}>
                                                                    <div className={`absolute top-0.5 w-4 h-4 rounded-full bg-white transition-all ${on ? 'left-[18px]' : 'left-0.5'}`} />
                                                                </div>
                                                            </div>
                                                        </button>
                                                    );
                                                })}
                                            </div>
                                            {dirty && (
                                                <p className="text-[11px] text-amber-400 mt-3 font-semibold">
                                                    {t.ui.unsavedChanges}
                                                </p>
                                            )}
                                        </>
                                    )}
                                </div>
                            </div>
                        );
                    })}
                </div>
            )}
        </div>
    );
}
