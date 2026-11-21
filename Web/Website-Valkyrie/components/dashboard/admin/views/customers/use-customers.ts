import React from 'react';
import type { Customer } from '../../types';
import { useAdmin } from '../../context/admin-context';

/** Customer list, search and the detail modal. */
export function useCustomers() {
    const [customerStats, setCustomerStats] = React.useState({
        totalCustomers: 0,
        newToday: 0,
        activeCustomers: 0,
        totalTransactions: 0
    });

    const fetchDbCustomers = async () => {
        try {
            const res = await fetch('/api/admin/customers');
            if (res.ok) {
                const data = await res.json();
                setCustomers(data.customers);
                setCustomerStats(data.stats);
            }
        } catch (error) {
            console.error('Failed to fetch customers:', error);
        }
    };

    const [isCustomerModalOpen, setIsCustomerModalOpen] = React.useState(false);
    const [selectedCustomer, setSelectedCustomer] = React.useState<Customer | null>(null);

    const openCustomerModal = (customer: Customer) => {
        setSelectedCustomer(customer);
        setIsCustomerModalOpen(true);
        document.body.style.overflow = 'hidden';
    };

    const closeCustomerModal = () => {
        setIsCustomerModalOpen(false);
        setTimeout(() => setSelectedCustomer(null), 200);
        document.body.style.overflow = 'auto';
    };

    const [customers, setCustomers] = React.useState<Customer[]>([]);
    const [customerSearch, setCustomerSearch] = React.useState('');
    const filteredCustomers = React.useMemo(() => {
        const q = customerSearch.trim().toLowerCase();
        if (!q) return customers;
        return customers.filter(c =>
            [c.name, c.email, c.id, c.discordId, c.discordUsername, c.ipAddress]
                .some(v => v?.toLowerCase().includes(q))
        );
    }, [customers, customerSearch]);

    // handleUpdateCredit removed per user request

    const handleUpdateCustomerInfo = (id: string, updates: Partial<Customer>) => {
        setCustomers(prev => prev.map(c => c.id === id ? { ...c, ...updates } : c));
        if (selectedCustomer?.id === id) {
            setSelectedCustomer(prev => prev ? { ...prev, ...updates } : null);
        }
    };

    const handleToggleBan = (id: string) => {
        setCustomers(prev => prev.map(c => {
            if (c.id === id) {
                const newBanned = !c.isBanned;
                return {
                    ...c,
                    isBanned: newBanned,
                    status: newBanned ? 'Banned' : 'Active'
                };
            }
            return c;
        }));
        // Update selected customer if it's the one being modified
        if (selectedCustomer?.id === id) {
            setSelectedCustomer(prev => {
                if (!prev) return null;
                const newBanned = !prev.isBanned;
                return {
                    ...prev,
                    isBanned: newBanned,
                    status: newBanned ? 'Banned' : 'Active'
                };
            });
        }
    };

    const handleToggleIpBan = (id: string) => {
        setCustomers(prev => prev.map(c => {
            if (c.id === id) {
                return { ...c, isIpBanned: !c.isIpBanned };
            }
            return c;
        }));
        // Update selected customer if it's the one being modified
        if (selectedCustomer?.id === id) {
            setSelectedCustomer(prev => {
                if (!prev) return null;
                return { ...prev, isIpBanned: !prev.isIpBanned };
            });
        }
    };

    React.useEffect(() => {
        fetchDbCustomers();
    }, []);

    return {
        customerStats,
        setCustomerStats,
        fetchDbCustomers,
        isCustomerModalOpen,
        setIsCustomerModalOpen,
        selectedCustomer,
        setSelectedCustomer,
        openCustomerModal,
        closeCustomerModal,
        customers,
        setCustomers,
        customerSearch,
        setCustomerSearch,
        filteredCustomers,
        handleUpdateCustomerInfo,
        handleToggleBan,
        handleToggleIpBan,
    };
}

export type CustomersController = ReturnType<typeof useCustomers>;
