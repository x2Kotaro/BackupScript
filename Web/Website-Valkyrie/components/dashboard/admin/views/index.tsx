import React from 'react';
import { useAdmin } from '../context/admin-context';
import type { AdminView } from '../types';
import DiscordStatusPanel from '../discord-status';
import DiscordUpdatePanel from '../discord-update';
import CommunityPanel from '../community';
import { ProfileView } from './profile/profile-view';
import { OverviewView } from './overview/overview-view';
import { ProductsView } from './products/products-view';
import { CategoriesView } from './categories/categories-view';
import { CustomersView } from './customers/customers-view';
import { RestockView } from './restock/restock-view';
import { OrdersView } from './orders/orders-view';
import { FinanceView } from './finance/finance-view';
import { PayrollView } from './payroll/payroll-view';
import { RolesView } from './roles/roles-view';
import { KeyLogsView } from './key-logs/key-logs-view';
import { ActiveKeysView } from './active-keys/active-keys-view';
import { SettingsView } from './settings/settings-view';
import { ScriptsView } from './scripts/scripts-view';
import { BalanceRequestsView } from './balance-requests/balance-requests-view';
import { ConnectionsView } from './connections/connections-view';

const OWNER_VIEWS: Partial<Record<AdminView, React.ComponentType>> = {
    payroll: PayrollView,
    roles: RolesView,
    keylogs: KeyLogsView,
    activekeys: ActiveKeysView,
    balancerequests: BalanceRequestsView,
};

const VIEWS: Partial<Record<AdminView, React.ComponentType>> = {
    profile: ProfileView,
    dashboard: OverviewView,
    products: ProductsView,
    categories: CategoriesView,
    customers: CustomersView,
    restock: RestockView,
    orders: OrdersView,
    finance: FinanceView,
    settings: SettingsView,
    scripts: ScriptsView,
    connections: ConnectionsView,
};

/**
 * Renders the active view. Each view owns its data and loads it on mount, so
 * opening a page always shows fresh numbers and closed pages hold no state.
 */
export function ActiveView() {
    const { currentView, isOwnerUser, language } = useAdmin();

    if (currentView === 'discordstatus') return <DiscordStatusPanel language={language} />;
    if (currentView === 'discordupdate') return <DiscordUpdatePanel language={language} />;
    if (currentView === 'community') return <CommunityPanel language={language} />;

    const OwnerView = OWNER_VIEWS[currentView];
    if (OwnerView) return isOwnerUser ? <OwnerView /> : null;

    const View = VIEWS[currentView];
    return View ? <View /> : null;
}
