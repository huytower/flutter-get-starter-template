import {fields, requireThat, identifier, timestamp, object} from './command_validation.mjs';
import {active, wallet, validateRecord, writableDate, balance} from './ledger_records.mjs';

const paired = new Set(['transfer_in','transfer_out','investment_in','investment_out']);
const debts = new Set(['debt_borrow','debt_lend','debt_repay','debt_collect']);
export function validateGroup(records, ledger) {
  requireThat(records.length === 1 || records.length === 2, 'incomplete-pair');
  if (records.some(record => paired.has(record.type))) {
    requireThat(records.length === 2, 'incomplete-pair');
    const [first,second] = records;
    requireThat(identifier(first.transferId) && first.transferId === second.transferId && first.walletId !== second.walletId && first.amount === second.amount && first.date === second.date, 'invalid-pair');
    const types = new Set(records.map(record => record.type));
    const transfer = types.has('transfer_in') && types.has('transfer_out');
    const investment = types.has('investment_in') && types.has('investment_out');
    requireThat(transfer || investment, 'invalid-pair');
    for (const record of records) {
      const target = wallet(ledger,record.walletId);
      requireThat((record.type === 'investment_in') === (target.type === 'investment'), 'invalid-pair');
      if (transfer) requireThat(record.investmentWalletId == null, 'invalid-pair');
      if (investment) {
        const position = records.find(item => item.type === 'investment_in').walletId;
        requireThat(record.investmentWalletId === position, 'invalid-pair');
      }
    }
    const existing = Object.entries(ledger.transactions).filter(([,record]) => record.transferId === first.transferId);
    requireThat(existing.every(([id]) => records.some(record => record.id === id)), 'incomplete-pair');
  } else {
    requireThat(records.length === 1 && records[0].transferId == null, 'invalid-pair');
  }
  for (const record of records) {
    const target = wallet(ledger,record.walletId);
    if (debts.has(record.type)) {
      const loan = ledger.loans[record.liabilityId];
      requireThat(active(loan), 'loan-missing');
      const expected = ['debt_borrow','debt_repay'].includes(record.type) ? 'borrow' : 'lend';
      requireThat(loan.direction === expected && target.type !== 'investment', 'invalid-loan');
      requireThat(record.currencyCode === loan.currencyCode, 'currency-mismatch');
    } else requireThat(record.liabilityId == null, 'invalid-loan');
    if (record.type === 'investment_return') {
      requireThat(record.investmentWalletId != null && wallet(ledger,record.investmentWalletId).type === 'investment' && target.type !== 'investment', 'invalid-investment');
    } else if (!paired.has(record.type)) {
      requireThat(target.type !== 'investment' && record.investmentWalletId == null, 'invalid-wallet');
    }
  }
}
export function saveTransactions(operation, ledger, state, now) {
  fields(operation,['kind','records'],['kind','records']);
  requireThat(Array.isArray(operation.records) && operation.records.length > 0);
  const records = operation.records;
  requireThat(records.every(object) && new Set(records.map(record => record.id)).size === records.length);
  for (const record of records) {
    validateRecord('transactions',record,state); writableDate(record,state);
    const original = ledger.transactions[record.id];
    if (original) {
      requireThat(active(original) && original.reconciliationId == null, 'immutable-record');
      writableDate(original,state);
      requireThat(Math.floor((now - timestamp(original.date)) / 86400000) <= 30, 'edit-window');
      for (const key of ['type','walletId','transferId','liabilityId','investmentWalletId']) requireThat((original[key] ?? null) === (record[key] ?? null), 'immutable-link');
      requireThat(!original.type.startsWith('transfer_'), 'immutable-transfer');
    }
  }
  validateGroup(records,ledger);
  for (const record of records) {
    const {id,...data} = record; ledger.transactions[id] = {...data};
  }
  validateDebtBalances(records,ledger);
}
export function validateDebtBalances(records,ledger) {
  for(const record of records.filter(record=>debts.has(record.type))) {
    const related=Object.values(ledger.transactions).filter(item=>active(item)&&item.liabilityId===record.liabilityId);
    const issued=related.filter(item=>['debt_borrow','debt_lend'].includes(item.type)).reduce((sum,item)=>sum+item.amount,0);
    const repaid=related.filter(item=>['debt_repay','debt_collect'].includes(item.type)).reduce((sum,item)=>sum+item.amount,0);
    requireThat(Number.isSafeInteger(issued)&&Number.isSafeInteger(repaid)&&issued<=ledger.loans[record.liabilityId].principalAmount&&repaid<=issued,'invalid-loan-balance');
  }
}
export function deleteTransactions(operation,ledger,state,now) {
  fields(operation,['kind','ids'],['kind','ids']);
  requireThat(Array.isArray(operation.ids) && operation.ids.length > 0 && operation.ids.length <= 2 && new Set(operation.ids).size === operation.ids.length);
  const records = operation.ids.map(id => {
    requireThat(identifier(id) && active(ledger.transactions[id]), 'record-missing');
    const record = ledger.transactions[id]; writableDate(record,state);
    requireThat(record.reconciliationId == null, 'immutable-record');
    return {id,...record};
  });
  validateGroup(records,ledger);
  for (const record of records) ledger.transactions[record.id].deletedAt = new Date(now).toISOString();
  validateDebtBalances(records,ledger);
}
