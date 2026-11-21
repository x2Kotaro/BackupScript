import { jsPDF } from 'jspdf';
import autoTable from 'jspdf-autotable';
import XLSX from 'xlsx-js-style';
import type { DashboardStats, FinanceRecords } from '../types';

export type ExportHeaders = { category: string; type: string; amount: string; detail: string; dateTime: string };

const today = () => new Date().toISOString().split('T')[0];

/** Income and expense rows merged into one list, newest first. */
function mergedRecords(records: FinanceRecords) {
    return [
        ...records.transactions.map((tr) => ({ ...tr, typeTitle: 'Income', prefix: '+', categoryName: tr.category || 'Income' })),
        ...records.expenses.map((ex) => ({ ...ex, typeTitle: 'Expense', prefix: '-', createdAt: ex.date, categoryName: ex.category || 'Other' })),
    ].sort((a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime());
}

// jsPDF's built-in fonts have no glyph for "฿", so the PDF spells the currency out.
const thb = (n: number) => `THB ${Number(n || 0).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;

export function exportFinancePdf(stats: DashboardStats, records: FinanceRecords) {
    const doc = new jsPDF();
    doc.setFontSize(20);
    doc.text('Financial Statement - Valkyrie Hub', 105, 20, { align: 'center' });
    doc.setFontSize(10);
    doc.text('Generated: ' + new Date().toLocaleDateString('en-GB'), 105, 28, { align: 'center' });

    doc.setFontSize(14);
    doc.text('Financial Summary', 20, 45);
    doc.setFontSize(10);
    doc.text(`Total Balance: ${thb(stats.balance)}`, 20, 55);
    doc.text(`Monthly Income: ${thb(stats.monthlyIncome)}`, 20, 62);
    doc.text(`Monthly Expenses: ${thb(stats.monthlyExpenses)}`, 20, 69);
    doc.text(`Net Profit: ${thb(stats.netProfit)}`, 20, 76);

    autoTable(doc, {
        startY: 95,
        head: [['Category', 'Type', 'Amount', 'Detail', 'Date']],
        body: mergedRecords(records).map((r) => [
            r.categoryName,
            r.typeTitle,
            `${r.prefix} ${thb(r.amount)}`,
            r.detail || r.description || '-',
            new Date(r.createdAt).toLocaleDateString('en-GB'),
        ]),
        theme: 'grid',
        styles: { fontSize: 8 },
        headStyles: { fillColor: [39, 39, 42], textColor: [255, 255, 255] },
    });

    const pageCount = (doc.internal as any).getNumberOfPages();
    for (let i = 1; i <= pageCount; i++) {
        doc.setPage(i);
        doc.setFontSize(8);
        doc.text('Valkyrie Hub - Confidential', 105, 285, { align: 'center' });
    }
    doc.save(`financial-statement-${today()}.pdf`);
}

const thinBorder = (rgb: string) => ({
    top: { style: 'thin', color: { rgb } },
    bottom: { style: 'thin', color: { rgb } },
    left: { style: 'thin', color: { rgb } },
    right: { style: 'thin', color: { rgb } },
});

export function exportFinanceExcel(stats: DashboardStats, records: FinanceRecords, headers: ExportHeaders) {
    const headerStyle = {
        font: { name: 'Prompt', bold: true, color: { rgb: '000000' } },
        fill: { fgColor: { rgb: 'D4D4D8' } },
        alignment: { horizontal: 'center', vertical: 'center' },
        border: thinBorder('000000'),
    };
    const cellStyle = {
        font: { name: 'Prompt', color: { rgb: '000000' } },
        alignment: { horizontal: 'left', vertical: 'center' },
        border: thinBorder('E0E0E0'),
    };
    const sectionStyle = { font: { bold: true, sz: 12, color: { rgb: 'FFFFFF' } }, fill: { fgColor: { rgb: '27272A' } } };
    const money = (n: number) => `฿ ${n.toLocaleString()}`;

    const wsData: any[][] = [
        [{ v: 'Financial Report - Valkyrie Hub', s: { font: { bold: true, sz: 14, color: { rgb: '111827' } } } }, null, null, null, null],
        [{ v: 'Generated: ' + new Date().toLocaleDateString('th-TH'), s: { font: { italic: true, color: { rgb: 'A1A1AA' } } } }, null, null, null, null],
        [],
        [{ v: 'Financial Summary', s: sectionStyle }, null],
        [{ v: 'Total Balance', s: cellStyle }, { v: money(stats.balance), s: { ...cellStyle, font: { bold: true } } }],
        [{ v: 'Monthly Income', s: cellStyle }, { v: money(stats.monthlyIncome), s: { ...cellStyle, font: { color: { rgb: '111827' } } } }],
        [{ v: 'Monthly Expenses', s: cellStyle }, { v: money(stats.monthlyExpenses), s: { ...cellStyle, font: { color: { rgb: '52525B' } } } }],
        [{ v: 'Net Profit', s: cellStyle }, { v: money(stats.netProfit), s: { ...cellStyle, font: { bold: true, color: { rgb: '111827' } } } }],
        [{ v: '3-Month Income', s: cellStyle }, { v: money(stats.summary3M.income), s: cellStyle }],
        [{ v: '3-Month Expenses', s: cellStyle }, { v: money(stats.summary3M.expense), s: cellStyle }],
        [{ v: '3-Month Profit', s: cellStyle }, { v: money(stats.summary3M.profit), s: cellStyle }],
        [],
        [{ v: 'Transaction History', s: sectionStyle }, null, null, null, null],
        [headers.category, headers.type, headers.amount, headers.detail, headers.dateTime].map((v) => ({ v, s: headerStyle })),
    ];

    mergedRecords(records).forEach((r, index) => {
        const rowStyle = { ...cellStyle, fill: { fgColor: { rgb: index % 2 === 0 ? 'F9FAFB' : 'FFFFFF' } } };
        const amountColor = r.typeTitle === 'Income' ? '111827' : '71717A';
        wsData.push([
            { v: r.categoryName, s: rowStyle },
            { v: r.typeTitle, s: rowStyle },
            { v: `${r.prefix} ฿ ${r.amount.toLocaleString()}`, s: { ...rowStyle, font: { color: { rgb: amountColor }, bold: true } } },
            { v: r.detail || r.description || '-', s: rowStyle },
            { v: new Date(r.createdAt).toLocaleString('th-TH'), s: rowStyle },
        ]);
    });

    const ws = XLSX.utils.aoa_to_sheet(wsData);
    ws['!cols'] = [{ wch: 20 }, { wch: 15 }, { wch: 15 }, { wch: 35 }, { wch: 20 }];

    const wb = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(wb, ws, 'Financial Report');
    XLSX.writeFile(wb, `financial-report-${today()}.xlsx`);
}
