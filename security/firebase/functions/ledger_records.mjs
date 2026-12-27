import {fields, requireThat, integer, identifier, timestamp, currencies, boundedJson, object} from './command_validation.mjs';

export const incoming = new Set(['income','transfer_in','investment_in','investment_return','debt_borrow','debt_collect']);
export const outgoing = new Set(['expense','transfer_out','investment_out','debt_lend','debt_repay']);
export const walletTypes = ['cash','bank','ewallet','investment','emergency_fund'];
export function active(record) { return record != null && record.deletedAt == null && record.archivedAt == null; }
export function wallet(ledger, id) {
  requireThat(identifier(id) && active(ledger.wallets[id]), 'wallet-missing');
  return ledger.wallets[id];
}
export function balance(ledger, id, at = Infinity) {
  let total = wallet(ledger,id).balance;
  for (const transaction of Object.values(ledger.transactions)) {
    if (!active(transaction) || transaction.walletId !== id || timestamp(transaction.date) > at) continue;
    total += incoming.has(transaction.type) ? transaction.amount : -transaction.amount;
  }
  requireThat(Number.isSafeInteger(total), 'amount-overflow'); return total;
}
export function validateRecord(collection, record, state) {
  boundedJson(record);
  requireThat(object(record) && identifier(record.id));
  const common = ['id','currencyCode'];
  switch (collection) {
    case 'wallets':
      fields(record, [...common,'name','balance','iconCode','type','cardType','createdAt','updatedAt','categoryId','displayOrder'], ['id','name','balance','type','createdAt','currencyCode']);
      requireThat(typeof record.name === 'string' && record.name.length > 0 && record.name.length <= 200 && integer(record.balance,-9000000000000));
      requireThat(walletTypes.includes(record.type) && (record.cardType == null || ['debit','credit'].includes(record.cardType)));
      timestamp(record.createdAt); break;
    case 'transactions':
      fields(record, [...common,'type','amount','category','categoryId','budgetId','note','date','walletId','categoryIconCode','categoryIconFamily','transferId','liabilityId','investmentWalletId','lat','lng'], ['id','type','amount','date','walletId','currencyCode','category']);
      requireThat((incoming.has(record.type) || outgoing.has(record.type)) && integer(record.amount,1));
      requireThat(typeof record.category === 'string' && record.category.length <= 200 && (record.note == null || typeof record.note === 'string'));
      timestamp(record.date);
      requireThat((record.lat == null && record.lng == null) || (Number.isFinite(record.lat) && Math.abs(record.lat) <= 90 && Number.isFinite(record.lng) && Math.abs(record.lng) <= 180));
      for (const field of ['walletId','categoryId','budgetId','transferId','liabilityId','investmentWalletId']) if (record[field] != null) requireThat(identifier(record[field]));
      break;
    case 'loans':
      fields(record, [...common,'direction','principalAmount','categoryId','categoryLabel','categoryIconCode','categoryIconFamily','walletId','repaymentMethod','installments','finalDueDate','note','createdAt','reminderBeforeDueDate'], ['id','direction','principalAmount','walletId','createdAt','currencyCode']);
      requireThat(['borrow','lend'].includes(record.direction) && integer(record.principalAmount,1));
      timestamp(record.createdAt);
      if (record.finalDueDate != null) timestamp(record.finalDueDate);
      if (record.installments != null) {
        requireThat(Array.isArray(record.installments));
        record.installments.forEach(item => { fields(item,['dueDate','amount'],['dueDate','amount']); timestamp(item.dueDate); requireThat(integer(item.amount,1)); });
      }
      break;
    case 'categories':
      fields(record,['id','nameKey','iconCode','iconFamily','colorValue','groupId','isEnabled','type'],['id','nameKey','iconCode','isEnabled']);
      requireThat(typeof record.nameKey === 'string' && record.nameKey.length > 0 && record.nameKey.length <= 200 && integer(record.iconCode,0,0x10ffff));
      requireThat(typeof record.isEnabled === 'boolean' && (record.type == null || ['expense','income','debt_loan','investment'].includes(record.type)));
      break;
    case 'budgets':
      fields(record,[...common,'categoryId','name','limit','order','isClosed','isFixedPrice'],['id','categoryId','name','limit','order','isClosed','currencyCode']);
      requireThat(identifier(record.categoryId) && typeof record.name === 'string' && record.name.length <= 200 && integer(record.limit) && integer(record.order));
      requireThat(typeof record.isClosed === 'boolean' && (record.isFixedPrice == null || typeof record.isFixedPrice === 'boolean'));
      break;
  }
  if (collection !== 'categories') requireThat(currencies.includes(record.currencyCode) && record.currencyCode === state.currencyCode, 'currency-mismatch');
  if (record.updatedAt != null) timestamp(record.updatedAt);
  for (const key of ['iconCode','categoryIconCode']) if (record[key] != null) requireThat(integer(record[key],0,0x10ffff));
  for (const key of ['categoryId','walletId','groupId']) if (record[key] != null) requireThat(identifier(record[key]));
}
export function writableDate(record, state) {
  requireThat(state.lockedThrough == null || timestamp(record.date) > timestamp(state.lockedThrough), 'closed-period');
}
