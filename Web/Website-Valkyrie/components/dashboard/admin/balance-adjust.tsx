'use client';

/**
 * Customer modal > Balance: add, subtract or set a customer's balance.
 * Saved by /api/admin/customers/[id]/balance, which logs it as an "adjustment".
 */

import React from 'react';
import { Minus, Plus, Wallet, Equal, type LucideIcon } from 'lucide-react';
import { useToast } from '@/components/Toast';

type Mode = 'add' | 'subtract' | 'set';

const TEXT = {
    en: {
        title: 'Balance',
        current: 'Current balance',
        add: 'Add',
        subtract: 'Subtract',
        set: 'Set to',
        amount: 'Amount (THB)',
        note: 'Note (optional, kept in the log)',
        apply: 'Apply',
        preview: 'New balance',
        confirm: 'Change balance of {name} from ฿{before} to ฿{after}?',
        done: 'Balance updated',
        invalid: 'Enter an amount',
        negative: 'Balance cannot go below 0',
        pending: 'Request sent — awaiting Founder approval',
        pendingHint: 'Changes by admins other than the Founder take effect only after the Founder approves them.',
    },
    th: {
        title: 'ยอดเงิน',
        current: 'ยอดเงินปัจจุบัน',
        add: 'เพิ่ม',
        subtract: 'ลด',
        set: 'ตั้งเป็น',
        amount: 'จำนวน (บาท)',
        note: 'หมายเหตุ (ไม่บังคับ เก็บไว้ในประวัติ)',
        apply: 'ยืนยัน',
        preview: 'ยอดใหม่',
        confirm: 'เปลี่ยนยอดเงินของ {name} จาก ฿{before} เป็น ฿{after}?',
        done: 'อัปเดตยอดเงินแล้ว',
        invalid: 'กรอกจำนวนเงิน',
        negative: 'ยอดเงินติดลบไม่ได้',
        pending: 'ส่งคำขอแล้ว — รออนุมัติจาก Founder',
        pendingHint: 'แอดมินที่ไม่ใช่ Founder แก้ยอดเงินได้หลัง Founder อนุมัติเท่านั้น',
    },
};

const money = (n: number) => n.toLocaleString(undefined, { maximumFractionDigits: 2 });

export default function BalanceAdjust({
    customerId,
    customerName,
    balance,
    language,
    onUpdated,
}: {
    customerId: string;
    customerName: string;
    balance: number;
    language: 'en' | 'th';
    onUpdated: (balance: number) => void;
}) {
    const t = TEXT[language] || TEXT.en;
    const { pushToast } = useToast();
    const [mode, setMode] = React.useState<Mode>('add');
    const [amount, setAmount] = React.useState('');
    const [note, setNote] = React.useState('');
    const [busy, setBusy] = React.useState(false);
    const [pendingSent, setPendingSent] = React.useState(false);

    const value = Number(amount);
    const valid = amount.trim() !== '' && Number.isFinite(value) && value >= 0 && (mode === 'set' || value > 0);
    const after = !valid ? null : mode === 'add' ? balance + value : mode === 'subtract' ? balance - value : value;

    const apply = async () => {
        if (!valid || after === null) return pushToast(t.invalid, 'error');
        if (after < 0) return pushToast(t.negative, 'error');
        const question = t.confirm
            .replace('{name}', customerName)
            .replace('{before}', money(balance))
            .replace('{after}', money(after));
        if (!window.confirm(question)) return;
        setBusy(true);
        try {
            const res = await fetch(`/api/admin/customers/${encodeURIComponent(customerId)}/balance`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ mode, amount: value, note }),
            });
            const data = await res.json();
            if (!res.ok) throw new Error(data.error || 'Failed');
            setAmount('');
            setNote('');
            if (data.pending) {
                // Not applied yet: the balance shown stays as it is until the Founder approves.
                setPendingSent(true);
                pushToast(t.pending, 'info');
                return;
            }
            onUpdated(data.balance);
            pushToast(t.done, 'success');
        } catch (e: any) {
            pushToast(String(e?.message || e), 'error');
        } finally {
            setBusy(false);
        }
    };

    const modes: { key: Mode; label: string; icon: LucideIcon }[] = [
        { key: 'add', label: t.add, icon: Plus },
        { key: 'subtract', label: t.subtract, icon: Minus },
        { key: 'set', label: t.set, icon: Equal },
    ];

    return (
        <div className="space-y-4">
            <h3 className="text-sm font-semibold text-[var(--text-primary)] uppercase tracking-tight flex items-center gap-2">
                <Wallet className="w-4 h-4 text-[var(--bo-accent)]" />
                {t.title}
            </h3>
            <div className="p-5 rounded-xl border border-[var(--border-color)] bg-[var(--bg-background)]/30 space-y-4">
                <div className="flex items-baseline justify-between">
                    <span className="text-xs text-[var(--text-secondary)]">{t.current}</span>
                    <span className="text-2xl font-semibold text-[var(--text-primary)]">฿ {money(balance)}</span>
                </div>
                <div className="grid grid-cols-3 gap-2">
                    {modes.map(({ key, label, icon: Icon }) => (
                        <button
                            key={key}
                            type="button"
                            onClick={() => setMode(key)}
                            className={`flex items-center justify-center gap-1.5 rounded-lg border py-2 text-xs font-semibold transition-colors ${mode === key
                                ? 'border-[var(--bo-accent)] bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)]'
                                : 'border-[var(--border-color)] text-[var(--text-secondary)] hover:text-[var(--text-primary)]'
                                }`}
                        >
                            <Icon className="w-3.5 h-3.5" />{label}
                        </button>
                    ))}
                </div>
                <div className="space-y-1">
                    <label className="text-[10px] text-[var(--text-secondary)] font-semibold uppercase ml-1">{t.amount}</label>
                    <input
                        type="number"
                        inputMode="decimal"
                        min={0}
                        step="0.01"
                        value={amount}
                        onChange={(e) => setAmount(e.target.value)}
                        className="w-full bg-[var(--bg-surface)]/50 border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]"
                    />
                </div>
                <div className="space-y-1">
                    <label className="text-[10px] text-[var(--text-secondary)] font-semibold uppercase ml-1">{t.note}</label>
                    <input
                        value={note}
                        maxLength={200}
                        onChange={(e) => setNote(e.target.value)}
                        className="w-full bg-[var(--bg-surface)]/50 border border-[var(--border-color)] rounded-lg py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-focus-border)]"
                    />
                </div>
                {pendingSent && (
                    <div className="rounded-lg border border-dashed border-[var(--bo-tone-strong-border)] px-3 py-2 text-xs text-[var(--text-primary)]">
                        <div className="font-semibold">{t.pending}</div>
                        <div className="text-[var(--text-secondary)] mt-0.5">{t.pendingHint}</div>
                    </div>
                )}
                <div className="flex items-center justify-between gap-3">
                    <span className={`text-xs ${after !== null && after < 0 ? 'text-red-400' : 'text-[var(--text-secondary)]'}`}>
                        {after !== null && <>{t.preview}: ฿ {money(after)}</>}
                    </span>
                    <button
                        type="button"
                        disabled={busy || !valid}
                        onClick={apply}
                        className="btn-bubble px-4 py-2 text-xs disabled:opacity-50"
                    >
                        {t.apply}
                    </button>
                </div>
            </div>
        </div>
    );
}
