import React from 'react';
import { useAdmin } from '../../context/admin-context';

export function useOrders() {
    const [dbOrders, setDbOrders] = React.useState<any[]>([]);

    const fetchDbOrders = async () => {
        try {
            const res = await fetch('/api/admin/orders');
            if (res.ok) {
                const data = await res.json();
                setDbOrders(data);
            }
        } catch (error) {
            console.error('Failed to fetch orders:', error);
        }
    };

    React.useEffect(() => {
        fetchDbOrders();
    }, []);

    return {
        dbOrders,
        setDbOrders,
        fetchDbOrders,
    };
}

export type OrdersController = ReturnType<typeof useOrders>;
