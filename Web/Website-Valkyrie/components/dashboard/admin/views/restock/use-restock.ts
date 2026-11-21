import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';
import type { CatalogController } from '../../hooks/use-catalog';

/** License key inventory: paste keys, auto-generate redeem codes, delete unsold keys. */
export function useRestock(catalog: CatalogController) {
    const { t, pushToast } = useAdmin();

    const { fetchDbProducts } = catalog;

    const [restockKeys, setRestockKeys] = React.useState<any[]>([]);
    const [restockProductId, setRestockProductId] = React.useState<string>('');
    const [restockKeysInput, setRestockKeysInput] = React.useState<string>('');
    const [restockLoading, setRestockLoading] = React.useState(false);
    const [restockFilterProduct, setRestockFilterProduct] = React.useState<string>('');
    const [restockFilterStatus, setRestockFilterStatus] = React.useState<string>('all');
    // Restock mode: paste keys manually, or auto-generate redeem codes for a bot-linked product
    const [restockMode, setRestockMode] = React.useState<'paste' | 'generate'>('generate');
    const [genAmount, setGenAmount] = React.useState<string>('10');
    const [genUses, setGenUses] = React.useState<string>('1');
    const [genLoading, setGenLoading] = React.useState(false);

    const fetchRestockKeys = async (productId?: string) => {
        try {
            const url = productId ? `/api/admin/restock?productId=${encodeURIComponent(productId)}` : '/api/admin/restock';
            const res = await fetch(url);
            if (res.ok) {
                const data = await res.json();
                setRestockKeys(data);
            }
        } catch (error) {
            console.error('Failed to fetch restock keys:', error);
        }
    };

    const handleRestock = async () => {
        if (!restockProductId || !restockKeysInput.trim()) {
            pushToast(t.ui.errPickProductAndKeys, 'error');
            return;
        }
        setRestockLoading(true);
        try {
            const keys = restockKeysInput.split('\n').map(k => k.trim()).filter(k => k.length > 0);
            const res = await fetch('/api/admin/restock', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ productId: restockProductId, keys }),
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.keysAdded.replace('{n}', String(data.count)), 'success');
                setRestockKeysInput('');
                fetchRestockKeys(restockFilterProduct || undefined);
                fetchDbProducts();
            } else {
                pushToast(data.error || t.ui.errGeneric, 'error');
            }
        } catch (error: any) {
            pushToast(error.message || t.ui.errGeneric, 'error');
        } finally {
            setRestockLoading(false);
        }
    };

    const handleGenerateKeys = async () => {
        const amount = parseInt(genAmount, 10);
        if (!restockProductId) {
            pushToast(t.ui.errPickProduct, 'error');
            return;
        }
        if (!Number.isInteger(amount) || amount < 1) {
            pushToast(t.ui.errPickAmount, 'error');
            return;
        }
        setGenLoading(true);
        try {
            const res = await fetch('/api/admin/restock/generate', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ productId: restockProductId, amount, uses: parseInt(genUses, 10) || 1 }),
            });
            const data = await res.json();
            if (res.ok) {
                pushToast(t.ui.keysGenerated.replace('{n}', String(data.count)), 'success');
                fetchRestockKeys(restockFilterProduct || undefined);
                fetchDbProducts();
            } else {
                pushToast(data.error || t.ui.errGenerateKeys, 'error');
            }
        } catch (error: any) {
            pushToast(error.message || t.ui.errGeneric, 'error');
        } finally {
            setGenLoading(false);
        }
    };

    const handleDeleteRestockKey = async (keyId: string) => {
        if (!(await swalConfirm({ title: t.ui.confirmDeleteKey, danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/restock?id=${encodeURIComponent(keyId)}`, { method: 'DELETE' });
            if (res.ok) {
                pushToast(t.ui.keyDeleted, 'success');
                fetchRestockKeys(restockFilterProduct || undefined);
                fetchDbProducts();
            } else {
                const data = await res.json();
                pushToast(data.error || t.ui.deleteFailed, 'error');
            }
        } catch (error: any) {
            pushToast(error.message || t.ui.errGeneric, 'error');
        }
    };

    React.useEffect(() => {
        fetchRestockKeys();
    }, []);

    return {
        restockKeys,
        setRestockKeys,
        restockProductId,
        setRestockProductId,
        restockKeysInput,
        setRestockKeysInput,
        restockLoading,
        setRestockLoading,
        restockFilterProduct,
        setRestockFilterProduct,
        restockFilterStatus,
        setRestockFilterStatus,
        restockMode,
        setRestockMode,
        genAmount,
        setGenAmount,
        genUses,
        setGenUses,
        genLoading,
        setGenLoading,
        fetchRestockKeys,
        handleRestock,
        handleGenerateKeys,
        handleDeleteRestockKey,
    };
}

export type RestockController = ReturnType<typeof useRestock>;
