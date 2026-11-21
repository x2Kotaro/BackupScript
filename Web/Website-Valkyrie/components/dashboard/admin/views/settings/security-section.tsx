import React from 'react';
import { Monitor, RefreshCw, Settings, Shield, LogOut } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { type SettingsController } from './use-settings';
import { type TwoFactorController } from './use-two-factor';

export function SecuritySection({ settings, twoFactor }: { settings: SettingsController; twoFactor: TwoFactorController }) {
    const { session, t, pushToast, timeAgo } = useAdmin();
    const { sessionsData, sessionsLoading, kickingId, fetchSessions, handleKickSession } = settings;
    const { setIsTwoFactorModalOpen, twoFactorData, setTwoFactorData, isTwoFactorLoading, setIsTwoFactorLoading } = twoFactor;

    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
            <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between">
                <div className="flex items-center gap-2">
                    <Shield className="text-[var(--text-primary)] w-5 h-5" />
                    <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.settings.security}</h3>
                </div>
                <span className="px-2 py-1 bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border border-[var(--bo-tone-strong-border)] rounded text-xs font-semibold">{t.settings.secure}</span>
            </div>

            <div className="divide-y divide-[var(--border-color)]">
                {/* Two-Factor Authentication (Owner Only) */}
                {(session?.user as any)?.isOwner && (
                    <div className="p-6 hover:bg-[var(--bg-surface-hover)] transition-colors">
                        <div className="flex items-center justify-between">
                            <div className="flex items-center gap-4">
                                <div className="w-12 h-12 rounded-lg bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                    <Shield className="w-6 h-6" />
                                </div>
                                <div>
                                    <div className="text-sm font-semibold text-[var(--text-primary)] mb-1">{t.settings.twoFactor} (Owner)</div>
                                    <p className="text-xs text-[var(--text-secondary)] font-semibold">{t.settings.twoFactorDesc}</p>
                                    <div className="flex items-center gap-2 mt-2">
                                        <span className={`px-2 py-0.5 border rounded text-xs font-semibold ${(twoFactorData !== null ? twoFactorData.enabled : (session?.user as any)?.twoFactorEnabled)
                                            ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                            : 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]'
                                            }`}>
                                            {(twoFactorData !== null ? twoFactorData.enabled : (session?.user as any)?.twoFactorEnabled) ? t.settings.enabled : t.settings.disabled}
                                        </span>
                                    </div>
                                </div>
                            </div>
                            <div className="flex flex-col gap-2">
                                <button
                                    onClick={async () => {
                                        setIsTwoFactorLoading(true);
                                        try {
                                            const res = await fetch('/api/admin/2fa');
                                            const data = await res.json();
                                            setTwoFactorData(data);
                                            setIsTwoFactorModalOpen(true);
                                        } catch (e) {
                                            pushToast('Error fetching 2FA status', 'error');
                                        } finally {
                                            setIsTwoFactorLoading(false);
                                        }
                                    }}
                                    className="px-4 py-2 rounded bg-[var(--bg-surface)] border border-[var(--border-color)] text-xs text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all font-semibold cursor-pointer"
                                >
                                    {isTwoFactorLoading ? 'Loading...' : t.settings.manage}
                                </button>
                            </div>
                        </div>
                    </div>
                )}



                {/* Session Management (Owner Only) — live staff sessions with revoke */}
                {(session?.user as any)?.isOwner && (
                    <div className="p-6">
                        <div className="flex items-center justify-between mb-4">
                            <div className="flex items-center gap-4">
                                <div className="w-12 h-12 rounded-lg bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                    <Monitor className="w-6 h-6" />
                                </div>
                                <div>
                                    <div className="text-sm font-semibold text-[var(--text-primary)] mb-1">{t.settings.sessionManagement}</div>
                                    <p className="text-xs text-[var(--text-secondary)] font-semibold">{t.settings.sessionDesc}</p>
                                </div>
                            </div>
                            <button
                                onClick={fetchSessions}
                                disabled={sessionsLoading}
                                className="px-3 py-2 rounded bg-[var(--bg-surface)] border border-[var(--border-color)] text-xs text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all font-semibold cursor-pointer flex items-center gap-1.5"
                            >
                                <RefreshCw className={`w-3.5 h-3.5 ${sessionsLoading ? 'animate-spin' : ''}`} />
                                {t.settings.refresh}
                            </button>
                        </div>

                        {sessionsLoading && !sessionsData && (
                            <div className="text-center py-6 text-xs text-[var(--text-secondary)]">Loading...</div>
                        )}

                        {sessionsData && sessionsData.length === 0 && (
                            <div className="text-center py-6 text-xs text-[var(--text-secondary)]">{t.settings.noSessions}</div>
                        )}

                        {sessionsData && sessionsData.length > 0 && (
                            <div className="space-y-2">
                                {sessionsData.map((s: any) => (
                                    <div key={s.id} className="flex items-center justify-between gap-3 p-3 rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)]">
                                        <div className="flex items-center gap-3 min-w-0">
                                            {s.user.image ? (
                                                <img src={s.user.image} alt="" className="w-9 h-9 rounded-full object-cover border border-[var(--border-color)] shrink-0" />
                                            ) : (
                                                <div className="w-9 h-9 rounded-full bg-gradient-to-tr from-zinc-700 to-zinc-600 border border-[var(--border-color)] shrink-0" />
                                            )}
                                            <div className="min-w-0">
                                                <div className="flex items-center gap-2">
                                                    <span className="text-sm font-semibold text-[var(--text-primary)] truncate">{s.user.name}</span>
                                                    {s.user.role === 'owner' && (
                                                        <span className="px-1.5 py-0.5 rounded text-[10px] font-semibold bg-[var(--bo-tone-strong-bg)] border border-[var(--bo-tone-strong-border)] text-[var(--text-primary)]">Owner</span>
                                                    )}
                                                    {s.isCurrent && (
                                                        <span className="px-1.5 py-0.5 rounded text-[10px] font-semibold border border-dashed border-[var(--bo-tone-strong-border)] text-[var(--text-muted)]">{t.settings.thisDevice}</span>
                                                    )}
                                                </div>
                                                <div className="text-[11px] text-[var(--text-secondary)] truncate">
                                                    {s.device}{s.ip ? ` · ${s.ip}` : ''}
                                                </div>
                                                <div className="text-[10px] text-[var(--text-muted)] mt-0.5">
                                                    {t.settings.lastActive}: {timeAgo(s.lastActiveAt)}
                                                </div>
                                            </div>
                                        </div>
                                        {s.isCurrent ? (
                                            <span className="text-[11px] text-[var(--text-muted)] shrink-0 px-2">—</span>
                                        ) : (
                                            <button
                                                onClick={() => handleKickSession(s.id)}
                                                disabled={kickingId === s.id}
                                                className="btn-bubble-danger px-3 py-1.5 text-xs flex items-center gap-1.5 shrink-0"
                                            >
                                                <LogOut className="w-3.5 h-3.5" />
                                                {kickingId === s.id ? '...' : t.settings.kick}
                                            </button>
                                        )}
                                    </div>
                                ))}
                            </div>
                        )}
                    </div>
                )}

                {/* Login History */}
                <div className="p-6 hover:bg-[var(--bg-surface-hover)] transition-colors">
                    <div className="flex items-center justify-between">
                        <div className="flex items-center gap-4">
                            <div className="w-12 h-12 rounded-lg bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                <div className="w-6 h-6 flex items-center justify-center"><Settings className="w-6 h-6" /></div> {/* History substitute */}
                            </div>
                            <div>
                                <div className="text-sm font-semibold text-[var(--text-primary)] mb-1">{t.settings.loginHistory}</div>
                                <p className="text-xs text-[var(--text-secondary)] font-semibold">{t.settings.loginHistoryDesc}</p>
                                <div className="flex items-center gap-2 mt-2">
                                    <span className="text-xs text-[var(--text-secondary)] font-semibold">{t.settings.lastLogin}</span>
                                </div>
                            </div>
                        </div>
                        <button className="px-4 py-2 rounded bg-[var(--bg-surface)] border border-[var(--border-color)] text-xs text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all font-semibold cursor-pointer">
                            {t.settings.viewHistory}
                        </button>
                    </div>
                </div>

                {/* API Keys */}
                <div className="p-6 hover:bg-[var(--bg-surface-hover)] transition-colors">
                    <div className="flex items-center justify-between">
                        <div className="flex items-center gap-4">
                            <div className="w-12 h-12 rounded-lg bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                <div className="w-6 h-6 flex items-center justify-center"><Settings className="w-6 h-6" /></div> {/* Api substitute */}
                            </div>
                            <div>
                                <div className="text-sm font-semibold text-[var(--text-primary)] mb-1">{t.settings.apiKeys}</div>
                                <p className="text-xs text-[var(--text-secondary)] font-semibold">{t.settings.apiKeysDesc}</p>
                                <div className="flex items-center gap-2 mt-2">
                                    <span className="text-xs text-[var(--text-secondary)] font-semibold">vk_live_...8f92</span>
                                    <button className="text-xs text-[var(--bo-accent)] hover:text-[var(--text-primary)] transition-colors font-semibold cursor-pointer">{t.settings.copy}</button>
                                </div>
                            </div>
                        </div>
                        <button className="px-4 py-2 rounded bg-[var(--bg-surface)] border border-[var(--border-color)] text-xs text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all font-semibold cursor-pointer">
                            {t.settings.manageKeys}
                        </button>
                    </div>
                </div>

                {/* IP Whitelist */}
                <div className="p-6 hover:bg-[var(--bg-surface-hover)] transition-colors">
                    <div className="flex items-center justify-between">
                        <div className="flex items-center gap-4">
                            <div className="w-12 h-12 rounded-lg bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                <div className="w-6 h-6 flex items-center justify-center"><Settings className="w-6 h-6" /></div> {/* Public/Globe substitute */}
                            </div>
                            <div>
                                <div className="text-sm font-semibold text-[var(--text-primary)] mb-1">{t.settings.ipWhitelist}</div>
                                <p className="text-xs text-[var(--text-secondary)] font-semibold">{t.settings.ipWhitelistDesc}</p>
                                <div className="flex items-center gap-2 mt-2">
                                    <span className="px-2 py-0.5 bg-transparent text-[var(--text-muted)] border border-dashed border-[var(--bo-tone-strong-border)] rounded text-xs font-semibold">{t.settings.disabled}</span>
                                </div>
                            </div>
                        </div>
                        <button className="px-4 py-2 rounded bg-[var(--bg-surface)] border border-[var(--border-color)] text-xs text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)] transition-all font-semibold cursor-pointer">
                            {t.settings.setup}
                        </button>
                    </div>
                </div>
            </div>
        </div>
    );
}
