import React from 'react';
import { useAdmin } from '../../context/admin-context';
import { useCatalog } from '../../hooks/use-catalog';
import { useRestock } from './use-restock';
import { RestockForm } from './restock-form';
import { RestockKeysTable } from './restock-keys-table';

export function RestockView() {
    const { t } = useAdmin();
    const catalog = useCatalog();
    const restock = useRestock(catalog);
    const { restockKeys } = restock;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            {/* Title */}
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {t.ui.restockLicenseKeys}
                    </h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">
                        {t.ui.addLicenseKeysToProductsForSale}
                    </p>
                </div>
                <div className="flex items-center gap-2">
                    <span className="px-2 py-1 bg-[var(--bg-surface)] border border-[var(--border-color)] text-[var(--text-secondary)] text-xs rounded font-semibold">
                        {restockKeys.filter(k => k.status === 'available').length} {t.ui.available}
                    </span>
                    <span className="px-2 py-1 bg-[var(--bo-tone-strong-bg)] border border-[var(--bo-tone-strong-border)] text-[var(--text-primary)] text-xs rounded font-semibold">
                        {restockKeys.filter(k => k.status === 'sold').length} {t.ui.sold}
                    </span>
                </div>
            </div>

            <RestockForm catalog={catalog} restock={restock} />
            <RestockKeysTable catalog={catalog} restock={restock} />
        </div>
    );
}
