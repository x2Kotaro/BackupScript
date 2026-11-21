// Shapes shared by the admin back office views.

// 'roles', 'keylogs', 'activekeys', 'payroll' and 'balancerequests' live under the owner-only
// "System Management" group.
export type AdminView =
    | 'dashboard' | 'profile' | 'products' | 'categories' | 'customers'
    | 'finance' | 'settings' | 'scripts' | 'restock' | 'orders' | 'connections'
    | 'roles' | 'keylogs' | 'activekeys' | 'payroll' | 'balancerequests'
    | 'discordstatus' | 'discordupdate' | 'community';

export type Language = 'en' | 'th';
export type Theme = 'dark' | 'light';

// Extra durations of one product; `id` is set once the plan exists as a row.
export type ProductPlanRow = { id?: string; duration: string; price: string; originalPrice: string };

export interface CustomerTransaction {
    type: 'purchase' | 'topup';
    icon: string;
    iconColor: string;
    bgColor: string;
    title: string;
    date: string;
    amount: string;
    status: 'success' | 'pending' | 'failed';
    statusText: string;
    channel?: string | null;
}

export interface Customer {
    id: string;
    name: string;
    email: string;
    image?: string;
    initials: string;
    color: string;
    joinDate: string;
    transactionCount: number;
    totalValue: string;
    lastTransactionTime: string;
    status: 'Active' | 'Inactive' | 'Banned';
    isBanned?: boolean;
    isIpBanned?: boolean;
    ipAddress?: string;
    discordId?: string;
    discordUsername?: string;
    credit: number;
    transactions: CustomerTransaction[];
}

export interface Script {
    id: string;
    name: string;
    slug: string;
    content: string;
    description?: string;
    isPublic: boolean;
    isActive: boolean;
    createdAt: string;
    updatedAt: string;
}

export interface StaffMember {
    id: string;
    discordId: string;
    name: string | null;
    email: string | null;
    image: string | null;
    role: string;
    fromEnv: boolean;
    permissions: string[];
    hasCustomPermissions: boolean;
    permissionsUpdatedAt: string | null;
}

export interface PermissionMeta {
    key: string;
    labelTh: string;
    labelEn: string;
    descTh: string;
    descEn: string;
}

export interface KeyLogRow {
    id: number;
    key: string;
    mapName: string;
    maxUses: number;
    currentUses: number;
    durationDays: number | null;
    createdBy: string | null;
    createdAt: string | null;
    isActive: boolean;
    actorName: string | null;
    actorImage: string | null;
    productName: string | null;
    source: 'website' | 'bot';
}

export interface ActiveKeyPerson {
    discordId: string;
    name: string | null;
    image: string | null;
    blacklisted: boolean;
    hasToken: boolean;
    grants: { mapName: string; key: string; expiresAt: string | null; daysLeft: number | null }[];
}

export interface DashboardStats {
    balance: number;
    overallIncome: number;
    overallExpense: number;
    monthlyIncome: number;
    monthlyExpenses: number;
    netProfit: number;
    incomeGrowth: string;
    expenseGrowth: string;
    summary3M: { income: number; expense: number; profit: number };
}

export interface FinanceRecords {
    transactions: any[];
    expenses: any[];
}
