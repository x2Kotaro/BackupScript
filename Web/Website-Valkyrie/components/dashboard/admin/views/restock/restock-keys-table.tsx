import React from 'react';
import { Copy, Trash2, Package } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useAdmin } from '../../context/admin-context';
import { type CatalogController } from '../../hooks/use-catalog';
import { type RestockController } from './use-restock';

/** License key inventory with product / status filters. */
export function RestockKeysTable({ catalog, restock }: { catalog: CatalogController; restock: RestockController }) {
    const { t, handleCopy } = useAdmin();
    const { dbProducts } = catalog;
    const { restockKeys, restockFilterProduct, setRestockFilterProduct, restockFilterStatus, setRestockFilterStatus, fetchRestockKeys, handleDeleteRestockKey } = restock;

    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
            <div className="p-4 border-b border-[var(--border-color)] flex flex-col md:flex-row items-start md:items-center justify-between gap-3">
                <h3 className="text-[var(--text-primary)] font-semibold text-sm whitespace-nowrap">
                    {t.ui.licenseKeysInventory}
                </h3>
                <div className="flex gap-2 w-full md:w-auto">
                    <div className="flex-1 md:flex-none md:w-48">
                        <Dropdown
                            fullWidth
                            size="sm"
                            aria-label={t.ui.allProducts}
                            placeholder={t.ui.allProducts}
                            value={restockFilterProduct}
                            onChange={(v) => { setRestockFilterProduct(v); fetchRestockKeys(v || undefined); }}
                            options={[
                                { value: '', label: t.ui.allProducts },
                                ...dbProducts.map((p: any) => ({ value: p.id, label: p.name })),
                            ]}
                        />
                    </div>
                    <Dropdown
                        size="sm"
                        aria-label={t.ui.allStatus}
                        value={restockFilterStatus}
                        onChange={setRestockFilterStatus}
                        options={[
                            { value: 'all', label: t.ui.allStatus },
                            { value: 'available', label: t.ui.available },
                            { value: 'sold', label: t.ui.sold },
                        ]}
                    />
                </div>
            </div>

            <div className="overflow-x-auto">
                <table className="w-full text-left border-collapse">
                    <thead>
                        <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.ui.product}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.ui.licenseKey}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.ui.detailNote}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight">{t.ui.buyer}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.ui.status}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.ui.added}</th>
                            <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.ui.action}</th>
                        </tr>
                    </thead>
                    <tbody className="divide-y divide-[var(--border-color)] text-sm">
                        {(() => {
                            const filtered = restockKeys.filter(k => {
                                if (restockFilterStatus !== 'all' && k.status !== restockFilterStatus) return false;
                                return true;
                            });

                            if (filtered.length === 0) {
                                return (
                                    <tr>
                                        <td colSpan={7} className="px-6 py-12 text-center text-[var(--text-secondary)]">
                                            <Package className="w-12 h-12 mx-auto mb-3 opacity-30" />
                                            <p className="font-semibold">{t.ui.noLicenseKeys}</p>
                                            <p className="text-xs mt-1">{t.ui.addKeysAboveToGetStarted}</p>
                                        </td>
                                    </tr>
                                );
                            }

                            return filtered.map((keyItem: any) => (
                                <tr key={keyItem.id} className="group hover:bg-[var(--bg-surface-hover)] transition-colors">
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-3">
                                            {keyItem.product?.image ? (
                                                <img src={keyItem.product.image} alt="" className="w-8 h-8 rounded-lg object-cover border border-[var(--border-color)]" />
                                            ) : (
                                                <div className="w-8 h-8 rounded-lg flex items-center justify-center bg-[var(--bg-background)] border border-[var(--border-color)]">
                                                    <Package className="w-4 h-4 text-[var(--text-secondary)]" />
                                                </div>
                                            )}
                                            <span className="font-semibold text-[var(--text-primary)] text-sm">{keyItem.product?.name || 'Unknown'}</span>
                                        </div>
                                    </td>
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-2">
                                            <code className="text-xs bg-[var(--bg-background)] border border-[var(--border-color)] px-2 py-1 rounded font-semibold tracking-wide text-[var(--text-primary)] max-w-[200px] truncate">
                                                {keyItem.status === 'sold' ? '••••••••••••' : keyItem.key}
                                            </code>
                                            {keyItem.status !== 'sold' && (
                                                <button
                                                    onClick={() => handleCopy(keyItem.key)}
                                                    className="p-1 hover:bg-[var(--bg-surface-hover)] rounded transition-colors cursor-pointer"
                                                >
                                                    <Copy className="w-3 h-3 text-[var(--text-secondary)]" />
                                                </button>
                                            )}
                                        </div>
                                    </td>
                                    <td className="px-6 py-4">
                                        <span className="text-xs text-[var(--text-secondary)] font-semibold">
                                            {keyItem.note || '-'}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4">
                                        {keyItem.buyer ? (
                                            <div className="flex flex-col">
                                                <span className="font-semibold text-[var(--text-primary)] text-xs">{keyItem.buyer.name || 'Unknown'}</span>
                                                <span className="text-[10px] text-[var(--text-secondary)] font-semibold tracking-wide">ID: {keyItem.buyer.discordId}</span>
                                            </div>
                                        ) : (
                                            <span className="text-xs text-[var(--text-secondary)] italic">-</span>
                                        )}
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${keyItem.status === 'available'
                                            ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                            : 'bg-transparent text-[var(--text-muted)] border-dashed border-[var(--bo-tone-strong-border)]'
                                            }`}>
                                            {keyItem.status === 'available'
                                                ? (t.ui.available)
                                                : (t.ui.sold)
                                            }
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-right text-xs text-[var(--text-secondary)] font-semibold">
                                        {new Date(keyItem.createdAt).toLocaleDateString('th-TH', { day: '2-digit', month: 'short', year: 'numeric' })}
                                    </td>
                                    <td className="px-6 py-4 text-right">
                                        {keyItem.status === 'available' ? (
                                            <button
                                                onClick={() => handleDeleteRestockKey(keyItem.id)}
                                                className="btn-bubble-danger inline-flex items-center gap-1 px-3 py-1.5 text-xs"
                                            >
                                                <Trash2 className="w-3 h-3" />
                                            </button>
                                        ) : (
                                            <span className="text-xs text-[var(--text-secondary)] italic">
                                                {keyItem.soldAt ? new Date(keyItem.soldAt).toLocaleDateString('th-TH') : '-'}
                                            </span>
                                        )}
                                    </td>
                                </tr>
                            ));
                        })()}
                    </tbody>
                </table>
            </div>
        </div>
    );
}
