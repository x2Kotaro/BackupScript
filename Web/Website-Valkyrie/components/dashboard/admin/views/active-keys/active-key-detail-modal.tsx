import React from 'react';
import { X, Copy } from 'lucide-react';
import { MAX_ADD_DAYS } from '@/lib/license';
import { ModalPortal } from '../../layout/modal-portal';
import { useAdmin } from '../../context/admin-context';
import { type ActiveKeysController } from './use-active-keys';

export function ActiveKeyDetailModal({ keysCtrl }: { keysCtrl: ActiveKeysController }) {
    const { t, pushToast } = useAdmin();
    const { activeKeyDetail, setActiveKeyDetail, activeKeyAddDays, setActiveKeyAddDays, activeKeyBusy, activeKeyMapLabel, activeKeyTimeLeft, handleActiveKeyAddDays, handleActiveKeyBlacklist } = keysCtrl;

    if (!(activeKeyDetail)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity" onClick={() => setActiveKeyDetail(null)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-2xl max-h-[90vh] flex flex-col overflow-hidden shadow-2xl z-10">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-start justify-between gap-4">
                        <div className="min-w-0">
                            <h2 className="text-xl font-semibold text-[var(--text-primary)] truncate">{activeKeyDetail.name || t.ui.unknown}</h2>
                            <p className="text-xs text-[var(--text-secondary)] mt-1">
                                {activeKeyDetail.discordId}{activeKeyDetail.blacklisted && ` · ${t.activeKeys.blacklisted}`}
                            </p>
                        </div>
                        <button onClick={() => setActiveKeyDetail(null)} aria-label={t.activeKeys.close} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>

                    <div className="overflow-y-auto">
                        {activeKeyDetail.grants.length === 0 ? (
                            <p className="px-6 py-10 text-center text-xs text-[var(--text-secondary)] italic">{t.activeKeys.noGrants}</p>
                        ) : activeKeyDetail.grants.map((grant) => (
                            <div key={grant.mapName} className="px-6 py-4 border-b border-[var(--border-color)]/50 last:border-0 space-y-3">
                                <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
                                    <span className="text-sm font-semibold text-[var(--text-primary)]">{activeKeyMapLabel(grant)}</span>
                                    <span className="text-xs font-semibold text-[var(--text-primary)]">
                                        {activeKeyTimeLeft(grant.daysLeft)}
                                        {grant.expiresAt && (
                                            <span className="text-[var(--text-secondary)]"> · {t.activeKeys.expiresOn.replace('{date}', new Date(grant.expiresAt).toLocaleDateString(t.ui.localeTag))}</span>
                                        )}
                                    </span>
                                </div>
                                <div className="flex flex-wrap items-center justify-between gap-3">
                                    <button
                                        onClick={() => { navigator.clipboard.writeText(grant.key); pushToast(t.ui.keyCopied, 'success'); }}
                                        className="flex items-center gap-1.5 text-xs font-semibold text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors cursor-pointer min-w-0"
                                        title={t.ui.clickToCopy}
                                    >
                                        <span className="truncate">{grant.key}</span>
                                        <Copy className="w-3 h-3 opacity-50 shrink-0" />
                                    </button>
                                    {grant.expiresAt && (
                                        <form
                                            className="flex items-center gap-2"
                                            onSubmit={(e) => { e.preventDefault(); handleActiveKeyAddDays(grant.mapName); }}
                                        >
                                            <input
                                                type="number"
                                                min={1}
                                                max={MAX_ADD_DAYS}
                                                value={activeKeyAddDays[grant.mapName] ?? '30'}
                                                onChange={(e) => setActiveKeyAddDays((prev) => ({ ...prev, [grant.mapName]: e.target.value }))}
                                                aria-label={t.activeKeys.daysToAdd.replace('{map}', activeKeyMapLabel(grant))}
                                                className="w-20 bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-1.5 px-2 text-xs text-[var(--text-primary)] font-semibold focus:outline-none focus:border-[var(--bo-focus-border)] transition-all"
                                            />
                                            <button type="submit" disabled={activeKeyBusy} className="btn-bubble px-3 py-1.5 text-xs disabled:opacity-40">
                                                {t.activeKeys.addDays}
                                            </button>
                                        </form>
                                    )}
                                </div>
                            </div>
                        ))}
                    </div>

                    <div className="p-6 border-t border-[var(--border-color)] flex flex-wrap items-center justify-between gap-3">
                        <p className="text-xs text-[var(--text-secondary)] flex-1 min-w-[12rem]">
                            {!activeKeyDetail.hasToken ? t.activeKeys.noToken : activeKeyDetail.blacklisted ? t.activeKeys.blacklistedHint : t.activeKeys.blacklistHint}
                        </p>
                        <button
                            onClick={handleActiveKeyBlacklist}
                            disabled={activeKeyBusy || !activeKeyDetail.hasToken}
                            className={`${activeKeyDetail.blacklisted ? 'btn-bubble-soft' : 'btn-bubble-danger'} px-4 py-2 text-xs disabled:opacity-40`}
                        >
                            {activeKeyDetail.blacklisted ? t.activeKeys.unblacklist : t.activeKeys.blacklist}
                        </button>
                    </div>
                </div>
            </div>
        </ModalPortal>
    );
}
