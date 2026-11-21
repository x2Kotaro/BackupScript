import React from 'react';
import { X, Edit } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import { useAdmin } from '../../context/admin-context';
import { type FinanceController } from './use-finance';

export function EditTransactionModal({ finance }: { finance: FinanceController }) {
    const { t } = useAdmin();
    const { editingTransaction, setEditingTransaction, isEditModalOpen, handleUpdateTransaction, closeEditModal } = finance;

    if (!(isEditModalOpen && editingTransaction)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity animate-in fade-in" onClick={closeEditModal}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-md overflow-hidden shadow-2xl animate-in fade-in zoom-in-95 duration-200">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between">
                        <h2 className="text-xl font-semibold text-[var(--text-primary)] flex items-center gap-2">
                            <Edit className="w-5 h-5 text-[var(--bo-accent)]" />
                            {t.ui.editRecordPrefix}{editingTransaction.displayType === 'income' ? t.ui.income : t.ui.expense}
                        </h2>
                        <button onClick={closeEditModal} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>
                    <form onSubmit={handleUpdateTransaction} className="p-6 space-y-3">
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.amountLabel}</label>
                            <input
                                type="number"
                                required
                                value={editingTransaction.amount}
                                onChange={(e) => setEditingTransaction({ ...editingTransaction, amount: parseFloat(e.target.value) || 0 })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                placeholder={t.ui.phAmount}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.categoryLabel}</label>
                            <input
                                type="text"
                                value={editingTransaction.category || ''}
                                onChange={(e) => setEditingTransaction({ ...editingTransaction, category: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                placeholder={t.ui.phCategory}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.detailNote}</label>
                            <textarea
                                value={editingTransaction.detail || editingTransaction.description || ''}
                                onChange={(e) => setEditingTransaction({ ...editingTransaction, detail: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] h-20 resize-none font-semibold"
                                placeholder={t.ui.phDetails}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.ui.dateLabel}</label>
                            <input
                                type="date"
                                value={new Date(editingTransaction.createdAt).toISOString().split('T')[0]}
                                onChange={(e) => setEditingTransaction({ ...editingTransaction, createdAt: new Date(e.target.value).toISOString() })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                            />
                        </div>
                        <button
                            type="submit"
                            className="btn-bubble btn-bubble-block w-full py-3 mt-4 uppercase tracking-tight text-sm"
                        >
                            {t.ui.updateRecord}
                        </button>
                    </form>
                </div>
            </div>
        </ModalPortal>
    );
}
