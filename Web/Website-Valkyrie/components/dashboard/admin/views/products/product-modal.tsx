import React from 'react';
import { Plus, X, Trash2, Package, Upload, ImageIcon, Download } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { durationOptions } from '../../constants';
import { ModalPortal } from '../../layout/modal-portal';
import type { ProductPlanRow } from '../../types';
import { useAdmin } from '../../context/admin-context';
import { type CatalogController } from '../../hooks/use-catalog';
import { type ProductsController } from './use-products';

export function ProductModal({ catalog, products }: { catalog: CatalogController; products: ProductsController }) {
    const { t } = useAdmin();
    const { dbCategories, botMaps, parentProducts, plansOf } = catalog;
    const { isProductModalOpen, setIsProductModalOpen, editingProduct, productForm, setProductForm, uploadingImage, productFileRef, handleImageUpload, handleSaveProduct, robloxPlace, setRobloxPlace, fetchingRoblox, fetchRobloxImage, pickMap } = products;

    if (!(isProductModalOpen)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity animate-in fade-in" onClick={() => setIsProductModalOpen(false)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-lg overflow-hidden shadow-2xl animate-in fade-in zoom-in-95 duration-200 max-h-[90vh] flex flex-col">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between shrink-0">
                        <h2 className="text-xl font-semibold text-[var(--text-primary)] flex items-center gap-2">
                            <Package className="w-5 h-5 text-[var(--bo-accent)]" />
                            {editingProduct ? t.ui.editProduct : t.products.addProduct}
                        </h2>
                        <button onClick={() => setIsProductModalOpen(false)} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>
                    <form onSubmit={handleSaveProduct} className="p-6 space-y-3 overflow-y-auto">
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.productNameLabel}</label>
                            <input type="text" required value={productForm.name} onChange={(e) => setProductForm({ ...productForm, name: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder={t.ui.phProductName} />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.descriptionLabel}</label>
                            <input type="text" value={productForm.description} onChange={(e) => setProductForm({ ...productForm, description: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder="4K UHD • 1 Month • Shared" />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.imageLabel}</label>
                            <input type="file" ref={productFileRef} accept="image/*" className="hidden" onChange={(e) => { const f = e.target.files?.[0]; if (f) handleImageUpload(f); e.target.value = ''; }} />
                            {productForm.image ? (
                                <div className="relative group">
                                    <img src={productForm.image} alt="preview" className="w-full h-32 object-cover rounded border border-[var(--border-color)]" />
                                    <div className="absolute inset-0 bg-black/60 opacity-0 group-hover:opacity-100 transition-opacity rounded flex items-center justify-center gap-2">
                                        <button type="button" onClick={() => productFileRef.current?.click()} className="px-3 py-1.5 bg-white/20 hover:bg-white/30 text-white text-xs font-semibold rounded transition-colors cursor-pointer border-none">
                                            <Upload className="w-3 h-3 inline mr-1" />{t.ui.changeLabel}
                                        </button>
                                        <button type="button" onClick={() => setProductForm({ ...productForm, image: '' })} className="px-3 py-1.5 bg-[var(--bo-tone-stronger-bg)] hover:bg-[var(--bo-tone-stronger-bg)] text-[var(--text-primary)] text-xs font-semibold rounded transition-colors cursor-pointer border-none">
                                            <Trash2 className="w-3 h-3 inline mr-1" />{t.ui.delete}
                                        </button>
                                    </div>
                                </div>
                            ) : (
                                <div
                                    onClick={() => !uploadingImage && productFileRef.current?.click()}
                                    onDragOver={(e) => { e.preventDefault(); e.stopPropagation(); }}
                                    onDrop={(e) => { e.preventDefault(); e.stopPropagation(); const f = e.dataTransfer.files?.[0]; if (f && f.type.startsWith('image/')) handleImageUpload(f); }}
                                    className="w-full h-32 border-2 border-dashed border-[var(--border-color)] hover:border-[var(--bo-focus-border)] rounded-lg flex flex-col items-center justify-center gap-2 cursor-pointer transition-colors bg-[var(--bg-background)]"
                                >
                                    {uploadingImage ? (
                                        <>
                                            <div className="w-6 h-6 border-2 border-[var(--bo-tone-strong-border)] border-t-[var(--bo-accent)] rounded-full animate-spin"></div>
                                            <span className="text-[10px] text-[var(--text-secondary)] font-semibold">{t.ui.uploading}</span>
                                        </>
                                    ) : (
                                        <>
                                            <ImageIcon className="w-6 h-6 text-[var(--text-secondary)]" />
                                            <span className="text-[10px] text-[var(--text-secondary)] font-semibold">{t.ui.dropImage}</span>
                                            <span className="text-[9px] text-[var(--text-secondary)] opacity-50">{t.ui.imageFormats}</span>
                                        </>
                                    )}
                                </div>
                            )}
                            {/* ── Pull the picture straight from the game's Roblox page ── */}
                            <div className="mt-2 flex gap-2">
                                <input
                                    type="text"
                                    value={robloxPlace}
                                    onChange={(e) => setRobloxPlace(e.target.value)}
                                    onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); fetchRobloxImage('icon'); } }}
                                    className="flex-1 min-w-0 bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-1.5 px-3 text-xs text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                    placeholder={t.ui.phRobloxPlace}
                                />
                                {(['icon', 'cover'] as const).map((kind) => (
                                    <button
                                        key={kind}
                                        type="button"
                                        disabled={fetchingRoblox !== ''}
                                        onClick={() => fetchRobloxImage(kind)}
                                        className="shrink-0 px-3 py-1.5 bg-[var(--bo-tone-stronger-bg)] hover:opacity-80 text-[var(--text-primary)] text-xs font-semibold rounded transition-opacity cursor-pointer border border-[var(--border-color)] disabled:opacity-40 disabled:cursor-wait inline-flex items-center gap-1"
                                    >
                                        {fetchingRoblox === kind
                                            ? <span className="w-3 h-3 border-2 border-[var(--bo-tone-strong-border)] border-t-[var(--bo-accent)] rounded-full animate-spin"></span>
                                            : <Download className="w-3 h-3" />}
                                        {kind === 'icon' ? t.ui.robloxIcon : t.ui.robloxCover}
                                    </button>
                                ))}
                            </div>
                            <p className="text-[10px] text-[var(--text-muted)] mt-1">{t.ui.robloxImageHint}</p>
                        </div>
                        <div className="grid grid-cols-2 gap-3">
                            <div>
                                <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.priceLabel}</label>
                                <input type="number" required step="0.01" value={productForm.price} onChange={(e) => setProductForm({ ...productForm, price: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder="0.00" />
                            </div>
                            <div>
                                <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.originalPriceLabel}</label>
                                <input type="number" step="0.01" value={productForm.originalPrice} onChange={(e) => setProductForm({ ...productForm, originalPrice: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder="0.00" />
                            </div>
                        </div>
                        <div className="grid grid-cols-1 gap-3">
                            <div>
                                <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.status}</label>
                                <Dropdown
                                    fullWidth
                                    aria-label={t.ui.status}
                                    value={productForm.status}
                                    onChange={(v) => setProductForm({ ...productForm, status: v })}
                                    options={[
                                        { value: 'active', label: 'Active' },
                                        { value: 'paused', label: 'Paused' },
                                        { value: 'discontinued', label: 'Discontinued' },
                                    ]}
                                />
                            </div>
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.categoryReqLabel}</label>
                            <Dropdown
                                fullWidth
                                name="categoryId"
                                required
                                aria-label={t.ui.categoryReqLabel}
                                placeholder={t.ui.selectCategory}
                                value={productForm.categoryId}
                                onChange={(v) => setProductForm({ ...productForm, categoryId: v })}
                                options={dbCategories.map((cat: any) => ({ value: cat.id, label: cat.name }))}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.durationLabel}</label>
                            <Dropdown
                                fullWidth
                                aria-label={t.ui.durationLabel}
                                value={productForm.duration || 'ถาวร'}
                                onChange={(v) => setProductForm({ ...productForm, duration: v })}
                                options={durationOptions(productForm.duration)}
                            />
                        </div>

                        {/* ── Other durations of this product ── */}
                        <div className="rounded-lg border border-dashed border-[var(--border-color)] p-3 space-y-2">
                            <div className="text-[10px] font-semibold text-[var(--text-secondary)] uppercase tracking-wide">{t.ui.planOptionsLabel}</div>
                            <p className="text-[10px] text-[var(--text-muted)]">{t.ui.planOptionsHint}</p>
                            {productForm.plans.map((plan, index) => {
                                const setPlan = (patch: Partial<ProductPlanRow>) => setProductForm({
                                    ...productForm,
                                    plans: productForm.plans.map((row, i) => i === index ? { ...row, ...patch } : row),
                                });
                                return (
                                    <div key={plan.id || index} className="grid grid-cols-[1fr_1fr_1fr_auto] gap-2 items-center">
                                        <Dropdown
                                            fullWidth
                                            aria-label={t.ui.durationLabel}
                                            value={plan.duration}
                                            onChange={(v) => setPlan({ duration: v })}
                                            options={durationOptions(plan.duration)}
                                        />
                                        <input type="number" required step="0.01" min="0" aria-label={t.ui.priceLabel} value={plan.price} onChange={(e) => setPlan({ price: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder={t.ui.priceLabel} />
                                        <input type="number" step="0.01" min="0" aria-label={t.ui.originalPriceLabel} value={plan.originalPrice} onChange={(e) => setPlan({ originalPrice: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder={t.ui.originalPriceLabel} />
                                        <button type="button" aria-label={t.ui.delete} onClick={() => setProductForm({ ...productForm, plans: productForm.plans.filter((_, i) => i !== index) })} className="btn-bubble-danger inline-flex items-center px-3 py-2 text-xs">
                                            <Trash2 className="w-3 h-3" />
                                        </button>
                                    </div>
                                );
                            })}
                            <button type="button" onClick={() => setProductForm({ ...productForm, plans: [...productForm.plans, { duration: '7 วัน', price: '', originalPrice: '' }] })} className="btn-bubble-soft inline-flex items-center gap-1 px-3 py-1.5 text-xs">
                                <Plus className="w-3 h-3" />{t.ui.addPlan}
                            </button>
                            {/* A product already sold separately keeps its keys and stock when merged. */}
                            {(() => {
                                const mergeable = parentProducts.filter((p: any) =>
                                    p.id !== editingProduct?.id
                                    && plansOf(p.id).length === 0
                                    && (p.mapName || '') === (productForm.mapName || '')
                                    && !productForm.plans.some((row) => row.id === p.id));
                                if (mergeable.length === 0) return null;
                                return (
                                    <Dropdown
                                        fullWidth
                                        aria-label={t.ui.mergeExistingProduct}
                                        placeholder={t.ui.mergeExistingProduct}
                                        value=""
                                        onChange={(id) => {
                                            const p = mergeable.find((m: any) => m.id === id);
                                            if (!p) return;
                                            setProductForm({
                                                ...productForm,
                                                plans: [...productForm.plans, {
                                                    id: p.id,
                                                    duration: p.duration || 'ถาวร',
                                                    price: String(p.price),
                                                    originalPrice: p.originalPrice ? String(p.originalPrice) : '',
                                                }],
                                            });
                                        }}
                                        options={mergeable.map((p: any) => ({ value: p.id, label: `${p.name} (Stock: ${p.stock})` }))}
                                    />
                                );
                            })()}
                        </div>

                        {/* ── Discord bot / Roblox whitelist link ── */}
                        <div className="rounded-lg border border-dashed border-[var(--border-color)] p-3 space-y-3">
                            <div className="text-[10px] font-semibold text-[var(--text-secondary)] uppercase tracking-wide">{t.ui.discordBotLink}</div>
                            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                                <div>
                                    <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.licenseTypeLabel}</label>
                                    <Dropdown
                                        fullWidth
                                        aria-label={t.ui.licenseTypeLabel}
                                        value={productForm.licenseType}
                                        onChange={(v) => setProductForm({ ...productForm, licenseType: v })}
                                        options={[
                                            { value: 'lifetime', label: t.ui.planLifetimeMap },
                                            { value: 'monthly', label: t.ui.planMonthlyMap },
                                            { value: 'premier', label: t.ui.planPremierMonthly },
                                        ]}
                                    />
                                </div>
                                <div>
                                    <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.daysPerKeyLabel}</label>
                                    <input
                                        type="text"
                                        inputMode="numeric"
                                        value={productForm.durationDays}
                                        onChange={(e) => setProductForm({ ...productForm, durationDays: e.target.value.replace(/[^0-9]/g, '') })}
                                        disabled={productForm.licenseType === 'lifetime'}
                                        className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold disabled:opacity-40 disabled:cursor-not-allowed"
                                        placeholder="30"
                                    />
                                </div>
                            </div>
                            {productForm.licenseType !== 'premier' && (
                                <div className="grid grid-cols-2 gap-3">
                                    <div>
                                        <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">Map Name</label>
                                        <Dropdown
                                            fullWidth
                                            aria-label="Map Name"
                                            placeholder={t.ui.phMapName}
                                            value={productForm.mapName}
                                            onChange={pickMap}
                                            options={[
                                                ...botMaps.map((m) => ({ value: m.mapName, label: m.mapName })),
                                                ...(productForm.mapName && !botMaps.some((m) => m.mapName === productForm.mapName)
                                                    ? [{ value: productForm.mapName, label: `${productForm.mapName} (ไม่มีในตาราง maps)` }]
                                                    : []),
                                            ]}
                                        />
                                        {productForm.mapName && !botMaps.some((m) => m.mapName === productForm.mapName) && (
                                            <p className="text-[10px] text-red-500 mt-1">แมพนี้ไม่มีในตาราง maps — เพิ่มด้วย <code>node scripts/add-map.mjs "{productForm.mapName}"</code> ก่อน gen คีย์</p>
                                        )}
                                    </div>
                                    <div>
                                        {/* Label for the shop only. Two builds of one map are two
                                            products with two different Map Names, and Map Name is
                                            the only field the whitelist ever reads. */}
                                        <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">Variant</label>
                                        <input type="text" value={productForm.variant} onChange={(e) => setProductForm({ ...productForm, variant: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder={t.ui.phVariant} />
                                    </div>
                                </div>
                            )}
                            <p className="text-[10px] text-[var(--text-muted)]">
                                {productForm.licenseType === 'premier'
                                    ? t.ui.helpPremier
                                    : t.ui.helpMapName}
                                {' '}{t.ui.defaultDaysNote}
                            </p>
                        </div>

                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.featuresLabel}</label>
                            <textarea value={productForm.features} onChange={(e) => setProductForm({ ...productForm, features: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] h-20 resize-none font-semibold" placeholder={t.ui.phFeatures} />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.termsLabel}</label>
                            <textarea value={productForm.terms} onChange={(e) => setProductForm({ ...productForm, terms: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] h-24 resize-none font-semibold" placeholder={t.ui.phTerms} />
                            <p className="text-[10px] text-[var(--text-muted)] mt-1">{t.ui.termsHint}</p>
                        </div>
                        <div className="flex items-center gap-3">
                            <input type="checkbox" id="productVisible" checked={productForm.isVisible} onChange={(e) => setProductForm({ ...productForm, isVisible: e.target.checked })} className="w-4 h-4 accent-[var(--bo-accent)]" />
                            <label htmlFor="productVisible" className="text-sm text-[var(--text-primary)] font-semibold">{t.ui.showInShop}</label>
                        </div>
                        <button type="submit" className="btn-bubble btn-bubble-block w-full py-3 mt-4 uppercase tracking-tight text-sm">
                            {editingProduct ? t.ui.updateProduct : t.products.addProduct}
                        </button>
                    </form>
                </div>
            </div>
        </ModalPortal>
    );
}
