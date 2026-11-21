import React from 'react';
import { CheckCircle } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useSettings } from './use-settings';
import { useTwoFactor } from './use-two-factor';
import { PreferenceCards } from './preference-cards';
import { PaymentSettings } from './payment-settings';
import { SecuritySection } from './security-section';
import { TwoFactorModal } from './two-factor-modal';

export function SettingsView() {
    const { t } = useAdmin();
    const settings = useSettings();
    const twoFactor = useTwoFactor();

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            {/* Page Title */}
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.settings.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.settings.subtitle}</p>
                </div>
                <div className="flex items-center gap-3">
                    <button className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm">
                        <div className="w-4 h-4 flex items-center justify-center"><CheckCircle className="w-4 h-4" /></div>
                        {t.settings.saveChanges}
                    </button>
                </div>
            </div>
            <PreferenceCards />
            <PaymentSettings settings={settings} />
            <SecuritySection settings={settings} twoFactor={twoFactor} />
            <footer className="text-center pb-8 pt-4">
                <p className="text-xs text-[var(--text-secondary)]/50 font-semibold">{t.footer.copyright}</p>
            </footer>
            <TwoFactorModal twoFactor={twoFactor} />
        </div>
    );
}
