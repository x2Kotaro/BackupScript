import React from 'react';
import { CreditCard, Phone } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { type SettingsController } from './use-settings';

/** Owner-only: where TrueMoney and bank top-ups are received. */
export function PaymentSettings({ settings }: { settings: SettingsController }) {
    const { session, t } = useAdmin();
    const { truemoneyPhone, setTruemoneyPhone, truemoneyPhoneSaving, bankAccountName, setBankAccountName, promptpayId, setPromptpayId, bankSaving, handleSaveBankAccount, handleSaveTruemoneyPhone } = settings;

    return (
        <>
        {/* TrueMoney Receiving Phone (Owner Only) */}
        {(session?.user as any)?.isOwner && (
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between">
                    <div className="flex items-center gap-2">
                        <Phone className="text-[var(--text-secondary)] w-5 h-5" />
                        <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.ui.truemoneyPhone}</h3>
                    </div>
                    <span className="px-2 py-1 bg-[var(--bo-tone-soft-bg)] text-[var(--text-secondary)] border border-[var(--bo-tone-soft-border)] rounded text-xs font-semibold">Owner</span>
                </div>

                <div className="p-6 space-y-5">
                    <p className="text-xs text-[var(--text-secondary)] font-semibold leading-relaxed">
                        {t.ui.theMobileNumberUsedToRedeemTruemoneyGift}
                    </p>

                    <div className="flex flex-col sm:flex-row gap-2">
                        <div className="relative flex-1">
                            <Phone className="absolute left-4 top-1/2 -translate-y-1/2 w-4 h-4 text-[var(--text-secondary)]" />
                            <input
                                type="tel"
                                inputMode="numeric"
                                value={truemoneyPhone}
                                onChange={(e) => setTruemoneyPhone(e.target.value.replace(/[^\d]/g, '').slice(0, 10))}
                                onKeyDown={(e) => { if (e.key === 'Enter') handleSaveTruemoneyPhone(); }}
                                placeholder={t.ui.eG0812345678}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 pl-11 pr-4 text-sm text-[var(--text-primary)] font-semibold tracking-wide focus:outline-none focus:border-[var(--bo-focus-border)] transition-all"
                            />
                        </div>
                        <button
                            onClick={handleSaveTruemoneyPhone}
                            disabled={truemoneyPhoneSaving || truemoneyPhone.trim().length !== 10}
                            className="flex items-center justify-center gap-2 px-5 py-2.5 bg-[var(--bo-tone-soft-bg)] hover:bg-[var(--bo-tone-strong-bg)] text-[var(--text-secondary)] border border-[var(--bo-tone-soft-border)] rounded-lg text-sm font-semibold transition-all cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
                        >
                            {truemoneyPhoneSaving ? (t.ui.saving) : (t.ui.save)}
                        </button>
                    </div>
                </div>
            </div>
        )}

        {/* Bank Account for auto top-up (Owner Only) */}
        {(session?.user as any)?.isOwner && (
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between">
                    <div className="flex items-center gap-2">
                        <CreditCard className="text-[#23afdc] w-5 h-5" />
                        <h3 className="text-[var(--text-primary)] font-semibold text-sm">{t.ui.promptpayAutoTopUp}</h3>
                    </div>
                    <span className="px-2 py-1 bg-indigo-500/10 text-indigo-400 border border-indigo-500/20 rounded text-xs font-semibold">Owner</span>
                </div>

                <div className="p-6 space-y-4">
                    <p className="text-xs text-[var(--text-secondary)] font-semibold leading-relaxed">
                        {t.ui.setAPromptpayIdTheSystemGeneratesAnAmoun}
                    </p>

                    <div>
                        <label className="text-[10px] uppercase text-[var(--text-secondary)] font-semibold tracking-widest">{t.ui.accountName}</label>
                        <input
                            type="text"
                            value={bankAccountName}
                            onChange={(e) => setBankAccountName(e.target.value)}
                            placeholder={t.ui.fullName}
                            className="mt-1 w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 px-4 text-sm text-[var(--text-primary)] font-semibold focus:outline-none focus:border-[#23afdc]/50 transition-all"
                        />
                    </div>

                    {/* PromptPay ID — QR generated automatically per transaction */}
                    <div>
                        <label className="text-[10px] uppercase text-[var(--text-secondary)] font-semibold tracking-widest">{t.ui.promptpayIdPhoneNationalId}</label>
                        <input
                            type="tel"
                            inputMode="numeric"
                            value={promptpayId}
                            onChange={(e) => setPromptpayId(e.target.value.replace(/[^\d]/g, '').slice(0, 15))}
                            placeholder={t.ui.eG0812345678Or13DigitId}
                            className="mt-1 w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 px-4 text-sm text-[var(--text-primary)] font-semibold tracking-wide focus:outline-none focus:border-[#23afdc]/50 transition-all"
                        />
                        <p className="mt-1.5 text-[10px] text-[var(--text-secondary)]">{t.ui.aPromptpayQrWithTheExactAmountIsGenerate}</p>
                    </div>

                    <button
                        onClick={handleSaveBankAccount}
                        disabled={bankSaving || !/^(0\d{9}|\d{13}|\d{15})$/.test(promptpayId.trim())}
                        className="flex items-center justify-center gap-2 px-5 py-2.5 bg-[#23afdc]/10 hover:bg-[#23afdc]/20 text-[#23afdc] border border-[#23afdc]/20 rounded-lg text-sm font-semibold transition-all cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
                    >
                        {bankSaving ? (t.ui.saving) : (t.ui.saveAccount)}
                    </button>
                </div>
            </div>
        )}
        </>
    );
}
