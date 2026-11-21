import React from 'react';
import { CheckCircle, AlertTriangle, XCircle, Plus, Trash2, Edit, Package } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useCatalog } from '../../hooks/use-catalog';
import { useProducts } from './use-products';
import { ProductModal } from './product-modal';

export function ProductsView() {
    const { t } = useAdmin();
    const catalog = useCatalog({ withMaps: true });
    const { dbProducts, parentProducts, plansOf } = catalog;
    const products = useProducts(catalog);
    const { openNewProduct, openEditProduct, handleDeleteProduct } = products;

    return (
        <>
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.products.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.products.subtitle}</p>
                </div>
                <div className="flex items-center gap-3">
                    <span className="px-2 py-1 bg-[var(--bg-surface)] border border-[var(--border-color)] text-[var(--text-secondary)] text-xs rounded font-semibold">{parentProducts.length} {t.products.totalItems}</span>
                    <button onClick={openNewProduct} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm">
                        <Plus className="w-4 h-4" />
                        {t.products.addProduct}
                    </button>
                </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mb-6">
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.products.stats.activeProducts}</span>
                        <CheckCircle className="text-[var(--text-secondary)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold text-[var(--text-primary)] font-prompt">{parentProducts.filter((p: any) => p.status === 'active').length}</div>
                        <div className="text-xs text-[var(--text-primary)] mt-1 flex items-center gap-1">
                            <span className="w-1.5 h-1.5 rounded-full bg-[var(--bo-accent)]"></span> {t.products.stats.listed}
                        </div>
                    </div>
                </div>
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.products.stats.lowStock}</span>
                        <AlertTriangle className="text-[var(--text-primary)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold text-[var(--text-primary)] font-prompt">{dbProducts.filter((p: any) => p.stock > 0 && p.stock <= 5).length}</div>
                        <div className="text-xs text-[var(--text-primary)] mt-1">{t.products.stats.threshold}</div>
                    </div>
                </div>
                <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-5 flex flex-col justify-between relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-2">
                        <span className="text-[var(--text-secondary)] text-xs font-semibold uppercase tracking-tight">{t.products.stats.outOfStock}</span>
                        <XCircle className="text-[var(--text-secondary)] w-4 h-4" />
                    </div>
                    <div>
                        <div className="text-xl font-semibold text-[var(--text-secondary)] font-prompt">{dbProducts.filter((p: any) => p.stock === 0).length}</div>
                        <div className="text-xs text-[var(--text-secondary)] mt-1">{t.products.stats.attention}</div>
                    </div>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between gap-4">
                    <h3 className="text-[var(--text-primary)] font-semibold text-sm whitespace-nowrap">{t.products.table.title}</h3>
                </div>
                <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                                <th className="px-6 py-4 font-semibold tracking-tight w-[30%]">{t.products.table.product}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.products.table.category}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.products.table.price}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.products.table.stock}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.products.table.sales}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.products.table.status}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.products.table.action}</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)] text-sm">
                            {parentProducts.length === 0 ? (
                                <tr>
                                    <td colSpan={7} className="px-6 py-12 text-center text-[var(--text-secondary)]">
                                        <Package className="w-12 h-12 mx-auto mb-3 opacity-30" />
                                        <p className="font-semibold">{t.ui.noProductsYet}</p>
                                        <p className="text-xs mt-1">{t.ui.noProductsHint}</p>
                                    </td>
                                </tr>
                            ) : parentProducts.map((product: any) => (
                                <tr key={product.id} className="group hover:bg-[var(--bg-surface-hover)] transition-colors">
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-4">
                                            {product.image ? (
                                                <img src={product.image} alt={product.name} className="w-10 h-10 rounded-lg object-cover shrink-0 border border-[var(--border-color)]" />
                                            ) : (
                                                <div className="w-10 h-10 rounded-lg flex items-center justify-center shrink-0 border border-[var(--border-color)] bg-[var(--bg-background)]">
                                                    <Package className="w-5 h-5 text-[var(--text-secondary)]" />
                                                </div>
                                            )}
                                            <div>
                                                <div className="font-semibold text-[var(--text-primary)] text-base">{product.name}</div>
                                                <div className="text-xs text-[var(--text-secondary)]">{product.description || '-'}</div>
                                                {plansOf(product.id).length > 0 && (
                                                    <div className="flex flex-wrap gap-1 mt-1.5">
                                                        {[product, ...plansOf(product.id)].map((plan: any) => (
                                                            <span key={plan.id} className="px-1.5 py-0.5 rounded bg-[var(--bg-background)] border border-[var(--border-color)] text-[var(--text-secondary)] text-[10px] font-semibold">
                                                                {plan.duration || 'ถาวร'} · ฿{plan.price.toLocaleString('th-TH')} · {plan.stock} {t.products.table.keysLeft}
                                                            </span>
                                                        ))}
                                                    </div>
                                                )}
                                            </div>
                                        </div>
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className="px-2 py-1 rounded bg-[var(--bg-background)] border border-[var(--border-color)] text-[var(--text-secondary)] text-[10px] font-semibold uppercase tracking-tight">
                                            {product.category?.name || '-'}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-right font-semibold text-[var(--text-primary)] font-prompt">
                                        {product.originalPrice && product.originalPrice > product.price ? (
                                            <div>
                                                <span className="line-through text-[var(--text-secondary)] text-xs mr-1">฿{product.originalPrice.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</span>
                                                <span className="text-[var(--bo-accent)]">฿{product.price.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</span>
                                            </div>
                                        ) : (
                                            <span>฿ {product.price.toLocaleString('th-TH', { minimumFractionDigits: 2 })}</span>
                                        )}
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className={`font-semibold ${[product, ...plansOf(product.id)].reduce((sum: number, p: any) => sum + p.stock, 0) <= 5 ? 'glow-text text-[var(--text-primary)] underline decoration-dashed decoration-[var(--bo-tone-strong-border)] underline-offset-4' : 'text-[var(--text-secondary)]'}`}>
                                            {[product, ...plansOf(product.id)].reduce((sum: number, p: any) => sum + p.stock, 0)} {t.products.table.keysLeft}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-center font-semibold text-[var(--text-secondary)]">
                                        {[product, ...plansOf(product.id)].reduce((sum: number, p: any) => sum + (p.sales || 0), 0).toLocaleString()}
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${product.status === 'active'
                                            ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                            : product.status === 'paused'
                                                ? 'bg-transparent text-[var(--text-muted)] border-dashed border-[var(--bo-tone-strong-border)]'
                                                : 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]'
                                            }`}>
                                            {product.status}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-right">
                                        <div className="flex items-center justify-end gap-2">
                                            <button onClick={() => openEditProduct(product)} className="btn-bubble-soft inline-flex items-center gap-1 px-3 py-1.5 text-[var(--bo-accent)]! text-xs">
                                                <Edit className="w-3 h-3" />
                                            </button>
                                            <button onClick={() => handleDeleteProduct(product.id)} className="btn-bubble-danger inline-flex items-center gap-1 px-3 py-1.5 text-xs">
                                                <Trash2 className="w-3 h-3" />
                                            </button>
                                        </div>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>
            <ProductModal catalog={catalog} products={products} />
        </>
    );
}
