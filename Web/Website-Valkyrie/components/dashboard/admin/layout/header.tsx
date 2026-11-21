import React from 'react';
import { ChevronRight, Globe, Menu } from 'lucide-react';
import { useAdmin } from '../context/admin-context';

export function AdminHeader({ onOpenMenu }: { onOpenMenu: () => void }) {
    const { t, language, setLanguage, currentView } = useAdmin();

    return (
        <header className="h-16 border-b border-[var(--border-color)] flex items-center justify-between px-6 sticky top-0 bg-[var(--bg-background)]/80 backdrop-blur-md z-10">
            <div className="flex items-center gap-4">
                <button onClick={onOpenMenu} className="md:hidden text-[var(--text-secondary)] hover:text-[var(--text-primary)] cursor-pointer" aria-label="Open menu">
                    <Menu className="w-6 h-6" />
                </button>
                <div className="hidden sm:flex items-center gap-2 text-sm font-semibold">
                    <span className="text-[var(--text-secondary)]">{t.header.home}</span>
                    <ChevronRight className="w-4 h-4 text-[#27272a]" />
                    <span className="text-[var(--text-primary)] capitalize">{(t.sidebar as Record<string, unknown>)[currentView] as string}</span>
                </div>
            </div>
            <div className="flex items-center gap-4">
                <button
                    onClick={() => setLanguage(language === 'en' ? 'th' : 'en')}
                    className="flex items-center gap-2 px-3 py-1.5 rounded-full bg-[var(--text-primary)] text-[var(--bg-background)] border border-[var(--text-primary)] text-xs font-semibold transition-all hover:opacity-90 cursor-pointer shadow-sm"
                >
                    <Globe className="w-4 h-4" />
                    <span className="uppercase">{language}</span>
                </button>
                <div className="flex items-center gap-2 px-3 py-1.5 rounded-full bg-[var(--bo-tone-soft-bg)] border border-[var(--bo-tone-soft-border)] text-xs font-semibold text-[var(--bo-accent)]">
                    <div className="w-2 h-2 rounded-full bg-[var(--bo-accent)] mr-2 animate-pulse"></div>
                    <span>{t.header.active}</span>
                </div>
            </div>
        </header>
    );
}
