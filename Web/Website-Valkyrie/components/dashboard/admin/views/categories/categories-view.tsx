import React from 'react';
import { Plus, Grid, Trash2, Edit } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useCatalog } from '../../hooks/use-catalog';
import { useCategories } from './use-categories';
import { CategoryModal } from './category-modal';

export function CategoriesView() {
    const { t } = useAdmin();
    const catalog = useCatalog();
    const { dbCategories } = catalog;
    const categories = useCategories(catalog);
    const { openNewCategory, openEditCategory, handleDeleteCategory } = categories;

    return (
        <>
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.categories.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.categories.subtitle}</p>
                </div>
                    <button onClick={openNewCategory} className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm">
                    <Plus className="w-4 h-4" />
                    {t.categories.addCategory || t.ui.addCategoryFallback}
                </button>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between gap-4">
                    <h3 className="text-[var(--text-primary)] font-semibold text-sm whitespace-nowrap">{t.categories.title}</h3>
                </div>

                <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                                <th className="px-6 py-4 font-semibold tracking-tight">{t.categories.table.name}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.categories.table.productCount}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center">{t.categories.table.visibility}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-right">{t.categories.table.action}</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)] text-sm">
                            {dbCategories.length === 0 ? (
                                <tr>
                                    <td colSpan={4} className="px-6 py-12 text-center text-[var(--text-secondary)]">
                                        <Grid className="w-12 h-12 mx-auto mb-3 opacity-30" />
                                        <p className="font-semibold">{t.ui.noCategoriesYet}</p>
                                        <p className="text-xs mt-1">{t.ui.noCategoriesHint}</p>
                                    </td>
                                </tr>
                            ) : dbCategories.map((cat: any) => (
                                <tr key={cat.id} className="group hover:bg-[var(--bg-surface-hover)] transition-colors">
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-4">
                                            <div className="w-10 h-10 rounded-lg flex items-center justify-center shrink-0 border border-[var(--border-color)] bg-[var(--bg-background)]">
                                                <Grid className="w-5 h-5 text-[var(--bo-accent)]" />
                                            </div>
                                            <div>
                                                <div className="font-semibold text-white text-base">{cat.name}</div>
                                                {cat.description && <div className="text-xs text-zinc-400">{cat.description}</div>}
                                            </div>
                                        </div>
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className="px-3 py-1 rounded-full bg-[var(--bg-background)] border border-[var(--border-color)] text-[var(--text-secondary)] text-[10px] font-semibold uppercase tracking-tight">
                                            {cat._count?.products || 0} {t.ui.product}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${cat.status === 'visible'
                                            ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                            : 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]'
                                            }`}>
                                            {cat.status === 'visible' ? t.categories.table.status.visible : t.categories.table.status.hidden}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 text-right">
                                        <div className="flex items-center justify-end gap-2">
                                            <button onClick={() => openEditCategory(cat)} className="btn-bubble-soft inline-flex items-center gap-1 px-3 py-1.5 text-[var(--bo-accent)]! text-xs">
                                                <Edit className="w-3 h-3" />
                                            </button>
                                            <button onClick={() => handleDeleteCategory(cat.id)} className="btn-bubble-danger inline-flex items-center gap-1 px-3 py-1.5 text-xs">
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
            <CategoryModal categories={categories} />
        </>
    );
}
