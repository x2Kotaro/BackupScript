import React from 'react';
import { signOut } from 'next-auth/react';
import {
    BadgeCheck, Bot, Cable, Box, Grid, KeyRound, LayoutDashboard, LogOut, Megaphone, PlusCircle,
    ScrollText, Settings, ShieldCheck, ShoppingBag, Trophy, Users, Wallet, X,
} from 'lucide-react';
import { useAdmin, type AdminTranslations } from '../context/admin-context';
import type { AdminView } from '../types';

type NavItem = {
    view: AdminView;
    icon: React.ComponentType<{ className?: string }>;
    label: (t: AdminTranslations) => string;
    /** Permission toggle needed to see the item; omitted = everyone. */
    permission?: string;
};

type NavGroup = {
    title: (t: AdminTranslations) => string;
    ownerOnly?: boolean;
    items: NavItem[];
};

// One source of truth for the menu: the desktop sidebar and the mobile drawer
// both render it, so they can no longer drift apart.
const NAV_GROUPS: NavGroup[] = [
    {
        title: (t) => t.sidebar.groups.overview,
        items: [
            { view: 'dashboard', icon: LayoutDashboard, label: (t) => t.sidebar.dashboard, permission: 'dashboard' },
            { view: 'profile', icon: Users, label: (t) => t.sidebar.profile },
            // Every admin, no permission toggle: who is running the script right now.
            { view: 'connections', icon: Cable, label: (t) => t.sidebar.connections },
        ],
    },
    {
        title: (t) => t.sidebar.groups.management,
        items: [
            { view: 'products', icon: Box, label: (t) => t.sidebar.products, permission: 'products' },
            { view: 'categories', icon: Grid, label: (t) => t.sidebar.categories, permission: 'categories' },
            { view: 'customers', icon: Users, label: (t) => t.sidebar.customers, permission: 'customers' },
            { view: 'scripts', icon: Box, label: (t) => t.sidebar.scripts, permission: 'scripts' },
            { view: 'orders', icon: ShoppingBag, label: (t) => t.sidebar.orders, permission: 'orders' },
            { view: 'restock', icon: PlusCircle, label: (t) => t.sidebar.restock, permission: 'restock' },
        ],
    },
    {
        title: (t) => t.sidebar.groups.discord,
        items: [
            { view: 'discordstatus', icon: Bot, label: (t) => t.sidebar.discordStatus, permission: 'scripts' },
            { view: 'discordupdate', icon: Megaphone, label: (t) => t.sidebar.discordUpdate, permission: 'scripts' },
            { view: 'community', icon: Trophy, label: (t) => t.sidebar.community, permission: 'scripts' },
        ],
    },
    {
        title: (t) => t.sidebar.groups.finance,
        items: [
            { view: 'finance', icon: Wallet, label: (t) => t.sidebar.finance, permission: 'finance' },
        ],
    },
    {
        title: (t) => t.sidebar.groups.system,
        ownerOnly: true,
        items: [
            { view: 'roles', icon: ShieldCheck, label: (t) => t.sidebar.roles },
            { view: 'keylogs', icon: ScrollText, label: (t) => t.sidebar.keylogs },
            { view: 'activekeys', icon: KeyRound, label: (t) => t.sidebar.activekeys },
            { view: 'payroll', icon: Wallet, label: (t) => t.sidebar.payroll },
            { view: 'balancerequests', icon: BadgeCheck, label: (t) => t.sidebar.balancerequests },
        ],
    },
];

function SidebarNavItem({ isActive, onClick, icon: Icon, label }: {
    isActive: boolean;
    onClick: () => void;
    icon: NavItem['icon'];
    label: string;
}) {
    return (
        <button
            onClick={onClick}
            className={`w-full flex items-center gap-3 px-3 py-2 rounded-md text-sm font-normal transition-all group border-none cursor-pointer ${isActive
                ? 'bg-[var(--bg-active)] text-[var(--text-primary)] shadow-[inset_2px_0_0_#23afdc]'
                : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bg-surface-hover)]'
                }`}
        >
            <Icon className={`w-4 h-4 flex-shrink-0 transition-colors ${isActive ? 'text-[var(--text-primary)]' : 'text-[var(--text-secondary)] group-hover:text-[var(--text-primary)]'}`} />
            <span>{label}</span>
        </button>
    );
}

