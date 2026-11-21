import type { AdminView, ProductPlanRow } from './types';

// Product duration is picked, not typed, so every product reads the same way
// ("1 เดือน", never "30d" / "1 month"). A legacy value that is not in the list
// is kept as an extra option so editing an old product never silently changes it.
export const DURATION_PRESETS = ['1 วัน', '3 วัน', '7 วัน', '14 วัน', '15 วัน', '1 เดือน', '3 เดือน', '6 เดือน', '1 ปี', 'ถาวร'];

export const durationOptions = (current?: string) => {
    const values = current && !DURATION_PRESETS.includes(current) ? [...DURATION_PRESETS, current] : DURATION_PRESETS;
    return values.map((v) => ({ value: v, label: v }));
};

export const ALL_VIEWS: readonly AdminView[] = [
    'dashboard', 'profile', 'products', 'categories', 'customers',
    'finance', 'settings', 'scripts', 'restock', 'orders', 'connections',
    'roles', 'keylogs', 'activekeys', 'payroll', 'balancerequests', 'discordstatus', 'discordupdate', 'community',
];

export const isAdminView = (value: unknown): value is AdminView =>
    typeof value === 'string' && (ALL_VIEWS as readonly string[]).includes(value);

/** Views only the Owner may open. */
export const OWNER_ONLY_VIEWS: readonly AdminView[] = ['roles', 'keylogs', 'activekeys', 'payroll', 'balancerequests'];

/** Permission toggle a staff member needs to open each view. Views not listed need none. */
export const PERMISSION_FOR_VIEW: Partial<Record<AdminView, string>> = {
    dashboard: 'dashboard', products: 'products', categories: 'categories',
    customers: 'customers', scripts: 'scripts', discordstatus: 'scripts', discordupdate: 'scripts',
    community: 'scripts', orders: 'orders', restock: 'restock', finance: 'finance', settings: 'settings',
};

export const emptyProductForm = (categoryId = '') => ({
    name: '', description: '', image: '', price: '', originalPrice: '',
    status: 'active', duration: 'ถาวร', features: '', terms: '',
    categoryId, isVisible: true,
    mapName: '', variant: '', licenseType: 'lifetime', durationDays: '',
    plans: [] as ProductPlanRow[],
});
export type ProductForm = ReturnType<typeof emptyProductForm>;

export const emptyCategoryForm = () => ({ name: '', description: '', image: '', status: 'visible' });
export type CategoryForm = ReturnType<typeof emptyCategoryForm>;
