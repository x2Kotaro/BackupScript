"use client"

import React from 'react';
import { AdminProvider, useAdmin } from './context/admin-context';
import { ThemeStyle } from './layout/theme-style';
import { DesktopSidebar, MobileSidebar } from './layout/sidebar';
import { AdminHeader } from './layout/header';
import { ADMIN_MODAL_ROOT_ID } from './layout/modal-portal';
import { ActiveView } from './views';

/**
 * Back-office shell: theme, navigation and the slot the active view renders
 * into. Each view lives in ./views/<name>/ with its own state hook, so nothing
 * here knows about products, finance or keys.
 */
function DashboardShell() {
    const { theme, isTransitioning } = useAdmin();
    const [isMobileSidebarOpen, setIsMobileSidebarOpen] = React.useState(false);

    return (
        <div className="backoffice bg-[var(--bg-background)] text-[var(--text-primary)] font-prompt antialiased overflow-hidden h-screen flex cursor-default">
            <ThemeStyle theme={theme} />

            <DesktopSidebar />
            <MobileSidebar open={isMobileSidebarOpen} onClose={() => setIsMobileSidebarOpen(false)} />

            <main className="flex-1 h-full overflow-y-auto bg-[var(--bg-background)] relative">
                <div className="absolute inset-0 h-full w-full bg-[linear-gradient(to_right,#27272a_1px,transparent_1px),linear-gradient(to_bottom,#27272a_1px,transparent_1px)] bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_60%_50%_at_50%_0%,#000_70%,transparent_100%)] pointer-events-none opacity-20"></div>

                <AdminHeader onOpenMenu={() => setIsMobileSidebarOpen(true)} />

                <div className={`p-6 max-w-[1600px] mx-auto space-y-6 transition-all duration-300 ${isTransitioning ? 'opacity-0 translate-y-4' : 'opacity-100 translate-y-0'}`}>
                    <ActiveView />
                </div>

                {/* Modals portal here, outside the translated content wrapper. */}
                <div id={ADMIN_MODAL_ROOT_ID} />
            </main>
        </div>
    );
}

const ValkyrieHubDashboard: React.FC = () => (
    <AdminProvider>
        <DashboardShell />
    </AdminProvider>
);

export default ValkyrieHubDashboard;
