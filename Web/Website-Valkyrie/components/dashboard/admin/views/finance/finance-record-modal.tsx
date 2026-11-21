import React from 'react';
import { X, PlusCircle } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import { useAdmin } from '../../context/admin-context';
import { type FinanceController } from './use-finance';

export function FinanceRecordModal({ finance }: { finance: FinanceController }) {
    const { t } = useAdmin();
    const { isFinanceModalOpen, setIsFinanceModalOpen, financeForm, setFinanceForm, handleAddFinance } = finance;

    if (!(isFinanceModalOpen)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity animate-in fade-in" onClick={() => setIsFinanceModalOpen(false)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-md overflow-hidden shadow-2xl animate-in fade-in zoom-in-95 duration-200">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between">
                        <h2 className="text-xl font-semibold text-[var(--text-primary)] flex items-center gap-2">
                            <PlusCircle className="w-5 h-5 text-[var(--bo-accent)]" />
                            {t.emptyStates.addTransaction}
                        </h2>
                        <button onClick={() => setIsFinanceModalOpen(false)} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>
                    <form onSubmit={handleAddFinance} className="p-6 space-y-3">
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.modal.type}</label>
                            <div className="grid grid-cols-2 gap-2">
                                <button
                                    type="button"
                                    onClick={() => setFinanceForm({ ...financeForm, type: 'income' })}
                                    className={`py-2 rounded border text-xs font-semibold transition-all ${financeForm.type === 'income' ? 'bg-[var(--bo-tone-soft-bg)] border-[var(--bo-accent)] text-[var(--text-primary)]' : 'bg-transparent border-[var(--border-color)] text-[var(--text-secondary)]'}`}
                                >
                                    {t.modal.income}
                                </button>
                                <button
                                    type="button"
                                    onClick={() => setFinanceForm({ ...financeForm, type: 'expense' })}
                                    className={`py-2 rounded border text-xs font-semibold transition-all ${financeForm.type === 'expense' ? 'bg-[var(--bo-tone-soft-bg)] border-[var(--text-primary)] text-[var(--text-primary)]' : 'bg-transparent border-[var(--border-color)] text-[var(--text-secondary)]'}`}
                                >
                                    {t.modal.expense}
                                </button>
                            </div>
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.modal.amount}</label>
                            <input
                                type="number"
                                required
                                value={financeForm.amount}
                                onChange={(e) => setFinanceForm({ ...financeForm, amount: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                placeholder={t.modal.amountPlaceholder}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.modal.category}</label>
                            <input
                                type="text"
                                value={financeForm.category}
                                onChange={(e) => setFinanceForm({ ...financeForm, category: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                placeholder={t.modal.categoryPlaceholder}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.modal.detail}</label>
                            <textarea
                                value={financeForm.detail}
                                onChange={(e) => setFinanceForm({ ...financeForm, detail: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] h-20 resize-none font-semibold"
                                placeholder={t.modal.detailPlaceholder}
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">{t.modal.date}</label>
                            <input
                                type="date"
                                value={financeForm.date}
                                onChange={(e) => setFinanceForm({ ...financeForm, date: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                            />
                        </div>
                        <button
                            type="submit"
                            className="btn-bubble btn-bubble-block w-full py-3 mt-4 uppercase tracking-tight text-sm"
                        >
                            {t.modal.submit}
                        </button>
                    </form>
                </div>
            </div>
        </ModalPortal>
    );
}
