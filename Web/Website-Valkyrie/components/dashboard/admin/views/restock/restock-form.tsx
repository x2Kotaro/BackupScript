import React from 'react';
import { PlusCircle, Package } from 'lucide-react';
import { Dropdown } from '@/components/ui/dropdown';
import { useAdmin } from '../../context/admin-context';
import { type CatalogController } from '../../hooks/use-catalog';
import { type RestockController } from './use-restock';

/** Add keys: auto-generate redeem codes or paste them one per line. */
export function RestockForm({ catalog, restock }: { catalog: CatalogController; restock: RestockController }) {
    const { t } = useAdmin();
    const { dbProducts, plansOf } = catalog;
    const { restockProductId, setRestockProductId, restockKeysInput, setRestockKeysInput, restockLoading, restockMode, setRestockMode, genAmount, setGenAmount, genUses, setGenUses, genLoading, handleRestock, handleGenerateKeys } = restock;

    return (
        <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-6 space-y-4">
            <div className="flex items-center justify-between gap-4 flex-wrap">
                <h3 className="text-sm font-semibold text-[var(--text-primary)] uppercase tracking-tight flex items-center gap-2">
                    <PlusCircle className="w-4 h-4 text-[var(--bo-accent)]" />
                    {t.ui.addLicenseKeys}
                </h3>
                {/* Mode toggle: auto-generate vs manual paste */}
                <div className="inline-flex rounded-lg border border-[var(--border-color)] overflow-hidden text-xs">
                    <button
                        onClick={() => setRestockMode('generate')}
                        className={`px-3 py-1.5 font-semibold transition-colors cursor-pointer ${restockMode === 'generate' ? 'bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)]' : 'bg-transparent text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                    >
                        {t.ui.autoGenerate}
                    </button>
                    <button
                        onClick={() => setRestockMode('paste')}
                        className={`px-3 py-1.5 font-semibold transition-colors cursor-pointer ${restockMode === 'paste' ? 'bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)]' : 'bg-transparent text-[var(--text-secondary)] hover:text-[var(--text-primary)]'}`}
                    >
                        {t.ui.paste}
                    </button>
                </div>
            </div>

            <div>
                <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5">
                    {t.ui.selectProductGame}
                </label>
                <Dropdown
                    fullWidth
                    aria-label={t.ui.selectProductGame}
                    placeholder={t.ui.selectProduct}
                    value={restockProductId}
                    onChange={setRestockProductId}
                    options={dbProducts.map((p: any) => ({
                        value: p.id,
                        label: `${p.name}${!p.parentId && plansOf(p.id).length > 0 ? ` [${p.duration || 'ถาวร'}]` : ''}${p.mapName ? ` · ${p.mapName}` : ''} (Stock: ${p.stock})`,
                    }))}
                />
                {(() => {
                    const sel = dbProducts.find((p: any) => p.id === restockProductId);
                    if (!sel) return null;
                    const licenseType = sel.licenseType || 'lifetime';
                    const isPremier = licenseType === 'premier';
                    const isLifetime = licenseType === 'lifetime';
                    const days = sel.durationDays != null ? sel.durationDays : 30;
                    const planLabel = isLifetime
                        ? (t.ui.lifetime)
                        : t.ui.daysUnit.replace('{n}', String(days));
                    return (
                        <div className="text-[11px] text-[var(--text-muted)] mt-1.5 flex flex-wrap gap-x-3 gap-y-0.5">
                            <span>{t.ui.map}: {isPremier ? <b className="text-[var(--text-secondary)]">{t.ui.allPremier}</b> : (sel.mapName ? <b className="text-[var(--text-secondary)]">{sel.mapName}</b> : <span className="text-[var(--text-primary)]">{t.ui.notLinked}</span>)}</span>
                            <span>{t.ui.type}: <b className="text-[var(--text-secondary)]">{planLabel}</b></span>
                        </div>
                    );
                })()}
            </div>

            {restockMode === 'generate' ? (
                <div className="space-y-4">
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5">
                                {t.ui.amountToGenerate}
                            </label>
                            <input
                                type="number"
                                min={1}
                                max={500}
                                value={genAmount}
                                onChange={(e) => setGenAmount(e.target.value)}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 px-4 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]"
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5">
                                {t.ui.usesPerKey}
                            </label>
                            <input
                                type="number"
                                min={1}
                                value={genUses}
                                onChange={(e) => setGenUses(e.target.value)}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-2.5 px-4 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]"
                            />
                        </div>
                    </div>
                    <div className="flex items-center justify-between gap-4 flex-wrap">
                        <p className="text-[11px] text-[var(--text-muted)] max-w-md">
                            {t.ui.autoCreatesValkyrieXxxxCodesIntoBothWebS}
                        </p>
                        <button
                            onClick={handleGenerateKeys}
                            disabled={genLoading || !restockProductId}
                            className="btn-bubble flex items-center gap-2 px-6 py-2.5 text-sm"
                        >
                            <Package className="w-4 h-4" />
                            {genLoading
                                ? (t.ui.generating)
                                : t.ui.generateNKeys.replace('{n}', String(parseInt(genAmount, 10) || 0))}
                        </button>
                    </div>
                </div>
            ) : (
                <div>
                    <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1.5">
                        {t.ui.licenseKeysOneKeyPerLine}
                    </label>
                    <textarea
                        value={restockKeysInput}
                        onChange={(e) => setRestockKeysInput(e.target.value)}
                        rows={8}
                        className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded-lg py-3 px-4 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)] resize-none font-semibold tracking-wide"
                        placeholder={t.ui.enterKeyNoteEGValkyrieXxxxAccountPremium
                        }
                    />
                    <div className="flex items-center justify-between gap-4 mt-2">
                        <div className="text-xs text-[var(--text-secondary)]">
                            {restockKeysInput.split('\n').filter(k => k.trim().length > 0).length} {t.ui.keysReady}
                        </div>
                        <button
                            onClick={handleRestock}
                            disabled={restockLoading || !restockProductId || !restockKeysInput.trim()}
                            className="btn-bubble flex items-center gap-2 px-6 py-2.5 text-sm"
                        >
                            <Package className="w-4 h-4" />
                            {restockLoading
                                ? (t.ui.adding)
                                : (t.ui.addKeys)}
                        </button>
                    </div>
                </div>
            )}
        </div>
    );
}
