import React from 'react';
import { FileText, Plus, FileSpreadsheet } from 'lucide-react';
import { exportFinancePdf, exportFinanceExcel } from '../../lib/finance-export';
import { useAdmin } from '../../context/admin-context';
import { type FinanceDataController } from '../../hooks/use-finance-data';
import { type FinanceController } from './use-finance';

/** Page title, PDF / Excel export and "add record". */
export function FinanceHeader({ data, finance }: { data: FinanceDataController; finance: FinanceController }) {
    const { t } = useAdmin();
    const { stats, financeRecords } = data;
    const { setIsFinanceModalOpen } = finance;

    return (
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
            <div>
                <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.finance.title}</h1>
                <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.finance.subtitle}</p>
            </div>
            <div className="flex items-center gap-3">
                {/* Export Buttons */}
                <button
                    onClick={() => exportFinancePdf(stats, financeRecords)}
                    className="btn-bubble-danger flex items-center gap-2 px-4 py-2 text-sm"
                >
                    <FileText className="w-4 h-4" />
                    <span>{t.finance.exportPdf}</span>
                </button>
                <button
                    onClick={() => exportFinanceExcel(stats, financeRecords, t.finance.exportHeaders)}
                    className="btn-bubble-soft flex items-center gap-2 px-4 py-2 text-[var(--bo-accent)]! text-sm"
                >
                    <FileSpreadsheet className="w-4 h-4" />
                    <span>{t.finance.exportExcel}</span>
                </button>
                <button
                    onClick={() => setIsFinanceModalOpen(true)}
                    className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm"
                >
                    <Plus className="w-4 h-4" />
                    <span>{t.finance.addTransaction}</span>
                </button>
            </div>
        </div>
    );
}
