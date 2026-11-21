"use client"

import React from 'react';
import { useSession } from 'next-auth/react';
import { useToast } from '@/components/Toast';
import { translations } from '../locales';
import { isAdminView, OWNER_ONLY_VIEWS, PERMISSION_FOR_VIEW } from '../constants';
import { copyText } from '../lib/clipboard';
import type { AdminView, Language, Theme } from '../types';

export type AdminTranslations = (typeof translations)[Language];

type AdminContextValue = {
    session: ReturnType<typeof useSession>['data'];
    update: ReturnType<typeof useSession>['update'];
    t: AdminTranslations;
    language: Language;
    setLanguage: (language: Language) => void;
    theme: Theme;
    handleThemeChange: (theme: Theme) => void;
    isOwnerUser: boolean;
    can: (permission: string) => boolean;
    pushToast: ReturnType<typeof useToast>['pushToast'];
    handleCopy: (text: string) => Promise<void>;
    timeAgo: (iso: string) => string;
    currentView: AdminView;
    isTransitioning: boolean;
    handleViewChange: (view: AdminView) => void;
};

const AdminContext = React.createContext<AdminContextValue | null>(null);

// localStorage can throw (private mode, blocked storage); preferences are a convenience only.
const readStored = (key: string) => {
    try { return localStorage.getItem(key); } catch { return null; }
};
const writeStored = (key: string, value: string) => {
    try { localStorage.setItem(key, value); } catch { /* ignore */ }
};

export function AdminProvider({ children }: { children: React.ReactNode }) {
    const { data: session, update } = useSession();
    const { pushToast } = useToast();

    const [currentView, setCurrentView] = React.useState<AdminView>('dashboard');
    const [isTransitioning, setIsTransitioning] = React.useState(false);
    const [language, setLanguage] = React.useState<Language>('en');
    const [theme, setTheme] = React.useState<Theme>('dark');
    const [hasLoaded, setHasLoaded] = React.useState(false);

    // What the signed-in staff member may see. Owner holds everything.
    const isOwnerUser = (session?.user as any)?.isOwner === true;
    const myPermissions: string[] = React.useMemo(
        () => ((session?.user as any)?.permissions as string[]) || [],
        [session]
    );
    const can = React.useCallback(
        (key: string) => isOwnerUser || myPermissions.includes(key),
        [isOwnerUser, myPermissions]
    );

    const t = translations[language];

    // Restore preferences. Every stored value is checked against the known set
    // so a tampered localStorage entry can't put the UI in an unknown state.
    React.useEffect(() => {
        const savedTheme = readStored('theme');
        if (savedTheme === 'dark' || savedTheme === 'light') setTheme(savedTheme);

        const savedLanguage = readStored('language');
        if (savedLanguage === 'en' || savedLanguage === 'th') setLanguage(savedLanguage);

        const savedView = readStored('currentView');
        if (isAdminView(savedView)) setCurrentView(savedView);

        setHasLoaded(true);
    }, []);

    React.useEffect(() => {
        if (hasLoaded) writeStored('language', language);
    }, [language, hasLoaded]);

    React.useEffect(() => {
        if (hasLoaded) writeStored('currentView', currentView);
    }, [currentView, hasLoaded]);

    // A restored view or a revoked permission can leave staff on a page they may
    // no longer open — send them somewhere they can actually use. The API checks
    // permissions again on every request; this only keeps the UI honest.
    React.useEffect(() => {
        if (!hasLoaded || !session) return;
        if (OWNER_ONLY_VIEWS.includes(currentView) && !isOwnerUser) {
            setCurrentView('profile');
            return;
        }
        const needed = PERMISSION_FOR_VIEW[currentView];
        if (needed && !can(needed)) setCurrentView('profile');
    }, [currentView, hasLoaded, session, isOwnerUser, can]);

    const handleThemeChange = React.useCallback((newTheme: Theme) => {
        setTheme(newTheme);
        writeStored('theme', newTheme);
    }, []);

    const handleViewChange = React.useCallback((view: AdminView) => {
        if (view === currentView) return;
        setIsTransitioning(true);
        setTimeout(() => {
            setCurrentView(view);
            setIsTransitioning(false);
        }, 300);
    }, [currentView]);

    const handleCopy = React.useCallback(async (text: string) => {
        try {
            if (await copyText(text)) pushToast('Copied to clipboard!', 'success');
        } catch {
            pushToast('Failed to copy', 'error');
        }
    }, [pushToast]);

    // Human-readable "time ago" for last-active timestamps
    const timeAgo = React.useCallback((iso: string) => {
        const s = Math.floor((Date.now() - new Date(iso).getTime()) / 1000);
        if (s < 60) return t.ui.justNow;
        const m = Math.floor(s / 60);
        if (m < 60) return t.ui.minutesAgo.replace('{n}', String(m));
        const h = Math.floor(m / 60);
        if (h < 24) return t.ui.hoursAgo.replace('{n}', String(h));
        return t.ui.daysAgo.replace('{n}', String(Math.floor(h / 24)));
    }, [t]);

    const value: AdminContextValue = {
        session, update, t, language, setLanguage, theme, handleThemeChange,
        isOwnerUser, can, pushToast, handleCopy, timeAgo,
        currentView, isTransitioning, handleViewChange,
    };

    return <AdminContext.Provider value={value}>{children}</AdminContext.Provider>;
}

export function useAdmin() {
    const ctx = React.useContext(AdminContext);
    if (!ctx) throw new Error('useAdmin must be used inside <AdminProvider>');
    return ctx;
}
