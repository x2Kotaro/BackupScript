import React from 'react';
import { Shield, CheckCircle, X } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import { useAdmin } from '../../context/admin-context';
import { type TwoFactorController } from './use-two-factor';

export function TwoFactorModal({ twoFactor }: { twoFactor: TwoFactorController }) {
    const { t } = useAdmin();
    const { isTwoFactorModalOpen, setIsTwoFactorModalOpen, twoFactorData, twoFactorCode, setTwoFactorCode, isTwoFactorLoading, handleEnableTwoFactor, handleDisableTwoFactor, handleSetupTwoFactor } = twoFactor;

    if (!(isTwoFactorModalOpen)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity" onClick={() => setIsTwoFactorModalOpen(false)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-md overflow-hidden shadow-2xl z-10">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between">
                        <h2 className="text-xl font-semibold text-[var(--text-primary)] flex items-center gap-2">
                            <Shield className="w-5 h-5 text-[var(--bo-accent)]" />
                            {t.ui.twoFaSettings}
                        </h2>
                        <button onClick={() => setIsTwoFactorModalOpen(false)} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>

                    <div className="p-6 space-y-4 text-[var(--text-primary)]">
                        {twoFactorData?.enabled ? (
                            <div className="space-y-4">
                                <div className="p-4 bg-[var(--bo-tone-soft-bg)] border border-[var(--bo-tone-soft-border)] rounded-xl text-center">
                                    <div className="w-16 h-16 bg-[var(--bo-tone-strong-bg)] rounded-full flex items-center justify-center mx-auto mb-3">
                                        <CheckCircle className="w-8 h-8 text-[var(--text-primary)]" />
                                    </div>
                                    <h3 className="font-semibold text-[var(--text-primary)] text-lg">{t.ui.twoFaOn}</h3>
                                    <p className="text-sm text-[var(--text-secondary)] mt-1">{t.ui.twoFaOnDesc}</p>
                                </div>

                                <div className="space-y-1">
                                    <label className="text-xs text-[var(--text-secondary)]">{t.ui.twoFaConfirmDisable}</label>
                                    <input
                                        type="text"
                                        value={twoFactorCode}
                                        onChange={(e) => setTwoFactorCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                                        placeholder="000000"
                                        className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-center text-xl tracking-widest focus:border-[var(--text-primary)]"
                                    />
                                </div>
                                <button
                                    onClick={handleDisableTwoFactor}
                                    disabled={isTwoFactorLoading || twoFactorCode.length < 6}
                                    className="btn-bubble-danger btn-bubble-block w-full py-2.5 text-sm"
                                >
                                    {t.ui.disable2fa}
                                </button>
                            </div>
                        ) : (
                            <div className="space-y-4">
                                {!twoFactorData?.secret ? (
                                    <div className="text-center space-y-4">
                                        <p className="text-sm text-[var(--text-secondary)]">{t.ui.twoFaOffDesc}</p>
                                        <button
                                            onClick={handleSetupTwoFactor}
                                            disabled={isTwoFactorLoading}
                                            className="btn-bubble btn-bubble-block w-full py-3 text-sm"
                                        >
                                            {t.ui.start2fa}
                                        </button>
                                    </div>
                                ) : (
                                    <form onSubmit={handleEnableTwoFactor} className="space-y-4">
                                        <div className="text-center">
                                            <p className="text-sm text-[var(--text-secondary)] mb-4">
                                                {t.ui.twoFaStep1}
                                            </p>
                                            <div className="bg-white p-2 rounded-xl inline-block">
                                                <img src={twoFactorData.qrcode} alt="2FA QR Code" className="w-48 h-48" />
                                            </div>
                                        </div>
                                        <div className="text-center space-y-1">
                                            <p className="text-sm text-[var(--text-secondary)]">{t.ui.orUseSecretKey}</p>
                                            <div className="p-2 bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg font-semibold tracking-wide text-xs select-all">
                                                {twoFactorData.secret}
                                            </div>
                                        </div>

                                        <div className="space-y-1">
                                            <p className="text-sm text-[var(--text-secondary)] mt-4 mb-1">
                                                {t.ui.twoFaStep2}
                                            </p>
                                            <input
                                                type="text"
                                                value={twoFactorCode}
                                                onChange={(e) => setTwoFactorCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                                                placeholder="000000"
                                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-white text-center text-xl tracking-widest focus:border-[var(--bo-accent)]"
                                            />
                                        </div>

                                        <button
                                            type="submit"
                                            disabled={isTwoFactorLoading || twoFactorCode.length < 6}
                                            className="btn-bubble btn-bubble-block w-full py-3 text-sm"
                                        >
                                            {isTwoFactorLoading ? t.ui.settingUp : t.ui.enable}
                                        </button>
                                    </form>
                                )}
                            </div>
                        )}
                    </div>
                </div>
            </div>
        </ModalPortal>
    );
}
