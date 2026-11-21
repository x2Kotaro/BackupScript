import React from 'react';
import { Grid, X, Trash2, Upload, ImageIcon } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import { useAdmin } from '../../context/admin-context';
import { type CategoriesController } from './use-categories';

export function CategoryModal({ categories }: { categories: CategoriesController }) {
    const { t } = useAdmin();
    const { isCategoryModalOpen, setIsCategoryModalOpen, editingCategory, categoryForm, setCategoryForm, uploadingImage, categoryFileRef, handleImageUpload, handleSaveCategory } = categories;

    if (!(isCategoryModalOpen)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity animate-in fade-in" onClick={() => setIsCategoryModalOpen(false)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-md overflow-hidden shadow-2xl animate-in fade-in zoom-in-95 duration-200">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between">
                        <h2 className="text-xl font-semibold text-[var(--text-primary)] flex items-center gap-2">
                            <Grid className="w-5 h-5 text-[var(--bo-accent)]" />
                            {editingCategory ? t.ui.editCategory : t.categories.addCategory}
                        </h2>
                        <button onClick={() => setIsCategoryModalOpen(false)} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>
                    <form onSubmit={handleSaveCategory} className="p-6 space-y-3">
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.categoryNameLabel}</label>
                            <input type="text" required value={categoryForm.name} onChange={(e) => setCategoryForm({ ...categoryForm, name: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold" placeholder={t.ui.phCategoryName} />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.descriptionLabel}</label>
                            <textarea value={categoryForm.description} onChange={(e) => setCategoryForm({ ...categoryForm, description: e.target.value })} className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] h-20 resize-none font-semibold" placeholder={t.ui.phCategoryDesc} />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.imageLabel}</label>
                            <input type="file" ref={categoryFileRef} accept="image/*" className="hidden" onChange={(e) => { const f = e.target.files?.[0]; if (f) handleImageUpload(f); e.target.value = ''; }} />
                            {categoryForm.image ? (
                                <div className="relative group">
                                    <img src={categoryForm.image} alt="preview" className="w-full h-32 object-cover rounded border border-[var(--border-color)]" />
                                    <div className="absolute inset-0 bg-black/60 opacity-0 group-hover:opacity-100 transition-opacity rounded flex items-center justify-center gap-2">
                                        <button type="button" onClick={() => categoryFileRef.current?.click()} className="px-3 py-1.5 bg-white/20 hover:bg-white/30 text-white text-xs font-semibold rounded transition-colors cursor-pointer border-none">
                                            <Upload className="w-3 h-3 inline mr-1" />{t.ui.changeLabel}
                                        </button>
                                        <button type="button" onClick={() => setCategoryForm({ ...categoryForm, image: '' })} className="px-3 py-1.5 bg-[var(--bo-tone-stronger-bg)] hover:bg-[var(--bo-tone-stronger-bg)] text-[var(--text-primary)] text-xs font-semibold rounded transition-colors cursor-pointer border-none">
                                            <Trash2 className="w-3 h-3 inline mr-1" />{t.ui.delete}
                                        </button>
                                    </div>
                                </div>
                            ) : (
                                <div
                                    onClick={() => !uploadingImage && categoryFileRef.current?.click()}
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
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.visibilityLabel}</label>
                            <div className="grid grid-cols-2 gap-2">
                                <button type="button" onClick={() => setCategoryForm({ ...categoryForm, status: 'visible' })} className={`py-2 rounded border text-xs font-semibold transition-all ${categoryForm.status === 'visible' ? 'bg-[var(--bo-tone-soft-bg)] border-[var(--bo-accent)] text-[var(--text-primary)]' : 'bg-transparent border-[var(--border-color)] text-[var(--text-secondary)]'}`}>
                                    {t.ui.show}
                                </button>
                                <button type="button" onClick={() => setCategoryForm({ ...categoryForm, status: 'hidden' })} className={`py-2 rounded border text-xs font-semibold transition-all ${categoryForm.status === 'hidden' ? 'bg-[var(--bo-tone-soft-bg)] border-[var(--text-primary)] text-[var(--text-primary)]' : 'bg-transparent border-[var(--border-color)] text-[var(--text-secondary)]'}`}>
                                    {t.ui.hide}
                                </button>
                            </div>
                        </div>
                        <button type="submit" className="btn-bubble btn-bubble-block w-full py-3 mt-4 uppercase tracking-tight text-sm">
                            {editingCategory ? t.ui.updateCategory : t.categories.addCategory}
                        </button>
                    </form>
                </div>
            </div>
        </ModalPortal>
    );
}
