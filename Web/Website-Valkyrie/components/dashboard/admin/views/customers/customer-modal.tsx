import React from 'react';
import { Users, CreditCard, Shield, AlertTriangle, X, ShoppingCart, PlusCircle, Clock, Globe } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import BalanceAdjust from '../../balance-adjust';
import { useAdmin } from '../../context/admin-context';
import { type CustomersController } from './use-customers';

export function CustomerModal({ customersCtrl }: { customersCtrl: CustomersController }) {
    const { t, language } = useAdmin();
    const { isCustomerModalOpen, selectedCustomer, closeCustomerModal, handleUpdateCustomerInfo, handleToggleBan, handleToggleIpBan } = customersCtrl;

    if (!(isCustomerModalOpen && selectedCustomer)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-50 flex items-center justify-center overflow-y-auto px-4 py-8">
                <div className="fixed inset-0 bg-black/80 backdrop-blur-sm transition-opacity" onClick={closeCustomerModal}></div>

                <div className="relative bg-[var(--bg-surface)] rounded-xl border border-[var(--border-color)] max-w-5xl w-full shadow-2xl max-h-[90vh] overflow-hidden flex flex-col animate-in fade-in zoom-in-95 duration-200">
                    {/* Modal Header */}
                    <div className="flex items-center justify-between p-6 border-b border-[var(--border-color)] sticky top-0 bg-[var(--bg-surface)] z-10">
                        <div className="flex items-center gap-4">
                            <div className={`w-12 h-12 rounded-full flex items-center justify-center text-sm font-semibold border border-[var(--border-color)] overflow-hidden ${!selectedCustomer?.image ? `bg-gradient-to-br ${selectedCustomer?.color}` : ''}`}>
                                {selectedCustomer?.image ? (
                                    <img src={selectedCustomer.image} alt="" className="w-full h-full object-cover" />
                                ) : (
                                    selectedCustomer?.initials
                                )}
                            </div>
                            <div>
                                <h2 className="text-xl font-semibold text-[var(--text-primary)]">{selectedCustomer?.name}</h2>
                                <p className="text-sm text-[var(--text-secondary)]">{selectedCustomer?.email}</p>
                            </div>
                        </div>
                        <button onClick={closeCustomerModal} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors cursor-pointer">
                            <X className="w-5 h-5" />
                        </button>
                    </div>

                    {/* Scrollable Content Area */}
                    <div className="flex-1 overflow-y-auto custom-scrollbar">
                        {/* Customer Info Summary */}
                        <div className="px-6 py-4 border-b border-[var(--border-color)] bg-[var(--bg-background)]/50">
                            <div className="grid grid-cols-4 gap-4">
                                <div className="text-center">
                                    <div className="text-xs text-[var(--text-secondary)] mb-1">{t.customerModal.joinDate}</div>
                                    <div className="text-sm font-semibold text-[var(--text-primary)] font-semobold">{selectedCustomer?.joinDate}</div>
                                </div>
                                <div className="text-center">
                                    <div className="text-xs text-[var(--text-secondary)] mb-1">{t.customerModal.totalTrans}</div>
                                    <div className="text-sm font-semibold text-[var(--bo-accent)] font-semobold">{selectedCustomer?.transactionCount} {t.customerModal.items}</div>
                                </div>
                                <div className="text-center">
                                    <div className="text-xs text-[var(--text-secondary)] mb-1">{t.customerModal.totalValue}</div>
                                    <div className="text-sm font-semibold text-[var(--bo-accent)] font-semobold">{selectedCustomer?.totalValue}</div>
                                </div>
                                <div className="text-center">
                                    <div className="text-xs text-[var(--text-secondary)] mb-1">{t.customerModal.lastActive}</div>
                                    <div className="text-sm font-semibold text-[var(--text-primary)] font-semobold">{selectedCustomer?.lastTransactionTime}</div>
                                </div>
                            </div>
                        </div>

                        {/* Account Management & Credit Section */}
                        {/* Manager Controls: Account & Credit */}
                        <div className="px-6 py-6 border-b border-[var(--border-color)] space-y-8">
                            <div className="grid grid-cols-1 md:grid-cols-2 gap-8">
                                {/* Left Column: Credit & Basic Info */}
                                <div className="space-y-6">
                                    <BalanceAdjust
                                        key={selectedCustomer.id}
                                        customerId={selectedCustomer.id}
                                        customerName={selectedCustomer.name}
                                        balance={selectedCustomer.credit ?? 0}
                                        language={language}
                                        onUpdated={(credit) => handleUpdateCustomerInfo(selectedCustomer.id, { credit })}
                                    />

                                    <div className="space-y-4">
                                        <h3 className="text-sm font-semibold text-[var(--text-primary)] uppercase tracking-tight flex items-center gap-2">
                                            <Users className="w-4 h-4 text-[var(--bo-accent)]" />
                                            Discord Information
                                        </h3>
                                        <div className="p-5 rounded-xl border border-[var(--border-color)] bg-[var(--bg-background)]/30 space-y-4">
                                            <div className="space-y-1">
                                                <label className="text-[10px] text-[var(--text-secondary)] font-semibold uppercase ml-1">Discord Username</label>
                                                <div className="w-full bg-[var(--bg-surface)]/50 border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] font-semibold">
                                                    {selectedCustomer?.discordUsername || selectedCustomer?.name || 'Not Connected'}
                                                </div>
                                            </div>
                                            <div className="space-y-1">
                                                <label className="text-[10px] text-[var(--text-secondary)] font-semibold uppercase ml-1">Discord ID</label>
                                                <div className="w-full bg-[var(--bg-surface)]/50 border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-secondary)] font-semobold">
                                                    {selectedCustomer?.discordId || 'N/A'}
                                                </div>
                                            </div>
                                            <p className="text-[10px] text-[var(--text-secondary)] italic px-1">
                                                {t.customerModal.discordSync}
                                            </p>
                                        </div>
                                    </div>
                                </div>

                                {/* Right Column: Security & Access */}
                                <div className="space-y-4">
                                    <h3 className="text-sm font-semibold text-[var(--text-primary)] uppercase tracking-tight flex items-center gap-2 pt-2">
                                        <Shield className="w-4 h-4 text-[var(--bo-accent)]" />
                                        {t.customerModal.managementTitle}
                                    </h3>
                                    <div className="space-y-3">
                                        <div className="p-4 rounded-xl border border-[var(--border-color)] bg-[var(--bg-background)]/30 flex items-center justify-between group">
                                            <div className="flex items-center gap-3">
                                                <div className="w-10 h-10 rounded-lg bg-[var(--bo-tone-soft-bg)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                                    <Globe className="w-5 h-5 text-[var(--text-secondary)]" />
                                                </div>
                                                <div>
                                                    <div className="text-xs text-[var(--text-secondary)] font-semibold mb-0.5">{t.customerModal.ipAddress}</div>
                                                    <div className="text-sm font-semobold font-semibold text-[var(--text-primary)]">{selectedCustomer?.ipAddress || 'Unknown'}</div>
                                                </div>
                                            </div>
                                            <button
                                                onClick={() => handleToggleIpBan(selectedCustomer.id)}
                                                className={`px-4 py-2 rounded-lg text-xs font-semibold transition-all cursor-pointer shadow-lg ${selectedCustomer.isIpBanned
                                                    ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--text-primary)] hover:bg-[var(--bo-tone-stronger-bg)]'
                                                    : 'bg-[var(--bg-surface)] text-[var(--text-secondary)] border-[var(--border-color)] hover:border-[var(--bo-tone-strong-border)] hover:text-[var(--text-primary)]'
                                                    }`}
                                            >
                                                {selectedCustomer.isIpBanned ? t.customerModal.unbanIp : t.customerModal.banIp}
                                            </button>
                                        </div>

                                        <div className="p-4 rounded-xl border border-[var(--bo-tone-soft-border)] bg-[var(--bo-tone-faint-bg)] flex items-center justify-between group">
                                            <div className="flex items-center gap-3">
                                                <div className="w-10 h-10 rounded-lg bg-[var(--bo-tone-soft-bg)] flex items-center justify-center border border-[var(--bo-tone-soft-border)]">
                                                    <AlertTriangle className="w-5 h-5 text-[var(--text-primary)]" />
                                                </div>
                                                <div>
                                                    <div className="text-xs text-[var(--text-muted)] font-semibold mb-0.5 uppercase tracking-tighter">{t.customerModal.dangerZone}</div>
                                                    <div className="text-sm font-semibold text-[var(--text-primary)]">{t.customerModal.accountStatus}: <span className={selectedCustomer.isBanned ? 'text-[var(--text-primary)] underline decoration-dashed underline-offset-4' : 'text-[var(--text-secondary)]'}>{selectedCustomer.status}</span></div>
                                                </div>
                                            </div>
                                            <button
                                                onClick={() => handleToggleBan(selectedCustomer.id)}
                                                className={`px-4 py-2 rounded-lg text-xs font-semibold transition-all cursor-pointer shadow-lg ${selectedCustomer.isBanned
                                                    ? 'bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)] hover:bg-[var(--bo-accent-hover)]'
                                                    : 'bg-transparent text-[var(--text-primary)] border border-[var(--text-primary)] hover:bg-[var(--bo-accent)] hover:text-[var(--bo-accent-contrast)]'
                                                    }`}
                                            >
                                                {selectedCustomer.isBanned ? t.customerModal.unbanUser : t.customerModal.banUser}
                                            </button>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </div>

                        {/* Transaction List */}
                        <div className="p-6">
                            <h3 className="text-lg text-[var(--text-primary)] mb-4">{t.customerModal.historyTitle}</h3>
                            <div className="space-y-3">
                                {selectedCustomer?.transactions.map((tx, index) => {
                                    let IconComponent = ShoppingCart;
                                    if (tx.icon === 'add_circle') IconComponent = PlusCircle;
                                    if (tx.icon === 'schedule') IconComponent = Clock;

                                    const statusClass = tx.status === 'success' ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]' :
                                        tx.status === 'pending' ? 'bg-transparent text-[var(--text-muted)] border-dashed border-[var(--bo-tone-strong-border)]' :
                                            'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]';

                                    return (
                                        <div key={index} className="flex items-center justify-between p-4 bg-[var(--bg-background)] rounded-lg border border-[var(--border-color)] hover:border-[var(--border-color)]/80 transition-colors">
                                            <div className="flex items-center gap-3 flex-1">
                                                <div className={`w-10 h-10 rounded-full ${tx.bgColor} flex items-center justify-center shrink-0`}>
                                                    <IconComponent className={`${tx.iconColor} w-5 h-5`} />
                                                </div>
                                                <div className="flex-1 min-w-0">
                                                    <div className="text-[var(--text-primary)] text-sm">{tx.title}</div>
                                                    <div className="text-xs text-[var(--text-secondary)] mt-0.5 font-semobold">{tx.date}</div>
                                                    {tx.channel && (
                                                        <div className="text-xs text-[var(--text-secondary)] mt-0.5 flex items-center gap-1">
                                                            <CreditCard className="w-3 h-3" />
                                                            {tx.channel}
                                                        </div>
                                                    )}
                                                </div>
                                            </div>
                                            <div className="text-right ml-4 shrink-0">
                                                <div className={`${tx.type === 'topup' ? 'text-[var(--text-primary)]' : 'text-[var(--text-secondary)]'} font-semibold text-sm`}>{tx.amount}</div>
                                                <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold ${statusClass} mt-1 border`}>
                                                    {tx.statusText}
                                                </span>
                                            </div>
                                        </div>
                                    );
                                })}
                            </div>
                        </div>
                    </div>

                    {/* Modal Footer */}
                    <div className="p-6 border-t border-[var(--border-color)] bg-[var(--bg-surface)] sticky bottom-0">
                        <button onClick={closeCustomerModal} className="btn-bubble-soft btn-bubble-block w-full px-6 py-2.5 text-[var(--bo-accent)]! text-sm">
                            {t.customerModal.close}
                        </button>
                    </div>
                </div>
            </div>
        </ModalPortal>
    );
}
