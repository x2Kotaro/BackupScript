import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';
import type { FinanceDataController } from '../../hooks/use-finance-data';

/** Add / edit / delete ledger rows. Refreshes the shared finance data after each change. */
export function useFinance(data: FinanceDataController) {
    const { t, pushToast } = useAdmin();

    const { fetchFinanceRecords, fetchStats, fetchChartData } = data;

    const [isFinanceModalOpen, setIsFinanceModalOpen] = React.useState(false);
    const [financeForm, setFinanceForm] = React.useState({
        type: 'income',
        amount: '',
        category: 'other',
        detail: '',
        date: new Date().toISOString().split('T')[0]
    });

    const [editingTransaction, setEditingTransaction] = React.useState<any | null>(null);
    const [isEditModalOpen, setIsEditModalOpen] = React.useState(false);
    const [activeDropdown, setActiveDropdown] = React.useState<string | null>(null);

    // Close dropdown when clicking outside
    React.useEffect(() => {
        const handleClickOutside = (event: MouseEvent) => {
            if (activeDropdown) {
                setActiveDropdown(null);
            }
        };

        document.addEventListener('click', handleClickOutside);
        return () => {
            document.removeEventListener('click', handleClickOutside);
        };
    }, [activeDropdown]);

    const handleAddFinance = async (e: React.FormEvent) => {
        e.preventDefault();
        try {
            const res = await fetch('/api/admin/finance', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(financeForm)
            });
            if (res.ok) {
                pushToast(t.ui.savedOk, 'success');
                setIsFinanceModalOpen(false);
                fetchFinanceRecords();
                fetchStats();
                fetchChartData();
                setFinanceForm({
                    type: 'income',
                    amount: '',
                    category: 'other',
                    detail: '',
                    date: new Date().toISOString().split('T')[0]
                });
            } else {
                const errorData = await res.json();
                pushToast(errorData.error || t.ui.errSaving, 'error');
            }
        } catch (error: any) {
            pushToast(error?.message || t.ui.errSaving, 'error');
        }
    };

    const handleEditTransaction = (record: any) => {
        setEditingTransaction(record);
        setIsEditModalOpen(true);
        setActiveDropdown(null);
        document.body.style.overflow = 'hidden';
    };

    const handleDeleteTransaction = async (record: any) => {
        if (!(await swalConfirm({ title: t.ui.confirmDeleteRecord, danger: true }))) {
            return;
        }

        try {
            const isExpense = record.displayType === 'expense';
            const endpoint = isExpense ? '/api/admin/finance/expense' : '/api/admin/finance/transaction';

            const res = await fetch(`${endpoint}/${encodeURIComponent(record.id)}`, {
                method: 'DELETE'
            });

            if (res.ok) {
                pushToast(t.ui.recordDeleted, 'success');
                fetchFinanceRecords();
                fetchStats();
                fetchChartData();
            } else {
                const errorData = await res.json();
                pushToast(errorData.error || t.ui.errDeleting, 'error');
            }
        } catch (error: any) {
            pushToast(error?.message || t.ui.errDeleting, 'error');
        }
        setActiveDropdown(null);
    };

    const handleUpdateTransaction = async (e: React.FormEvent) => {
        e.preventDefault();
        if (!editingTransaction) return;

        try {
            const isExpense = editingTransaction.displayType === 'expense';
            const endpoint = isExpense ? '/api/admin/finance/expense' : '/api/admin/finance/transaction';

            const updateData = {
                amount: editingTransaction.amount,
                category: editingTransaction.category,
                detail: editingTransaction.detail || editingTransaction.description,
                date: new Date(editingTransaction.createdAt).toISOString().split('T')[0]
            };

            const res = await fetch(`${endpoint}/${encodeURIComponent(editingTransaction.id)}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(updateData)
            });

            if (res.ok) {
                pushToast(t.ui.recordUpdated, 'success');
                setIsEditModalOpen(false);
                setEditingTransaction(null);
                fetchFinanceRecords();
                fetchStats();
                fetchChartData();
            } else {
                const errorData = await res.json();
                pushToast(errorData.error || t.ui.errUpdating, 'error');
            }
        } catch (error: any) {
            pushToast(error?.message || t.ui.errUpdating, 'error');
        }
    };

    const closeEditModal = () => {
        setIsEditModalOpen(false);
        setEditingTransaction(null);
        document.body.style.overflow = 'auto';
    };

    return {
        isFinanceModalOpen,
        setIsFinanceModalOpen,
        financeForm,
        setFinanceForm,
        editingTransaction,
        setEditingTransaction,
        isEditModalOpen,
        setIsEditModalOpen,
        activeDropdown,
        setActiveDropdown,
        handleAddFinance,
        handleEditTransaction,
        handleDeleteTransaction,
        handleUpdateTransaction,
        closeEditModal,
    };
}

export type FinanceController = ReturnType<typeof useFinance>;
