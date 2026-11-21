import React from 'react';
import { Copy } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useOrders } from './use-orders';

export function OrdersView() {
    const { t, pushToast } = useAdmin();
    const orders = useOrders();
    const { dbOrders } = orders;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500 font-prompt">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.orders.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.orders.subtitle}</p>
                </div>
                <div className="flex items-center gap-2">
                    <span className="px-2 py-1 bg-[var(--bg-surface)] border border-[var(--border-color)] text-[var(--text-secondary)] text-xs rounded font-semibold">{dbOrders.length} {t.profile.stats.orders}</span>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
                <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] bg-[var(--bg-background)]/50 text-xs uppercase text-[var(--text-secondary)]">
                                <th className="px-6 py-4 font-semibold tracking-tight whitespace-nowrap">{t.orders.table.id}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight whitespace-nowrap">{t.orders.table.customer}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight whitespace-nowrap">{t.orders.table.product}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight whitespace-nowrap">{t.orders.table.key}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight whitespace-nowrap">{t.orders.table.amount}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight whitespace-nowrap">{t.orders.table.date}</th>
                                <th className="px-6 py-4 font-semibold tracking-tight text-center whitespace-nowrap">{t.orders.table.status}</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)] text-sm">
                            {dbOrders.map((order: any) => (
                                <tr key={order.id} className="group hover:bg-[var(--bg-surface-hover)] transition-colors">
                                    <td className="px-6 py-4">
                                        <code className="text-[10px] text-[var(--text-secondary)] font-semibold tracking-wide">#{order.id.slice(-8).toUpperCase()}</code>
                                    </td>
                                    <td className="px-6 py-4">
                                        <div className="flex items-center gap-3">
                                            <div className={`w-8 h-8 rounded-full flex items-center justify-center text-[10px] font-semibold border shrink-0 overflow-hidden ${!order.user?.image ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-secondary)] border-[var(--bo-tone-soft-border)]' : 'border-[var(--border-color)]'}`}>
                                                {order.user?.image ? (
                                                    <img src={order.user.image} alt="" className="w-full h-full object-cover" />
                                                ) : (
                                                    (order.user?.name || 'U')[0].toUpperCase()
                                                )}
                                            </div>
                                            <div className="flex flex-col">
                                                <span className="font-semibold text-[var(--text-primary)] text-xs truncate max-w-[120px]">{order.user?.name || 'Unknown'}</span>
                                                <span className="text-[10px] text-[var(--text-secondary)]">ID: {order.user?.discordId || '-'}</span>
                                            </div>
                                        </div>
                                    </td>
                                    <td className="px-6 py-4">
                                        <span className="text-xs font-semibold text-[var(--text-primary)]">{order.detail}</span>
                                    </td>
                                    <td className="px-6 py-4">
                                        <div className="flex flex-col gap-1">
                                            <div className="flex items-center gap-1">
                                                <code className="text-[10px] bg-[var(--bg-background)] border border-[var(--border-color)] px-2 py-0.5 rounded font-semibold tracking-wide text-[var(--text-primary)] w-fit">
                                                    {order.purchasedKey || '-'}
                                                </code>
                                                {order.purchasedKey && (
                                                    <button
                                                        onClick={() => {
                                                            if (navigator.clipboard) {
                                                                navigator.clipboard.writeText(order.purchasedKey);
                                                                pushToast(t.ui.keyCopied, 'success');
                                                            }
                                                        }}
                                                        className="p-1 hover:bg-white/5 rounded transition-colors text-[var(--text-secondary)]"
                                                    >
                                                        <Copy className="w-3 h-3" />
                                                    </button>
                                                )}
                                            </div>
                                            {order.purchasedNote && (
                                                <span className="text-[10px] text-[var(--text-secondary)] italic">
                                                    Note: {order.purchasedNote === "-" ? order.purchasedKey : order.purchasedNote}
                                                </span>
                                            )}
                                        </div>
                                    </td>
                                    <td className="px-6 py-4">
                                        <span className="text-xs font-semibold text-[var(--text-primary)]">฿ {order.amount.toLocaleString()}</span>
                                    </td>
                                    <td className="px-6 py-4 text-xs text-[var(--text-secondary)] font-semibold">
                                        {new Date(order.createdAt).toLocaleString('th-TH', {
                                            day: '2-digit', month: 'short', year: 'numeric',
                                            hour: '2-digit', minute: '2-digit'
                                        })}
                                    </td>
                                    <td className="px-6 py-4 text-center">
                                        <span className={`inline-flex items-center px-2 py-0.5 rounded text-[10px] font-semibold border uppercase ${order.status === 'success'
                                            ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                            : 'bg-transparent text-[var(--text-primary)] border-[var(--text-primary)]'
                                            }`}>
                                            {order.status}
                                        </span>
                                    </td>
                                </tr>
                            ))}
                            {dbOrders.length === 0 && (
                                <tr>
                                    <td colSpan={7} className="px-6 py-10 text-center text-[var(--text-secondary)] italic">
                                        {t.emptyStates.noRecentTransactions}
                                    </td>
                                </tr>
                            )}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
}