function UserCard() {
    const { session, t } = useAdmin();
    return (
        <div className="flex items-center gap-3 px-3 py-2 mt-2 rounded-md hover:bg-[var(--bg-surface-hover)] transition-colors group">
            {session?.user?.image ? (
                <img src={session.user.image} alt={session.user.name || 'User'} className="w-8 h-8 rounded-full object-cover border border-[var(--border-color)]" />
            ) : (
                <div className="w-8 h-8 rounded-full bg-gradient-to-tr from-zinc-700 to-zinc-600 flex items-center justify-center text-[10px] font-semibold border border-[var(--border-color)]">
                    {session?.user?.name?.charAt(0)?.toUpperCase() || 'U'}
                </div>
            )}
            <div className="flex flex-col flex-1 min-w-0">
                <span className="text-xs font-semibold text-[var(--text-primary)] truncate">{session?.user?.name || 'Unknown User'}</span>
                <span className="text-[10px] text-[var(--text-secondary)] truncate">{session?.user?.email || 'No email'}</span>
            </div>
            <button onClick={() => signOut({ callbackUrl: '/' })} className="p-1.5 text-[var(--text-secondary)] hover:text-[var(--text-primary)] hover:bg-[var(--bo-tone-strong-bg)] rounded-md transition-all cursor-pointer" title={t.ui.signOut}>
                <LogOut className="w-3.5 h-3.5" />
            </button>
        </div>
    );
}

function Brand() {
    const { t } = useAdmin();
    return (
        <a href="/" className="flex items-center gap-2 text-sm" title={t.ui.backHome}>
            <img src="/images/logo-valkyrie.png" alt="" width={26} height={22} className="h-[22px] w-[26px] object-contain" />
            <span className="tracking-tight font-semibold text-[var(--text-primary)]">VALKYRIE <span className="text-brand">HUB</span></span>
        </a>
    );
}

/** Logo, menu and the signed-in user. `onNavigate` lets the mobile drawer close itself. */
function SidebarContent({ onNavigate, onClose }: { onNavigate?: () => void; onClose?: () => void }) {
    const { t, can, isOwnerUser, currentView, handleViewChange } = useAdmin();

    const go = (view: AdminView) => {
        handleViewChange(view);
        onNavigate?.();
    };
    const visible = (item: NavItem) => !item.permission || can(item.permission);

    return (
        <div className="flex flex-col h-full">
            <div className="h-16 flex items-center justify-between px-5 border-b border-[var(--border-color)]">
                <Brand />
                {onClose && (
                    <button onClick={onClose} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] cursor-pointer" aria-label="Close menu">
                        <X className="w-5 h-5" />
                    </button>
                )}
            </div>

            <div className="flex-1 overflow-y-auto py-4 px-4 custom-scrollbar">
                <div className="space-y-6">
                    {NAV_GROUPS.map((group) => {
                        if (group.ownerOnly && !isOwnerUser) return null;
                        const items = group.items.filter(visible);
                        if (items.length === 0) return null;
                        return (
                            <div key={group.items[0].view}>
                                <div className="px-3 mb-2 text-xs font-normal uppercase tracking-tight text-[var(--text-secondary)]">
                                    {group.title(t)}
                                </div>
                                <div className="space-y-1">
                                    {items.map((item) => (
                                        <SidebarNavItem
                                            key={item.view}
                                            isActive={currentView === item.view}
                                            onClick={() => go(item.view)}
                                            icon={item.icon}
                                            label={item.label(t)}
                                        />
                                    ))}
                                </div>
                            </div>
                        );
                    })}
                </div>
            </div>

            <div className="px-4 py-4 border-t border-[var(--border-color)]">
                <div className="space-y-1">
                    {can('settings') && (
                        <SidebarNavItem
                            isActive={currentView === 'settings'}
                            onClick={() => go('settings')}
                            icon={Settings}
                            label={t.sidebar.settings}
                        />
                    )}
                    <UserCard />
                </div>
            </div>
        </div>
    );
}

export function DesktopSidebar() {
    return (
        <aside className="w-64 h-full border-r border-[var(--border-color)] bg-[var(--bg-background)] flex-col justify-between hidden md:flex shrink-0">
            <SidebarContent />
        </aside>
    );
}

export function MobileSidebar({ open, onClose }: { open: boolean; onClose: () => void }) {
    return (
        <>
            {open && (
                <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-40 md:hidden" onClick={onClose} />
            )}
            <div className={`fixed top-0 left-0 w-64 h-full border-r border-[var(--border-color)] bg-[var(--bg-background)] flex flex-col justify-between z-50 md:hidden transition-transform duration-300 ${open ? 'translate-x-0' : '-translate-x-full'}`}>
                <SidebarContent onNavigate={onClose} onClose={onClose} />
            </div>
        </>
    );
}
