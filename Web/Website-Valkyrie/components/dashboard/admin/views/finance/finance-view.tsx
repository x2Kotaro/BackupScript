import React from 'react';
import { useFinanceData } from '../../hooks/use-finance-data';
import { useFinance } from './use-finance';
import { useRevenueShare } from './use-revenue-share';
import { usePayout } from './use-payout';
import { FinanceHeader } from './finance-header';
import { FinanceSummaryCards } from './finance-summary-cards';
import { FinanceChart } from './finance-chart';
import { RevenueSharePanel } from './revenue-share-panel';
import { FinanceRecordsTable } from './finance-records-table';
import { FinanceRecordModal } from './finance-record-modal';
import { EditTransactionModal } from './edit-transaction-modal';
import { PayoutModal } from './payout-modal';

export function FinanceView() {
    const data = useFinanceData();
    const finance = useFinance(data);
    const share = useRevenueShare();
    const payout = usePayout(() => share.fetchRevenueShare(share.shareMonth));

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            <FinanceHeader data={data} finance={finance} />
            <FinanceSummaryCards data={data} />
            <FinanceChart data={data} />
            <RevenueSharePanel share={share} payout={payout} />
            <FinanceRecordsTable data={data} finance={finance} />
            <FinanceRecordModal finance={finance} />
            <EditTransactionModal finance={finance} />
            <PayoutModal payout={payout} />
        </div>
    );
}
