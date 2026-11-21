import React from 'react';
import { Settings, DollarSign, CheckCircle } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useAdmin } from '../../context/admin-context';

/** Language, theme, currency and system status tiles. */
export function PreferenceCards() {
    const { t, language, setLanguage, theme, handleThemeChange } = useAdmin();

    return (
        <div className="grid grid-cols-1 md:grid-cols-4 gap-6 mb-6">
            {/* Language */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group h-32">
                <div className="absolute top-0 right-0 p-12 bg-white/5 rounded-full blur-xl -translate-y-1/2 translate-x-1/2 pointer-events-none group-hover:bg-[var(--bg-active)] transition-colors"></div>
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.settings.language}</span>
                    <div className="text-[var(--text-primary)]"><Settings className="w-4 h-4" /></div>{/* Using Settings icon as placeholder for language/globe if not imported properly, or Globe if available */}
                </div>
                <div className="flex-1 flex items-end">
                    <div className="w-full">
                        <div className="relative inline-flex bg-[var(--bg-background)] p-1 rounded-lg border border-[var(--border-color)] w-full">
                            <div
                                onClick={() => setLanguage('th')}
                                className={`w-1/2 rounded text-center py-1 text-xs font-semibold shadow-sm cursor-pointer transition-colors ${language === 'th' ? 'bg-[var(--text-primary)] text-[var(--bg-surface)]' : 'bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                            >
                                {t.settings.languages.th}
                            </div>
                            <div
                                onClick={() => setLanguage('en')}
                                className={`w-1/2 rounded text-center py-1 text-xs font-semibold shadow-sm cursor-pointer transition-colors ${language === 'en' ? 'bg-[var(--text-primary)] text-[var(--bg-surface)]' : 'bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                            >
                                {t.settings.languages.en}
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            {/* Appearance */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group h-32">
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.settings.theme}</span>
                    <div className="text-[var(--text-secondary)]"><Settings className="w-4 h-4" /></div> {/* Moon/Sun icon placeholder */}
                </div>
                <div className="flex-1 flex items-end">
                    <div className="grid grid-cols-2 gap-2 w-full">
                        <button
                            onClick={() => handleThemeChange('dark')}
                            className={`flex flex-col items-center justify-center p-1.5 rounded border cursor-pointer transition-colors ${theme === 'dark' ? 'border-white bg-[var(--bg-active)]' : 'border-[var(--border-color)] hover:bg-[var(--bg-surface-hover)]'}`}>
                            <span className="w-4 h-4 rounded-full bg-black border border-zinc-600 mb-1"></span>
                            <span className={`text-[10px] font-semibold ${theme === 'dark' ? 'text-[var(--text-primary)]' : 'text-[var(--text-secondary)]'}`}>{t.settings.themes.dark}</span>
                        </button>
                        <button
                            onClick={() => handleThemeChange('light')}
                            className={`flex flex-col items-center justify-center p-1.5 rounded border cursor-pointer transition-colors ${theme === 'light' ? 'border-black bg-black/5' : 'border-[var(--border-color)] hover:bg-[var(--bg-surface-hover)]'}`}>
                            <span className="w-4 h-4 rounded-full bg-white border border-zinc-300 mb-1"></span>
                            <span className={`text-[10px] font-semibold ${theme === 'light' ? 'text-black' : 'text-[var(--text-secondary)]'}`}>{t.settings.themes.light}</span>
                        </button>
                    </div>
                </div>
            </div>

            {/* Currency */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group h-32">
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.settings.currency}</span>
                    <div className="text-[var(--text-secondary)]"><DollarSign className="w-4 h-4" /></div>
                </div>
                <div className="flex-1 flex items-end">
                    <div className="w-full">
                        <Dropdown
                            fullWidth
                            size="sm"
                            aria-label={t.settings.currency}
                            defaultValue={t.settings.currencies.thb}
                            options={[
                                { value: t.settings.currencies.thb, label: t.settings.currencies.thb },
                                { value: t.settings.currencies.usd, label: t.settings.currencies.usd },
                                { value: t.settings.currencies.eur, label: t.settings.currencies.eur },
                            ]}
                        />
                    </div>
                </div>
            </div>

            {/* System Status */}
            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group h-32">
                <div className="flex items-center justify-between mb-2">
                    <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.settings.systemStatus}</span>
                    <div className="text-[var(--text-primary)]"><CheckCircle className="w-4 h-4" /></div>
                </div>
                <div className="flex-1 flex flex-col justify-end">
                    <div className="flex items-center gap-2 mb-1">
                        <div className="w-2 h-2 rounded-full bg-[var(--bo-accent)] animate-pulse"></div>
                        <span className="text-sm font-semibold text-[var(--text-primary)]">{t.settings.statusNormal}</span>
                    </div>
                    <p className="text-[10px] text-[var(--text-secondary)] font-semibold">{t.settings.lastUpdate}: 2 {t.settings.lastCheck.split(':')[0].replace('Last check', '') /* quick hack or just hardcode suffix */}</p>
                </div>
            </div>
        </div>
    );
}
